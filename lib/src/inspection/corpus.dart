// Source admission composes captured project vocabulary, portable policy and the sole
// native observation/evidence owners in one streaming transaction.
// ignore_for_file: number-of-imports

import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:unorm_dart/unorm_dart.dart' as unicode;

import '../core/plan/plan.dart';
import '../io/physical_paths.dart';
import '../core/plan/policy_definition.dart';
import '../core/plan/repository_path.dart';
import '../observations/observations.dart';
import '../observations/observed_inputs.dart';
import '../core/assessment/input_observation.dart';
import '../observations/physical_paths.dart';
import '../core/assessment/project_evidence.dart';
import '../core/assessment/report.dart';

// Invocation effects and cancellation are independent inputs, not retained policy.
// ignore: number-of-parameters
Future<CanonicalCorpus> enumerateCorpus(
  Plan plan,
  ObservedInputs inputs,
  List<Map<String, Object?>> unknowns,
  List<Map<String, Object?>> warnings, {
  required bool Function() isCancelled,
}) => _CorpusTraversal(
  plan,
  (root: inputs.root, add: inputs.add),
  unknowns,
  warnings,
  isCancelled,
).run();

// The invocation owns boundary dispatch and native recursion.
// Inventories stay local to their visit. Compact facts survive acquisition.
// This owner couples native admission, child proofs and purpose completion.
// splitting those phases would retain inventories or duplicate progression.
// The cutoff updates the same visit's coverage and pending starts before I/O.
// ignore: response-for-class, weighted-methods-per-class, coupling-between-object-classes, number-of-methods
class _CorpusTraversal {
  final Plan plan;
  final ({String root, void Function(InputObservation) add}) inputs;
  final List<Map<String, Object?>> unknowns;
  final List<Map<String, Object?>> warnings;
  final bool Function() isCancelled;
  final bool _prunesDirectories;
  final _boundaries = _Boundary();
  final _files = <String>{};
  final _completed = <String>[];
  final _gaps = <String>{};
  Map<String, InputRefusal>? _sourceRefusals;
  Set<String>? _prunedSourceDirectories;
  final _searches = <String, _SearchProgress>{};
  _CorpusTraversal(
    this.plan,
    this.inputs,
    this.unknowns,
    this.warnings,
    this.isCancelled,
  ) : _prunesDirectories =
          plan.excludeDirectoryBasenames.isNotEmpty ||
          plan.structure.discovery.values.any(
            (profile) => profile.excludeDirectoryBasenames.isNotEmpty,
          );

  Future<CanonicalCorpus> run() async {
    for (final scope in plan.scope) {
      final purpose = _Purpose.source(
        scope,
        plan.exclude,
        plan.excludeDirectoryBasenames,
      );
      if (!purpose.excludes(scope)) _boundaries.add(scope, purpose);
    }
    for (final entry in plan.structure.discovery.entries) {
      final progress = _SearchProgress(entry.value);
      _searches[entry.key] = progress;
      _registerSearch(progress);
    }
    if (_boundaries.all.isNotEmpty && !isCancelled()) {
      await _visit('./', const [], _boundaries);
    }
    return CanonicalCorpus.fromAdmitted(
      _files,
      completedScopes: _completed,
      sourceGaps: _gaps,
      sourceRefusals: _sourceRefusals ?? const {},
      prunedSourceDirectories: _prunedSourceDirectories ?? const [],
      traversalCancelled: isCancelled(),
      packageSearches: _searches.map(
        (name, search) => MapEntry(name, search.freeze()),
      ),
    );
  }

