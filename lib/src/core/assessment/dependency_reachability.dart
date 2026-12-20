import 'dart:convert';

import '../plan/reachability_rules.dart';
import '../plan/repository_path.dart';
import 'code_file_dependencies.dart';
import 'report.dart';
import 'project_evidence.dart';

/// Compact absence candidate; only final Inspection completeness permits publication.
class UnmatchedReachabilityException {
  final String ruleId;
  final (String, Object) pair;
  final String pointer;

  const UnmatchedReachabilityException(this.ruleId, this.pair, this.pointer);

  Map<String, Object?> toDiagnostic() => inspectionDiagnostic(
    'REACHABILITY_EXCEPTION_UNUSED',
    'Unused reachability exception for rule ${jsonEncode(ruleId)}: ${jsonEncode(pair.$1)} → ${_endpointName(pair.$2)}.',
    severity: 'warning',
    pointer: pointer,
  );
}

/// Evaluate qualified local and terminal named pairs synchronously, retaining one rule's scratch.
// Render the chain and its full attributed original evidence with the same
// first-edge anchor, preserving one aligned diagnostic publication operation.
// Ownership and ancestry callbacks reuse their existing owners; a parameter
// carrier would hide these distinct inputs beside graph, rules and warning sink.
// ignore: halstead-volume, number-of-parameters
Iterable<Map<String, Object?>> reachabilityDiagnostics(
  Iterable<ReachabilityRule> rules,
  CodeFileDependencies files,
  List<UnmatchedReachabilityException> unmatched, {
  required String? Function(String) owner,
  required bool Function(String, String) inSubsystem,
}) sync* {
  for (final rule in rules) {
    for (final entry in [
      rule.ignoredEdges.entries,
      rule.ignoredNamedEdges.entries,
    ].expand((entries) => entries)) {
      if (!files.contains(entry.key.$1, entry.key.$2)) {
        unmatched.add(
          UnmatchedReachabilityException(rule.id, entry.key, entry.value),
        );
      }
    }
    final chain = _shortest(rule, files, owner, inSubsystem);
    if (chain.isEmpty) continue;
    final anchor = chain.first;
    final vertices = [
      jsonEncode(anchor.fact.source),
      for (final edge in chain)
        _endpointName(_targetEndpoint(edge.fact.target)),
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
      'Forbidden reachability rule ${jsonEncode(rule.id)}: ${vertices.join(' → ')}. Edges: ${locations.join('; ')}.',
      pointer: rule.pointer,
      path: anchor.fact.source,
      project: anchor.project,
      range: directRangeWire(anchor.fact.source, anchor.fact.span),
      witness: chain.map(codeDependencyWitness).toList(),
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
// One BFS owns layer ranking, exact masks and predecessor scratch; splitting
// its transitions would obscure positive-return and shortest-chain invariants.
// Keep terminal named candidates beside local visitation, without adding them to the frontier.
// ignore: source-lines-of-code, cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level
List<CodeDependencyEvidence> _shortest(
  ReachabilityRule rule,
  CodeFileDependencies files,
  String? Function(String) owner,
  bool Function(String, String) inSubsystem,
) {
  final reached = <String, _Reached>{};
  var layer = <_Reached>[];
  for (final source in files.vertices) {
    if (rule.matchesSource(
      source,
      owner: rule.usesOwnership ? owner(source) : null,
      inSubsystem: inSubsystem,
    )) {
      final visit = _Reached(source, 0);
      reached[source] = visit;
      layer.add(visit);
    }
  }
  var depth = 0;
  while (layer.isNotEmpty) {
    final next = <_Reached>[];
    ({Object target, _Reached source, CodeDependencyEvidence edge})? winner;
    for (final source in layer) {
      for (final entry in files.outgoing(source.path)) {
        final target = entry.key;
        if (rule.ignoredEdges.containsKey((source.path, target))) continue;
        final bool matches;
        if (target is String) {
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
          visit.matchesTarget ??= rule.matchesTarget(
            target,
            owner: rule.usesOwnership ? owner(target) : null,
            inSubsystem: inSubsystem,
          );
          matches = visit.matchesTarget == true;
        } else {
          final named = target as NamedDependencyEndpoint;
          if (rule.ignoredNamedEdges.containsKey((source.path, named))) {
            continue;
          }
          matches = rule.matchesDependency(named.dependency);
        }
        if (matches &&
            (winner == null ||
                _compareEndpoints(target, winner.target) < 0 ||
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

Object _targetEndpoint(DirectTarget target) => switch (target) {
  DirectNamedTarget() => (
    dependency: target.dependencyKey,
    uri: target.identity,
  ),
  DirectLocalTarget() => target.path as String,
  _ => throw StateError('Only qualified targets enter reachability.'),
};

String _endpointName(Object target) => switch (target) {
  NamedDependencyEndpoint() =>
    'dependency(${jsonEncode(target.dependency)}, ${jsonEncode(target.uri)})',
  _ => jsonEncode(target),
};

int _compareEndpoints(Object a, Object b) {
  if (a is String) return b is String ? comparePlanText(a, b) : -1;
  if (b is String) return 1;
  final left = a as NamedDependencyEndpoint;
  final right = b as NamedDependencyEndpoint;
  final key = comparePlanText(left.dependency, right.dependency);
  return key == 0 ? comparePlanText(left.uri, right.uri) : key;
}
