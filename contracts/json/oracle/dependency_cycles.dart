import 'dart:convert';

import '../../../tool/validation/json_values.dart'
    show compareUnicode, sameJson;
import 'policy.dart' show ownership;
import 'edges.dart' show finiteDependency;
import 'validation.dart' show require, graphRelation;

const _moduleCycleCode = 'MODULE_DEPENDENCY_CYCLE';
const _fileCycleCode = 'INTRA_MODULE_FILE_CYCLE';

bool isCodeCycleDiagnostic(Map<String, Object?> diagnostic) =>
    const {_moduleCycleCode, _fileCycleCode}.contains(diagnostic['code']);

/// Independent finite model: all-pairs distances, never the production solver.
List<Map<String, Object?>> codeCycleDiagnostics(
  Map<String, Object?> policy,
  List<Map<String, Object?>> edges,
) => [
  ..._graphDiagnostics(_pairs(policy, edges, files: false), files: false),
  if (policy['intra_module_file_cycles'] == true)
    ..._graphDiagnostics(_pairs(policy, edges, files: true), files: true),
];

// Keep mutual reachability, canonical component selection and witness extraction
// together so the finite model has one visible derivation from its matrix.
// ignore: halstead-volume
List<Map<String, Object?>> _graphDiagnostics(
  Map<(String, String), Map<String, Object?>> pairs, {
  required bool files,
}) {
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
    diagnostics.add(_cycleDiagnostic(chain, pairs, files: files));
  }
  return diagnostics;
}

Map<String, Object?> _cycleDiagnostic(
  List<String> chain,
  Map<(String, String), Map<String, Object?>> pairs, {
  required bool files,
}) {
  final evidence = [
    for (var i = 1; i < chain.length; i++) pairs[(chain[i - 1], chain[i])]!,
  ];
  final first = evidence.first;
  return {
    'witness': [
      for (final edge in evidence)
        {
          'dependency': edge['dependency'],
          'project_id': edge['project_id'],
          'context_id': edge['context_id'],
          'source_range': edge['source_range'],
        },
    ],
    'code': files ? _fileCycleCode : _moduleCycleCode,
    'severity': 'error',
    'message':
        "${files ? 'Intra-module file cycle' : 'Module dependency cycle'}: ${(files ? chain.map(jsonEncode) : chain).join(' → ')}. Edges: ${evidence.map(_edgeSpan).join('; ')}.",
    'rule_pointer': files ? '/intra_module_file_cycles' : null,
    'path': first['source'],
    'source_range': first['source_range'],
    'project_id': first['project_id'],
  };
}

// Both finite pair domains use one admission over original facts. Separating
// these predicates would duplicate ownership and forward-kind qualification.
// ignore: halstead-volume, cyclomatic-complexity
Map<(String, String), Map<String, Object?>> _pairs(
  Map<String, Object?> policy,
  List<Map<String, Object?>> edges, {
  required bool files,
}) {
  final pairs = <(String, String), Map<String, Object?>>{};
  for (final edge in edges) {
    final resolution = edge['resolution'] as Map<String, Object?>;
    if (resolution['kind'] != 'local' ||
        resolution['path'] is! String ||
        !graphRelation(edge['kind'], extended: policy['version'] == 5)) {
      continue;
    }
    final source = ownership(policy, edge['source'] as String).$1;
    final target = ownership(policy, resolution['path'] as String).$1;
    if (source == null ||
        target == null ||
        (files ? source != target : source == target)) {
      continue;
    }
    final sourcePath = edge['source'] as String;
    final targetPath = resolution['path'] as String;
    if (files && sourcePath == targetPath) continue;
    final pair = files ? (sourcePath, targetPath) : (source, target);
    final previous = pairs[pair];
    if (previous == null || _compareEvidence(edge, previous) < 0) {
      pairs[pair] = {...edge, 'dependency': finiteDependency(policy, edge)};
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

// A single ranking preserves source, numeric range, supplier and lexical arm precedence.
// ignore: halstead-volume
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
  return (left['branch'] as int? ?? 0).compareTo(right['branch'] as int? ?? 0);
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
        'witness',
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
  final remaining = [
    for (final edge in expected)
      {
        for (final entry in edge.entries)
          if (entry.key != 'branch') entry.key: entry.value,
      },
  ];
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
