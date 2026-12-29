import 'package:archway/src/cli/response_version.g.dart';

import '../../../tool/validation/json_values.dart'
    show compareUnicode, sameJson;

import 'dart:convert';

import 'validation.dart' show require, graphRelation;

/// Authored canonical endpoint; named endpoints are terminal, never local files.
typedef ReachabilityEndpoint = ({String? path, String? key, String? uri});

/// One independently authored wire occurrence and its non-public proof key.
class ReachabilityFact {
  const ReachabilityFact(
    this.wire, {
    this.provedKey,
    this.branch = 0,
    this.sourceOwner,
    this.targetOwner,
  });
  final Map<String, Object?> wire;
  final String? provedKey;
  final int? branch;
  final String? sourceOwner;
  final String? targetOwner;
}

class ReachabilityException {
  const ReachabilityException(this.source, this.target, this.pointer);
  final ReachabilityEndpoint source;
  final ReachabilityEndpoint target;
  final String pointer;
}

/// Selector membership is authored independently, without a production matcher.
class ReachabilityRule {
  const ReachabilityRule({
    required this.id,
    required this.pointer,
    required this.sources,
    required this.targets,
    this.exceptions = const [],
  });
  final String id;
  final String pointer;
  final Set<ReachabilityEndpoint> sources;
  final Set<ReachabilityEndpoint> targets;
  final List<ReachabilityException> exceptions;
}

class ReachabilityInventory {
  const ReachabilityInventory({
    required this.facts,
    required this.rules,
    required this.complete,
  });
  final List<ReachabilityFact> facts;
  final List<ReachabilityRule> rules;
  final bool complete;
}

/// Standalone finite reachability judgment; does not certify compiler or replay truth.
// The conformance entrypoint keeps input admission and both diagnostic judgments together for an auditable independent boundary.
// ignore: halstead-volume
void verifyReachability(
  Map<String, Object?> result,
  ReachabilityInventory inventory,
) {
  require(result['command'] == 'check', 'reachability requires a check result');
  final payload = result['payload'] as Map<String, Object?>;
  final facts = payload['facts'] as Map<String, Object?>;
  _verifyMultiset(
    inventory.facts.map((fact) => fact.wire).toList(),
    (facts['edges'] as List<Object?>).cast<Map<String, Object?>>(),
    'reachability inventory differs from independently authored facts',
  );
  _verifyState(result, inventory.complete);
  final pairs = _pairs(
    inventory.facts,
    extended: result['schema_version'] == extendedResponseSchemaVersion,
  );
  final expected = <Map<String, Object?>>[];
  for (final rule in inventory.rules) {
    final chain = _shortestProof(rule, pairs);
    if (chain != null) expected.add(_finding(rule, chain, pairs));
  }
  _verifyChannels(result, payload);
  _verifyMultiset(
    _unusedWarnings(inventory, pairs),
    (payload['warnings'] as List<Object?>)
        .cast<Map<String, Object?>>()
        .where(isReachabilityDiagnostic)
        .toList(),
    'reachability warning differs from independent inventory',
  );
  _verifyMultiset(
    expected,
    (payload['violations'] as List<Object?>)
        .cast<Map<String, Object?>>()
        .where(isReachabilityDiagnostic)
        .toList(),
    'reachability proof differs from independent inventory',
  );
}

void _verifyChannels(
  Map<String, Object?> result,
  Map<String, Object?> payload,
) {
  for (final channel in [
    'diagnostics',
    'warnings',
    'violations',
    'unknowns',
    'tool_errors',
  ]) {
    final rows =
        (channel == 'diagnostics' ? result : payload)[channel] as List<Object?>;
    for (final row in rows.cast<Map<String, Object?>>()) {
      if (!isReachabilityDiagnostic(row)) continue;
      require(
        channel == (row['code'] == _forbidden ? 'violations' : 'warnings'),
        'reachability diagnostic in wrong channel',
      );
    }
  }
}

void _verifyMultiset(
  List<Map<String, Object?>> expected,
  List<Map<String, Object?>> actual,
  String message,
) {
  final remaining = [...expected];
  for (final row in actual) {
    final index = remaining.indexWhere((value) => sameJson(value, row));
    require(index >= 0, message);
    remaining.removeAt(index);
  }
  require(remaining.isEmpty, message);
}

const _forbidden = 'REACHABILITY_FORBIDDEN';
const _unused = 'REACHABILITY_EXCEPTION_UNUSED';
typedef _Pair = (ReachabilityEndpoint, ReachabilityEndpoint);

