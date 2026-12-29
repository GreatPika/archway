import 'dart:isolate';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../io/physical_paths.dart';
import '../core/plan/repository_path.dart';
import '../core/assessment/input_observation.dart';
import 'guarded_inputs.dart';
import 'observations.dart';
import 'physical_paths.dart';

// One authoritative ledger owns conflict quarantine, every-row replay and public
// projection for content and private kind refusals; no second evidence index.
// Conflict qualification, sparse change detail and independent replay share the
// same original ledger; splitting them would introduce a second synchronization owner.
// ignore: response-for-class, number-of-methods, weighted-methods-per-class, coupling-between-object-classes
class ObservedInputs {
  final String root;
  // add is the sole writer: retain every original row in insertion order for
  // independent rechecks and first-wins output. The invocation-local indexes
  // contain exactly the keys supplied by these rows. Compatible buckets retain
  // every supplier; conflicted buckets release supplier references only after
  // marking them all. Their two distinct signatures make every later supplier
  // conflict, without propagating conflict through independent keys.
  final _observations = <InputObservation>[];
  final _observed = <String, _ObservedRouteBucket>{};
  final _canonical = <String, _ObservationBucket>{};
  final _hops = <String?, _ObservationBucket>{};
  final guarded = <GuardedInputs>[];
  final changed = <String>{};
  final _changes = <String, _InputChange>{};
  final conflictedProjects = <String>{};
  bool rechecked = false;
  ObservedInputs(String root) : root = nativePathSeparators(root);

  /// Query the acquired route even when its public change location is the
  /// prefix that originally refused continuation, rather than the endpoint.
  bool originalChanged(String observed) {
    if (changed.contains(observed)) return true;
    final original = _observed[observed]?.first;
    return original is NativeRouteRefusal &&
        changed.contains(original.prefix.observed);
  }

  /// Project affected original routes directly from this sole ledger, including
  /// structural observations without a compiler project. Output aliases are not
  /// a replacement for the route on which a dependent claim was acquired.
  Iterable<String> get affectedOriginalPaths sync* {
    for (final item in _observations) {
      if (!originalChanged(item.observed)) continue;
      final relative = repositoryRelativePath(root, item.native);
      if (relative != null) yield relative;
    }
  }

  void add(InputObservation item) {
    if (item is AcceptedPolicyDigest) {
      _observations.add(item);
      return;
    }
    _observed
        .putIfAbsent(item.observed, () => _ObservedRouteBucket(item))
        .add(item, _markConflicted);
    final canonical = item.canonical;
    if (canonical != null) {
      final contentIdentity = jsonEncode([item.kind, canonical]);
      _canonical
          .putIfAbsent(
            canonical,
            () => _ObservationBucket(contentIdentity, item),
          )
          .add(contentIdentity, item, _markConflicted, hash: item.hash);
    }
    // Process hops sequentially so a repeated key within this item can conflict.
    for (final hop in item.symlinkHops) {
      final target = hop['target'];
      _hops
          .putIfAbsent(
            hop['observed_uri'],
            () => _ObservationBucket(target, item),
          )
          .add(target, item, _markConflicted);
    }
    _observations.add(item);
  }

  _InputChange _change(InputObservation item) {
    final baseline = _observed[item.observed]?.first;
    final observed = baseline is NativeRouteRefusal
        ? baseline.prefix.observed
        : item.observed;
    changed.add(observed);
    return _changes.putIfAbsent(observed, _InputChange.new);
  }

  void _markChanged(InputObservation item) => _change(item).revalidated = true;

  void _markConflicted(InputObservation item, _InputConflict conflict) {
    _change(item).conflicts.add(conflict);
    final project = item.project;
    if (project != null) {
      conflictedProjects.add(project);
      conflict.projects.add(project);
    }
  }

  /// Project only the sparse changed resources; qualification stays at add.
  // Both phases and actual bucket suppliers form one per-resource explanation.
  // ignore: cyclomatic-complexity
  ({String message, String recoveryHint}) changeDetail(String observed) {
    final place = location(observed);
    final path = place['path'] as String?;
    final resource =
        publicPhysicalPath(path) ??
        place['canonical_file_uri'] ??
        fileUri(p.join(root, path ?? ''));
    final detail = _changes[observed];
    final phases = <String>[];
    if (detail != null && detail.conflicts.isNotEmpty) {
      final projects = {
        for (final conflict in detail.conflicts) ...conflict.projects,
      }.toList()..sort(comparePlanText);
      phases.add(
        projects.isEmpty
            ? 'earlier observations conflict'
            : 'earlier observations conflict (projects: ${projects.join(', ')})',
      );
    }
    if (detail?.revalidated ?? false) {
      phases.add('final revalidation changed an original observation');
    }
    return (
      message: 'Input $resource: ${phases.join('; ')}.',
      recoveryHint: detail != null && detail.conflicts.isNotEmpty
          ? 'Restore one stable input for the recorded suppliers and run check again.'
          : 'Keep the recorded input stable until check finishes and run check again.',
    );
  }

