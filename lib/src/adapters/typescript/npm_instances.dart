import 'package:path/path.dart' as p;

import '../../inspection/origin_proof.dart';
import 'manifest_inputs.dart';
import 'manifests.dart';
import 'npm_constraints.dart';
import 'package_identity.dart';
import 'project_format.dart';
import 'workspace_manifest.dart';

export 'package_identity.dart'
    show TypeScriptOrigin, TypeScriptPackage, TypeScriptPackageSelection;

typedef _Instance = ({
  String directory,
  Map<Object?, Object?> row,
  Map<Object?, Object?> manifest,
  bool linked,
});

/// Demand-only npm proofs use the same observation journal as native inputs.
class TypeScriptNpmInstances {
  final TypeScriptManifestInputs inputs;
  TypeScriptNpmInstances(this.inputs);

  // The admitted source, exact lock path and original route form one join.
  // No name/version scan may substitute a different installed instance.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  Future<OriginProof<TypeScriptPackage, String>> prove(
    TypeScriptManifestRoot source,
    String specifier,
    TypeScriptPackageSelection selected, {
    bool entryFile = false,
  }) async {
    final name = specifier
        .split('/')
        .take(specifier.startsWith('@') ? 2 : 1)
        .join('/');
    if (!typescriptProjectFormat.nativeNames.admits(name)) {
      return const OriginProof.notApplicable();
    }
    final directory = installedPackageDirectory(selected.originalPath, name);
    if (directory == null) return const OriginProof.notApplicable();
    final workspace = source.workspace;
    if (workspace == null) return _unknown('workspace');
    if (workspace.manager != 'npm') return const OriginProof.notApplicable();
    final declarations = [
      for (final collection in source.collections.values)
        for (final declaration in collection.names[name] ?? const [])
          if (declaration is TypeScriptDependency && declaration.main)
            declaration,
    ];
    if (declarations.isEmpty) return _unknown('source-declaration');
    final target = await inputs.file(selected.target);
    final original = await inputs.file(selected.originalPath);
    if (target == null || original == null) return _unknown('entry');
    if (target != original) return _unknown('route');
    final lock = await inputs.read(workspace.lockfile);
    final packages = lock.value?['packages'];
    final workspaceUri = await inputs.directory(workspace.root);
    if (lock.value?['lockfileVersion'] != 3 ||
        packages is! Map<Object?, Object?> ||
        workspaceUri == null ||
        lock.canonical == null ||
        p.dirname(p.fromUri(lock.canonical ?? '')) != p.fromUri(workspaceUri)) {
      return _unknown('lock');
    }
    if (!await _sourceAgrees(
      (root: source, name: name),
      workspace,
      packages,
      declarations,
    )) {
      return _unknown('source-declaration');
    }
    final key = p.posix.relative(directory, from: workspace.root);
    if (key.startsWith('../')) return _unknown('instance');
    final row = packages[key];
    if (row is! Map<Object?, Object?>) return _unknown('instance');
    final instance = await _instance(directory, row, packages, workspace);
    if (instance == null) return _unknown('target-manifest');
    final nativeTarget = p.fromUri(target);
    if (!p.isWithin(instance.directory, nativeTarget)) return _unknown('route');
    if (p
        .split(p.relative(nativeTarget, from: instance.directory))
        .contains('node_modules')) {
      return _unknown('target-manifest');
    }
    final version = instance.manifest['version'];
    if (version is! String ||
        version != instance.row['version'] ||
        !npmVersionIsValid(version)) {
      return _unknown('version');
    }
    String? provenance;
    for (final declaration in declarations) {
      final identity = instance.manifest['name'];
      if (identity is! String ||
          !typescriptProjectFormat.nativeNames.admits(identity) ||
          (declaration.originRequirement != 'path' &&
              identity != declaration.packageName) ||
          (instance.row['name'] != null && instance.row['name'] != identity)) {
        return _unknown('target-manifest');
      }
      if (declaration.constraintFailure != null) return _unknown('constraint');
      final proved = await _origin(declaration, instance, workspace, row);
      if (proved == null) return _unknown('origin');
      if ((proved == 'registry' || proved == 'workspace') &&
          matchNpmVersion(
                version,
                packageVersionConstraint(declaration.effectiveConstraint),
              ) !=
              NpmVersionMatch.satisfied) {
        return _unknown('constraint');
      }
      if (provenance != null && provenance != proved) return _unknown('origin');
      provenance = proved;
    }
    return OriginProof.proven((
      origin: provenance == 'registry' || provenance == 'git'
          ? TypeScriptOrigin.external
          : TypeScriptOrigin.local,
      provenance: provenance ?? (throw StateError('Missing proven origin')),
      packageName: instance.manifest['name']! as String,
      dependencyKey: 'npm:$name',
      packageRoot: instance.directory,
      target: nativeTarget,
      entryFile: entryFile
          ? p
                .split(p.relative(nativeTarget, from: instance.directory))
                .join('/')
          : null,
    ));
  }

  // npm keeps declared constraints in importer rows even when an override
  // constrains the effective instance. Re-read the admitted physical source.
  // ignore: cyclomatic-complexity, halstead-volume
  Future<bool> _sourceAgrees(
    ({TypeScriptManifestRoot root, String name}) source,
    TypeScriptWorkspace workspace,
    Map<Object?, Object?> packages,
    List<TypeScriptDependency> declarations,
  ) async {
    final path = source.root.mainPath;
    if (path == null) return false;
    final manifest = await inputs.read(path);
    final row = packages[workspace.importer == '.' ? '' : workspace.importer];
    if (manifest.value == null ||
        row is! Map<Object?, Object?> ||
        manifest.canonical == null ||
        p.dirname(p.fromUri(manifest.canonical ?? '')) !=
            source.root.canonicalDirectory) {
      return false;
    }
    for (final declaration in declarations) {
      final actual = manifest.value?[declaration.nativeSection];
      final locked = row[declaration.nativeSection];
      if (actual is! Map<Object?, Object?> ||
          locked is! Map<Object?, Object?> ||
          actual[source.name] != declaration.constraint ||
          locked[source.name] != declaration.constraint) {
        return false;
      }
    }
    return true;
  }

  // Follow only the selected package-path row and its explicit link target.
  // Canonical endpoint comparison rejects retargets without a lock scan.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
  Future<_Instance?> _instance(
    String directory,
    Map<Object?, Object?> row,
    Map<Object?, Object?> packages,
    TypeScriptWorkspace workspace,
  ) async {
    final physical = await inputs.directory(directory);
    if (physical == null) return null;
    final native = p.fromUri(physical);
    final linked = row['link'] == true;
    var selected = row;
    if (linked) {
      final resolved = row['resolved'];
      if (resolved is! String ||
          p.posix.isAbsolute(resolved) ||
          resolved.contains('\\')) {
        return null;
      }
      final path = p.posix.normalize(p.posix.join(workspace.root, resolved));
      final destination = await inputs.directory(path);
      final targetRow = packages[p.posix.normalize(resolved)];
      if (destination != physical ||
          targetRow is! Map<Object?, Object?> ||
          targetRow['link'] == true ||
          targetRow['resolved'] != null ||
          targetRow['integrity'] != null ||
          row['integrity'] != null) {
        return null;
      }
      selected = targetRow;
    } else if (native != p.normalize(p.join(inputs.root, directory))) {
      return null;
    }
    final manifest = await inputs.read(
      _relative(p.join(native, 'package.json')),
    );
    if (manifest.value == null ||
        manifest.canonical == null ||
        p.fromUri(manifest.canonical ?? '') != p.join(native, 'package.json')) {
      return null;
    }
    return (
      directory: native,
      row: selected,
      manifest: manifest.value ?? const <Object?, Object?>{},
      linked: linked,
    );
  }

  // Interpret provenance only after selected physical identity agrees. Every
  // enforcing source section must support the same origin.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  Future<String?> _origin(
    TypeScriptDependency declaration,
    _Instance instance,
    TypeScriptWorkspace workspace,
    Map<Object?, Object?> installedRow,
  ) async {
    final requirement = declaration.originRequirement;
    if (requirement == 'path') {
      final text = declaration.effectiveConstraint.replaceFirst(
        RegExp(r'^(file:|link:)'),
        '',
      );
      final declared = p.posix.normalize(
        p.posix.join(declaration.constraintDirectory, text),
      );
      final destination = await inputs.directory(declared);
      if (destination == null) return null;
      if (instance.linked) {
        return p.fromUri(destination) == instance.directory ? 'path' : null;
      }
      final resolved = installedRow['resolved'];
      if (resolved is! String || !resolved.startsWith('file:')) return null;
      final locked = await inputs.directory(
        p.posix.join(workspace.root, resolved.replaceFirst('file:', '')),
      );
      final manifest = await inputs.read(
        p.posix.join(declared, 'package.json'),
      );
      return destination == locked &&
              manifest.value?['name'] == instance.manifest['name'] &&
              manifest.value?['version'] == instance.manifest['version']
          ? 'path'
          : null;
    }
    if (instance.linked &&
        (requirement == 'workspace' || requirement == 'registry')) {
      final authority = await readTypeScriptWorkspace(
        inputs,
        _relative(p.join(instance.directory, 'package.json')),
        instance.manifest,
      );
      return authority.workspace?.root == workspace.root &&
              authority.workspace?.manager == 'npm'
          ? 'workspace'
          : null;
    }
    if (requirement == 'git' && !instance.linked) {
      final declared = immutableGitIdentity(declaration.effectiveConstraint);
      final resolved = instance.row['resolved'];
      return declared != null &&
              resolved is String &&
              declared == immutableGitIdentity(resolved)
          ? 'git'
          : null;
    }
    if (requirement != 'registry' || instance.linked) return null;
    final resolved = instance.row['resolved'];
    final integrity = instance.row['integrity'];
    final uri = resolved is String ? Uri.tryParse(resolved) : null;
    return uri != null &&
            (uri.scheme == 'https' || uri.scheme == 'http') &&
            uri.host.isNotEmpty &&
            uri.fragment.isEmpty &&
            integrity is String &&
            validPackageIntegrity(integrity)
        ? 'registry'
        : null;
  }

  String _relative(String native) =>
      p.split(p.relative(native, from: inputs.root)).join('/');
}

OriginProof<TypeScriptPackage, String> _unknown(String cause) =>
    OriginProof.unresolved([cause], (key) => key);
