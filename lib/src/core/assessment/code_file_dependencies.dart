import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'report.dart';

typedef CodeDependencyEvidence = ({
  DirectDependencyFact fact,
  String project,
  String? sourceOwner,
  String? targetOwner,
});

Map<String, Object?> codeDependencyWitness(CodeDependencyEvidence edge) => {
  'dependency': dependencyWire(edge.fact, edge.sourceOwner, edge.targetOwner),
  'project_id': edge.project,
  'context_id': edge.fact.contextId,
  'source_range': directRangeWire(edge.fact.source, edge.fact.span),
};

/// Qualified ordered file pairs with one ranked original witness per pair.
/// Cycles and reachability share forward edges built during fact admission.
/// Borrow them without sorting or copying adjacency per rule. Only findings
/// and unmatched exceptions may outlive assessment and enter input replay.
class CodeFileDependencies {
  final sameOwner = <String, Map<String, CodeDependencyEvidence>>{};
  final Map<String, Map<Object, CodeDependencyEvidence>>? _remaining;

  final bool namedTargets;
  final Map<String, String>? _terminalOwners;
  final bool Function(String)? isCorpusFile;

  CodeFileDependencies({
    bool reachability = false,
    bool structural = false,
    this.namedTargets = false,
    this.isCorpusFile,
  }) : _remaining = reachability ? {} : null,
       _terminalOwners = structural ? {} : null;

  String? terminalOwner(String path) => _terminalOwners?[path];

  // Pair partitioning and optional terminal metadata consume the same classification.
  // Keep this atomic admission rather than repeat or detach target qualification.
  // ignore: cyclomatic-complexity
  void add(
    String? sourceOwner,
    String? targetOwner,
    DirectDependencyFact fact,
    String project,
  ) {
    if (fact.kind == DirectDirectiveKind.partOf) return;
    final target = (fact.target as DirectLocalTarget).path;
    if (target == null) return;
    if (_terminalOwners != null &&
        targetOwner != null &&
        !(isCorpusFile?.call(target) ?? false)) {
      _terminalOwners[target] = targetOwner;
    }
    final same =
        sourceOwner != null &&
        sourceOwner == targetOwner &&
        fact.source != target;
    final evidence = (
      fact: fact,
      project: project,
      sourceOwner: sourceOwner,
      targetOwner: targetOwner,
    );
    if (same) {
      retainCodeDependencyPair(sameOwner, fact.source, target, evidence);
    } else if (_remaining case final graph?) {
      retainCodeDependencyPair(graph, fact.source, target, evidence);
    }
  }

  void addNamed(
    DirectDependencyFact fact,
    String project, {
    String? sourceOwner,
    String? targetOwner,
  }) {
    if (!namedTargets || fact.kind == DirectDirectiveKind.partOf) return;
    final target = fact.target as DirectNamedTarget;
    final graph = _remaining;
    if (graph == null) return;
    retainCodeDependencyPair(
      graph,
      fact.source,
      (dependency: target.dependencyKey, uri: target.identity),
      (
        fact: fact,
        project: project,
        sourceOwner: sourceOwner,
        targetOwner: targetOwner,
      ),
    );
  }

  bool contains(String source, Object target) =>
      (sameOwner[source]?.containsKey(target) ?? false) ||
      (_remaining?[source]?.containsKey(target) ?? false);

  Set<String> reachableFrom(String root) {
    final seen = {root};
    final pending = [root];
    while (pending.isNotEmpty) {
      for (final edge in outgoing(pending.removeLast())) {
        final target = edge.key;
        if (target is String && seen.add(target)) pending.add(target);
      }
    }
    return seen;
  }

  Iterable<String> get vertices sync* {
    yield* sameOwner.keys;
    for (final path in (_remaining?.keys ?? const <String>[])) {
      if (!sameOwner.containsKey(path)) yield path;
    }
  }

  Iterable<MapEntry<Object, CodeDependencyEvidence>> outgoing(
    String source,
  ) sync* {
    if (sameOwner[source] case final pairs?) yield* pairs.entries;
    if (_remaining?[source] case final pairs?) yield* pairs.entries;
  }
}

void retainCodeDependencyPair<T extends Object>(
  Map<String, Map<T, CodeDependencyEvidence>> graph,
  String source,
  T target,
  CodeDependencyEvidence candidate,
) {
  final outgoing = graph.putIfAbsent(source, () => {});
  if (target is String) graph.putIfAbsent(target, () => {});
  final previous = outgoing[target];
  if (previous == null || _compareEvidence(candidate, previous) < 0) {
    outgoing[target] = candidate;
  }
}

int _compareEvidence(CodeDependencyEvidence a, CodeDependencyEvidence b) {
  final source = comparePlanText(a.fact.source, b.fact.source);
  if (source != 0) return source;
  final left = a.fact.span, right = b.fact.span;
  for (final (first, second) in [
    (left.startLine, right.startLine),
    (left.startColumn, right.startColumn),
    (left.endLine, right.endLine),
    (left.endColumn, right.endColumn),
  ]) {
    final coordinate = first.compareTo(second);
    if (coordinate != 0) return coordinate;
  }
  final project = comparePlanText(a.project, b.project);
  if (project != 0) return project;
  final context = comparePlanText(a.fact.contextId, b.fact.contextId);
  return context != 0
      ? context
      : (a.fact.branch ?? 0).compareTo(b.fact.branch ?? 0);
}
