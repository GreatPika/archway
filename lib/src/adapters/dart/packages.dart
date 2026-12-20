// Prepared-pub provenance joins semver, analyzer context, filesystem metadata
// and the shared concrete Pub MAIN capability.
// ignore_for_file: number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart' as semver;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';

import '../../io/physical_paths.dart';

import 'project_format.dart';
import 'git.dart';
import 'package_config_shape.dart';
import 'resources.dart';
import 'provenance.dart';
import 'provenance_inputs.dart';

typedef _InputFailure = ProvenanceInputFailure;

// These spellings have already been validated as plain absolute POSIX paths.
bool _plainPosixChildOf(String parent, String child) => parent == '/'
    ? child.length > 1
    : child.length > parent.length &&
          child.codeUnitAt(parent.length) == 47 &&
          child.startsWith(parent);

/// Successful immutable Pub decodes for one project's extraction only.
/// Callers must acquire and record fresh text before consulting this state.
/// Keep caller-specific validation and overrides outside the shared decode.
/// Preparation, declarations, SDK discovery and part lookup bypass it.
class DartPubDecodes {
  // A shared text future identifies one pending config read in one context.
  // Remove its sibling requests before native scanning, including on failure.
  final _scans =
      <
        (Future<String>, String),
        DartProvenanceStep<_PubStage<List<_PackageMapping>>>
      >{};
  final _yaml = <String, ({String text, Object? value})>{};
  final _json = <String, ({String text, Object? value})>{};

  final _folderPaths = <(String, String, String), DartPackageFolderSpelling>{};

  DartPackageFolderSpelling? projectFolderPath(
    String configPath,
    String root,
    String package,
  ) {
    if (root.length + package.length > 1024) {
      return _projectFolderPath(configPath, root, package);
    }
    final key = (configPath, root, package);
    final previous = _folderPaths[key];
    if (previous != null) return previous;
    final value = _projectFolderPath(configPath, root, package);
    if (value != null && _folderPaths.length < 1024) {
      _folderPaths[key] = value;
    }
    return value;
  }

  Object? yaml(String text, String path, ProvenanceOwner owner) =>
      _decode(_yaml, text, path, (_) => parseProvenanceYaml(text, path, owner));

  Object? json(String text, String path) => _decode(
    _json,
    text,
    path,
    (retain) =>
        retain ? jsonDecode(text, reviver: _freezeJson) : jsonDecode(text),
  );

  Object? _decode(
    Map<String, ({String text, Object? value})> entries,
    String text,
    String path,
    Object? Function(bool retain) parse,
  ) {
    final previous = entries[path];
    if (previous != null && previous.text == text) {
      return previous.value;
    }
    final retain =
        text.length <= 32768 && (previous != null || entries.length < 16);
    final value = parse(retain);
    if (retain) {
      entries[path] = (text: text, value: value);
    }
    return value;
  }

  // The JSON reviver visits children before containers, freezing every level.
  static Object? _freezeJson(Object? key, Object? value) => switch (value) {
    Map<String, Object?>() => Map<String, Object?>.unmodifiable(value),
    List<Object?>() => List<Object?>.unmodifiable(value),
    _ => value,
  };
}