  void _registerSearch(_SearchProgress progress) {
    for (final scope in progress.profile.scope) {
      _boundaries.add(scope, _Purpose.search(scope, progress));
    }
    for (final binding in progress.profile.bindings) {
      final probe = progress.packages.putIfAbsent(
        binding.root,
        _PackageProgress.new,
      );
      final prefix = binding.root == './' ? '' : binding.root;
      final main =
          '$prefix${progress.profile.project.format.mainManifestBasename}';
      _boundaries.add(
        main,
        _Purpose.probe(main, progress, probe, main: true, expected: true),
      );
      for (final sourceRoot in progress.profile.sourceRoots.keys) {
        final path = sourceRoot == './' ? binding.root : '$prefix$sourceRoot';
        _boundaries.add(
          path,
          _Purpose.probe(
            path,
            progress,
            probe,
            rootKey: sourceRoot,
            expected: true,
          ),
        );
      }
    }
  }

  String _native(String relative) => relative == './'
      ? inputs.root
      : p.joinAll([inputs.root, ...relative.split('/')]);

  // A failure qualifies only the purposes that actually attempted this route.
  // Pending narrow requests keep their own gap even if a broad purpose succeeds.
  // Source/search coverage and exact-probe refusal share the selected-purpose fork; splitting would repeat selection.
  // ignore: number-of-parameters, cyclomatic-complexity, halstead-volume
  void _fail(
    String gap,
    Iterable<_Purpose> purposes,
    String code,
    Object message, {
    InputRefusal? refusal,
  }) {
    final path = gap == './' ? gap : gap.replaceFirst(RegExp(r'/$'), '');
    // A refused physical spelling cannot certify the corresponding normalized
    // policy domain. Only coverage uses NFC; diagnostics retain the actual route
    // and no refused source, owner, or native identity is admitted.
    final logicalGap = unicode.nfc(gap);
    final selected = purposes.toSet();
    final sourceLocations = <String>{};
    for (final purpose in selected) {
      if (purpose.source) {
        _recordSourceGap(logicalGap, refusal);
        sourceLocations.add(
          path == purpose.scope ||
                  repositoryPathMatches(_directoryPath(path), purpose.scope)
              ? purpose.scope
              : path,
        );
      }
      if (purpose.descend) purpose.search?.fail(gap, refusal);
      if (purpose case _Purpose(rootKey: final rootKey?, probe: final probe?)
          when refusal != null) {
        probe.sourceRootRefusals[rootKey] = refusal;
      }
    }
    for (final location in sourceLocations) {
      unknowns.add(
        inspectionDiagnostic(
          code,
          refusal?.message ?? message.toString(),
          path: publicPhysicalPath(location),
          recoveryHints: [if (refusal != null) refusal.recoveryHint],
        ),
      );
    }
  }

  // Register source coverage and its optional cause as one paired source fact.
  // Search-only failures never enter this invocation-local source lookup.
  void _recordSourceGap(String gap, InputRefusal? refusal) {
    _gaps.add(gap);
    if (refusal != null) (_sourceRefusals ??= {})[gap] = refusal;
  }

  // Record both evidence facets while retiring the exact same pending starts.
  // The source endpoint, source suffix and discovery cutoff have distinct proof.
  // ignore: cyclomatic-complexity
  void _pruneDirectory(
    String relative,
    List<_Purpose> active,
    List<_Purpose> pending,
  ) {
    final basename = p.posix.basename(relative);
    bool prunes(_Purpose purpose) {
      if (!purpose.excludeDirectoryBasenames.contains(basename)) return false;
      if (purpose.source && plan.structure.needsSourceEvidence) {
        (_prunedSourceDirectories ??= {}).add(_directoryPath(relative));
        if (!purpose.descend && purpose.scope == relative) {
          _completed.add(relative);
        }
      }
      if (purpose.search case final progress? when purpose.descend) {
        (progress.prunedDirectories ??= {}).add(_directoryPath(relative));
      }
      return true;
    }

    pending.removeWhere((purpose) {
      if (!prunes(purpose)) return false;
      // Each pending purpose has one original start in the boundary trie.
      purpose.prunedBeforeStart = true;
      return true;
    });
    active.removeWhere(
      (purpose) => purpose.prunedBeforeStart || prunes(purpose),
    );
  }

