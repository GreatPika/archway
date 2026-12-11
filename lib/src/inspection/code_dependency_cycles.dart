import 'dart:convert';

import '../plan/dependency_cycles.dart';
import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'report.dart';

typedef _Edge = ({DirectDependencyFact fact, String project});

/// Terminal, invocation-local projections of qualified directed code facts.
class CodeDependencyCycles {
  final _modules = <String, Map<String, _Edge>>{};
  final Map<String, Map<String, _Edge>>? _files;

  CodeDependencyCycles({bool intraModuleFileCycles = false})
    : _files = intraModuleFileCycles ? {} : null;

  void add(
    String? source,
    String? target,
    DirectDependencyFact fact,
    String project,
  ) {
    if (source == null ||
        target == null ||
        fact.kind == DirectDirectiveKind.partOf) {
      return;
    }
    final candidate = (fact: fact, project: project);
    if (source != target) {
      _retainPair(_modules, source, target, candidate);
    } else if (_files case final files?) {
      final path = (fact.target as DirectLocalTarget).path;
      if (path != null && fact.source != path) {
        _retainPair(files, fact.source, path, candidate);
      }
    }
  }

  Iterable<Map<String, Object?>> diagnostics() sync* {
    yield* _diagnostics(_modules, files: false);
    if (_files case final files?) yield* _diagnostics(files, files: true);
  }
}

void _retainPair(
  Map<String, Map<String, _Edge>> graph,
  String source,
  String target,
  _Edge candidate,
) {
  final outgoing = graph.putIfAbsent(source, () => {});
  graph.putIfAbsent(target, () => {});
  final previous = outgoing[target];
  if (previous == null || _compareEdges(candidate, previous) < 0) {
    outgoing[target] = candidate;
  }
}

// Keep the real closed chain, selected original evidence and structured anchor
// in one publication operation; splitting this renderer hides their alignment.
// ignore: halstead-volume
Iterable<Map<String, Object?>> _diagnostics(
  Map<String, Map<String, _Edge>> graph, {
  required bool files,
}) sync* {
  for (final cycle in findDependencyCycles(
    graph.keys,
    (source) => graph[source]!.keys,
  )) {
    final anchor = graph[cycle[0]]![cycle[1]]!;
    final locations = <String>[];
    for (var i = 0; i < cycle.length - 1; i++) {
      final fact = graph[cycle[i]]![cycle[i + 1]]!.fact;
      final span = fact.span;
      locations.add(
        '${jsonEncode(fact.source)}:'
        '${span.startLine}:${span.startColumn}-'
        '${span.endLine}:${span.endColumn}',
      );
    }
    final vertices = files ? cycle.map(jsonEncode) : cycle;
    yield inspectionDiagnostic(
      files ? 'INTRA_MODULE_FILE_CYCLE' : 'MODULE_DEPENDENCY_CYCLE',
      '${files ? 'Intra-module file cycle' : 'Module dependency cycle'}: ${vertices.join(' → ')}. '
      'Edges: ${locations.join('; ')}.',
      path: anchor.fact.source,
      pointer: files ? '/intra_module_file_cycles' : null,
      project: anchor.project,
      range: directRangeWire(anchor.fact.source, anchor.fact.span),
    );
  }
}

int _compareEdges(_Edge a, _Edge b) {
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
