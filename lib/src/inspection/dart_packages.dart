// Prepared-pub provenance directly uses YAML, semver, analyzer context and filesystem metadata.
// ignore_for_file: number-of-external-imports

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart' as yaml;
import 'package:pub_semver/pub_semver.dart' as semver;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';

import 'dart_resources.dart';
import 'dart_provenance.dart';

class _InputFailure implements Exception {
  final ProvenanceCause cause;
  const _InputFailure(this.cause);
}

/// Effective values retain the actual file that supplied each supported key.
class _EffectiveManifest {
  final Map<Object?, Object?> values;
  final String manifestPath;
  final String overridesPath;
  final Set<String> overriddenKeys;

  _EffectiveManifest(
    this.values,
    this.manifestPath,
    this.overridesPath,
    this.overriddenKeys,
  );

  Object? operator [](Object key) => values[key];

  String inputFor(String key) =>
      overriddenKeys.contains(key) ? overridesPath : manifestPath;
}

typedef _Declaration = ({
  Object? value,
  String root,
  String inputPath,
  ProvenanceOwner owner,
});

/// A stage either establishes immutable join facts or returns an origin decision.
sealed class _PubStage<T> {
  const _PubStage();
}

final class _Evidence<T> extends _PubStage<T> {
  final T value;
  const _Evidence(this.value);
}

final class _Decision<T> extends _PubStage<T> {
  final DartProvenance provenance;
  const _Decision(this.provenance);
}

typedef _PackageMapping = ({Object? name, String root, String lib});

typedef _InstalledPackage = ({
  String root,
  Object? name,
  // Version interpretation belongs to ordinary dependency proof, after self admission.
  Object? version,
});

typedef _PackageJoin = ({
  _InstalledPackage instance,
  String configRoot,
  String? sourceRoot,
});

typedef _LockedPackage = ({String path, Map<Object?, Object?> row});

typedef _EffectiveDependency = ({
  bool workspaceMember,
  _Declaration declaration,
  List<String> sources,
});

/// Joins the compiler's final physical target to the selected pub instance.
/// Not-applicable means no package mapping applies to an ordinary physical URI.
// One selected context and resource provider join physical targets, manifests,
// constraints and lock origins; these operations share the same input attribution.
// ignore: coupling-between-object-classes, number-of-methods, response-for-class, weighted-methods-per-class
class DartPackages {
  final DriverBasedAnalysisContext _context;
  final DartResources _resources;
  DartPackages(this._context, this._resources);

  String _read(String path, ProvenanceOwner owner) {
    try {
      return _resources.getFile(path).readAsStringSync();
    } on Object catch (_, stackTrace) {
      Error.throwWithStackTrace(
        _InputFailure(
          ProvenanceCause(owner, ProvenanceFailure.readFailure, path),
        ),
        stackTrace,
      );
    }
  }

  Object? _yaml(String path, ProvenanceOwner owner) {
    final text = _read(path, owner);
    try {
      return yaml.loadYaml(text);
    } on Object catch (_, stackTrace) {
      Error.throwWithStackTrace(
        _InputFailure(
          ProvenanceCause(owner, ProvenanceFailure.parseFailure, path),
        ),
        stackTrace,
      );
    }
  }

  Map<Object?, Object?>? _manifest(
    String root,
    Map<String, Map<Object?, Object?>?> seen,
    ProvenanceOwner owner,
  ) {
    if (seen.containsKey(root)) return seen[root];
    final path = p.join(root, 'pubspec.yaml');
    final file = _resources.getFile(path);
    try {
      if (!file.exists) return seen[root] = null;
    } on Object catch (_, stackTrace) {
      Error.throwWithStackTrace(
        _InputFailure(
          ProvenanceCause(owner, ProvenanceFailure.readFailure, path),
        ),
        stackTrace,
      );
    }
    final value = _yaml(path, owner);
    if (value is! Map<Object?, Object?>) {
      throw _InputFailure(
        ProvenanceCause(owner, ProvenanceFailure.parseFailure, path),
      );
    }
    return seen[root] = value;
  }

