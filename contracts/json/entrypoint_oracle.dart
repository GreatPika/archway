import '../../tool/validation/json_values.dart';
import '../compatibility/lexical_reference.dart';

/// Finite policy-only specification; no filesystem or compiler execution.
// Exclusion, scope, and owner precedence are one finite policy classification decision.
// ignore: halstead-volume
(String?, String) ownership(Map<String, Object?> policy, String raw) {
  final path = normalize(raw);
  if ((policy['exclude'] as List<Object?>).any(
    (x) => matches(normalize(x), path),
  )) {
    return (null, 'excluded');
  }
  if (!(policy['scope'] as List<Object?>).any(
    (x) => matches(normalize(x), path),
  )) {
    return (null, 'outside_scope');
  }
  final owners = [
    for (final node
        in (policy['nodes'] as List<Object?>).cast<Map<String, Object?>>())
      if ((node['owns'] as List<Object?>).any(
        (x) => matches(normalize(x), path),
      ))
        node['id'] as String,
  ];
  _require(
    owners.length <= 1,
    'overlapping owners require prior policy rejection',
  );
  return owners.isEmpty ? (null, 'unowned') : (owners.single, 'owned');
}

// Path and ID queries share one ordered finite permission decision and its ownership prerequisites.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
(String, String, String?) decide(
  Map<String, Object?> policy,
  String source,
  String target, {
  String mode = 'paths',
}) {
  final nodes = {
    for (final node
        in (policy['nodes'] as List<Object?>).cast<Map<String, Object?>>())
      node['id'] as String: node,
  };
  String? a, b;
  if (mode == 'ids') {
    _require(
      nodes.containsKey(source) && nodes.containsKey(target),
      'UNKNOWN_NODE_ID',
    );
    a = source;
    b = target;
  } else {
    _require(
      [source, target].every(
        (value) =>
            !['.', '..'].contains(value.replaceAll(r'\', '/').split('/').last),
      ),
      'USAGE_ERROR',
    );
    source = normalize(source);
    target = normalize(target);
    _require(!source.endsWith('/') && !target.endsWith('/'), 'USAGE_ERROR');
    a = ownership(policy, source).$1;
    b = ownership(policy, target).$1;
    if (a == null || b == null) {
      return ('undetermined', 'ownership_unknown', null);
    }
  }
  if (a == b) return ('allowed', 'same_owner', null);
  if (!((nodes[a] as Map<String, Object?>)['allows'] as List<Object?>).contains(
    b,
  )) {
    return (
      'denied',
      'not_allowed',
      '/nodes/${nodes.keys.toList().indexOf(a)}/allows',
    );
  }
  if (mode == 'paths' &&
      !((nodes[b] as Map<String, Object?>)['public'] as List<Object?>)
          .map(normalize)
          .contains(target)) {
    return (
      'denied',
      'target_not_public',
      '/nodes/${nodes.keys.toList().indexOf(b)}/public',
    );
  }
  return ('allowed', 'declared_allow', null);
}

void _require(bool valid, String message) {
  if (!valid) throw FormatException(message);
}

// The oracle validates each public path with its exact node/index diagnostic pointer.
// ignore: halstead-volume
void validatePublic(Map<String, Object?> policy) {
  final nodes = (policy['nodes'] as List<Object?>).cast<Map<String, Object?>>();
  for (var i = 0; i < nodes.length; i++) {
    final node = nodes[i];
    _require(
      node.containsKey('public'),
      'POLICY_SCHEMA_INVALID: /nodes/$i/public',
    );
    final public = node['public'] as List<Object?>;
    for (var j = 0; j < public.length; j++) {
      final pointer = '/nodes/$i/public/$j';
      final raw = public[j];
      late String path;
      try {
        path = normalize(raw);
      } on FormatException catch (_, stackTrace) {
        Error.throwWithStackTrace(
          FormatException('POLICY_PATH_INVALID: $pointer'),
          stackTrace,
        );
      }
      _require(
        !path.endsWith('/') &&
            ![
              '.',
              '..',
            ].contains((raw as String).replaceAll(r'\', '/').split('/').last),
        'PUBLIC_PATH_NOT_FILE: $pointer',
      );
      final (owner, state) = ownership(policy, path);
      _require(state != 'excluded', 'PUBLIC_PATH_EXCLUDED: $pointer');
      _require(state != 'outside_scope', 'PUBLIC_PATH_OUTSIDE_SCOPE: $pointer');
      _require(owner == node['id'], 'PUBLIC_PATH_NOT_OWNED: $pointer');
    }
  }
}

String? edgeViolation(Map<String, Object?> policy, Map<String, Object?> edge) =>
    _edgeDecision(policy, edge).$1;

(String?, String?) _edgeDecision(
  Map<String, Object?> policy,
  Map<String, Object?> edge,
) {
  // Only a resolved, known local edge is eligible for a boundary decision.
  final resolution = edge['resolution'] as Map<String, Object?>;
  if (resolution['kind'] != 'local') return (null, null);
  final target = resolution['path'] as String?;
  if (target == null) return ('LOCAL_TARGET_OUTSIDE_SCOPE', null);
  final (_, state) = ownership(policy, target);
  if (state != 'owned') {
    return (
      {
        'excluded': 'LOCAL_TARGET_EXCLUDED',
        'outside_scope': 'LOCAL_TARGET_OUTSIDE_SCOPE',
        'unowned': 'LOCAL_TARGET_UNOWNED',
      }[state],
      null,
    );
  }
  // SOURCE_UNOWNED is a separate file diagnostic, not duplicated per edge.
  if (ownership(policy, edge['source'] as String).$1 == null) {
    return (null, null);
  }
  final (_, reason, pointer) = decide(policy, edge['source'] as String, target);
  return (
    {
      'not_allowed': 'DEPENDENCY_NOT_ALLOWED',
      'target_not_public': 'TARGET_NOT_PUBLIC',
    }[reason],
    pointer,
  );
}

void verifyLinked(Map<String, Object?> result, Map<String, Object?> policy) {
  validatePublic(policy);
  final payload = result['payload'] as Map<String, Object?>;
  if (result['command'] == 'allows') {
    _verifyAllowsDecision(payload, policy, result['schema_version'] as num);
    if (payload['mode'] == 'paths') _verifyEndpointOwnership(payload, policy);
  }
  if (result['schema_version'] == 2 && result['command'] == 'node') {
    final node = payload['node'] as Map<String, Object?>?;
    if (node != null) {
      _require(
        node['parent_id'] == null &&
            (node['ancestor_ids'] as List<Object?>).isEmpty,
        'node ancestry differs from linked policy',
      );
    }
  }
  if (result['command'] == 'check') _verifyCheckDiagnostics(payload, policy);
}

void _verifyAllowsDecision(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
  num version,
) {
  final mode = payload['mode'] as String;
  final (source, target) = mode == 'ids'
      ? (payload['from_id'] as String, payload['to_id'] as String)
      : (
          (payload['from'] as Map<String, Object?>)['path'] as String,
          (payload['to'] as Map<String, Object?>)['path'] as String,
        );
  final expected = decide(policy, source, target, mode: mode);
  _require(
    (payload['policy_decision'], payload['reason']) ==
        (expected.$1, expected.$2),
    'decision differs from linked policy',
  );
  if (version == 2) {
    _require(
      payload['rule_pointer'] == expected.$3,
      'rule pointer differs from linked policy',
    );
  }
}

void _verifyEndpointOwnership(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
) {
  for (final side in ['from', 'to']) {
    final endpoint = payload[side] as Map<String, Object?>;
    _require(
      (endpoint['owner_id'], endpoint['ownership']) ==
          ownership(policy, endpoint['path'] as String),
      'ownership differs from linked policy',
    );
  }
}

void _verifyCheckDiagnostics(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
) {
  final facts = payload['facts'] as Map<String, Object?>;
  final edges = (facts['edges'] as List<Object?>).cast<Map<String, Object?>>();
  // This finite fixture oracle covers owned sources only. File-level discovery
  // and compiler diagnostics are outside this linked-fixture comparison.
  _require(
    edges.every(
      (edge) => ownership(policy, edge['source'] as String).$1 != null,
    ),
    'linked fixture requires owned sources',
  );
  final expected = _edgeDiagnostics(policy, edges);
  final actual = [
    for (final diagnostic
        in (payload['violations'] as List<Object?>)
            .cast<Map<String, Object?>>())
      [
        diagnostic['code'],
        diagnostic['rule_pointer'],
        diagnostic['path'],
        diagnostic['source_range'],
        diagnostic['project_id'],
      ],
  ];
  _compareDiagnosticMultisets(expected, actual);
}

List<List<Object?>> _edgeDiagnostics(
  Map<String, Object?> policy,
  List<Map<String, Object?>> edges,
) {
  final expected = <List<Object?>>[];
  for (final edge in edges) {
    final (code, pointer) = _edgeDecision(policy, edge);
    if (code == null) continue;
    expected.add([
      code,
      pointer,
      edge['source'],
      edge['source_range'],
      edge['project_id'],
    ]);
  }
  return expected;
}

void _compareDiagnosticMultisets(
  List<List<Object?>> expected,
  List<List<Object?>> actual,
) {
  // Compare multisets, retaining duplicate diagnostics as evidence mismatches.
  final remaining = [...expected];
  for (final diagnostic in actual) {
    final index = remaining.indexWhere((value) => sameJson(value, diagnostic));
    _require(
      index >= 0,
      'diagnostic evidence differs from linked resolved-edge policy',
    );
    remaining.removeAt(index);
  }
  _require(
    remaining.isEmpty,
    'diagnostic evidence differs from linked resolved-edge policy',
  );
}