  // Local prefix admission and domain dispatch share this inventory; endpoint
  // kind, original route and absence acquisition remain independently native.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
  Future<void> _visit(
    String relative,
    List<_Purpose> inherited,
    _Boundary? boundary, {
    FileSystemEntityType? admittedType,
  }) async {
    if (isCancelled()) return;
    var active = [...inherited, ...?boundary?.starts];
    var pending = boundary?.all.toList() ?? <_Purpose>[];
    if (active.isEmpty && pending.isEmpty) return;
    final native = _native(relative);
    InputRefusal? refusal;
    try {
      captureInputStep('validate physical spelling', native, inputs.root, () {
        if (normalizeRepositoryPath(relative) != relative ||
            unicode.nfc(relative) != relative) {
          throw const FormatException('Noncanonical source spelling.');
        }
      }, onRefusal: (detail) => refusal ??= detail);
      if (admittedType == FileSystemEntityType.directory &&
          _prunesDirectories) {
        _pruneDirectory(relative, active, pending);
        if (active.isEmpty && pending.isEmpty) return;
      }
      final hasPendingChildren =
          boundary != null &&
          (_prunesDirectories
              ? boundary.hasChildren
              : boundary.children.isNotEmpty);
      final type = await FileSystemEntity.type(native, followLinks: false);
      if (admittedType == FileSystemEntityType.notFound &&
          type != admittedType) {
        _fail(
          relative,
          [...active, ...pending],
          'PHYSICAL_PATH_AMBIGUOUS',
          'Selected scope does not have its original physical spelling.',
        );
        return;
      }
      if (admittedType != null) {
        requireCorpusKind(
          native,
          admittedType,
          type,
          root: inputs.root,
          onRefusal: (detail) => refusal ??= detail,
        );
      }
      active = active
          .where((purpose) => purpose.selects(relative, type, plan))
          .toList();
      pending = pending
          .where((purpose) => purpose.selects(relative, type, plan))
          .toList();
      if (active.isEmpty && pending.isEmpty) return;
      final source = active.where((purpose) => purpose.source).toList();
      final search = active
          .where((purpose) => purpose.descend)
          .map((purpose) => purpose.search)
          .whereType<_SearchProgress>()
          .toSet();
      final sourceStart = _completed.length;
      final searchStarts = {
        for (final progress in search) progress: progress.completed.length,
      };
      if (type == FileSystemEntityType.link) {
        if (isCancelled()) return;
        if ([...active, ...pending].any((purpose) => purpose.search != null)) {
          final acquired = await observeCorpusInput(
            native,
            'structure-kind',
            inputs.root,
            type,
            onRefusal: (detail) => refusal ??= detail,
          );
          inputs.add(acquired.observation);
          _recordKinds(
            active,
            type,
            relative,
            search,
            acquired.observation.canonical,
          );
          if (boundary case final childBoundary? when hasPendingChildren) {
            _refuseRoots(
              relative,
              childBoundary,
              isCancelled() ? null : acquired.observation,
              type,
            );
          }
        }
        _fail(
          relative,
          [...active, ...pending],
          [...active, ...pending].any((purpose) => purpose.source)
              ? 'SOURCE_SYMLINK'
              : 'STRUCTURE_UNAVAILABLE',
          'Selected paths must not traverse a symlink.',
        );
        return;
      }
      if (type == FileSystemEntityType.directory) {
        final descend = active
            .where(
              (purpose) =>
                  purpose.descend && !purpose.excludesDirectory(relative),
            )
            .toList();
        if (descend.isEmpty && !hasPendingChildren && source.isEmpty) {
          if (isCancelled()) return;
          final acquired = await observeCorpusInput(
            native,
            'structure-kind',
            inputs.root,
            type,
            onRefusal: (detail) => refusal ??= detail,
          );
          inputs.add(acquired.observation);
          _recordKinds(
            active,
            type,
            relative,
            search,
            acquired.observation.canonical,
          );
        } else {
          if (isCancelled()) return;
          final ObservedInputAcquisition acquired;
          try {
            acquired = await observeCorpusInput(
              native,
              'inventory',
              inputs.root,
              type,
              onRefusal: (detail) => refusal ??= detail,
            );
          } on CorpusInventoryFailure catch (failure) {
            if (active.any((purpose) => purpose.rootKey != null)) {
              inputs.add(failure.directory);
              _recordKinds(
                active,
                type,
                relative,
                search,
                failure.directory.canonical,
              );
            }
            rethrow;
          }
          inputs.add(acquired.observation);
          _recordKinds(
            active,
            type,
            relative,
            search,
            acquired.observation.canonical,
          );
          if (isCancelled()) return;
          boundary ??= _Boundary();
          final entries = acquired.entries.toList()
            ..sort((a, b) => comparePlanText(a.path, b.path));
          if (search.isNotEmpty) {
            final byManifest = <String, Set<_SearchProgress>>{};
            for (final progress in search) {
              byManifest
                  .putIfAbsent(
                    progress.profile.project.format.mainManifestBasename,
                    () => {},
                  )
                  .add(progress);
            }
            for (final entry in entries) {
              if (entry.type != FileSystemEntityType.file) continue;
              final applicable = byManifest[p.basename(entry.path)];
              if (applicable == null) continue;
              _preparePackages(
                relative,
                applicable,
                boundary,
                acquired.observation.canonical,
              );
            }
          }
          // Broad traversal and MAIN presence use actual entries directly.
          // Only exact boundaries, including newly discovered package endpoints,
          // require the normalized spelling index.
          var byName = const <String, List<ObservedInventoryEntry>>{};
          if (boundary.children.isNotEmpty) {
            byName = {};
            for (final entry in entries) {
              byName
                  .putIfAbsent(unicode.nfc(p.basename(entry.path)), () => [])
                  .add(entry);
            }
          }
          final refused = <String>{};
          for (final entry in boundary.children.entries) {
            final matches =
                byName[entry.key] ?? const <ObservedInventoryEntry>[];
            if (matches.length > 1 ||
                (matches.isNotEmpty &&
                    p.basename(matches.single.path) != entry.key)) {
              refused.add(entry.key);
              final child = relative == './'
                  ? entry.key
                  : '$relative/${entry.key}';
              _fail(
                child,
                [
                  ...entry.value.all,
                  ...active.where(
                    (purpose) =>
                        purpose.descend &&
                        matches.any(
                          (match) => purpose.selects(child, match.type, plan),
                        ),
                  ),
                ],
                'PHYSICAL_PATH_AMBIGUOUS',
                'Selected scope has an unsafe physical identity.',
              );
            }
          }
          for (final entry in entries) {
            if (isCancelled()) break;
            final name = p.basename(entry.path);
            await _visit(
              repositoryRelativePath(inputs.root, entry.path) ??
                  (throw StateError('Inventory child is outside its root.')),
              descend,
              refused.contains(name) ? null : boundary.children[name],
              admittedType: entry.type,
            );
          }
          for (final entry in boundary.children.entries) {
            if (isCancelled()) break;
            if (byName.containsKey(entry.key) || refused.contains(entry.key)) {
              continue;
            }
            final child = relative == './'
                ? entry.key
                : '$relative/${entry.key}';
            await _visit(
              child,
              descend,
              entry.value,
              admittedType: FileSystemEntityType.notFound,
            );
          }
        }
      } else if (type == FileSystemEntityType.file) {
        await Future<void>.delayed(Duration.zero);
        if (isCancelled()) return;
        final recognized = source.isNotEmpty && plan.isSourcePath(relative);
        if (!recognized && source.any((purpose) => !purpose.descend)) {
          warnings.add(
            inspectionDiagnostic(
              'UNSUPPORTED_SCOPE_FILE',
              'The explicitly selected file is not a recognized source kind.',
              path: relative,
              severity: 'warning',
            ),
          );
        }
        InputObservation? proof;
        if (recognized &&
            !{
              'excluded',
              'outside_scope',
            }.contains(plan.owner(relative).ownership)) {
          final acquired = await observeCorpusInput(
            native,
            'source',
            inputs.root,
            type,
            onRefusal: (detail) => refusal ??= detail,
          );
          inputs.add(acquired.observation);
          proof = acquired.observation;
          _files.add(relative);
          _recordKinds(
            active,
            type,
            relative,
            search,
            acquired.observation.canonical,
          );
        } else if (active.any((purpose) => purpose.probe != null)) {
          final acquired = await observeCorpusInput(
            native,
            'structure-kind',
            inputs.root,
            type,
            onRefusal: (detail) => refusal ??= detail,
          );
          inputs.add(acquired.observation);
          proof = acquired.observation;
          _recordKinds(
            active,
            type,
            relative,
            search,
            acquired.observation.canonical,
          );
        }
        if (boundary case final childBoundary? when hasPendingChildren) {
          if (proof == null) {
            final acquired = await observeCorpusInput(
              native,
              'structure-kind',
              inputs.root,
              type,
              onRefusal: (detail) => refusal ??= detail,
            );
            inputs.add(acquired.observation);
            proof = acquired.observation;
          }
          if (!isCancelled()) {
            _refuseRoots(relative, childBoundary, proof, type);
          }
          _fail(
            relative,
            pending.where((purpose) => purpose.probe == null),
            'CORPUS_ENUMERATION_FAILED',
            'Selected prefix is not a directory.',
          );
        }
      } else if (type == FileSystemEntityType.notFound) {
        if (isCancelled()) return;
        final acquired = await observeCorpusInput(
          native,
          active.any((purpose) => purpose.search != null) ||
                  pending.any((purpose) => purpose.search != null)
              ? 'structure-kind'
              : 'resolution',
          inputs.root,
          type,
          onRefusal: (detail) => refusal ??= detail,
        );
        inputs.add(acquired.observation);
        _recordKinds(
          active,
          type,
          relative,
          search,
          acquired.observation.canonical,
        );
        if (boundary case final childBoundary? when hasPendingChildren) {
          if (!isCancelled()) {
            _refuseRoots(relative, childBoundary, acquired.observation, type);
          }
          _fail(
            relative,
            pending.where((purpose) => purpose.probe == null),
            'CORPUS_ENUMERATION_FAILED',
            'Selected prefix is absent.',
          );
        }
      } else if (refusedNativeKind(type) != null &&
          [...active, ...pending].any((purpose) => purpose.rootKey != null)) {
        if (isCancelled()) return;
        final acquired = await observeCorpusInput(
          native,
          'structure-kind',
          inputs.root,
          type,
          onRefusal: (detail) => refusal ??= detail,
        );
        inputs.add(acquired.observation);
        _recordKinds(
          active,
          type,
          relative,
          search,
          acquired.observation.canonical,
        );
        if (boundary case final childBoundary? when hasPendingChildren) {
          if (!isCancelled()) {
            _refuseRoots(relative, childBoundary, acquired.observation, type);
          }
        }
        _fail(
          relative,
          [...active, ...pending].where((purpose) => purpose.source),
          'CORPUS_ENUMERATION_FAILED',
          'Selected source is not a regular file.',
        );
      } else {
        throw FileSystemException(
          'Selected path is not a regular file.',
          native,
        );
      }
      if (!isCancelled()) {
        if (source.isNotEmpty && plan.structure.needsSourceEvidence) {
          final certificates = {
            for (final purpose in source)
              purpose.descend && type != FileSystemEntityType.file
                  ? _directoryPath(relative)
                  : relative,
          };
          // A broad current visit owns only its recursive suffix. An exact-only
          // parent keeps independently completed descendant-scope certificates.
          if (certificates.contains(_directoryPath(relative))) {
            _completed.removeRange(sourceStart, _completed.length);
          }
          _completed.addAll(certificates);
        }
        for (final entry in searchStarts.entries) {
          final completed = entry.key.completed;
          completed.removeRange(entry.value, completed.length);
          completed.add(_directoryPath(relative));
        }
      }
    } on Object catch (error) {
      // A failed inventory can still prove that the endpoint is a directory.
      _fail(
        error is CorpusInventoryFailure ? _directoryPath(relative) : relative,
        [...active, ...pending],
        refusal?.operation == 'read file'
            ? 'INPUT_READ_FAILED'
            : 'CORPUS_ENUMERATION_FAILED',
        'Cannot enumerate selected input $relative.',
        refusal:
            refusal ?? inputRefusal('inspect kind', native, inputs.root, error),
      );
    }
  }