/// Only one classification owns these manifest results and lexical scratch.
class _PubInputs {
  final manifests = <String, Map<Object?, Object?>?>{};
  final prefixes = PhysicalPathPrefixes();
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

class DartPackageFolderSpelling {
  final Uri root;
  final Uri lib;
  DartPackageFolderSpelling(this.root, this.lib);
  late final String libPath = p.normalize(lib.toFilePath());
  late final bool hasPlainLibPath = isPlainAbsolutePosixPath(
    libPath,
    allowPlus: true,
  );
}

DartPackageFolderSpelling? _projectFolderPath(
  String config,
  String root,
  Object? package,
) {
  final rootUri = File(config).uri.resolve(root);
  if (rootUri.scheme != 'file') return null;
  final libUri = Uri.directory(rootUri.toFilePath())
      .resolve(package as String? ?? '');
  if (libUri.scheme != 'file') return null;
  return DartPackageFolderSpelling(rootUri, libUri);
}

typedef _PackageMapping = ({Object? name, String root, String lib});

typedef _InstalledPackage = ({
  String root,
  String lib,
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
  final Set<String> _entryFileKeys;
  final DartPubDecodes _decodes;
  final DartProvenanceStep<String> Function(
    String,
    ProvenanceOwner,
    PhysicalPathPrefixes?,
  )?
  canonicalRoot;
  final DartProvenanceStep<bool> Function(
    String,
    ProvenanceOwner,
    PhysicalPathPrefixes?,
  )?
  manifestExists;
  final DartProvenanceStep<DartResourceAdmission?> Function(
    DartPackageFolderSpelling,
    PhysicalPathPrefixes?,
    int,
  )?
  candidateFolder;
  final DartProvenanceStep<String> Function(
    String,
    ProvenanceOwner,
    String Function(),
  )
  readText;
  final bool Function()? cancelled;
  DartPackages(
    this._context,
    this._resources,
    this._decodes, {
    required this.readText,
    this._entryFileKeys = const {},
    this.canonicalRoot,
    this.manifestExists,
    this.candidateFolder,
    this.cancelled,
  });

  void _checkCancellation() {
    if (cancelled?.call() ?? false) throw const DartProvenanceCancelled();
  }

  String _read(
    String path,
    ProvenanceOwner owner, {
    PhysicalPathPrefixes? prefixes,
  }) {
    _checkCancellation();
    return readProvenanceText(path, owner, _resources, prefixes: prefixes);
  }

  Object? _yaml(
    String path,
    ProvenanceOwner owner, {
    PhysicalPathPrefixes? prefixes,
  }) => _decodes.yaml(_read(path, owner, prefixes: prefixes), path, owner);

  // Existence, fresh MAIN read and parser attribution form one ordered admission.
  DartProvenanceStep<Map<Object?, Object?>?> _manifest(
    String root,
    _PubInputs inputs,
    ProvenanceOwner owner, {
    bool? exists,
  }) {
    if (inputs.manifests.containsKey(root)) {
      return DartProvenanceStep.value(inputs.manifests[root]);
    }
    final path = p.join(root, dartProjectFormat.mainManifestBasename);
    _checkCancellation();
    if (!(exists ??
        provenanceManifestExists(
          path,
          owner,
          _resources,
          prefixes: inputs.prefixes,
        ))) {
      inputs.manifests[root] = null;
      return DartProvenanceStep.value(null);
    }
    _checkCancellation();
    String read() => readProvenanceText(
      path,
      owner,
      _resources,
      packageMain: true,
      prefixes: inputs.prefixes,
    );
    // Effective declarations are synchronous. Only the staged owner walk
    // supplies an existence result and can wait on a pending MAIN read.
    final pending = exists == null ? null : readText(path, owner, read);
    return (pending ?? DartProvenanceStep.value(read())).map((text) {
      return inputs.manifests[root] = _decodeManifest(text, path, owner);
    });
  }

  Map<Object?, Object?> _decodeManifest(
    String text,
    String path,
    ProvenanceOwner owner,
  ) {
    final value = _decodes.yaml(text, path, owner);
    if (value is! Map<Object?, Object?>) {
      throw _InputFailure(
        ProvenanceCause(owner, ProvenanceFailure.parseFailure, path),
      );
    }
    return value;
  }

  // Manifest precedence and supplying-input paths are established together to preserve exact diagnostic attribution.
  // ignore: halstead-volume, source-lines-of-code
  _EffectiveManifest? _effective(
    String root,
    _PubInputs inputs,
    ProvenanceOwner owner,
  ) {
    final spec = _manifest(root, inputs, owner).immediate;
    if (spec == null) {
      return null;
    }
    Map<Object?, Object?>? result;
    final overriddenKeys = <String>{};
    final manifestPath = p.join(root, dartProjectFormat.mainManifestBasename);
    final path = p.join(root, 'pubspec_overrides.yaml');
    _checkCancellation();
    final file = _resources.getFile(path);
    bool exists;
    try {
      exists = file.exists;
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        _InputFailure(
          ProvenanceCause(
            ProvenanceOwner.sourceOverrides,
            ProvenanceFailure.readFailure,
            path,
            'File.exists',
            safeDartFailure(error, 'File.exists'),
          ),
        ),
        stackTrace,
      );
    }
    if (exists) {
      final overrides = _yaml(
        path,
        ProvenanceOwner.sourceOverrides,
        prefixes: inputs.prefixes,
      );
      if (overrides is! Map<Object?, Object?>) {
        throw _InputFailure(
          ProvenanceCause(
            ProvenanceOwner.sourceOverrides,
            ProvenanceFailure.parseFailure,
            path,
          ),
        );
      }
      for (final key in ['workspace', 'resolution', dartOverrideSection]) {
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
  DartProvenanceStep<Map<String, _EffectiveManifest>> _workspace(
    String configRoot,
    _PubInputs inputs,
  ) {
    final spec = _effective(
      configRoot,
      inputs,
      ProvenanceOwner.workspaceManifest,
    );
    if (spec == null) {
      return DartProvenanceStep.value({});
    }
    final result = <String, _EffectiveManifest>{configRoot: spec};
    final members = spec['workspace'];
    if (members == null) {
      return DartProvenanceStep.value(result);
    }
    if (members is! List<Object?>) {
      throw _InputFailure(
        ProvenanceCause(
          ProvenanceOwner.workspaceManifest,
          ProvenanceFailure.mappingConflict,
          spec.inputFor('workspace'),
        ),
      );
    }
    return DartProvenanceStep.fold(members, result, (result, member) {
      if (member is! String || p.isAbsolute(member) || member.contains('*')) {
        throw _InputFailure(
          ProvenanceCause(
            ProvenanceOwner.workspaceManifest,
            ProvenanceFailure.mappingConflict,
            spec.inputFor('workspace'),
          ),
        );
      }
      return _canonicalRoot(
        p.join(configRoot, member),
        ProvenanceOwner.workspaceManifest,
        prefixes: inputs.prefixes,
      ).then((root) {
        final manifest = _effective(
          root,
          inputs,
          ProvenanceOwner.workspaceManifest,
        );
        if (manifest == null ||
            manifest['resolution'] != 'workspace' ||
            result.containsKey(root)) {
          throw _InputFailure(
            ProvenanceCause(
              ProvenanceOwner.workspaceManifest,
              ProvenanceFailure.mappingConflict,
              manifest?.inputFor('resolution') ??
                  p.join(root, dartProjectFormat.mainManifestBasename),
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
        return DartProvenanceStep.value(result);
      });
    });
  }

  bool _isHostedRemote(Object? value) {
    final uri = value is String ? Uri.tryParse(value) : null;
    return uri != null &&
        ['https', 'http'].contains(uri.scheme) &&
        uri.host.isNotEmpty;
  }

  DartProvenanceStep<String> _canonicalRoot(
    String root,
    ProvenanceOwner owner, {
    PhysicalPathPrefixes? prefixes,
  }) {
    if (cancelled?.call() ?? false) {
      throw const DartProvenanceCancelled();
    }
    return canonicalRoot?.call(root, owner, prefixes) ??
        DartProvenanceStep.value(
          canonicalProvenanceFolder(
            root,
            owner,
            _resources,
            prefixes: prefixes,
          ),
        );
  }

  // Ancestor progression keeps classification memo, queued existence, fresh text
  // and canonical-owner selection in one short-circuit proof transaction.
  // ignore: halstead-volume
  DartProvenanceStep<({String root, Map<Object?, Object?> spec})?> _owner(
    String file,
    _PubInputs inputs,
    ProvenanceOwner owner,
  ) {
    Iterable<String> folders() sync* {
      var folder = p.dirname(file);
      while (true) {
        yield folder;
        final parent = p.dirname(folder);
        if (parent == folder) return;
        folder = parent;
      }
    }

    return DartProvenanceStep.fold<
      String,
      ({String root, Map<Object?, Object?> spec})?
    >(folders(), null, (_, folder) {
      _checkCancellation();
      final path = p.join(folder, dartProjectFormat.mainManifestBasename);
      final existence = inputs.manifests.containsKey(folder)
          ? DartProvenanceStep.value(inputs.manifests[folder] != null)
          : manifestExists?.call(path, owner, inputs.prefixes) ??
                DartProvenanceStep.value(
                  provenanceManifestExists(
                    path,
                    owner,
                    _resources,
                    prefixes: inputs.prefixes,
                  ),
                );
      return existence
          .then((exists) {
            return _manifest(folder, inputs, owner, exists: exists);
          })
          .then((spec) {
            if (spec == null) return DartProvenanceStep.value(null);
            return _canonicalRoot(
              folder,
              owner,
              prefixes: inputs.prefixes,
            ).map((root) => (root: root, spec: spec));
          });
    }, done: (result) => result != null);
  }

  // Keep target selection, source/self admission and dependency-origin proof
  // explicit under the same input-failure boundary and invocation-local evidence.
  // Publish the joined name in this same complete origin-proof transaction.
  // Origin stages, structured refusal retention and selective lexical capture
  // must share the same ordered proof transaction and catch boundary.
  // The continuation nesting preserves the installed/source/declaration/origin short-circuit proof and its single release boundary.
  // ignore: halstead-volume, source-lines-of-code, cyclomatic-complexity, maximum-nesting-level, maintainability-index
  DartProvenanceStep<DartProvenance> classify(
    Uri actualUri,
    String target,
    String source,
  ) {
    final configPath = _context.contextRoot.packagesFile?.path;
    if (configPath == null) {
      return DartProvenanceStep.value(
        _failure(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.mappingConflict,
        ),
      );
    }
    final inputs = _PubInputs();
    return DartProvenanceStep.guarded(
      () {
        return _installed(actualUri, target, configPath, inputs).then((stage) {
          final _InstalledPackage instance;
          switch (stage) {
            case _Decision(:final provenance):
              return DartProvenanceStep.value(provenance);
            case _Evidence(:final value):
              instance = value;
          }
          return _sourceJoin(instance, source, configPath, inputs).then((
            stage,
          ) {
            final _PackageJoin join;
            switch (stage) {
              case _Decision(:final provenance):
                return DartProvenanceStep.value(provenance);
              case _Evidence(:final value):
                join = value;
            }
            return _declarations(join, inputs).then((stage) {
              final _EffectiveDependency dependency;
              switch (stage) {
                case _Decision(:final provenance):
                  return DartProvenanceStep.value(provenance);
                case _Evidence(:final value):
                  dependency = value;
              }
              return _origin(join, dependency, prefixes: inputs.prefixes).then((
                result,
              ) {
                if (result.origin != DartOrigin.external) {
                  return DartProvenanceStep.value(result);
                }
                final key = dartProjectFormat.packageKey('${instance.name}');
                final entry = demandedEntryFile(
                  _entryFileKeys,
                  key,
                  instance.lib,
                  target,
                );
                return DartProvenanceStep.value(
                  DartProvenance.proven(
                    DartOrigin.external,
                    key,
                    entry?.file,
                    entry?.failure,
                  ),
                );
              });
            });
          });
        });
      },
      (error, stack) {
        if (error is DartProvenanceCancelled) {
          Error.throwWithStackTrace(error, stack);
        }
        if (error is _InputFailure) {
          return DartProvenance.unresolved([error.cause]);
        }
        return DartProvenance.unresolved([
          ProvenanceCause(
            ProvenanceOwner.origin,
            ProvenanceFailure.unexpectedFailure,
            null,
            'Dart package origin',
            safeDartFailure(error, 'Dart package origin'),
          ),
        ]);
      },
      inputs.prefixes.clear,
    );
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
  DartProvenanceStep<_PubStage<_InstalledPackage>> _installed(
    Uri actualUri,
    String target,
    String configPath,
    _PubInputs inputs,
  ) {
    return _configuredCandidates(
      target,
      configPath,
      prefixes: inputs.prefixes,
    ).then((stage) {
      final List<_PackageMapping> physical;
      switch (stage) {
        case _Decision(:final provenance):
          return DartProvenanceStep.value(_Decision(provenance));
        case _Evidence(:final value):
          physical = value;
      }
      if (physical.isEmpty) {
        return DartProvenanceStep.value(
          actualUri.scheme == 'package'
              ? _refusal(
                  ProvenanceOwner.packageConfig,
                  ProvenanceFailure.mappingConflict,
                  configPath,
                )
              : const _Decision(DartProvenance.notApplicable()),
        );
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
      return _owner(target, inputs, ProvenanceOwner.targetManifest).then((
        targetOwner,
      ) {
        final targetRoot = targetOwner?.root;
        final targetSpec = targetOwner?.spec;
        candidates.removeWhere(
          (c) => c.root != targetRoot || c.name != targetSpec?['name'],
        );
        if (candidates.length != 1) {
          if (candidates.isEmpty && solePhysicalCandidate != null) {
            return DartProvenanceStep.value(
              _refusal(
                ProvenanceOwner.targetManifest,
                ProvenanceFailure.mappingConflict,
                p.join(
                  solePhysicalCandidate.root,
                  dartProjectFormat.mainManifestBasename,
                ),
              ),
            );
          }
          return DartProvenanceStep.value(
            _refusal(
              ProvenanceOwner.packageConfig,
              ProvenanceFailure.mappingConflict,
              configPath,
            ),
          );
        }
        final selected = candidates.single;
        final root = selected.root;
        final name = selected.name;
        if (actualUri.scheme == 'package' &&
            (actualUri.pathSegments.isEmpty ||
                actualUri.pathSegments.first != name)) {
          return DartProvenanceStep.value(
            _refusal(
              ProvenanceOwner.packageConfig,
              ProvenanceFailure.mappingConflict,
              configPath,
            ),
          );
        }
        if (targetSpec == null) {
          return DartProvenanceStep.value(
            _refusal(
              ProvenanceOwner.targetManifest,
              ProvenanceFailure.mappingConflict,
              p.join(root, dartProjectFormat.mainManifestBasename),
            ),
          );
        }
        return DartProvenanceStep.value(
          _Evidence((
            root: root,
            lib: selected.lib,
            name: name,
            version: targetSpec['version'],
          )),
        );
      });
    });
  }

  DartProvenanceStep<_PubStage<_PackageJoin>> _sourceJoin(
    _InstalledPackage instance,
    String source,
    String configPath,
    _PubInputs inputs,
  ) {
    return _canonicalRoot(
      p.dirname(p.dirname(configPath)),
      ProvenanceOwner.packageConfig,
      prefixes: inputs.prefixes,
    ).then((configRoot) {
      return _owner(source, inputs, ProvenanceOwner.sourceManifest).then((
        sourceOwner,
      ) {
        if (sourceOwner?.root == instance.root && instance.root == configRoot) {
          return DartProvenanceStep.value(
            const _Decision(DartProvenance.proven(DartOrigin.local)),
          );
        }
        return DartProvenanceStep.value(
          _Evidence((
            instance: instance,
            configRoot: configRoot,
            sourceRoot: sourceOwner?.root,
          )),
        );
      });
    });
  }

  _PubStage<T> _refusal<T>(
    ProvenanceOwner owner,
    ProvenanceFailure kind, [
    String? path,
  ]) => _Decision(_failure(owner, kind, path));

  DartProvenanceStep<_PubStage<List<_PackageMapping>>> _configuredCandidates(
    String target,
    String configPath, {
    PhysicalPathPrefixes? prefixes,
  }) {
    const owner = ProvenanceOwner.packageConfig;
    String read() => _read(configPath, owner, prefixes: prefixes);
    final text = readText(configPath, owner, read);
    // A library directory contains either every file in a plain parent
    // directory or none. Only share that candidate list. URI agreement,
    // manifest ownership and source provenance still belong to each target.
    DartProvenanceStep<_PubStage<List<_PackageMapping>>> scan(
      String configText,
    ) => _decodeCandidates(configText, target, configPath, prefixes);
    final future = text.pending;
    if (future == null || !isPlainAbsolutePosixPath(target, allowPlus: true)) {
      return text.then(scan);
    }
    final key = (future, p.dirname(target));
    return _decodes._scans.putIfAbsent(key, () {
      final ready = future.whenComplete(() {
        _decodes._scans.remove(key);
      });
      return DartProvenanceStep.pending(ready).then(scan);
    });
  }

  DartProvenanceStep<_PubStage<List<_PackageMapping>>> _decodeCandidates(
    String configText,
    String target,
    String configPath,
    PhysicalPathPrefixes? prefixes,
  ) {
    final Object? config;
    try {
      config = _decodes.json(configText, configPath);
    } on Object catch (error) {
      return DartProvenanceStep.value(
        _Decision(
          DartProvenance.unresolved([
            ProvenanceCause(
              ProvenanceOwner.packageConfig,
              error is FormatException
                  ? ProvenanceFailure.parseFailure
                  : ProvenanceFailure.unexpectedFailure,
              configPath,
              'jsonDecode',
            ),
          ]),
        ),
      );
    }
    final mapping = version2PackageConfigMap(config);
    final entries = mapping == null ? null : packageConfigEntries(mapping);
    if (entries == null) {
      return DartProvenanceStep.value(
        _refusal(
          ProvenanceOwner.packageConfig,
          ProvenanceFailure.parseFailure,
          configPath,
        ),
      );
    }
    return _physicalCandidates(entries, target, configPath, prefixes: prefixes);
  }

  // Scan every selected mapping in order, joining canonical library/root paths
  // to SourceFactory before choosing the deepest physical candidate.
  // Keep physical candidate discovery, source-map agreement and actual access
  // refusal in the same ordered native join without another pass or acquisition.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  DartProvenanceStep<_PubStage<List<_PackageMapping>>> _physicalCandidates(
    List<Object?> entries,
    String target,
    String configPath, {
    PhysicalPathPrefixes? prefixes,
  }) {
    final candidates = <_PackageMapping>[];
    final plainTarget =
        IOOverrides.current == null && isPlainAbsolutePosixPath(target);
    final shareLexical =
        IOOverrides.current == null &&
        configPath.length <= 1024 &&
        isPlainAbsolutePosixPath(configPath);
    final _PubStage<List<_PackageMapping>> initial = _Evidence(candidates);
    return DartProvenanceStep.fold(entries.indexed, initial, (stage, indexed) {
      final (index, entry) = indexed;
      if (cancelled?.call() ?? false) {
        throw const DartProvenanceCancelled();
      }
      if (entry is! Map<Object?, Object?> || entry['rootUri'] is! String) {
        return DartProvenanceStep.value(_Evidence(candidates));
      }
      final DartPackageFolderSpelling? folderPath;
      try {
        final rawRoot = entry['rootUri'] as String;
        final rawPackage = entry['packageUri'];
        folderPath =
            shareLexical && (rawPackage == null || rawPackage is String)
            ? _decodes.projectFolderPath(
                configPath,
                rawRoot,
                rawPackage as String? ?? '',
              )
            : _projectFolderPath(configPath, rawRoot, rawPackage);
      } on Object catch (_) {
        return DartProvenanceStep.value(
          _refusal(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.mappingConflict,
            configPath,
          ),
        );
      }
      if (folderPath == null) {
        return DartProvenanceStep.value(_Evidence(candidates));
      }
      final rootUri = folderPath.root;
      final libPath = folderPath.libPath;
      return _candidateFolder(folderPath, prefixes, index).then((folder) {
        final DartResourceAdmission? admission;
        switch (folder) {
          case _Decision(:final provenance):
            return DartProvenanceStep.value(_Decision(provenance));
          case _Evidence(:final value):
            admission = value;
        }
        if (admission == null) {
          return DartProvenanceStep.value(_Evidence(candidates));
        }
        final lib = admittedProvenanceFolder(
          libPath,
          ProvenanceOwner.packageConfig,
          admission,
        );
        // The native admission remains mandatory for every candidate.
        final within = plainTarget && admission.hasPlainCanonicalEndpoint
            ? _plainPosixChildOf(lib, target)
            : p.isWithin(lib, target);
        if (!within) {
          return DartProvenanceStep.value(_Evidence(candidates));
        }
        return _matchPackageFolder((
          name: entry['name'],
          root: rootUri,
          lib: lib,
          config: configPath,
        ), prefixes).map((match) {
          switch (match) {
            case _Decision(:final provenance):
              return _Decision(provenance);
            case _Evidence(:final value):
              candidates.add(value);
              return _Evidence(candidates);
          }
        });
      });
    }, done: (stage) => stage is _Decision<List<_PackageMapping>>).map(
      (stage) => switch (stage) {
        _Decision(:final provenance) => _Decision(provenance),
        _Evidence(:final value) => _Evidence(List.unmodifiable(value)),
      },
    );
  }

  DartProvenanceStep<_PubStage<_PackageMapping>> _matchPackageFolder(
    ({Object? name, Uri root, String lib, String config}) candidate,
    PhysicalPathPrefixes? prefixes,
  ) =>
      _canonicalRoot(
        p.normalize(candidate.root.toFilePath()),
        ProvenanceOwner.packageConfig,
        prefixes: prefixes,
      ).then((root) {
        _checkCancellation();
        final mapped =
            _context.driver.sourceFactory.packageMap?[candidate.name]?.path;
        if (mapped == null) {
          return DartProvenanceStep.value(
            _refusal(
              ProvenanceOwner.packageConfig,
              ProvenanceFailure.mappingConflict,
              candidate.config,
            ),
          );
        }
        return _canonicalRoot(
          mapped,
          ProvenanceOwner.packageConfig,
          prefixes: prefixes,
        ).map((mappedRoot) {
          if (mappedRoot != candidate.lib) {
            return _refusal(
              ProvenanceOwner.packageConfig,
              ProvenanceFailure.mappingConflict,
              candidate.config,
            );
          }
          return _Evidence((
            name: candidate.name,
            root: root,
            lib: candidate.lib,
          ));
        });
      });

  DartProvenanceStep<_PubStage<DartResourceAdmission?>> _candidateFolder(
    DartPackageFolderSpelling folder,
    PhysicalPathPrefixes? prefixes,
    int position,
  ) => DartProvenanceStep.guarded(
    () =>
        (candidateFolder?.call(folder, prefixes, position) ??
                DartProvenanceStep.value(
                  _resources.observeFolder(folder.libPath, prefixes: prefixes),
                ))
            .map<_PubStage<DartResourceAdmission?>>(_Evidence.new),
    (error, stack) {
      if (error is DartProvenanceCancelled) {
        Error.throwWithStackTrace(error, stack);
      }
      return _Decision(
        DartProvenance.unresolved([
          ProvenanceCause(
            ProvenanceOwner.packageConfig,
            ProvenanceFailure.readFailure,
            folder.libPath,
            provenanceFolderExistsOperation,
            safeDartFailure(error, provenanceFolderExistsOperation),
          ),
        ]),
      );
    },
  );

  // Select overrides before ordinary constraints and retain each supplying input.
  // workspace membership is admitted only after those installed-version checks.
  // Workspace completion must precede precedence selection and all supplying-manifest conflicts.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
  DartProvenanceStep<_PubStage<_EffectiveDependency>> _declarations(
    _PackageJoin join,
    _PubInputs inputs,
  ) {
    final instance = join.instance;
    final root = instance.root;
    final name = instance.name;
    final configRoot = join.configRoot;
    return _workspace(configRoot, inputs).then((members) {
      final overrides = _memberDeclarations(members, name, [
        dartOverrideSection,
      ], ProvenanceOwner.sourceOverrides).toList();
      if (overrides.length > 1) {
        return DartProvenanceStep.value(
          _Decision(
            DartProvenance.unresolved(
              overrides.map(
                (entry) => ProvenanceCause(
                  entry.owner,
                  ProvenanceFailure.mappingConflict,
                  entry.inputPath,
                ),
              ),
            ),
          ),
        );
      }
      final effectiveRoot = join.sourceRoot ?? configRoot;
      final sourceSpec = _effective(
        effectiveRoot,
        inputs,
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
                sourceSpec?.inputFor(dartDependencySection) ??
                p.join(effectiveRoot, dartProjectFormat.mainManifestBasename),
            owner: ProvenanceOwner.sourceManifest,
          );
      final declarations = <_Declaration>[
        ?selectedDeclaration,
        if (overrides.isEmpty)
          ..._memberDeclarations(members, name, [
            dartDependencySection,
            dartDevelopmentSection,
          ], ProvenanceOwner.workspaceManifest),
      ];
      final conflict = _constraintConflict(instance, declarations);
      if (conflict != null) {
        return DartProvenanceStep.value(_Decision(conflict));
      }
      final declared = declaration.value;
      final declaredSource = declared is Map<Object?, Object?>
          ? [
              'path',
              'git',
              'sdk',
              'hosted',
            ].where(declared.containsKey).toList()
          : <String>[];
      return DartProvenanceStep.value(
        _Evidence((
          workspaceMember:
              members.containsKey(root) &&
              members[root]!['name'] == name &&
              (root != configRoot || members.containsKey(join.sourceRoot)),
          declaration: declaration,
          sources: List.unmodifiable(declaredSource),
        )),
      );
    });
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
    final dependencies = sourceSpec?[dartDependencySection];
    final devDependencies = sourceSpec?[dartDevelopmentSection];
    if (dependencies is Map<Object?, Object?> &&
        dependencies.containsKey(name)) {
      return (
        value: dependencies[name],
        root: sourceRoot,
        inputPath: (sourceSpec as _EffectiveManifest).inputFor(
          dartDependencySection,
        ),
        owner: ProvenanceOwner.sourceManifest,
      );
    } else if (devDependencies is Map<Object?, Object?> &&
        devDependencies.containsKey(name)) {
      return (
        value: devDependencies[name],
        root: sourceRoot,
        inputPath: (sourceSpec as _EffectiveManifest).inputFor(
          dartDevelopmentSection,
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
    final versionPath = p.join(
      instance.root,
      dartProjectFormat.mainManifestBasename,
    );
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

  // The workspace result gates the one required lock read and its source-specific reduction.
  // ignore: halstead-volume
  DartProvenanceStep<DartProvenance> _origin(
    _PackageJoin join,
    _EffectiveDependency dependency, {
    PhysicalPathPrefixes? prefixes,
  }) {
    return _workspaceOrigin(join.instance, dependency, prefixes: prefixes).then(
      (workspace) {
        if (workspace != null) {
          return DartProvenanceStep.value(workspace);
        }
        final _LockedPackage lock;
        switch (_requiredLock(join, dependency, prefixes: prefixes)) {
          case _Decision(:final provenance):
            return DartProvenanceStep.value(provenance);
          case _Evidence(:final value):
            lock = value;
        }
        final row = lock.row;
        final description = row['description'];
        if (row['source'] == 'path' &&
            description is Map<Object?, Object?> &&
            description['path'] is String &&
            description['relative'] is bool) {
          return _pathOrigin(join, dependency, lock, prefixes: prefixes);
        }
        if (row['source'] == 'git' && description is Map<Object?, Object?>) {
          return DartProvenanceStep.value(
            _gitLockOrigin(join.instance, dependency, lock),
          );
        }
        return DartProvenanceStep.value(
          _hostedOrigin(join.instance, dependency, lock),
        );
      },
    );
  }

  // A declared workspace path suspends only its original canonical check, retaining the same conflict owner.
  // ignore: source-lines-of-code, halstead-volume
  DartProvenanceStep<DartProvenance?> _workspaceOrigin(
    _InstalledPackage instance,
    _EffectiveDependency dependency, {
    PhysicalPathPrefixes? prefixes,
  }) {
    final root = instance.root;
    final declared = dependency.declaration.value;
    final declaredRoot = dependency.declaration.root;
    final declaredInput = dependency.declaration.inputPath;
    final declaredOwner = dependency.declaration.owner;
    final declaredSource = dependency.sources;
    if (dependency.workspaceMember) {
      if (declaredSource.contains('git') || declaredSource.contains('sdk')) {
        return DartProvenanceStep.value(
          _failure(
            declaredOwner,
            ProvenanceFailure.mappingConflict,
            declaredInput,
          ),
        );
      }
      if (declared is Map<Object?, Object?> && declared['path'] != null) {
        if (declared['path'] is! String) {
          return DartProvenanceStep.value(
            _failure(
              declaredOwner,
              ProvenanceFailure.mappingConflict,
              declaredInput,
            ),
          );
        }
        return _canonicalRoot(
          p.join(declaredRoot, declared['path'] as String),
          declaredOwner,
          prefixes: prefixes,
        ).map(
          (canonical) => canonical == root
              ? const DartProvenance.proven(DartOrigin.local)
              : _failure(
                  declaredOwner,
                  ProvenanceFailure.mappingConflict,
                  declaredInput,
                ),
        );
      }
      return DartProvenanceStep.value(
        const DartProvenance.proven(DartOrigin.local),
      );
    }
    return DartProvenanceStep.value(null);
  }

  // Required lock presence, version and source agreement form one join with
  // both supplying manifests; conflicts retain all implicated input paths.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
  _PubStage<_LockedPackage> _requiredLock(
    _PackageJoin join,
    _EffectiveDependency dependency, {
    PhysicalPathPrefixes? prefixes,
  }) {
    final instance = join.instance;
    final root = instance.root;
    final name = instance.name;
    final configRoot = join.configRoot;
    final declaredSource = dependency.sources;
    final declaredOwner = dependency.declaration.owner;
    final declaredInput = dependency.declaration.inputPath;
    final versionPath = p.join(root, dartProjectFormat.mainManifestBasename);
    final lockPath = p.join(configRoot, 'pubspec.lock');
    _checkCancellation();
    final lock = _resources.getFile(lockPath);
    bool lockExists;
    try {
      lockExists = lock.exists;
    } on Object catch (error) {
      return _Decision(
        DartProvenance.unresolved([
          ProvenanceCause(
            ProvenanceOwner.lock,
            ProvenanceFailure.readFailure,
            lockPath,
            'File.exists',
            safeDartFailure(error, 'File.exists'),
          ),
        ]),
      );
    }
    if (!lockExists) {
      return _refusal(
        ProvenanceOwner.lock,
        ProvenanceFailure.missingLock,
        lockPath,
      );
    }
    final content = _yaml(lockPath, ProvenanceOwner.lock, prefixes: prefixes);
    final rows = content is Map<Object?, Object?> ? content['packages'] : null;
    final row = rows is Map<Object?, Object?> ? rows[name] : null;
    if (row is! Map<Object?, Object?>) {
      return _refusal(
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
  DartProvenanceStep<DartProvenance> _pathOrigin(
    _PackageJoin join,
    _EffectiveDependency dependency,
    _LockedPackage lock, {
    PhysicalPathPrefixes? prefixes,
  }) {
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
      return DartProvenanceStep.value(
        _failure(
          ProvenanceOwner.lock,
          ProvenanceFailure.mappingConflict,
          lockPath,
        ),
      );
    }
    return _canonicalRoot(
      p.join(configRoot, path),
      ProvenanceOwner.lock,
      prefixes: prefixes,
    ).then((expected) {
      if (expected != root) {
        return DartProvenanceStep.value(
          _failure(
            ProvenanceOwner.lock,
            ProvenanceFailure.mappingConflict,
            lockPath,
          ),
        );
      }
      if (declared is Map<Object?, Object?> && declared['path'] is String) {
        return _canonicalRoot(
          p.join(declaredRoot, declared['path'] as String),
          declaredOwner,
          prefixes: prefixes,
        ).map(
          (canonical) => canonical == root
              ? const DartProvenance.proven(DartOrigin.local)
              : _failure(
                  declaredOwner,
                  ProvenanceFailure.mappingConflict,
                  declaredInput,
                ),
        );
      }
      return DartProvenanceStep.value(
        const DartProvenance.proven(DartOrigin.local),
      );
    });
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
    return gitPackageInstance(description, root, lockPath, _resources);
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
        _isHostedRemote(description['url']) &&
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
