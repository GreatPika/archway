import '../plan/repository_path.dart';
import 'project_evidence.dart';

typedef CodeDependencyEvidence = ({DirectDependencyFact fact, String project});

/// Qualified ordered file pairs with one ranked original witness per pair.
class CodeFileDependencies {
  final pairs = <String, Map<String, CodeDependencyEvidence>>{};

  void add(String source, String target, CodeDependencyEvidence evidence) {
    retainCodeDependencyPair(pairs, source, target, evidence);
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