  // Preserve this same acquisition's canonical facet without another endpoint
  // probe; dispatch, kind and search provenance remain one publication.
  // ignore: number-of-parameters
  void _recordKinds(
    List<_Purpose> active,
    FileSystemEntityType type,
    String relative,
    Set<_SearchProgress> searching,
    String? canonical,
  ) {
    for (final purpose in active) {
      final probe = purpose.probe;
      if (probe == null) continue;
      if (purpose.main) {
        probe.mainFile = type == FileSystemEntityType.file;
        probe.mainPath = probe.mainFile ? relative : null;
        probe.mainInSearch = searching.contains(purpose.search);
      } else if (purpose.rootKey case final rootKey?) {
        probe.roots[rootKey] = SourceRootFact(
          _directoryPath(relative),
          type == FileSystemEntityType.notFound
              ? 'absent'
              : inventoryEntryKind(type),
          canonical: canonical == null
              ? null
              : PhysicalPaths.fromFileUri(Uri.parse(canonical)),
          inSearch: searching.contains(purpose.search),
        );
      }
    }
  }

  void _recordBlockedRoots(
    List<_Purpose> pending,
    FileSystemEntityType type,
    String relative,
  ) {
    for (final purpose in pending) {
      if (purpose case _Purpose(rootKey: final rootKey?, probe: final probe?)) {
        probe.roots.putIfAbsent(
          rootKey,
          () => SourceRootFact(
            relative,
            type == FileSystemEntityType.notFound
                ? 'absent'
                : inventoryEntryKind(type),
            endpoint: false,
          ),
        );
      }
    }
  }

