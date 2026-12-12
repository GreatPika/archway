import 'dart:convert';

import '../plan/dependency_cycles.dart';
import 'code_file_dependencies.dart';
import 'project_evidence.dart';
import 'report.dart';

/// Terminal, invocation-local projections of qualified directed code facts.
class CodeDependencyCycles {
  final _modules = <String, Map<String, CodeDependencyEvidence>>{};
  final CodeFileDependencies? _files;

  CodeDependencyCycles({bool intraModuleFileCycles = false})
    : _files = intraModuleFileCycles ? CodeFileDependencies() : null;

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
      retainCodeDependencyPair(_modules, source, target, candidate);
    } else if (_files case final files?) {
      final path = (fact.target as DirectLocalTarget).path;
      if (path != null && fact.source != path) {
        files.add(fact.source, path, candidate);
      }
    }
  }

  Iterable<Map<String, Object?>> diagnostics() sync* {
    yield* _diagnostics(_modules, files: false);
    if (_files case final files?) yield* _diagnostics(files.pairs, files: true);
  }
}

// Keep the real closed chain, selected original evidence and structured anchor
// in one publication operation; splitting this renderer hides their alignment.
// ignore: halstead-volume
Iterable<Map<String, Object?>> _diagnostics(
  Map<String, Map<String, CodeDependencyEvidence>> graph, {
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