  ({Object error, StackTrace stack})? _recheckGuarded(
    InputReplayFailures? failures,
  ) {
    ({Object error, StackTrace stack})? failure;
    for (final inputs in guarded) {
      final report = GuardedReplay();
      inputs.recheck(report: report);
      for (final path in report.earlier) {
        _guardedChange(path).conflicts.add(_InputConflict());
      }
      for (final path in report.changed) {
        _guardedChange(path).revalidated = true;
      }
      for (final item in report.failures) {
        failure ??= (error: item.error, stack: item.stack);
        failures?._values.add(
          inputRefusal(
            'recheck ${item.operation}',
            item.file,
            root,
            item.error,
          ),
        );
      }
    }

    return failure;
  }

  _InputChange _guardedChange(String path) {
    final uri = observedFileUri(path);
    changed.add(uri);
    return _changes.putIfAbsent(uri, _InputChange.new);
  }

  Future<void> recheck({InputReplayFailures? failures}) async {
    rechecked = false;
    ({Object error, StackTrace stack})? failure;
    void apply(int index, _ReplayResult result) {
      if (result.changed) _markChanged(_observations[index]);
      failure ??= result.failure;
      failures?._values.addAll(result.refusals);
    }

    await _replayLedger(root, _observations, failures != null, apply);
    if (guarded.isNotEmpty) {
      final guardedFailure = _recheckGuarded(failures);
      failure ??= guardedFailure;
    }
    final first = failure;
    if (first != null) {
      if (failures == null) {
        Error.throwWithStackTrace(first.error, first.stack);
      }
      return;
    }
    rechecked = true;
  }

  // The first original row supplies raw-dot baseline attribution. Normalized
  // changed aliases retain their observed-location convention. No fresh I/O.
  Map<String, Object?> location(String observed) {
    final original = _observed[observed]?.first;
    final baseline = original is NativeRouteRefusal
        ? original.prefix
        : original;
    observed = baseline?.observed ?? observed;
    final uri = baseline != null && hasNativeDotSegments(baseline.native)
        ? baseline.canonical ?? observed
        : observed;
    final relative = inputPhysicalPath(
      repositoryRelativePath(root, PhysicalPaths.fromFileUri(Uri.parse(uri))),
    );
    return relative == null
        ? {'kind': 'external', 'canonical_file_uri': uri}
        : {'kind': 'repository', 'path': relative};
  }

  // Project the same observations into deterministic input and alias tables
  // while retaining their separate identities and first-observation precedence.
  // Kind-only rows and absence share this sole public projection without
  // adding wire kinds or a parallel input table.
  // ignore: halstead-volume, cyclomatic-complexity
  Map<String, Object?> toJson() {
    final baselines = <String, Map<String, Object?>>{};
    final aliases = <String, Map<String, Object?>>{};
    for (final item in _observations) {
      // An unresolved full route has neither a public endpoint nor an alias.
      if (item is NativeRouteRefusal || item is AcceptedPolicyDigest) continue;
      final loc = location(item.canonical ?? item.observed);
      final kind = item.kind == 'directory' ? 'inventory' : item.role;
      // Refusal has no content input row; its truthful native alias remains public.
      if (item is! NativeKindRefusal &&
          (item is! NativeKindWitness || item.kind == 'absent')) {
        baselines.putIfAbsent(
          '$kind|${jsonEncode(loc)}',
          () => {
            'kind': kind,
            'location': loc,
            'presence': item.kind == 'absent' ? 'absent' : 'present',
            'hash': item.hash == null ? null : 'sha256:${item.hash}',
          },
        );
      }
      if (item.canonical != null && item.observed != item.canonical) {
        aliases.putIfAbsent(
          item.observed,
          () => {
            'observed_file_uri': item.observed,
            'canonical_file_uri': item.canonical,
          },
        );
      }
    }
    final keys = baselines.keys.toList()..sort(comparePlanText);
    final aliasKeys = aliases.keys.toList()..sort(comparePlanText);
    final changedKeys = changed.toList()..sort(comparePlanText);
    return {
      'algorithm': 'sha256',
      'atomic_snapshot': false,
      'inputs': keys.map((k) => baselines[k]).toList(),
      'rechecked': rechecked,
      'changed_inputs': changedKeys.map(location).toList(),
      'aliases': aliasKeys.map((k) => aliases[k]).toList(),
    };
  }
}