  void _refuseRoots(
    String relative,
    _Boundary boundary,
    InputObservation? routeWitness,
    FileSystemEntityType type,
  ) {
    void refuse(String path, _Boundary node) {
      final roots = node.starts
          .where(
            (purpose) =>
                purpose.probe != null &&
                !purpose.excludes(path) &&
                !purpose.excludesDirectory(path),
          )
          .toList();
      if (roots.isNotEmpty) {
        // After cancellation, publish the acquired kind without probing routes.
        if (routeWitness != null) {
          inputs.add(
            observeCorpusRefusal(_native(path), routeWitness, inputs.root),
          );
        }
        _recordBlockedRoots(roots, type, relative);
      }
      for (final child in node.children.entries) {
        refuse('$path/${child.key}', child.value);
      }
    }

    for (final child in boundary.children.entries) {
      refuse('$relative/${child.key}', child.value);
    }
  }

  // Inspect the current listing before child order, then add exact endpoint
  // purposes into this same continuation. No raw inventory leaves the visit.
  // MAIN detection and exact endpoint scheduling must precede child ordering.
  void _preparePackages(
    String relative,
    Set<_SearchProgress> searching,
    _Boundary boundary,
    String? canonical,
  ) {
    for (final progress in searching) {
      final profile = progress.profile;
      final root = _directoryPath(relative);
      // Expected roots were seeded with their exact purposes before traversal.
      // This primary map also owns roots already prepared at an actual visit.
      if (progress.packages.containsKey(root)) continue;
      final probe = progress.packages.putIfAbsent(root, _PackageProgress.new);
      final main = profile.project.format.mainManifestBasename;
      boundary.add(main, _Purpose.probe(main, progress, probe, main: true));
      for (final sourceRoot in profile.sourceRoots.keys) {
        if (sourceRoot == './') {
          probe.roots[sourceRoot] = SourceRootFact(
            _directoryPath(relative),
            'directory',
            canonical: canonical == null
                ? null
                : PhysicalPaths.fromFileUri(Uri.parse(canonical)),
            inSearch: true,
          );
        } else {
          boundary.add(
            sourceRoot,
            _Purpose.probe(sourceRoot, progress, probe, rootKey: sourceRoot),
          );
        }
      }
    }
  }
}