  // Manifest precedence and supplying-input paths are established together to preserve exact diagnostic attribution.
  // ignore: halstead-volume, source-lines-of-code
  _EffectiveManifest? _effective(
    String root,
    Map<String, Map<Object?, Object?>?> seen,
    ProvenanceOwner owner,
  ) {
    final spec = _manifest(root, seen, owner);
    if (spec == null) return null;
    Map<Object?, Object?>? result;
    final overriddenKeys = <String>{};
    final manifestPath = p.join(root, 'pubspec.yaml');
    final path = p.join(root, 'pubspec_overrides.yaml');
    final file = _resources.getFile(path);
    bool exists;
    try {
      exists = file.exists;
    } on Object catch (_, stackTrace) {
      Error.throwWithStackTrace(
        _InputFailure(
          ProvenanceCause(
            ProvenanceOwner.sourceOverrides,
            ProvenanceFailure.readFailure,
            path,
          ),
        ),
        stackTrace,
      );
    }
    if (exists) {
      final overrides = _yaml(path, ProvenanceOwner.sourceOverrides);
      if (overrides is! Map<Object?, Object?>) {
        throw _InputFailure(
          ProvenanceCause(
            ProvenanceOwner.sourceOverrides,
            ProvenanceFailure.parseFailure,
            path,
          ),
        );
      }
      for (final key in ['workspace', 'resolution', 'dependency_overrides']) {
        if (overrides.containsKey(key)) {
          (result ??= Map.of(spec))[key] = overrides[key];
          overriddenKeys.add(key);
        }
      }
    }
    return _EffectiveManifest(
      Map.unmodifiable(result ?? spec),
      manifestPath,
      path,
      Set.unmodifiable(overriddenKeys),
    );
  }

