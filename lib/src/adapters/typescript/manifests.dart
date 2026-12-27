import 'package:path/path.dart' as p;

import '../../core/assessment/input_observation.dart';
import '../../core/assessment/project_evidence.dart';
import '../../core/plan/policy_definition.dart';
import '../../observations/physical_paths.dart';
import 'project_format.dart';
import 'manifest_inputs.dart';
import 'workspace_manifest.dart';
import 'declaration_paths.dart';

/// Native constraints stay with the supplier; Assessment consumes names/roles.
class TypeScriptDependency extends PackageDependencyOccurrence {
  final String constraintDirectory;
  final bool optional;
  final String? constraintFailure;
  final String nativeSection,
      constraint,
      effectiveConstraint,
      packageName,
      originRequirement;
  const TypeScriptDependency(
    super.path,
    this.nativeSection,
    this.constraint,
    this.effectiveConstraint,
    this.packageName,
    this.originRequirement, {
    super.main,
    super.detail,
    this.constraintDirectory = '.',
    this.optional = false,
    this.constraintFailure,
  });
}

class TypeScriptManifestRoot extends PackageDeclarationRoot {
  final TypeScriptWorkspace? workspace;
  TypeScriptManifestRoot(
    super.collections, {
    this.workspace,
    super.mainManifest,
    super.mainFact,
    super.mainPath,
    super.mainPresence,
    super.canonicalDirectory,
    super.selectedForDeclarations,
  });
}

typedef TypeScriptManifestAdmission = ({
  PackageDeclarationIndex index,
  List<InputObservation> observations,
  List<Map<String, Object?>> issues,
});

Future<TypeScriptManifestAdmission> readTypeScriptManifests(
  ProjectRequest request,
  bool Function() cancelled,
) => _ManifestReader(request, cancelled).acquire();

/// Use-driven provenance reads the source package only when a target needs it.
Future<TypeScriptManifestAdmission> readTypeScriptUseManifest(
  ProjectRequest request,
  String root,
  bool Function() cancelled,
) async {
  final reader = _ManifestReader(request, cancelled);
  final demand =
      request.declarationDemands
          .where((d) => d.selection.root == root)
          .firstOrNull ??
      (
        selection: (
          root: root,
          sections: const <String, String>{},
          constraints: const {},
        ),
        structural: false,
        mainPresence: true,
      );
  final source = await reader._root(demand, forUse: true);
  return (
    index: {root: source},
    observations: reader.inputs.observations,
    issues: reader.issues,
  );
}

// One demand coordinator joins native inputs to detached Assessment facts.
// The explicit source/section/role values avoid a second synchronized index.
// ignore: coupling-between-object-classes, weighted-methods-per-class
class _ManifestReader {
  final ProjectRequest request;
  final TypeScriptManifestInputs inputs;
  final issues = <Map<String, Object?>>[];
  _ManifestReader(this.request, bool Function() cancelled)
    : inputs = TypeScriptManifestInputs(
        request.selection.root,
        request.project.id,
        cancelled,
      );

  Future<TypeScriptManifestAdmission> acquire() async {
    final roots = <String, PackageDeclarationRoot>{};
    for (final demand in request.declarationDemands) {
      roots[demand.selection.root] = await _root(demand);
    }
    return (index: roots, observations: inputs.observations, issues: issues);
  }