class _Boundary {
  final children = <String, _Boundary>{};
  final _starts = <_Purpose>[];
  final _all = <_Purpose>[];
  Iterable<_Purpose> get starts => _starts.where((p) => !p.prunedBeforeStart);
  Iterable<_Purpose> get all => _all.where((p) => !p.prunedBeforeStart);
  bool get hasChildren => children.values.any((child) => child.all.isNotEmpty);
  void add(String path, _Purpose purpose) {
    var current = this;
    current._all.add(purpose);
    for (final segment
        in path.split('/').where((part) => part.isNotEmpty && part != '.')) {
      current = current.children.putIfAbsent(segment, _Boundary.new);
      current._all.add(purpose);
    }
    current._starts.add(purpose);
  }
}

class _Purpose {
  final String scope;
  final List<String> exclude;
  final Set<String> excludeDirectoryBasenames;
  bool prunedBeforeStart = false;
  final bool source;
  final bool descend;
  final _SearchProgress? search;
  final _PackageProgress? probe;
  final bool main;
  final String? rootKey;
  _Purpose.source(this.scope, this.exclude, this.excludeDirectoryBasenames)
    : source = true,
      descend = repositoryPathKind(scope) != RepositoryPathKind.exact,
      search = null,
      probe = null,
      main = false,
      rootKey = null;
  _Purpose.search(this.scope, _SearchProgress progress)
    : source = false,
      descend = true,
      search = progress,
      exclude = progress.profile.exclude,
      excludeDirectoryBasenames = progress.profile.excludeDirectoryBasenames,
      probe = null,
      main = false,
      rootKey = null;
  _Purpose.probe(
    this.scope,
    _SearchProgress progress,
    this.probe, {
    this.main = false,
    this.rootKey,
    bool expected = false,
  }) : source = false,
       descend = false,
       search = progress,
       exclude = expected ? const [] : progress.profile.exclude,
       excludeDirectoryBasenames = expected
           ? const {}
           : progress.profile.excludeDirectoryBasenames;
  bool excludes(String path) =>
      exclude.any((pattern) => repositoryPathMatches(pattern, path));
  bool excludesDirectory(String path) => exclude.any(
    (pattern) =>
        repositoryPathKind(pattern) != RepositoryPathKind.exact &&
        repositoryPathMatches(pattern, path == './' ? path : '$path/'),
  );
  bool selects(String path, FileSystemEntityType type, Plan plan) {
    if (type == FileSystemEntityType.directory) return !excludesDirectory(path);
    if (type == FileSystemEntityType.link) {
      return source
          ? !(excludesDirectory(path) &&
                (excludes(path) || (!plan.isSourcePath(path) && scope != path)))
          : !excludesDirectory(path) && !excludes(path);
    }
    return !excludes(path);
  }
}

