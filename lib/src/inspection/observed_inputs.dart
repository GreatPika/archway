import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../io/physical_paths.dart';
import '../plan/repository_path.dart';
import 'input_observation.dart';
import 'observations.dart';
import 'physical_paths.dart';

// One authoritative ledger owns conflict quarantine, every-row replay and public
// projection for content and private kind refusals; no second evidence index.
// ignore: response-for-class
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
  final changed = <String>{};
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

  void _markChanged(InputObservation item) {
    final baseline = _observed[item.observed]?.first;
    changed.add(
      baseline is NativeRouteRefusal ? baseline.prefix.observed : item.observed,
    );
  }

  void _markConflicted(InputObservation item) {
    _markChanged(item);
    final project = item.project;
    if (project != null) conflictedProjects.add(project);
  }

  // Recheck every original row and every hop even after a failure, retaining
  // changed identities before reporting the first observation failure.
  // Both factual modes retain the same every-old-hop and every-original replay.
  // ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
  Future<void> recheck() async {
    Object? failure;
    for (final old in _observations) {
      // Hop-only helper evidence must not depend on redundant standalone input
      // rows, or on successful traversal through an earlier hop in the route.
      for (final hop in old.symlinkHops) {
        try {
          final path = PhysicalPaths.fromFileUri(
            Uri.parse(hop['observed_uri']!),
          );
          if (FileSystemEntity.typeSync(path, followLinks: false) !=
                  FileSystemEntityType.link ||
              PhysicalPaths.readLinkTarget(path) != hop['target']) {
            _markChanged(old);
          }
        } on Object catch (error) {
          failure ??= error;
        }
      }
      try {
        if (old is NativeRouteRefusal) {
          if (!nativeRouteRefusalUnchanged(old)) _markChanged(old);
        } else if (old is NativeKindWitness) {
          if (!corpusKindUnchanged(old)) {
            _markChanged(old);
          } else if (old.kind == 'absent') {
            final checked = await observeCorpusInput(
              old.native,
              'structure-kind',
              old.root,
              FileSystemEntityType.notFound,
            );
            if (checked.observation.identity != old.identity) _markChanged(old);
          }
        } else if (old is NativeKindRefusal) {
          if (!nativeRefusalUnchanged(old)) _markChanged(old);
        } else {
          if (!await contentObservationUnchanged(old)) _markChanged(old);
        }
      } on Object catch (error) {
        if (old is NativeKindWitness && error is InvalidIntermediate) {
          _markChanged(old);
        }
        failure ??= error;
      }
    }
    if (failure != null) Error.throwWithStackTrace(failure, StackTrace.current);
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

/// One original route can prove a no-follow leaf link and a followed endpoint.
/// These partial/full facets retain original baselines and one supplier list;
/// ordinary full route/content agreement and sticky quarantine are unchanged.
class _ObservedRouteBucket {
  final InputObservation first;
  InputObservation? _structuralLink;
  InputObservation? _followed;
  List<InputObservation>? _suppliers = [];
  _ObservedRouteBucket(this.first);

  // Facet agreement and sticky marking must publish atomically into this sole
  // route bucket; the two baselines reference originals, never shadow facts.
  // ignore: halstead-volume, cyclomatic-complexity
  void add(
    InputObservation item,
    void Function(InputObservation) markConflicted,
  ) {
    final suppliers = _suppliers;
    if (suppliers == null) {
      markConflicted(item);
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
      for (final supplier in suppliers) {
        markConflicted(supplier);
      }
      _suppliers = null;
      markConflicted(item);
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

  _ObservationBucket(this._signature, this.first);

  void add(
    String? signature,
    InputObservation item,
    void Function(InputObservation) markConflicted, {
    String? hash,
  }) {
    final suppliers = _suppliers;
    if (suppliers == null) {
      markConflicted(item);
    } else if (signature == _signature &&
        (_hash == null || hash == null || hash == _hash)) {
      _hash ??= hash;
      suppliers.add(item);
    } else {
      for (final supplier in suppliers) {
        markConflicted(supplier);
      }
      _suppliers = null;
      markConflicted(item);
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
// ignore: number-of-parameters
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
  try {
    final acquired = await observeRequiredInput(
      native,
      root,
      onRefusal: onRefusal,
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
          onRefusal,
        );
    proofs[failed] = prefix;
    if (isCancelled()) {
      rethrow;
    }
    final refusal = observeCorpusRefusal(native, prefix, root);
    inputs.add(refusal);
    return refusal;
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
