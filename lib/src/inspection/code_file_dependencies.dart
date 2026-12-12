import '../plan/repository_path.dart';
import 'project_evidence.dart';

typedef CodeDependencyEvidence = ({DirectDependencyFact fact, String project});

/// Qualified ordered file pairs with one ranked original witness per pair.
class CodeFileDependencies {
  final sameOwner = <String, Map<String, CodeDependencyEvidence>>{};
  final Map<String, Map<String, CodeDependencyEvidence>>? _remaining;

  final Map<String, String>? _terminalOwners;
  final bool Function(String)? isCorpusFile;

  CodeFileDependencies({
    bool reachability = false,
    bool structural = false,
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
    final graph = same ? sameOwner : _remaining;
    if (graph == null) return;
    retainCodeDependencyPair(graph, fact.source, target, (
      fact: fact,
      project: project,
    ));
  }

  bool contains(String source, String target) =>
      (sameOwner[source]?.containsKey(target) ?? false) ||
      (_remaining?[source]?.containsKey(target) ?? false);

  Iterable<String> get vertices sync* {
    yield* sameOwner.keys;
    for (final path in (_remaining?.keys ?? const <String>[])) {
      if (!sameOwner.containsKey(path)) yield path;
    }
  }

  Iterable<MapEntry<String, CodeDependencyEvidence>> outgoing(
    String source,
  ) sync* {
    if (sameOwner[source] case final pairs?) yield* pairs.entries;
    if (_remaining?[source] case final pairs?) yield* pairs.entries;
  }
}

void retainCodeDependencyPair(
  Map<String, Map<String, CodeDependencyEvidence>> graph,
  String source,
  String target,
  CodeDependencyEvidence candidate,
) {
  final outgoing = graph.putIfAbsent(source, () => {});
  graph.putIfAbsent(target, () => {});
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
  return project != 0
      ? project
      : comparePlanText(a.fact.contextId, b.fact.contextId);
}