  // Publish one complete source role with its selected collections and authority.
  // Keep failed authority separate from known declaration-name membership.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  Future<TypeScriptManifestRoot> _root(
    PackageDeclarationDemand demand, {
    bool forUse = false,
  }) async {
    final selection = demand.selection;
    final prefix = selection.root == './' ? '' : selection.root;
    final path = '${prefix}package.json';
    final directoryUri = await inputs.directory(selection.root);
    final directory = directoryUri == null ? null : p.fromUri(directoryUri);
    final document = await inputs.read(path);
    final uri = document.canonical;
    final canonical = uri == null ? null : p.fromUri(uri);
    final source = document.value;
    final physical = canonical == null
        ? null
        : publicPhysicalPath(
            repositoryRelativePath(request.selection.root, canonical),
          );
    final sections = <String>{
      ...selection.sections.keys,
      if (demand.mainPresence || forUse)
        ...typescriptProjectFormat.declarationSections.entries
            .where((e) => e.value)
            .map((e) => e.key),
    };
    final authority =
        source != null && (selection.sections.isNotEmpty || forUse)
        ? directory != null &&
                  canonical != null &&
                  p.dirname(canonical) == directory
              ? await readTypeScriptWorkspace(inputs, physical, source)
              : (
                  workspace: null,
                  overrides: const <String, TypeScriptOverride>{},
                  failure: 'Physical source manifest does not belong to the selected package directory.',
                )
        : (
            workspace: null,
            overrides: const <String, TypeScriptOverride>{},
            failure: null,
          );
    final failure = authority.failure;
    if (failure != null) {
      issues.add(_issue('TYPESCRIPT_WORKSPACE_UNPROVED', path, null, failure));
    }
    final collections = <String, PackageDeclarationCollection>{};
    for (final section in sections) {
      collections[section] = await _collection(
        document,
        path,
        section,
        selection.sections[section],
        authority,
        forUse ? const {} : selection.constraints[section] ?? const {},
      );
    }
    return TypeScriptManifestRoot(
      collections,
      workspace: authority.workspace,
      mainManifest: canonical == null
          ? null
          : (canonical: canonical, path: physical),
      mainPath: path,
      mainFact: _mainFact(document),
      canonicalDirectory: directory,
      mainPresence: demand.mainPresence || forUse
          ? [
              for (final section
                  in typescriptProjectFormat.declarationSections.entries)
                if (section.value)
                  collections[section.key] ??
                      (throw StateError('Missing MAIN section.')),
            ]
          : null,
      selectedForDeclarations: selection.sections.isNotEmpty,
    );
  }

  // Section-local completeness and positive names are committed together; bad
  // entries must not erase siblings or certify absent required declarations.
  // ignore: cyclomatic-complexity, halstead-volume, number-of-parameters, source-lines-of-code, maintainability-index
  Future<PackageDeclarationCollection> _collection(
    TypeScriptManifestDocument document,
    String path,
    String section,
    String? pointer,
    TypeScriptWorkspaceAuthority authority,
    Map<String, DependencyPathConstraint> constraints,
  ) async {
    final names = <String, List<PackageDependencyOccurrence>>{};
    final native = typescriptDeclarationSections[section]!;
    final value = document.value?[native];
    var complete =
        document.value != null &&
        (value == null || value is Map<Object?, Object?>);
    if (!complete && pointer != null) {
      issues.add(
        _issue(
          'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
          path,
          pointer,
          'Cannot read $native: ${document.value == null ? document.status : 'expected a mapping'}.',
        ),
      );
    }
    if (value is Map<Object?, Object?>) {
      for (final entry in value.entries) {
        if (!typescriptProjectFormat.nativeNames.admits(entry.key)) {
          complete = false;
          if (pointer != null) {
            issues.add(
              _issue(
                'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
                path,
                pointer,
                'Invalid native name in $native.',
              ),
            );
          }
          continue;
        }
        final name = entry.key as String;
        final normalized = _dependency(
          document.value ?? const <Object?, Object?>{},
          (path: path, section: section, name: name, constraint: entry.value),
          authority,
        );
        final constraint = constraints[name];
        final detail = constraint == null
            ? null
            : await readTypeScriptDeclarationPath(
                inputs,
                (
                  name: normalized.packageName,
                  logical: name,
                  section: normalized.nativeSection,
                  constraint: normalized.constraint,
                  effective: normalized.effectiveConstraint,
                  directory: normalized.constraintDirectory,
                  origin: normalized.originRequirement,
                  failure: normalized.constraintFailure,
                ),
                authority.workspace,
                constraint,
              );
        final dependency = TypeScriptDependency(
          normalized.path,
          normalized.nativeSection,
          normalized.constraint,
          normalized.effectiveConstraint,
          normalized.packageName,
          normalized.originRequirement,
          main: normalized.main,
          optional: normalized.optional,
          constraintFailure: normalized.constraintFailure,
          constraintDirectory: normalized.constraintDirectory,
          detail: detail,
        );
        final failure = dependency.constraintFailure;
        if (failure != null && pointer != null) {
          issues.add(
            _issue(
              'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
              path,
              pointer,
              failure,
            ),
          );
        }
        names[name] = [dependency];
      }
    }
    return PackageDeclarationCollection(
      names,
      mainNamesComplete: complete,
      mainSourceNamesComplete: complete,
      selectedForDeclarations: pointer != null,
    );
  }

  Map<String, Object?> _issue(
    String code,
    String path,
    String? pointer,
    String message,
  ) => {
    'code': code,
    'message': message,
    'project_id': request.project.id,
    'path': path,
    'rule_pointer': pointer,
    'source_range': null,
    'recovery_hints': [
      'Restore consistent prepared manifests, workspace metadata and lockfiles, then rerun check.',
    ],
  };
}

