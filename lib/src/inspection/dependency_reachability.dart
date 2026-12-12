import 'dart:convert';

import '../plan/reachability_rules.dart';
import '../plan/repository_path.dart';
import 'code_file_dependencies.dart';
import 'report.dart';
import 'project_evidence.dart';

/// Evaluate qualified local pairs synchronously, retaining one rule's scratch.
// Render the chain and its full attributed original evidence with the same
// first-edge anchor, preserving one aligned diagnostic publication operation.
// ignore: halstead-volume
Iterable<Map<String, Object?>> reachabilityDiagnostics(
  Iterable<ReachabilityRule> rules,
  CodeFileDependencies files,
) sync* {
  for (final rule in rules) {
    final chain = _shortest(rule, files);
    if (chain.isEmpty) continue;
    final anchor = chain.first;
    final vertices = [
      anchor.fact.source,
      for (final edge in chain)
        (edge.fact.target as DirectLocalTarget).path as String,
    ];
    final locations = [
      for (final edge in chain)
        '${jsonEncode(edge.fact.source)}:'
            '${edge.fact.span.startLine}:${edge.fact.span.startColumn}-'
            '${edge.fact.span.endLine}:${edge.fact.span.endColumn} '
            '(project ${jsonEncode(edge.project)}, context ${jsonEncode(edge.fact.contextId)})',
    ];
    yield inspectionDiagnostic(
      'REACHABILITY_FORBIDDEN',
      'Forbidden reachability rule ${jsonEncode(rule.id)}: ${vertices.map(jsonEncode).join(' → ')}. Edges: ${locations.join('; ')}.',
      pointer: rule.pointer,
      path: anchor.fact.source,
      project: anchor.project,
      range: directRangeWire(anchor.fact.source, anchor.fact.span),
    );
  }
}

class _Reached {
  final String path;
  final int depth;
  _Reached? predecessor;
  CodeDependencyEvidence? edge;
  bool? matchesTarget;

  _Reached(this.path, this.depth, {this.predecessor, this.edge});
}

// Finish each whole breadth-first layer before choosing its reverse-ranked
// proof; relaxation, positive returns and one reconstruction share this state.
// ignore: source-lines-of-code, cyclomatic-complexity, halstead-volume
List<CodeDependencyEvidence> _shortest(
  ReachabilityRule rule,
  CodeFileDependencies files,
) {
  final reached = <String, _Reached>{};
  var layer = <_Reached>[];
  for (final source in files.vertices) {
    if (rule.matchesSource(source)) {
      final visit = _Reached(source, 0);
      reached[source] = visit;
      layer.add(visit);
    }
  }
  var depth = 0;
  while (layer.isNotEmpty) {
    final next = <_Reached>[];
    ({String target, _Reached source, CodeDependencyEvidence edge})? winner;
    for (final source in layer) {
      for (final entry in files.outgoing(source.path)) {
        final target = entry.key;
        var visit = reached[target];
        if (visit == null) {
          visit = _Reached(
            target,
            depth + 1,
            predecessor: source,
            edge: entry.value,
          );
          reached[target] = visit;
          next.add(visit);
        } else if (visit.depth == depth + 1 &&
            comparePlanText(source.path, visit.predecessor?.path ?? '') < 0) {
          visit.predecessor = source;
          visit.edge = entry.value;
        }
        // A real final edge remains eligible even for an already visited source.
        visit.matchesTarget ??= rule.matchesTarget(target);
        if (visit.matchesTarget == true &&
            (winner == null ||
                comparePlanText(target, winner.target) < 0 ||
                (target == winner.target &&
                    comparePlanText(source.path, winner.source.path) < 0))) {
          winner = (target: target, source: source, edge: entry.value);
        }
      }
    }
    if (winner != null) {
      final reversed = [winner.edge];
      _Reached? cursor = winner.source;
      while (cursor != null) {
        if (cursor.edge case final edge?) reversed.add(edge);
        cursor = cursor.predecessor;
      }
      return reversed.reversed.toList();
    }
    layer = next;
    depth++;
  }
  return [];
}
