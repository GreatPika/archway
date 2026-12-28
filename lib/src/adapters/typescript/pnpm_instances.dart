import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../../inspection/origin_proof.dart';
import 'manifest_inputs.dart';
import 'manifests.dart';
import 'npm_constraints.dart';
import 'package_identity.dart';
import 'project_format.dart';
import 'workspace_manifest.dart';

typedef _PnpmInstance = ({
  String directory,
  String key,
  Map<Object?, Object?> package,
  Map<Object?, Object?> snapshot,
  Map<Object?, Object?> manifest,
  bool linked,
});

/// Proves selected installed pnpm instances against their owning schema-9 lock.
// Keep all origin and peer checks with their invocation-local observation journal.
// ignore: response-for-class
class TypeScriptPnpmInstances {
  final TypeScriptManifestInputs inputs;
  TypeScriptPnpmInstances(this.inputs);

  // Original route, importer and peer snapshot form one admission transaction.
  // A matching package version cannot replace the selected physical instance.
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
    if (workspace.manager != 'pnpm') return const OriginProof.notApplicable();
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
    final workspaceUri = await inputs.directory(workspace.root);
    final importers = lock.value?['importers'];
    if (lock.value?['lockfileVersion']?.toString() != '9.0' ||
        importers is! Map<Object?, Object?> ||
        workspaceUri == null ||
        lock.canonical == null ||
        p.dirname(p.fromUri(lock.canonical ?? '')) != p.fromUri(workspaceUri)) {
      return _unknown('lock');
    }
    final reference = await _reference(
      source,
      name,
      importers[workspace.importer],
      declarations,
    );
    if (reference == null) return _unknown('source-declaration');
    final instance = await _instance(
      directory,
      (reference: reference, name: declarations.first.packageName),
      workspace,
      lock,
    );
    if (instance == null) return _unknown('instance');
    final nativeTarget = p.fromUri(target);
    if (!p.isWithin(instance.directory, nativeTarget)) return _unknown('route');
    if (p
        .split(p.relative(nativeTarget, from: instance.directory))
        .contains('node_modules')) {
      return _unknown('target-manifest');
    }
    final identity = instance.manifest['name'];
    final version = instance.manifest['version'];
    if (identity is! String ||
        !typescriptProjectFormat.nativeNames.admits(identity) ||
        (instance.package['name'] != null &&
            instance.package['name'] != identity)) {
      return _unknown('target-manifest');
    }
    if (version is! String ||
        !npmVersionIsValid(version) ||
        (instance.package['version'] != null &&
            instance.package['version'] != version)) {
      return _unknown('version');
    }
    String? provenance;
    for (final declaration in declarations) {
      if (declaration.originRequirement != 'path' &&
          identity != declaration.packageName) {
        return _unknown('target-manifest');
      }
      if (declaration.constraintFailure != null) return _unknown('constraint');
      if (!instance.linked &&
          declaration.originRequirement == 'registry' &&
          _base(instance.key) != '$identity@$version') {
        return _unknown('version');
      }
      final origin = await _origin(declaration, instance, workspace);
      if (origin == null || (provenance != null && provenance != origin)) {
        return _unknown('origin');
      }
      if ((origin == 'registry' || origin == 'workspace') &&
          matchNpmVersion(
                version,
                packageVersionConstraint(declaration.effectiveConstraint),
              ) !=
              NpmVersionMatch.satisfied) {
        return _unknown('constraint');
      }
      provenance = origin;
    }
    if (!instance.linked && !await _peers(instance, workspace)) {
      return _unknown('peer');
    }
    return OriginProof.proven((
      origin: provenance == 'registry' || provenance == 'git'
          ? TypeScriptOrigin.external
          : TypeScriptOrigin.local,
      provenance: provenance ?? (throw StateError('Missing proven origin')),
      packageName: identity,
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

  // Enforcing source sections bind physical bytes to the same importer edge.
  // Peer auto-installation is recorded in the dependencies section by pnpm.
  // ignore: cyclomatic-complexity, halstead-volume
  Future<String?> _reference(
    TypeScriptManifestRoot source,
    String name,
    Object? importer,
    List<TypeScriptDependency> declarations,
  ) async {
    if (source.mainPath == null || importer is! Map<Object?, Object?>) {
      return null;
    }
    final manifest = await inputs.read(source.mainPath ?? '');
    if (manifest.canonical == null ||
        p.dirname(p.fromUri(manifest.canonical ?? '')) !=
            source.canonicalDirectory) {
      return null;
    }
    String? reference;
    for (final declaration in declarations) {
      final actual = manifest.value?[declaration.nativeSection];
      final section = pnpmImporterSection(importer, declaration.nativeSection);
      final edge = section is Map<Object?, Object?> ? section[name] : null;
      if (actual is! Map<Object?, Object?> ||
          actual[name] != declaration.constraint ||
          edge is! Map<Object?, Object?> ||
          edge['specifier'] != declaration.constraint ||
          edge['version'] is! String ||
          (reference != null && reference != edge['version'])) {
        return null;
      }
      reference = edge['version'] as String;
    }
    return reference;
  }

  // Only this importer reference indexes packages and snapshots. Never scan
  // equal versions or use an npm lock as a fallback for missing pnpm evidence.
  // ignore: source-lines-of-code, cyclomatic-complexity, halstead-volume, maintainability-index
  Future<_PnpmInstance?> _instance(
    String directory,
    ({String reference, String name}) dependency,
    TypeScriptWorkspace workspace,
    TypeScriptManifestDocument lock,
  ) async {
    final reference = dependency.reference;
    final packages = lock.value?['packages'];
    final snapshots = lock.value?['snapshots'];
    final physical = await inputs.directory(directory);
    if (physical == null) return null;
    final native = p.fromUri(physical);
    final linked = reference.startsWith('link:');
    final key = _snapshotKey(dependency.name, reference);
    var package = const <Object?, Object?>{};
    var snapshot = const <Object?, Object?>{};
    if (linked) {
      final path = reference.replaceFirst('link:', '');
      if (!_portableRelative(path)) return null;
      final expected = await inputs.directory(
        p.posix.normalize(
          p.posix.join(workspace.root, workspace.importer, path),
        ),
      );
      if (expected != physical) return null;
    } else {
      if (packages is! Map<Object?, Object?> ||
          snapshots is! Map<Object?, Object?>) {
        return null;
      }
      final row = packages[_base(key)];
      final selected = snapshots[key];
      if (row is! Map<Object?, Object?> || selected is! Map<Object?, Object?>) {
        return null;
      }
      package = row;
      snapshot = selected;
      final actualName = row['name'] is String
          ? row['name'] as String
          : _keyName(key);
      if (actualName == null ||
          !typescriptProjectFormat.nativeNames.admits(actualName)) {
        return null;
      }
      final expected = _stores(workspace, key, actualName);
      if (!expected.any(
        (path) => native == p.normalize(p.join(inputs.root, path)),
      )) {
        return null;
      }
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
      key: key,
      package: package,
      snapshot: snapshot,
      manifest: manifest.value ?? const {},
      linked: linked,
    );
  }

  // Origin families require disjoint evidence after exact physical selection.
  // Registry integrity alone cannot certify a Git or path package.
  // ignore: source-lines-of-code, cyclomatic-complexity, halstead-volume, maintainability-index
  Future<String?> _origin(
    TypeScriptDependency declaration,
    _PnpmInstance instance,
    TypeScriptWorkspace workspace,
  ) async {
    final requirement = declaration.originRequirement;
    final resolution = instance.package['resolution'];
    if (instance.linked) {
      if (requirement == 'path') {
        final text = declaration.effectiveConstraint.replaceFirst(
          RegExp(r'^(file:|link:)'),
          '',
        );
        if (!_portableRelative(text)) return null;
        final physical = await inputs.directory(
          p.posix.normalize(
            p.posix.join(declaration.constraintDirectory, text),
          ),
        );
        return physical != null && p.fromUri(physical) == instance.directory
            ? 'path'
            : null;
      }
      if (requirement != 'workspace' && requirement != 'registry') return null;
      final authority = await readTypeScriptWorkspace(
        inputs,
        _relative(p.join(instance.directory, 'package.json')),
        instance.manifest,
      );
      return authority.workspace?.root == workspace.root &&
              authority.workspace?.manager == 'pnpm'
          ? 'workspace'
          : null;
    }
    if (resolution is! Map<Object?, Object?>) return null;
    if (requirement == 'path') {
      final text = declaration.effectiveConstraint.replaceFirst(
        RegExp(r'^(file:|link:)'),
        '',
      );
      final resolved = resolution['directory'];
      if (!_portableRelative(text) ||
          resolved is! String ||
          !_portableRelative(resolved) ||
          resolution['type'] != 'directory' ||
          resolution['integrity'] != null ||
          resolution['tarball'] != null) {
        return null;
      }
      final path = p.posix.normalize(
        p.posix.join(declaration.constraintDirectory, text),
      );
      final physical = await inputs.directory(path);
      final locked = await inputs.directory(
        p.posix.normalize(p.posix.join(workspace.root, resolved)),
      );
      final manifest = await inputs.read(p.posix.join(path, 'package.json'));
      return physical != null &&
              physical == locked &&
              _base(instance.key).endsWith('@file:$resolved') &&
              manifest.value?['name'] == instance.manifest['name'] &&
              manifest.value?['version'] == instance.manifest['version']
          ? 'path'
          : null;
    }
    if (requirement == 'git') {
      final declared = immutableGitIdentity(declaration.effectiveConstraint);
      final resolved = _gitResolution(resolution);
      final base = _base(instance.key);
      final separator = base.indexOf('@', 1);
      // The @ separator is located in this same UTF-16 string.
      final keyed = separator < 0
          ? null
          // The separator is ASCII in this same UTF-16 string.
          // ignore: avoid-substring
          : _gitUrl(base.substring(separator + 1));
      return declared != null &&
              declared == resolved &&
              declared == keyed &&
              resolution['directory'] == null
          ? 'git'
          : null;
    }
    if (requirement != 'registry' ||
        resolution['directory'] != null ||
        resolution['repo'] != null ||
        resolution['commit'] != null ||
        resolution['type'] != null) {
      return null;
    }
    final integrity = resolution['integrity'];
    final tarball = resolution['tarball'];
    final uri = tarball is String ? Uri.tryParse(tarball) : null;
    return integrity is String &&
            validPackageIntegrity(integrity) &&
            (tarball == null ||
                (uri != null &&
                    {'http', 'https'}.contains(uri.scheme) &&
                    uri.host.isNotEmpty &&
                    uri.fragment.isEmpty))
        ? 'registry'
        : null;
  }

  // Peer identity includes the snapshot edge and its real selected peer link.
  // A peer suffix alone is insufficient when the installed binding disagrees.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  Future<bool> _peers(
    _PnpmInstance instance,
    TypeScriptWorkspace workspace,
  ) async {
    final suffix = _peerReferences(instance.key);
    final peers = instance.package['peerDependencies'];
    if (suffix == null || (peers != null && peers is! Map<Object?, Object?>)) {
      return false;
    }
    final expected = peers is Map<Object?, Object?>
        ? peers
        : const <Object?, Object?>{};
    final transitive = instance.snapshot['transitivePeerDependencies'];
    if (transitive != null &&
        (transitive is! List<Object?> ||
            transitive.any(
              (name) => !typescriptProjectFormat.nativeNames.admits(name),
            ))) {
      return false;
    }
    final inherited = transitive is List<Object?>
        ? transitive.toSet()
        : const <Object?>{};
    if (suffix.keys.any(
      (name) => !expected.containsKey(name) && !inherited.contains(name),
    )) {
      return false;
    }
    for (final entry in expected.entries) {
      final name = entry.key;
      final constraint = entry.value;
      if (name is! String ||
          constraint is! String ||
          !typescriptProjectFormat.nativeNames.admits(name)) {
        return false;
      }
      final reference = suffix[name];
      final metadata = instance.package['peerDependenciesMeta'];
      final options = metadata is Map<Object?, Object?> ? metadata[name] : null;
      if (reference == null &&
          options is Map<Object?, Object?> &&
          options['optional'] == true) {
        continue;
      }
      if (reference == null) return false;
      final dependencies = instance.snapshot['dependencies'];
      final optional = instance.snapshot['optionalDependencies'];
      final actual = dependencies is Map<Object?, Object?>
          ? dependencies[name]
          : null;
      final fallback = optional is Map<Object?, Object?>
          ? optional[name]
          : null;
      if ((actual != null && fallback != null && actual != fallback) ||
          (actual != reference && fallback != reference)) {
        return false;
      }
      final key = _snapshotKey(name, reference);
      final directories = _stores(workspace, key, name);
      final physical = await inputs.directory(
        _relative(
          p.join(
            instance.directory,
            (instance.manifest['name'] as String).startsWith('@')
                ? '../..'
                : '..',
            name,
          ),
        ),
      );
      if (physical == null ||
          !directories.any(
            (path) =>
                p.fromUri(physical) == p.normalize(p.join(inputs.root, path)),
          )) {
        return false;
      }
      final manifest = await inputs.read(
        _relative(p.join(p.fromUri(physical), 'package.json')),
      );
      final version = manifest.value?['version'];
      if (manifest.value?['name'] != name ||
          version is! String ||
          _base(key) != '$name@$version' ||
          matchNpmVersion(version, constraint) != NpmVersionMatch.satisfied) {
        return false;
      }
    }
    return true;
  }

  String _relative(String native) =>
      p.split(p.relative(native, from: inputs.root)).join('/');
}

String _snapshotKey(String name, String reference) {
  final at = reference.indexOf('@', 1);
  final colon = reference.indexOf(':');
  final bracket = reference.indexOf('(');
  return reference.startsWith('@') ||
          (at >= 0 &&
              (colon < 0 || at < colon) &&
              (bracket < 0 || at < bracket))
      ? reference
      : '$name@$reference';
}

String _base(String key) => key.split('(').first;

String? _keyName(String key) {
  final index = key.indexOf('@', 1);
  // The @ separator is located in this same UTF-16 string.
  // ignore: avoid-substring
  return index < 0 ? null : key.substring(0, index);
}

bool _portableRelative(String path) =>
    path.isNotEmpty &&
    !p.posix.isAbsolute(path) &&
    !path.contains('\\') &&
    !path.contains(':');

// pnpm 9 and 10 use different bounded hashes for long or case-sensitive names.
// Both encodings bind the full snapshot key; neither permits a version search.
Iterable<String> _stores(
  TypeScriptWorkspace workspace,
  String key,
  String name,
) sync* {
  if (key.contains('patch_hash=') || key.contains('\\')) {
    return;
  }
  var filename = key.replaceAll(RegExp(r'[\\/:*?"<>|#]'), '+');
  if (filename.contains('(')) {
    filename = filename
        .replaceFirst(RegExp(r'\)$'), '')
        .replaceAll(RegExp(r'\)\(|\(|\)'), '_');
  }
  final hashed = filename.length > 120 || filename != filename.toLowerCase();
  final names = hashed ? _hashedNames(filename) : [filename];
  for (final encoded in names) {
    yield p.posix.join(
      workspace.root,
      'node_modules/.pnpm',
      encoded,
      'node_modules',
      name,
    );
  }
}

Iterable<String> _hashedNames(String filename) sync* {
  // pnpm truncates UTF-16 strings at these fixed virtual-store prefix lengths.
  // ignore: avoid-substring
  final current = filename.substring(
    0,
    filename.length < 87 ? filename.length : 87,
  );
  // The hex digest has ASCII characters only.
  // ignore: avoid-substring
  yield '${current}_${sha256.convert(utf8.encode(filename)).toString().substring(0, 32)}';
  // pnpm 9 uses a 26-character unpadded base32 MD5 digest with a longer prefix.
  // ignore: avoid-substring
  final legacy = filename.substring(
    0,
    filename.length < 93 ? filename.length : 93,
  );
  yield '${legacy}_${_base32(md5.convert(utf8.encode(filename)).bytes)}';
}

String _base32(List<int> bytes) {
  const alphabet = 'abcdefghijklmnopqrstuvwxyz234567';
  final result = StringBuffer();
  var bits = 0;
  var pending = 0;
  for (final byte in bytes) {
    pending = (pending << 8) | byte;
    bits += 8;
    while (bits >= 5) {
      bits -= 5;
      result.write(alphabet[(pending >> bits) & 31]);
    }
    pending &= (1 << bits) - 1;
  }
  if (bits != 0) result.write(alphabet[(pending << (5 - bits)) & 31]);
  return result.toString();
}

// One linear scan preserves complete nested references in top-level peer groups.
// Depth, separators and duplicate guards are one bounded parser.
// ignore: cyclomatic-complexity
Map<String, String>? _peerReferences(String key) {
  final result = <String, String>{};
  var depth = 0;
  var start = -1;
  for (var i = key.indexOf('('); i >= 0 && i < key.length; i++) {
    if (key[i] == '(') {
      if (depth == 0) start = i + 1;
      depth++;
    } else if (key[i] == ')') {
      depth--;
      if (depth < 0) return null;
      if (depth == 0) {
        // Both positions are ASCII parentheses in the same string.
        // ignore: avoid-substring
        final peer = key.substring(start, i);
        final name = _keyName(peer);
        if (name == null || result.containsKey(name)) return null;
        result[name] = peer.replaceFirst('$name@', '');
      }
    } else if (depth == 0) {
      return null;
    }
  }
  return depth == 0 ? result : null;
}

// A resolution supplies one identity; all present claims must agree before it escapes.
// Keep presence, native type and equivalence guards together at this boundary.
// ignore: cyclomatic-complexity
String? _gitResolution(Map<Object?, Object?> resolution) {
  final tarball = resolution['tarball'];
  final repo = resolution['repo'];
  final commit = resolution['commit'];
  final identity = resolution.containsKey('tarball')
      ? (tarball is String ? _gitUrl(tarball) : null)
      : (repo is String && commit is String && resolution['type'] == 'git'
            ? immutableGitIdentity('$repo#$commit')
            : null);
  if (identity == null) return null;
  final revision = identity.split('#').last;
  if (resolution.containsKey('repo') &&
      (repo is! String ||
          immutableGitIdentity('$repo#$revision') != identity)) {
    return null;
  }
  if (resolution.containsKey('commit') &&
      (commit is! String || commit.toLowerCase() != revision)) {
    return null;
  }
  if (resolution.containsKey('type') && resolution['type'] != 'git') {
    return null;
  }
  return identity;
}

// Codeload URI restrictions and immutable repository identity must agree.
// ignore: cyclomatic-complexity
String? _gitUrl(String value) {
  final uri = Uri.tryParse(value);
  if (uri?.scheme == 'https' &&
      uri?.host == 'codeload.github.com' &&
      uri?.hasPort == false &&
      uri?.query == '' &&
      uri?.fragment == '' &&
      uri?.userInfo == '') {
    final parts = uri?.pathSegments ?? const <String>[];
    if (parts.length == 4 && parts[2] == 'tar.gz') {
      return immutableGitIdentity('github:${parts[0]}/${parts[1]}#${parts[3]}');
    }
  }
  return immutableGitIdentity(value);
}

OriginProof<TypeScriptPackage, String> _unknown(String cause) =>
    OriginProof.unresolved([cause], (key) => key);
