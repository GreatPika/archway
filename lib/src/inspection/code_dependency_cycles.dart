import 'dart:convert';

import '../plan/dependency_cycles.dart';
import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'report.dart';

typedef _Edge = ({DirectDependencyFact fact, String project});

/// Terminal, invocation-local projection of qualified directed module facts.
class CodeDependencyCycles {
  final _modules = <String, Map<String, _Edge>>{};

  void add(
    String? source,
    String? target,
    DirectDependencyFact fact,
    String project,
  ) {
    if (source == null ||
        target == null ||
        source == target ||
        fact.kind == DirectDirectiveKind.partOf) {
      return;
    }
    final outgoing = _modules.putIfAbsent(source, () => {});
    _modules.putIfAbsent(target, () => {});
    final candidate = (fact: fact, project: project);
    final previous = outgoing[target];
    if (previous == null || _compareEdges(candidate, previous) < 0) {
      outgoing[target] = candidate;
    }
  }

  // Keep the real closed chain, selected original evidence and structured anchor
  // in one publication operation; splitting this renderer hides their alignment.
  // ignore: halstead-volume
  Iterable<Map<String, Object?>> diagnostics() sync* {
    for (final cycle in findDependencyCycles(
      _modules.keys,
      (source) => _modules[source]!.keys,
    )) {
      final anchor = _modules[cycle[0]]![cycle[1]]!;
      final locations = <String>[];
      for (var i = 0; i < cycle.length - 1; i++) {
        final fact = _modules[cycle[i]]![cycle[i + 1]]!.fact;
        final span = fact.span;
        locations.add(
          '${jsonEncode(fact.source)}:'
          '${span.startLine}:${span.startColumn}-'
          '${span.endLine}:${span.endColumn}',
        );
      }
      yield inspectionDiagnostic(
        'MODULE_DEPENDENCY_CYCLE',
        'Module dependency cycle: ${cycle.join(' → ')}. '
            'Edges: ${locations.join('; ')}.',
        path: anchor.fact.source,
        project: anchor.project,
        range: directRangeWire(anchor.fact.source, anchor.fact.span),
      );
    }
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