// This is a native source-requirement classifier, never installed-origin proof.
// Keeping prefix cases together makes unsupported aliases explicit.
// ignore: cyclomatic-complexity, halstead-volume
({String name, String origin}) _dependencyIdentity(
  String name,
  String constraint,
) {
  if (constraint.isEmpty) return (name: name, origin: 'unknown');
  final workspaceAlias =
      constraint.startsWith('workspace:') &&
      constraint.replaceFirst('workspace:', '').contains('@');
  if (constraint.startsWith('npm:') || workspaceAlias) {
    final alias = constraint.replaceFirst(RegExp(r'^(npm:|workspace:)'), '');
    final separator = alias.indexOf('@', alias.startsWith('@') ? 1 : 0);
    final packageName = separator < 0
        ? alias
        : alias.split('@').take(alias.startsWith('@') ? 2 : 1).join('@');
    return (
      name: packageName,
      origin: typescriptProjectFormat.nativeNames.admits(packageName)
          ? (workspaceAlias ? 'workspace' : 'registry')
          : 'unknown',
    );
  }
  final origin = constraint.startsWith('workspace:')
      ? 'workspace'
      : constraint.startsWith('file:') || constraint.startsWith('link:')
      ? 'path'
      : constraint.startsWith('git') ||
            constraint.startsWith('github:') ||
            constraint.startsWith('https:') ||
            constraint.startsWith('ssh:')
      ? 'git'
      : 'registry';
  return (name: name, origin: origin);
}

PackageMainFact _mainFact(TypeScriptManifestDocument document) {
  final name = document.value?['name'];
  return PackageMainFact(
    document.status == 'valid'
        ? 'valid'
        : document.status == 'invalid'
        ? 'invalid'
        : 'unknown',
    name is String ? name : null,
    name == null
        ? 'absent'
        : typescriptProjectFormat.nativeNames.admits(name)
        ? 'valid'
        : 'invalid',
  );
}

// A single native occurrence retains declaration, effective constraint and peer
// metadata even when one of those facets is unproved.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
TypeScriptDependency _dependency(
  Map<Object?, Object?> document,
  ({String path, String section, String name, Object? constraint}) entry,
  TypeScriptWorkspaceAuthority authority,
) {
  final native =
      typescriptDeclarationSections[entry.section] ??
      (throw StateError('Unknown declaration section.'));
  final constraint = entry.constraint;
  final override = authority.overrides[entry.name];
  final effective = override == null ? constraint : override.effective;
  final declared = constraint is String ? constraint : '';
  final selected = effective is String ? effective : '';
  final identity = _dependencyIdentity(entry.name, selected);
  final rootConflict =
      authority.workspace?.manager == 'npm' &&
      authority.workspace?.importer == '.' &&
      override != null &&
      !override.reference &&
      declared != selected;
  final peerMetadata = document['peerDependenciesMeta'];
  final peer = peerMetadata is Map<Object?, Object?>
      ? peerMetadata[entry.name]
      : null;
  final invalidPeer =
      entry.section == 'peer_dependencies' &&
      ((peerMetadata != null && peerMetadata is! Map<Object?, Object?>) ||
          (peer != null && peer is! Map<Object?, Object?>) ||
          (peer is Map<Object?, Object?> &&
              peer['optional'] != null &&
              peer['optional'] is! bool));
  final failure =
      (invalidPeer
          ? 'Malformed peer dependency metadata for ${entry.name}.'
          : null) ??
      override?.failure ??
      (rootConflict
          ? 'Direct npm override conflicts with the declaration.'
          : constraint is! String || declared.isEmpty || selected.isEmpty
          ? 'Unsupported constraint for ${entry.name} in $native.'
          : identity.origin == 'unknown'
          ? 'Invalid alias for ${entry.name} in $native.'
          : null);
  return TypeScriptDependency(
    entry.path,
    native,
    declared,
    selected,
    identity.name,
    identity.origin,
    main: entry.section != 'overrides',
    constraintDirectory: override == null
        ? p.posix.dirname(entry.path)
        : authority.workspace?.root ?? p.posix.dirname(entry.path),
    optional:
        entry.section == 'optional_dependencies' ||
        (entry.section == 'peer_dependencies' &&
            peer is Map<Object?, Object?> &&
            peer['optional'] == true),
    constraintFailure: failure,
  );
}