class _PackageProgress {
  bool mainFile = false;
  bool mainInSearch = false;
  String? mainPath;
  final roots = <String, SourceRootFact>{};
  final sourceRootRefusals = <String, InputRefusal>{};
  DiscoveredPackage freeze() => DiscoveredPackage(
    mainFile,
    roots,
    mainInSearch: mainInSearch,
    mainPath: mainPath,
    sourceRootRefusals: sourceRootRefusals,
  );
}

class _SearchProgress {
  final PackageDiscoveryProfile profile;
  final packages = <String, _PackageProgress>{};
  final completed = <String>[];
  final gaps = <String>{};
  final refusals = <String, InputRefusal>{};
  Set<String>? prunedDirectories;
  _SearchProgress(this.profile);
  void fail(String gap, InputRefusal? refusal) {
    gaps.add(unicode.nfc(gap));
    if (refusal != null) refusals[gap] = refusal;
  }

  PackageSearchEvidence freeze() => PackageSearchEvidence(
    {for (final entry in packages.entries) entry.key: entry.value.freeze()},
    completed,
    gaps,
    prunedDirectories: prunedDirectories ?? const [],
    refusals: refusals,
  );
}

String _directoryPath(String path) => path == './' ? path : '$path/';

typedef _TraversalResult = ({
  CanonicalCorpus corpus,
  List<InputObservation> rows,
  List<Map<String, Object?>> unknowns,
  List<Map<String, Object?>> warnings,
});