bool isReachabilityDiagnostic(Map<String, Object?> diagnostic) =>
    const {_forbidden, _unused}.contains(diagnostic['code']);

ReachabilityEndpoint _local(String path) => (path: path, key: null, uri: null);

Map<_Pair, Map<String, Object?>> _pairs(
  List<ReachabilityFact> facts, {
  required bool extended,
}) {
  final pairs = <_Pair, Map<String, Object?>>{};
  for (final fact in facts) {
    final edge = {...fact.wire, 'branch': fact.branch};
    if (!graphRelation(edge['kind'], extended: extended)) continue;
    final resolution = edge['resolution'] as Map<String, Object?>;
    final target = _target(resolution, fact.provedKey);
    if (target == null) continue;
    _verifyAttribution(edge);
    final pair = (_local(edge['source'] as String), target);
    final previous = pairs[pair];
    if (previous == null || _compareEvidence(edge, previous) < 0) {
      pairs[pair] = {...edge, 'dependency': _factDependency(fact, target)};
    }
  }
  return pairs;
}

Map<String, Object?> _factDependency(
  ReachabilityFact fact,
  ReachabilityEndpoint target,
) => {
  'source': fact.wire['source'],
  'target': target.path ?? target.key,
  'source_module_id': fact.sourceOwner,
  'target_module_id': fact.targetOwner,
  'kind': fact.wire['kind'],
  'branch': fact.wire['kind'] == 'part' ? null : fact.branch,
};

ReachabilityEndpoint? _target(Map<String, Object?> resolution, String? key) {
  if (resolution['kind'] == 'local') {
    final path = resolution['path'] as String?;
    return path == null ? null : _local(path);
  }
  if (['external', 'builtin'].contains(resolution['kind']) && key != null) {
    return (path: null, key: key, uri: resolution['identity'] as String);
  }
  return null;
}

// Enumerate simple prefixes plus one final edge, including positive returns.
// This finite exhaustive model deliberately does not implement production BFS.
List<ReachabilityEndpoint>? _shortestProof(
  ReachabilityRule rule,
  Map<_Pair, Map<String, Object?>> pairs,
) {
  List<ReachabilityEndpoint>? best;
  void visit(List<ReachabilityEndpoint> prefix) {
    for (final pair in pairs.keys) {
      if (pair.$1 != prefix.last ||
          rule.exceptions.any(
            (exception) =>
                exception.source == pair.$1 && exception.target == pair.$2,
          )) {
        continue;
      }
      final chain = [...prefix, pair.$2];
      final current = best;
      if (rule.targets.contains(pair.$2) &&
          (current == null || _compareChains(chain, current) < 0)) {
        best = chain;
      }
      if (!prefix.contains(pair.$2)) visit(chain);
    }
  }

  for (final source in rule.sources) {
    visit([source]);
  }
  return best;
}

int _compareChains(List<ReachabilityEndpoint> a, List<ReachabilityEndpoint> b) {
  final length = a.length.compareTo(b.length);
  if (length != 0) return length;
  for (var i = a.length - 1; i >= 0; i--) {
    final compared = _compareEndpoints(a[i], b[i]);
    if (compared != 0) return compared;
  }
  return 0;
}

int _compareEndpoints(ReachabilityEndpoint a, ReachabilityEndpoint b) {
  final left = a.path, right = b.path;
  if (left != null && right != null) return compareUnicode(left, right);
  if (left != null) return -1;
  if (right != null) return 1;
  final key = compareUnicode(a.key as String, b.key as String);
  return key == 0 ? compareUnicode(a.uri as String, b.uri as String) : key;
}

int _compareEvidence(Map<String, Object?> a, Map<String, Object?> b) {
  final source = compareUnicode(a['source'] as String, b['source'] as String);
  if (source != 0) return source;
  for (var i = 0; i < 4; i++) {
    final compared = _coordinates(a)[i].compareTo(_coordinates(b)[i]);
    if (compared != 0) return compared;
  }
  for (final key in ['project_id', 'context_id']) {
    final compared = compareUnicode(a[key] as String, b[key] as String);
    if (compared != 0) return compared;
  }
  return (a['branch'] as int? ?? 0).compareTo(b['branch'] as int? ?? 0);
}