// Groups retain only actual incompatible-bucket participants; affected resource
// details share the group so later sticky suppliers remain visible everywhere.
final class _InputConflict {
  final projects = <String>{};
}

final class _InputChange {
  final conflicts = <_InputConflict>{};
  bool revalidated = false;
}

/// A narrow append capability for replay, with detached read-only delivery.
/// Callers cannot provide executable callbacks or gain access to ledger state.
final class InputReplayFailures {
  final _values = <InputRefusal>[];
  Iterable<InputRefusal> get values => List<InputRefusal>.unmodifiable(_values);
}

/// One original route can prove a no-follow leaf link and a followed endpoint.
/// These partial/full facets retain original baselines and one supplier list;
/// ordinary full route/content agreement and sticky quarantine are unchanged.
class _ObservedRouteBucket {
  final InputObservation first;
  InputObservation? _structuralLink;
  InputObservation? _followed;
  List<InputObservation>? _suppliers = [];
  _InputConflict? _conflict;
  _ObservedRouteBucket(this.first);

  // Facet agreement and sticky marking must publish atomically into this sole
  // route bucket; the two baselines reference originals, never shadow facts.
  // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code
  void add(
    InputObservation item,
    void Function(InputObservation, _InputConflict) markConflicted,
  ) {
    final suppliers = _suppliers;
    if (suppliers == null) {
      markConflicted(
        item,
        _conflict ??
            (throw StateError('Conflicted input has no supplier group.')),
      );
      return;
    }
    final link = _structuralLinkUri(item);
    final partial = link != null;
    final baseline = partial ? _structuralLink : _followed;
    final peer = partial ? _followed : _structuralLink;
    final followed = partial ? peer : item;
    final requiredHop =
        link ?? (peer == null ? null : _structuralLinkUri(peer));
    final compatible =
        (baseline == null ||
            (baseline.routeIdentity == item.routeIdentity &&
                (baseline.hash == null ||
                    item.hash == null ||
                    baseline.hash == item.hash))) &&
        (peer == null ||
            followed != null &&
                followed.symlinkHops.any(
                  (hop) => hop['observed_uri'] == requiredHop,
                ));
    if (!compatible) {
      final conflict = _conflict = _InputConflict();
      for (final supplier in suppliers) {
        markConflicted(supplier, conflict);
      }
      _suppliers = null;
      markConflicted(
        item,
        _conflict ??
            (throw StateError('Conflicted input has no supplier group.')),
      );
      return;
    }
    if (partial) {
      _structuralLink ??= item;
    } else if (baseline == null || baseline.hash == null) {
      _followed = item;
    }
    suppliers.add(item);
  }
}

String? _structuralLinkUri(InputObservation item) {
  if (item is NativeKindWitness && item.kind == 'symlink') return item.observed;
  if (item is NativeRouteRefusal &&
      item.noFollowRoot != null &&
      item.prefix is NativeKindWitness &&
      item.prefix.kind == 'symlink') {
    return item.prefix.observed;
  }
  return null;
}

class _ObservationBucket {
  final String? _signature;
  String? _hash;
  // Index the original baseline row, never a second stored location.
  final InputObservation first;
  List<InputObservation>? _suppliers = [];
  _InputConflict? _conflict;

  _ObservationBucket(this._signature, this.first);

  void add(
    String? signature,
    InputObservation item,
    void Function(InputObservation, _InputConflict) markConflicted, {
    String? hash,
  }) {
    final suppliers = _suppliers;
    if (suppliers == null) {
      markConflicted(
        item,
        _conflict ??
            (throw StateError('Conflicted input has no supplier group.')),
      );
    } else if (signature == _signature &&
        (_hash == null || hash == null || hash == _hash)) {
      _hash ??= hash;
      suppliers.add(item);
    } else {
      final conflict = _conflict = _InputConflict();
      for (final supplier in suppliers) {
        markConflicted(supplier, conflict);
      }
      _suppliers = null;
      markConflicted(
        item,
        _conflict ??
            (throw StateError('Conflicted input has no supplier group.')),
      );
    }
  }
}