  // Workspace admission checks each direct member against the same root mapping before accepting the membership set.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  Map<String, _EffectiveManifest> _workspace(
    String configRoot,
    Map<String, Map<Object?, Object?>?> seen,
  ) {
    final spec = _effective(
      configRoot,
      seen,
      ProvenanceOwner.workspaceManifest,
    );
    if (spec == null) return {};
    final result = <String, _EffectiveManifest>{configRoot: spec};
    final members = spec['workspace'];
    if (members == null) return result;
    if (members is! List<Object?>) {
      throw _InputFailure(
        ProvenanceCause(
          ProvenanceOwner.workspaceManifest,
          ProvenanceFailure.mappingConflict,
          spec.inputFor('workspace'),
        ),
      );
    }
    for (final member in members) {
      if (member is! String || p.isAbsolute(member) || member.contains('*')) {
        throw _InputFailure(
          ProvenanceCause(
            ProvenanceOwner.workspaceManifest,
            ProvenanceFailure.mappingConflict,
            spec.inputFor('workspace'),
          ),
        );
      }
      final root = _canonicalRoot(
        p.normalize(p.join(configRoot, member)),
        ProvenanceOwner.workspaceManifest,
      );
      final manifest = _effective(
        root,
        seen,
        ProvenanceOwner.workspaceManifest,
      );
      if (manifest == null ||
          manifest['resolution'] != 'workspace' ||
          result.containsKey(root)) {
        throw _InputFailure(
          ProvenanceCause(
            ProvenanceOwner.workspaceManifest,
            ProvenanceFailure.mappingConflict,
            manifest?.inputFor('resolution') ?? p.join(root, 'pubspec.yaml'),
          ),
        );
      }
      if (manifest['workspace'] != null) {
        throw _InputFailure(
          ProvenanceCause(
            ProvenanceOwner.workspaceManifest,
            ProvenanceFailure.mappingConflict,
            manifest.inputFor('workspace'),
          ),
        );
      }
      result[root] = manifest;
    }
    return result;
  }

  bool _remote(Object? value, {bool git = false}) {
    final uri = value is String ? Uri.tryParse(value) : null;
    return (uri != null &&
            [
              'https',
              'http',
              if (git) 'ssh',
              if (git) 'git',
            ].contains(uri.scheme) &&
            uri.host.isNotEmpty) ||
        (git &&
            value is String &&
            RegExp(r'^[^/@:\s]+@[^/:\s]+:[^\s]+$').hasMatch(value));
  }

  String? _gitOrigin(String configPath) {
    final text = _read(configPath, ProvenanceOwner.gitMetadata);
    String? section, origin;
    for (final line in const LineSplitter().convert(text)) {
      final value = line.trim();
      if (value.startsWith('[')) {
        if (value.toLowerCase().startsWith('[include')) return null;
        section = value;
      } else if (section == '[remote "origin"]' && value.startsWith('url')) {
        final match = RegExp(r'^url\s*=\s*(\S+)$').firstMatch(value);
        if (match == null || origin != null) return null;
        origin = match[1];
      }
    }
    return origin;
  }

  // Checkout, subpath, detached HEAD and origin evidence must agree before a Git target is classified external.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  DartProvenance _gitInstance(
    Map<Object?, Object?> description,
    String root,
    String lockPath,
  ) {
    DartProvenance conflict(ProvenanceOwner owner, String path) =>
        DartProvenance.unresolved([
          ProvenanceCause(owner, ProvenanceFailure.mappingConflict, path),
        ]);
    final url = description['url'];
    final commit = description['resolved-ref'];
    final path = description['path'];
    // Pub lock subpaths are portable slash-separated metadata, not native
    // Windows paths. Apply host path operations only when locating the checkout.
    if (!_remote(url, git: true) ||
        commit is! String ||
        !RegExp(r'^[a-f0-9]{40}$').hasMatch(commit) ||
        path is! String ||
        path.contains(r'\') ||
        p.posix.isAbsolute(path) ||
        p.windows.rootPrefix(path).isNotEmpty ||
        p.posix.normalize(path) != path ||
        p.posix.split(path).contains('..')) {
      return conflict(ProvenanceOwner.lock, lockPath);
    }
    var checkout = root;
    if (path != '.') {
      for (final _ in p.posix.split(path)) {
        checkout = p.dirname(checkout);
      }
    }
    if (_canonicalRoot(
          p.normalize(p.join(checkout, path)),
          ProvenanceOwner.gitMetadata,
        ) !=
        root) {
      return conflict(ProvenanceOwner.lock, lockPath);
    }
    final git = p.join(checkout, '.git');
    final headPath = p.join(git, 'HEAD');
    if (_read(headPath, ProvenanceOwner.gitMetadata).trim() != commit) {
      return conflict(ProvenanceOwner.gitMetadata, headPath);
    }
    final configPath = p.join(git, 'config');
    final origin = _gitOrigin(configPath);
    if (origin == url) return const DartProvenance.proven(DartOrigin.external);
    // Pub's ordinary prepared clone points to its local bare cache. Join that
    // cache's declared remote without invoking Git or trusting directory names.
    if (origin == null || !p.isAbsolute(origin)) {
      return conflict(ProvenanceOwner.gitMetadata, configPath);
    }
    final bareConfigPath = p.normalize(p.join(origin, 'config'));
    return _gitOrigin(bareConfigPath) == url
        ? const DartProvenance.proven(DartOrigin.external)
        : conflict(ProvenanceOwner.gitMetadata, bareConfigPath);
  }

  String _canonicalRoot(String root, ProvenanceOwner owner) {
    try {
      return _resources.getFolder(root).resolveSymbolicLinksSync().path;
    } on Object catch (_, stackTrace) {
      Error.throwWithStackTrace(
        _InputFailure(
          ProvenanceCause(owner, ProvenanceFailure.pathFailure, root),
        ),
        stackTrace,
      );
    }
  }

  ({String root, Map<Object?, Object?> spec})? _owner(
    String file,
    Map<String, Map<Object?, Object?>?> seen,
    ProvenanceOwner owner,
  ) {
    var folder = p.dirname(file);
    while (true) {
      final spec = _manifest(folder, seen, owner);
      if (spec != null) {
        return (root: _canonicalRoot(folder, owner), spec: spec);
      }
      final parent = p.dirname(folder);
      if (parent == folder) return null;
      folder = parent;
    }
  }

  // Keep target selection, source/self admission and dependency-origin proof
  // explicit under the same input-failure boundary and invocation-local evidence.
  // ignore: halstead-volume
  DartProvenance classify(Uri actualUri, String target, String source) {
    final seen = <String, Map<Object?, Object?>?>{};
    final configPath = _context.contextRoot.packagesFile?.path;
    if (configPath == null) {
      return _failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
      );
    }
    try {
      final _InstalledPackage instance;
      switch (_installed(actualUri, target, configPath, seen)) {
        case _Decision(:final provenance):
          return provenance;
        case _Evidence(:final value):
          instance = value;
      }
      final _PackageJoin join;
      switch (_sourceJoin(instance, source, configPath, seen)) {
        case _Decision(:final provenance):
          return provenance;
        case _Evidence(:final value):
          join = value;
      }
      final _EffectiveDependency dependency;
      switch (_declarations(join, seen)) {
        case _Decision(:final provenance):
          return provenance;
        case _Evidence(:final value):
          dependency = value;
      }
      return _origin(join, dependency);
    } on _InputFailure catch (error) {
      return DartProvenance.unresolved([error.cause]);
    } on Object catch (_) {
      return _failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.parseFailure,
        configPath,
      );
    }
  }

  DartProvenance _failure(
    ProvenanceOwner owner,
    ProvenanceFailure kind, [
    String? path,
  ]) => DartProvenance.unresolved([ProvenanceCause(owner, kind, path)]);

  // Establish one deepest physical mapping and matching target manifest before
  // source/self admission. Ambiguity, URI identity and manifest failures retain
  // their distinct owners and paths without interpreting the target version.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  _PubStage<_InstalledPackage> _installed(
    Uri actualUri,
    String target,
    String configPath,
    Map<String, Map<Object?, Object?>?> seen,
  ) {
    _PubStage<_InstalledPackage> failure(
      ProvenanceOwner owner,
      ProvenanceFailure kind, [
      String? path,
    ]) => _Decision(_failure(owner, kind, path));
    final List<Object?> entries;
    switch (_configuration(configPath)) {
      case _Decision(:final provenance):
        return _Decision(provenance);
      case _Evidence(:final value):
        entries = value;
    }
    final List<_PackageMapping> physical;
    switch (_physicalCandidates(entries, target, configPath)) {
      case _Decision(:final provenance):
        return _Decision(provenance);
      case _Evidence(:final value):
        physical = value;
    }
    if (physical.isEmpty) {
      return actualUri.scheme == 'package'
          ? failure(
              ProvenanceOwner.packageConfig,
              ProvenanceFailure.mappingConflict,
              configPath,
            )
          : const _Decision(DartProvenance.notApplicable());
    }
    final depth = physical
        .map((c) => p.split(c.lib).length)
        .reduce((a, b) => a > b ? a : b);
    final candidates = physical
        .where((c) => p.split(c.lib).length == depth)
        .toList();
    final solePhysicalCandidate = candidates.length == 1
        ? candidates.single
        : null;
    final targetOwner = _owner(target, seen, ProvenanceOwner.targetManifest);
    final targetRoot = targetOwner?.root;
    final targetSpec = targetOwner?.spec;
    candidates.removeWhere(
      (c) => c.root != targetRoot || c.name != targetSpec?['name'],
    );
    if (candidates.length != 1) {
      if (candidates.isEmpty && solePhysicalCandidate != null) {
        return failure(
          ProvenanceOwner.targetManifest,
          ProvenanceFailure.mappingConflict,
          p.join(solePhysicalCandidate.root, 'pubspec.yaml'),
        );
      }
      return failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    }
    final selected = candidates.single;
    final root = selected.root;
    final name = selected.name;
    if (actualUri.scheme == 'package' &&
        (actualUri.pathSegments.isEmpty ||
            actualUri.pathSegments.first != name)) {
      return failure(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.mappingConflict,
        configPath,
      );
    }
    if (targetSpec == null) {
      return failure(
        ProvenanceOwner.targetManifest,
        ProvenanceFailure.mappingConflict,
        p.join(root, 'pubspec.yaml'),
      );
    }
    return _Evidence((root: root, name: name, version: targetSpec['version']));
  }

  _PubStage<_PackageJoin> _sourceJoin(
    _InstalledPackage instance,
    String source,
    String configPath,
    Map<String, Map<Object?, Object?>?> seen,
  ) {
    final configRoot = _canonicalRoot(
      p.dirname(p.dirname(configPath)),
      ProvenanceOwner.packageConfig,
    );
    final sourceOwner = _owner(source, seen, ProvenanceOwner.sourceManifest);
    if (sourceOwner?.root == instance.root && instance.root == configRoot) {
      return const _Decision(DartProvenance.proven(DartOrigin.local));
    }
    return _Evidence((
      instance: instance,
      configRoot: configRoot,
      sourceRoot: sourceOwner?.root,
    ));
  }

  _PubStage<T> _refusal<T>(
    ProvenanceOwner owner,
    ProvenanceFailure kind, [
    String? path,
  ]) => _Decision(_failure(owner, kind, path));

  _PubStage<List<Object?>> _configuration(String configPath) {
    final configText = _read(configPath, ProvenanceOwner.packageConfig);
    final Object? config;
    try {
      config = jsonDecode(configText);
    } on Object catch (_) {
      return _refusal(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.parseFailure,
        configPath,
      );
    }
    if (config is! Map<Object?, Object?> ||
        config['configVersion'] != 2 ||
        config['packages'] is! List<Object?>) {
      return _refusal(
        ProvenanceOwner.packageConfig,
        ProvenanceFailure.parseFailure,
        configPath,
      );
    }
    return _Evidence(List.unmodifiable(config['packages'] as List<Object?>));
  }

  // Scan every selected mapping in order, joining canonical library/root paths
  // to SourceFactory before choosing the deepest physical candidate.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  _PubStage<List<_PackageMapping>> _physicalCandidates(
    List<Object?> entries,
    String target,
    String configPath,
  ) {
    final candidates = <_PackageMapping>[];
    for (final entry in entries) {
      if (entry is! Map<Object?, Object?> || entry['rootUri'] is! String) {
        continue;
      }
      final Uri rootUri;
      try {
        rootUri = File(configPath).uri.resolve(entry['rootUri'] as String);
      } on Object catch (_) {
        return _refusal(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.mappingConflict,
          configPath,
        );
      }
      if (rootUri.scheme != 'file') continue;
      final Uri libUri;
      try {
        libUri = Uri.directory(rootUri.toFilePath())
            .resolve(entry['packageUri'] as String? ?? '');
      } on Object catch (_) {
        return _refusal(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.mappingConflict,
          configPath,
        );
      }
      if (libUri.scheme != 'file') continue;
      final libPath = p.normalize(libUri.toFilePath());
      final folder = _resources.getFolder(libPath);
      bool exists;
      try {
        exists = folder.exists;
      } on Object catch (_) {
        return _refusal(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.readFailure,
          libPath,
        );
      }
      if (!exists) continue;
      final lib = _canonicalRoot(libPath, ProvenanceOwner.packageConfig);
      if (!p.isWithin(lib, target)) continue;
      final root = _canonicalRoot(
        p.normalize(rootUri.toFilePath()),
        ProvenanceOwner.packageConfig,
      );
      final name = entry['name'];
      final mapped = _context.driver.sourceFactory.packageMap?[name]?.path;
      if (mapped == null ||
          _canonicalRoot(mapped, ProvenanceOwner.packageConfig) != lib) {
        return _refusal(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.mappingConflict,
          configPath,
        );
      }
      candidates.add((name: name, root: root, lib: lib));
    }
    return _Evidence(List.unmodifiable(candidates));
  }

  // Select overrides before ordinary constraints and retain each supplying input.
  // workspace membership is admitted only after those installed-version checks.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  _PubStage<_EffectiveDependency> _declarations(
    _PackageJoin join,
    Map<String, Map<Object?, Object?>?> seen,
  ) {
    final instance = join.instance;
    final root = instance.root;
    final name = instance.name;
    final configRoot = join.configRoot;
    final members = _workspace(configRoot, seen);
    final overrides = _memberDeclarations(members, name, [
      'dependency_overrides',
    ], ProvenanceOwner.sourceOverrides).toList();
    if (overrides.length > 1) {
      return _Decision(
        DartProvenance.unresolved(
          overrides.map(
            (entry) => ProvenanceCause(
              entry.owner,
              ProvenanceFailure.mappingConflict,
              entry.inputPath,
            ),
          ),
        ),
      );
    }
    final effectiveRoot = join.sourceRoot ?? configRoot;
    final sourceSpec = _effective(
      effectiveRoot,
      seen,
      ProvenanceOwner.sourceManifest,
    );
    final selectedDeclaration = overrides.isNotEmpty
        ? overrides.single
        : _sourceDeclaration(sourceSpec, effectiveRoot, name);
    final declaration =
        selectedDeclaration ??
        (
          value: null,
          root: effectiveRoot,
          inputPath:
              sourceSpec?.inputFor('dependencies') ??
              p.join(effectiveRoot, 'pubspec.yaml'),
          owner: ProvenanceOwner.sourceManifest,
        );
    final declarations = <_Declaration>[
      ?selectedDeclaration,
      if (overrides.isEmpty)
        ..._memberDeclarations(members, name, [
          'dependencies',
          'dev_dependencies',
        ], ProvenanceOwner.workspaceManifest),
    ];
    final conflict = _constraintConflict(instance, declarations);
    if (conflict != null) return _Decision(conflict);
    final declared = declaration.value;
    final declaredSource = declared is Map<Object?, Object?>
        ? ['path', 'git', 'sdk', 'hosted'].where(declared.containsKey).toList()
        : <String>[];
    return _Evidence((
      workspaceMember:
          members.containsKey(root) &&
          members[root]!['name'] == name &&
          (root != configRoot || members.containsKey(join.sourceRoot)),
      declaration: declaration,
      sources: List.unmodifiable(declaredSource),
    ));
  }

  Iterable<_Declaration> _memberDeclarations(
    Map<String, _EffectiveManifest> members,
    Object? name,
    List<String> sections,
    ProvenanceOwner owner,
  ) sync* {
    for (final member in members.entries) {
      for (final section in sections) {
        final values = member.value[section];
        if (values is Map<Object?, Object?> && values.containsKey(name)) {
          yield (
            value: values[name],
            root: member.key,
            inputPath: member.value.inputFor(section),
            owner: owner,
          );
        }
      }
    }
  }

  _Declaration? _sourceDeclaration(
    _EffectiveManifest? sourceSpec,
    String sourceRoot,
    Object? name,
  ) {
    final dependencies = sourceSpec?['dependencies'];
    final devDependencies = sourceSpec?['dev_dependencies'];
    if (dependencies is Map<Object?, Object?> &&
        dependencies.containsKey(name)) {
      return (
        value: dependencies[name],
        root: sourceRoot,
        inputPath: (sourceSpec as _EffectiveManifest).inputFor('dependencies'),
        owner: ProvenanceOwner.sourceManifest,
      );
    } else if (devDependencies is Map<Object?, Object?> &&
        devDependencies.containsKey(name)) {
      return (
        value: devDependencies[name],
        root: sourceRoot,
        inputPath: (sourceSpec as _EffectiveManifest).inputFor(
          'dev_dependencies',
        ),
        owner: ProvenanceOwner.sourceManifest,
      );
    } else {
      return null;
    }
  }

  DartProvenance? _constraintConflict(
    _InstalledPackage instance,
    List<_Declaration> declarations,
  ) {
    final versionPath = p.join(instance.root, 'pubspec.yaml');
    final semver.Version installedVersion;
    try {
      installedVersion = semver.Version.parse(
        instance.version as String? ?? '0.0.0',
      );
    } on Object catch (_) {
      return _failure(
        ProvenanceOwner.targetManifest,
        ProvenanceFailure.versionConflict,
        versionPath,
      );
    }
    for (final declaration in declarations) {
      final value = declaration.value;
      final constraint = value is Map<Object?, Object?>
          ? value['version']
          : value;
      try {
        if ((constraint != null && constraint is! String) ||
            !semver.VersionConstraint.parse(constraint as String? ?? 'any')
                .allows(installedVersion)) {
          return _failure(
            declaration.owner,
            ProvenanceFailure.versionConflict,
            declaration.inputPath,
          );
        }
      } on Object catch (_) {
        return _failure(
          declaration.owner,
          ProvenanceFailure.versionConflict,
          declaration.inputPath,
        );
      }
    }
    return null;
  }

  DartProvenance _origin(_PackageJoin join, _EffectiveDependency dependency) {
    final workspace = _workspaceOrigin(join.instance, dependency);
    if (workspace != null) return workspace;
    final _LockedPackage lock;
    switch (_requiredLock(join, dependency)) {
      case _Decision(:final provenance):
        return provenance;
      case _Evidence(:final value):
        lock = value;
    }
    final row = lock.row;
    final description = row['description'];
    if (row['source'] == 'path' &&
        description is Map<Object?, Object?> &&
        description['path'] is String &&
        description['relative'] is bool) {
      return _pathOrigin(join, dependency, lock);
    }
    if (row['source'] == 'git' && description is Map<Object?, Object?>) {
      return _gitLockOrigin(join.instance, dependency, lock);
    }
    return _hostedOrigin(join.instance, dependency, lock);
  }

  DartProvenance? _workspaceOrigin(
    _InstalledPackage instance,
    _EffectiveDependency dependency,
  ) {
    final root = instance.root;
    final declared = dependency.declaration.value;
    final declaredRoot = dependency.declaration.root;
    final declaredInput = dependency.declaration.inputPath;
    final declaredOwner = dependency.declaration.owner;
    final declaredSource = dependency.sources;
    if (dependency.workspaceMember) {
      if (declaredSource.contains('git') || declaredSource.contains('sdk')) {
        return _failure(
          declaredOwner,
          ProvenanceFailure.mappingConflict,
          declaredInput,
        );
      }
      if (declared is Map<Object?, Object?> &&
          declared['path'] != null &&
          (declared['path'] is! String ||
              _canonicalRoot(
                    p.normalize(
                      p.join(declaredRoot, declared['path'] as String),
                    ),
                    declaredOwner,
                  ) !=
                  root)) {
        return _failure(
          declaredOwner,
          ProvenanceFailure.mappingConflict,
          declaredInput,
        );
      }
      return const DartProvenance.proven(DartOrigin.local);
    }
    return null;
  }

  // Required lock presence, version and source agreement form one join with
  // both supplying manifests; conflicts retain all implicated input paths.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
  _PubStage<_LockedPackage> _requiredLock(
    _PackageJoin join,
    _EffectiveDependency dependency,
  ) {
    final instance = join.instance;
    final root = instance.root;
    final name = instance.name;
    final configRoot = join.configRoot;
    final declaredSource = dependency.sources;
    final declaredOwner = dependency.declaration.owner;
    final declaredInput = dependency.declaration.inputPath;
    final versionPath = p.join(root, 'pubspec.yaml');
    _PubStage<_LockedPackage> failure(
      ProvenanceOwner owner,
      ProvenanceFailure kind, [
      String? path,
    ]) => _refusal(owner, kind, path);
    final lockPath = p.join(configRoot, 'pubspec.lock');
    final lock = _resources.getFile(lockPath);
    bool lockExists;
    try {
      lockExists = lock.exists;
    } on Object catch (_) {
      return failure(
        ProvenanceOwner.lock,
        ProvenanceFailure.readFailure,
        lockPath,
      );
    }
    if (!lockExists) {
      return failure(
        ProvenanceOwner.lock,
        ProvenanceFailure.missingLock,
        lockPath,
      );
    }
    final content = _yaml(lockPath, ProvenanceOwner.lock);
    final rows = content is Map<Object?, Object?> ? content['packages'] : null;
    final row = rows is Map<Object?, Object?> ? rows[name] : null;
    if (row is! Map<Object?, Object?>) {
      return failure(
        ProvenanceOwner.lock,
        ProvenanceFailure.mappingConflict,
        lockPath,
      );
    }
    if (row['version'] != (instance.version ?? '0.0.0')) {
      return _Decision(
        DartProvenance.unresolved([
          ProvenanceCause(
            ProvenanceOwner.lock,
            ProvenanceFailure.versionConflict,
            lockPath,
          ),
          ProvenanceCause(
            ProvenanceOwner.targetManifest,
            ProvenanceFailure.versionConflict,
            versionPath,
          ),
        ]),
      );
    }
    if (declaredSource.length > 1 ||
        (declaredSource.isNotEmpty && declaredSource.single != row['source'])) {
      return _Decision(
        DartProvenance.unresolved([
          ProvenanceCause(
            ProvenanceOwner.lock,
            ProvenanceFailure.mappingConflict,
            lockPath,
          ),
          ProvenanceCause(
            declaredOwner,
            ProvenanceFailure.mappingConflict,
            declaredInput,
          ),
        ]),
      );
    }
    return _Evidence((path: lockPath, row: Map.unmodifiable(row)));
  }

  // Join the lock's relative marker and canonical path to the installed root
  // and effective declaration, preserving which path input contradicts them.
  // ignore: halstead-volume, source-lines-of-code
  DartProvenance _pathOrigin(
    _PackageJoin join,
    _EffectiveDependency dependency,
    _LockedPackage lock,
  ) {
    final description = lock.row['description'] as Map<Object?, Object?>;
    final instance = join.instance;
    final root = instance.root;
    final configRoot = join.configRoot;
    final lockPath = lock.path;
    final declared = dependency.declaration.value;
    final declaredRoot = dependency.declaration.root;
    final declaredInput = dependency.declaration.inputPath;
    final declaredOwner = dependency.declaration.owner;
    final path = description['path'] as String;
    if (description['relative'] == p.isAbsolute(path)) {
      return _failure(
        ProvenanceOwner.lock,
        ProvenanceFailure.mappingConflict,
        lockPath,
      );
    }
    final expected = _canonicalRoot(
      p.normalize(p.join(configRoot, path)),
      ProvenanceOwner.lock,
    );
    if (expected != root) {
      return _failure(
        ProvenanceOwner.lock,
        ProvenanceFailure.mappingConflict,
        lockPath,
      );
    }
    if (declared is Map<Object?, Object?> &&
        declared['path'] is String &&
        _canonicalRoot(
              p.normalize(p.join(declaredRoot, declared['path'] as String)),
              declaredOwner,
            ) !=
            root) {
      return _failure(
        declaredOwner,
        ProvenanceFailure.mappingConflict,
        declaredInput,
      );
    }
    return const DartProvenance.proven(DartOrigin.local);
  }

  // Declaration URL, subpath and ref must agree with the lock before the
  // existing checkout/HEAD/cache-origin proof may establish a Git origin.
  // ignore: halstead-volume
  DartProvenance _gitLockOrigin(
    _InstalledPackage instance,
    _EffectiveDependency dependency,
    _LockedPackage lock,
  ) {
    final description = lock.row['description'] as Map<Object?, Object?>;
    final root = instance.root;
    final lockPath = lock.path;
    final declared = dependency.declaration.value;
    final declaredInput = dependency.declaration.inputPath;
    final declaredOwner = dependency.declaration.owner;
    final git = declared is Map<Object?, Object?> ? declared['git'] : null;
    final requested = git is String ? {'url': git} : git;
    if (requested is Map<Object?, Object?> &&
        (requested['url'] != description['url'] ||
            (requested['path'] ?? '.') != description['path'] ||
            (requested['ref'] != null &&
                requested['ref'] != description['ref']))) {
      return DartProvenance.unresolved([
        ProvenanceCause(
          ProvenanceOwner.lock,
          ProvenanceFailure.mappingConflict,
          lockPath,
        ),
        ProvenanceCause(
          declaredOwner,
          ProvenanceFailure.mappingConflict,
          declaredInput,
        ),
      ]);
    }
    return _gitInstance(description, root, lockPath);
  }

  // Hosted URL/name/hash agreement is the final source proof, retaining paired
  // declaration/lock causes and refusing malformed remaining source metadata.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  DartProvenance _hostedOrigin(
    _InstalledPackage instance,
    _EffectiveDependency dependency,
    _LockedPackage lock,
  ) {
    final row = lock.row;
    final description = row['description'];
    final name = instance.name;
    final lockPath = lock.path;
    final declared = dependency.declaration.value;
    final declaredInput = dependency.declaration.inputPath;
    final declaredOwner = dependency.declaration.owner;
    final hosted = declared is Map<Object?, Object?>
        ? declared['hosted']
        : null;
    final hostedUrl = hosted is String
        ? hosted
        : hosted is Map<Object?, Object?>
        ? hosted['url']
        : null;
    if (row['source'] == 'hosted' &&
        hostedUrl != null &&
        (description is! Map<Object?, Object?> ||
            hostedUrl != description['url'])) {
      return DartProvenance.unresolved([
        ProvenanceCause(
          ProvenanceOwner.lock,
          ProvenanceFailure.mappingConflict,
          lockPath,
        ),
        ProvenanceCause(
          declaredOwner,
          ProvenanceFailure.mappingConflict,
          declaredInput,
        ),
      ]);
    }
    if (hosted is Map<Object?, Object?> &&
        hosted['name'] != null &&
        hosted['name'] != name) {
      return _failure(
        declaredOwner,
        ProvenanceFailure.mappingConflict,
        declaredInput,
      );
    }
    if (row['source'] == 'hosted' &&
        description is Map<Object?, Object?> &&
        description['name'] == name &&
        _remote(description['url']) &&
        description['sha256'] is String &&
        RegExp(r'^[a-f0-9]{64}$').hasMatch(description['sha256'] as String)) {
      return const DartProvenance.proven(DartOrigin.external);
    }
    return _failure(
      ProvenanceOwner.lock,
      ProvenanceFailure.mappingConflict,
      lockPath,
    );
  }
}