// Keep the mutable traversal in one isolate. Only the caller publishes
// original observations and diagnostics, in traversal order.
Future<CanonicalCorpus> enumerateDetached(
  Plan plan,
  ObservedInputs inputs,
  ({List<Map<String, Object?>> unknowns, List<Map<String, Object?>> warnings})
  diagnostics,
  ({Future<void>? signal, bool Function() isCancelled}) cancellation,
) async {
  final (:unknowns, :warnings) = diagnostics;
  final (:signal, :isCancelled) = cancellation;
  final _TraversalResult result;
  try {
    result = await _startTraversal(plan, inputs.root, signal, isCancelled);
  } on Object {
    unknowns.add(
      inspectionDiagnostic(
        'CORPUS_ENUMERATION_FAILED',
        'Could not deliver source inventory. Repeating traversal locally.',
      ),
    );
    return enumerateCorpus(
      plan,
      inputs,
      unknowns,
      warnings,
      isCancelled: isCancelled,
    );
  }
  for (final row in result.rows) {
    inputs.add(row);
  }
  unknowns.addAll(result.unknowns);
  warnings.addAll(result.warnings);
  return result.corpus;
}

// Never send the runtime, callbacks, or the ledger to a worker.
Future<_TraversalResult> _remoteTraversal(
  Plan plan,
  String root,
  SendPort ready,
) => Isolate.run(() async {
  final rows = <InputObservation>[];
  final unknowns = <Map<String, Object?>>[];
  final warnings = <Map<String, Object?>>[];
  final stop = ReceivePort();
  var cancelled = false;
  stop.listen((_) {
    cancelled = true;
  });
  ready.send(stop.sendPort);
  try {
    final corpus = await _CorpusTraversal(
      plan,
      (root: root, add: rows.add),
      unknowns,
      warnings,
      () => cancelled,
    ).run();
    return (corpus: corpus, rows: rows, unknowns: unknowns, warnings: warnings);
  } finally {
    stop.close();
  }
});

Future<_TraversalResult> _startTraversal(
  Plan plan,
  String root,
  Future<void>? signal,
  bool Function() isCancelled,
) async {
  final ready = ReceivePort();
  SendPort? stop;
  ready.listen((port) {
    stop = port as SendPort;
    if (isCancelled()) stop?.send(null);
  });
  signal
      ?.then<void>(
        (_) => stop?.send(null),
        onError: (Object _) => stop?.send(null),
      )
      .ignore();
  try {
    return await _remoteTraversal(plan, root, ready.sendPort);
  } finally {
    ready.close();
    stop = null;
  }
}