/// One transient exact-target group reuses only original no-follow proofs.
/// Prefix facts serve only actual refusals; they never invent a child endpoint.
// Original targets, eligible prior proofs and cancellation share one acquisition group.
// Keep deduplication, reused original proofs and the sole issuing loop together; capture adds no work.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
Future<Map<String, InputObservation>> observeRequiredTargets(
  ObservedInputs inputs,
  Iterable<String> paths, {
  required bool Function() isCancelled,
  void Function(String, InputRefusal)? onRefusal,
}) async {
  final root = inputs.root;
  final targets = {
    for (final path in paths) p.joinAll([root, ...path.split('/')]),
  };
  if (targets.isEmpty) return const {};
  final routes = <String>{};
  for (final native in targets) {
    var prefix = native;
    while (prefix != root && p.isWithin(root, prefix)) {
      routes.add(prefix);
      prefix = p.dirname(prefix);
    }
  }
  final proofs = <String, InputObservation>{};
  for (final row in inputs._observations) {
    final route = nativePathSeparators(row.native);
    if (routes.contains(route) && _requiredRouteProof(row, root)) {
      proofs.putIfAbsent(route, () => row);
    }
  }
  for (final native in targets) {
    if (proofs.containsKey(native) || isCancelled()) continue;
    InputRefusal? refusal;
    try {
      proofs[native] = await _observeRequiredTarget(
        inputs,
        native,
        proofs,
        isCancelled,
        (detail) => refusal ??= detail,
      );
    } on FileSystemException {
      final detail = refusal;
      final path = repositoryRelativePath(root, native);
      if (detail != null && path != null) onRefusal?.call(path, detail);
      // Unavailable routes remain unknown; independently completed facts stay.
    }
  }
  final result = <String, InputObservation>{};
  for (final path in paths) {
    final proof = proofs[p.joinAll([root, ...path.split('/')])];
    if (proof != null) result[path] = proof;
  }
  return result;
}

// Recursive prefix proof and optional detached refusal share this same original-target demand.
// Keep provisional, prefix and final route attempts with their ledger writes and
// escaping exception; splitting them would distribute the refusal selection lifetime.
// ignore: number-of-parameters, cyclomatic-complexity, halstead-volume, source-lines-of-code
Future<InputObservation> _observeRequiredTarget(
  ObservedInputs inputs,
  String native,
  Map<String, InputObservation> proofs,
  bool Function() isCancelled,
  void Function(InputRefusal)? onRefusal,
) async {
  final root = inputs.root;
  if (isCancelled()) {
    throw FileSystemException('Required probe cancelled', native);
  }
  InputRefusal? refusal;
  try {
    try {
      final acquired = await observeRequiredInput(
        native,
        root,
        onRefusal: (detail) => refusal ??= detail,
      );
      inputs.add(acquired.observation);
      return acquired.observation;
    } on InvalidIntermediate catch (error) {
      final failed = error.path;
      if (failed == null) rethrow;
      final prefix =
          proofs[failed] ??
          await _observeRequiredTarget(
            inputs,
            failed,
            proofs,
            isCancelled,
            // Only an escaping prefix attempt supersedes this provisional cause.
            (detail) => refusal = detail,
          );
      proofs[failed] = prefix;
      if (isCancelled()) {
        rethrow;
      }
      // A proven prefix starts a separate attempt to confirm the refused route.
      refusal = null;
      final observed = observeCorpusRefusal(
        native,
        prefix,
        root,
        onRefusal: (detail) => refusal ??= detail,
      );
      inputs.add(observed);
      return observed;
    }
  } on FileSystemException catch (error) {
    onRefusal?.call(
      refusal ?? inputRefusal('inspect kind', native, root, error),
    );
    rethrow;
  }
}

// Rich source/inventory facts have the same original no-follow corpus admission.
// Ordinary alias-enabled analyzer and policy observations cannot substitute.
bool _requiredRouteProof(InputObservation row, String root) => switch (row) {
  NativeRouteRefusal() =>
    row.noFollowRoot == root && _requiredRouteProof(row.prefix, root),
  NativeKindWitness() => row.root == root,
  _ => row.corpusRoot == root,
};

typedef _ReplayResult = ({
  bool changed,
  ({Object error, StackTrace stack})? failure,
  List<InputRefusal> refusals,
});

Future<Map<int, _ReplayResult>> _parallelReplay(
  String root,
  List<InputObservation> rows,
  int workers,
) async {
  final parts = await Future.wait([
    for (var i = 0; i < workers && i < rows.length; i++)
      _dispatchReplay(root, [
        for (var j = i; j < rows.length; j += workers) rows[j],
      ]),
  ]);
  final results = <int, _ReplayResult>{};
  for (var i = 0; i < rows.length; i++) {
    final part = parts[i % workers];
    final result = part[i ~/ workers];
    if (result != null) results[i] = result;
  }
  return results;
}

