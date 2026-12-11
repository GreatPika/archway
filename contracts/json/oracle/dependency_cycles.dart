import 'dart:convert';

import '../../../tool/validation/json_values.dart'
    show compareUnicode, sameJson;
import 'policy.dart' show ownership;
import 'validation.dart' show require;

/// Independent finite model: all-pairs distances, never the production solver.
// Keep mutual reachability, canonical component selection and witness extraction
// together so the finite model has one visible derivation from its matrix.
// ignore: halstead-volume
List<Map<String, Object?>> moduleCycleDiagnostics(
  Map<String, Object?> policy,
  List<Map<String, Object?>> edges,
) {
  final pairs = _modulePairs(policy, edges);
  final vertices = {
    for (final pair in pairs.keys) ...[pair.$1, pair.$2],
  }.toList()..sort(compareUnicode);
  final distances = _shortestDistances(vertices, pairs.keys);
  final remaining = vertices.toSet();
  final diagnostics = <Map<String, Object?>>[];
  for (final start in vertices) {
    if (!remaining.remove(start)) continue;
    final component = vertices
        .where(
          (other) =>
              distances[(start, other)] != null &&
              distances[(other, start)] != null,
        )
        .toList();
    remaining.removeAll(component);
    if (component.length < 2) continue;
    final successor = component.firstWhere(
      (other) => pairs.containsKey((start, other)),
    );
    final chain = [
      start,
      ..._returnPath(
        successor,
        start,
        component,
        pairs.keys.toSet(),
        distances,
      ),
    ];
    diagnostics.add(_cycleDiagnostic(chain, pairs));
  }
  return diagnostics;
}

Map<String, Object?> _cycleDiagnostic(
  List<String> chain,
  Map<(String, String), Map<String, Object?>> pairs,
) {
  final evidence = [
    for (var i = 1; i < chain.length; i++) pairs[(chain[i - 1], chain[i])]!,
  ];
  final first = evidence.first;
  return {
    'code': 'MODULE_DEPENDENCY_CYCLE',
    'severity': 'error',
    'message':
        'Module dependency cycle: ${chain.join(' → ')}. Edges: ${evidence.map(_edgeSpan).join('; ')}.',
    'rule_pointer': null,
    'path': first['source'],
    'source_range': first['source_range'],
    'project_id': first['project_id'],
  };
}

Map<(String, String), Map<String, Object?>> _modulePairs(
  Map<String, Object?> policy,
  List<Map<String, Object?>> edges,
) {
  final pairs = <(String, String), Map<String, Object?>>{};
  for (final edge in edges) {
    final resolution = edge['resolution'] as Map<String, Object?>;
    if (resolution['kind'] != 'local' ||
        resolution['path'] is! String ||
        !['import', 'export', 'part'].contains(edge['kind'])) {
      continue;
    }
    final source = ownership(policy, edge['source'] as String).$1;
    final target = ownership(policy, resolution['path'] as String).$1;
    if (source == null || target == null || source == target) continue;
    final pair = (source, target);
    final previous = pairs[pair];
    if (previous == null || _compareEvidence(edge, previous) < 0) {
      pairs[pair] = edge;
    }
  }
  return pairs;
}

Map<(String, String), int> _shortestDistances(
  List<String> vertices,
  Iterable<(String, String)> pairs,
) {
  final distances = {
    for (final vertex in vertices) (vertex, vertex): 0,
    for (final pair in pairs) pair: 1,
  };
  for (final middle in vertices) {
    for (final source in vertices) {
      for (final target in vertices) {
        final left = distances[(source, middle)];
        final right = distances[(middle, target)];
        if (left == null || right == null) continue;
        final length = left + right;
        final previous = distances[(source, target)];
        if (previous == null || length < previous) {
          distances[(source, target)] = length;
        }
      }
    }
  }
  return distances;
}

// Endpoints, component membership, direct pairs and independently computed
// distances are distinct inputs to this finite reconstruction.
// ignore: number-of-parameters
List<String> _returnPath(
  String source,
  String target,
  List<String> component,
  Set<(String, String)> pairs,
  Map<(String, String), int> distances,
) {
  final reversed = [target];
  var current = target;
  while (current != source) {
    final preceding = distances[(source, current)]! - 1;
    current = component.firstWhere(
      (candidate) =>
          distances[(source, candidate)] == preceding &&
          pairs.contains((candidate, current)),
    );
    reversed.add(current);
  }
  return reversed.reversed.toList();
}

int _compareEvidence(Map<String, Object?> left, Map<String, Object?> right) {
  final source = compareUnicode(
    left['source'] as String,
    right['source'] as String,
  );
  if (source != 0) return source;
  final a = left['source_range'] as Map<String, Object?>;
  final b = right['source_range'] as Map<String, Object?>;
  for (final endpoint in ['start', 'end']) {
    final x = a[endpoint] as Map<String, Object?>;
    final y = b[endpoint] as Map<String, Object?>;
    for (final coordinate in ['line', 'column']) {
      final compared = (x[coordinate] as num).compareTo(y[coordinate] as num);
      if (compared != 0) return compared;
    }
  }
  for (final key in ['project_id', 'context_id']) {
    final compared = compareUnicode(left[key] as String, right[key] as String);
    if (compared != 0) return compared;
  }
  return 0;
}

String _edgeSpan(Map<String, Object?> edge) {
  final range = edge['source_range'] as Map<String, Object?>;
  final start = range['start'] as Map<String, Object?>;
  final end = range['end'] as Map<String, Object?>;
  return '${jsonEncode(edge['source'])}:${_positionText(start)}-${_positionText(end)}';
}

String _positionText(Map<String, Object?> position) =>
    '${BigInt.from(position['line'] as num)}:${BigInt.from(position['column'] as num)}';

void verifyCycleDiagnostics(
  List<Map<String, Object?>> expected,
  List<Map<String, Object?>> actual,
) {
  final remaining = [...expected];
  for (final diagnostic in actual) {
    final projected = {
      for (final key in [
        'code',
        'severity',
        'message',
        'rule_pointer',
        'path',
        'source_range',
        'project_id',
      ])
        key: diagnostic[key],
    };
    final index = remaining.indexWhere((value) => sameJson(value, projected));
    require(
      index >= 0,
      'module cycle diagnostic evidence differs from independent facts',
    );
    remaining.removeAt(index);
  }
  require(
    remaining.isEmpty,
    'module cycle diagnostic evidence differs from independent facts',
  );
}

/// Exact deep multiset equality pins even non-witness and parallel facts.
void verifyCycleInventory(
  List<Map<String, Object?>> expected,
  List<Map<String, Object?>> actual,
) {
  final remaining = [...expected];
  for (final edge in actual) {
    final index = remaining.indexWhere((value) => sameJson(value, edge));
    require(
      index >= 0,
      'cycle fact inventory differs from independently supplied facts',
    );
    remaining.removeAt(index);
  }
  require(
    remaining.isEmpty,
    'cycle fact inventory differs from independently supplied facts',
  );
}