List<num> _coordinates(Map<String, Object?> edge) {
  final range = edge['source_range'] as Map<String, Object?>;
  return [
    for (final endpoint in ['start', 'end'])
      for (final axis in ['line', 'column'])
        (range[endpoint] as Map<String, Object?>)[axis] as num,
  ];
}

String _vertex(ReachabilityEndpoint endpoint) => endpoint.path != null
    ? jsonEncode(endpoint.path)
    : 'dependency(${jsonEncode(endpoint.key)}, ${jsonEncode(endpoint.uri)})';

String _location(Map<String, Object?> edge) {
  final c = _coordinates(edge);
  return '${jsonEncode(edge['source'])}:${c[0]}:${c[1]}-${c[2]}:${c[3]} '
      '(project ${jsonEncode(edge['project_id'])}, context ${jsonEncode(edge['context_id'])})';
}

Map<String, Object?> _finding(
  ReachabilityRule rule,
  List<ReachabilityEndpoint> chain,
  Map<_Pair, Map<String, Object?>> pairs,
) {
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
    'code': _forbidden,
    'recovery_hints': <String>[],
    'severity': 'error',
    'message':
        'Forbidden reachability rule ${jsonEncode(rule.id)}: ${chain.map(_vertex).join(' → ')}. Edges: ${evidence.map(_location).join('; ')}.',
    'rule_pointer': rule.pointer,
    'path': first['source'],
    'source_range': first['source_range'],
    'project_id': first['project_id'],
  };
}

Map<String, Object?> _warning(
  ReachabilityRule rule,
  ReachabilityException exception,
) => {
  'code': _unused,
  'recovery_hints': <String>[],
  'severity': 'warning',
  'message':
      'Unused reachability exception for rule ${jsonEncode(rule.id)}: ${_vertex(exception.source)} → ${_vertex(exception.target)}.',
  'rule_pointer': exception.pointer,
  'path': null,
  'source_range': null,
  'project_id': null,
};

void _verifyAttribution(Map<String, Object?> edge) {
  for (final key in ['source', 'project_id', 'context_id']) {
    final value = edge[key];
    require(
      value is String && value.isNotEmpty,
      'reachability requires original attribution',
    );
  }
  final range = edge['source_range'];
  require(
    range is Map<String, Object?> && range['path'] == edge['source'],
    'reachability requires original source range',
  );
  final span = range as Map<String, Object?>;
  for (final endpoint in ['start', 'end']) {
    _verifyPosition(span[endpoint]);
  }
  final coordinates = _coordinates(edge);
  require(
    coordinates[0] < coordinates[2] ||
        (coordinates[0] == coordinates[2] && coordinates[1] < coordinates[3]),
    'reachability requires positive original span',
  );
}

void _verifyState(Map<String, Object?> result, bool complete) {
  final payload = result['payload'] as Map<String, Object?>;
  require(
    [
      responseSchemaVersion,
      extendedResponseSchemaVersion,
    ].contains(result['schema_version']),
    'reachability requires the current response schema',
  );
  require(
    payload['analysis_complete'] == complete,
    'reachability completeness differs from authored inventory',
  );
  if (complete) {
    final hasViolations = (payload['violations'] as List<Object?>).isNotEmpty;
    require(
      result['status'] == (hasViolations ? 'negative' : 'ok') &&
          result['exit_code'] == (hasViolations ? 1 : 0),
      'complete reachability requires complete result status',
    );
  } else {
    require(
      result['status'] == 'incomplete' && result['exit_code'] == 2,
      'partial reachability requires incomplete status',
    );
  }
}

List<Map<String, Object?>> _unusedWarnings(
  ReachabilityInventory inventory,
  Map<_Pair, Map<String, Object?>> pairs,
) {
  final warnings = <Map<String, Object?>>[];
  if (inventory.complete) {
    for (final rule in inventory.rules) {
      final seen = <_Pair>{};
      for (final exception in rule.exceptions) {
        final pair = (exception.source, exception.target);
        if (seen.add(pair) && !pairs.containsKey(pair)) {
          warnings.add(_warning(rule, exception));
        }
      }
    }
  }
  return warnings;
}

void _verifyPosition(Object? position) {
  require(
    position is Map<String, Object?>,
    'reachability requires numeric span',
  );
  for (final axis in ['line', 'column']) {
    final coordinate = (position as Map<String, Object?>)[axis];
    require(
      coordinate is num && coordinate.isFinite && coordinate >= 1,
      'reachability requires numeric span',
    );
  }
}