Future<Map<int, _ReplayResult>> _dispatchReplay(
  String root,
  List<InputObservation> rows,
) async {
  try {
    return await Isolate.run(() => _replayRows(root, rows));
  } on Object catch (error, stack) {
    // Delivery failure must not turn a lost change into a clean report.
    // Retry every original in this stripe and keep the infrastructure fault.
    final retry = await _replayRows(root, rows);
    final first = retry[0];
    retry[0] = (
      changed: first?.changed ?? false,
      failure: (error: error, stack: stack),
      refusals: [
        inputRefusal('deliver input recheck', rows.first.native, root, error),
        ...?first?.refusals,
      ],
    );
    return retry;
  }
}

Future<Map<int, _ReplayResult>> _replayRows(
  String root,
  List<InputObservation> rows,
) async {
  final results = <int, _ReplayResult>{};
  for (final (index, old) in rows.indexed) {
    final result = await _replay(old, root, true);
    if (result.changed || result.failure != null) results[index] = result;
  }
  return results;
}

// Check each old hop independently of the original route and retain the
// first fault with its stack for callers without a diagnostic collector.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
Future<_ReplayResult> _replay(
  InputObservation old,
  String root,
  bool collect,
) async {
  var changed = false;
  final refusals = <InputRefusal>[];
  ({Object error, StackTrace stack})? failure;

  // The fixed collector receives detached values only at the failed attempt.
  InputRefusal? detail;
  void recordRefusal(InputRefusal refusal) {
    detail ??= refusal;
  }

  final capture = !collect ? null : recordRefusal;
  // Hop-only helper evidence must not depend on redundant standalone input
  // rows, or on successful traversal through an earlier hop in the route.
  for (final hop in old.symlinkHops) {
    detail = null;
    try {
      final path = PhysicalPaths.fromFileUri(Uri.parse(hop['observed_uri']!));
      if (captureInputStep(
                'inspect kind',
                path,
                root,
                () => FileSystemEntity.typeSync(path, followLinks: false),
                onRefusal: capture,
              ) !=
              FileSystemEntityType.link ||
          captureInputStep(
                'read link target',
                path,
                root,
                () => PhysicalPaths.readLinkTarget(path),
                onRefusal: capture,
              ) !=
              hop['target']) {
        changed = true;
      }
    } on Object catch (error, stack) {
      failure ??= (error: error, stack: stack);
      if (collect) {
        refusals.add(
          detail ?? inputRefusal('recheck link hop', old.native, root, error),
        );
      }
    }
  }
  detail = null;
  try {
    if (old is NativeRouteRefusal) {
      if (!nativeRouteRefusalUnchanged(old, onRefusal: capture)) {
        changed = true;
      }
    } else if (old is NativeKindWitness) {
      if (!corpusKindUnchanged(old, onRefusal: capture)) {
        changed = true;
      } else if (old.kind == 'absent') {
        final checked = await observeCorpusInput(
          old.native,
          'structure-kind',
          old.root,
          FileSystemEntityType.notFound,
          onRefusal: capture,
        );
        if (checked.observation.identity != old.identity) changed = true;
      }
    } else if (old is NativeKindRefusal) {
      if (!nativeRefusalUnchanged(old, onRefusal: capture)) {
        changed = true;
      }
    } else {
      if (!await contentObservationUnchanged(old, onRefusal: capture)) {
        changed = true;
      }
    }
  } on Object catch (error, stack) {
    if (old is NativeKindWitness && error is InvalidIntermediate) {
      changed = true;
    }
    failure ??= (error: error, stack: stack);
    if (collect) {
      refusals.add(
        detail ?? inputRefusal('recheck input', old.native, root, error),
      );
    }
  }

  return (changed: changed, failure: failure, refusals: refusals);
}

Future<void> _replayLedger(
  String root,
  List<InputObservation> rows,
  bool collect,
  void Function(int, _ReplayResult) apply,
) async {
  final workers = Platform.numberOfProcessors.clamp(1, 8);
  if (!collect || rows.length < 512 || !canIsolateObservations) {
    for (final (index, old) in rows.indexed) {
      apply(index, await _replay(old, root, collect));
    }
  } else {
    // Only the parent publishes. Bound copied input and retain a stable
    // index for each original, including equal routes from distinct suppliers.
    const window = 8192;
    for (var base = 0; base < rows.length; base += window) {
      final end = (base + window).clamp(0, rows.length);
      final results = await _parallelReplay(
        root,
        rows.sublist(base, end),
        workers,
      );
      for (final entry in results.entries) {
        apply(base + entry.key, entry.value);
      }
    }
  }
}
