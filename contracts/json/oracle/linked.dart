import '../../../tool/validation/json_values.dart' show sameJson;
import 'declarations.dart' show declarationDiagnostics, requiredDiagnostics;
import 'dependency_cycles.dart'
    show
        codeCycleDiagnostics,
        isCodeCycleDiagnostic,
        verifyCycleDiagnostics,
        verifyCycleInventory;
import 'edges.dart'
    show expectedEdgeDiagnostics, indexNamedFiles, finiteDependency;
import 'policy.dart'
    show
        EntrypointRule,
        EntrypointRuleFailure,
        decide,
        decideNamed,
        forUseKind,
        ownership,
        validatePolicy;
import 'reachability.dart'
    show
        ReachabilityFact,
        ReachabilityInventory,
        isReachabilityDiagnostic,
        verifyReachability;
import 'validation.dart' show escapePointerSegment, require;

// Each independently supplied finite evidence role remains explicit at the shared
// command dispatch to avoid combining unrelated evidence inventories.
// ignore: number-of-parameters, halstead-volume
void verifyLinked(
  Map<String, Object?> result,
  Map<String, Object?> policy, {
  Map<String, String> namedKeys = const {},
  List<Map<String, Object?>> namedFiles = const [],
  List<Map<String, Object?>> declarations = const [],
  List<Map<String, Object?>> declarationScans = const [],
  List<Map<String, Object?>>? expectedCycleEdges,
  List<Map<String, Object?>>? operands,
  ReachabilityInventory? reachabilityInventory,
}) {
  validatePolicy(policy);
  final payload = result['payload'] as Map<String, Object?>;
  if (result['command'] == 'allows') {
    _verifyAllowsDecision(payload, policy);
    if (payload['mode'] == 'paths') _verifyEndpointOwnership(payload, policy);
  }
  if (result['command'] == 'node') {
    final node = payload['node'] as Map<String, Object?>?;
    if (node != null) {
      _verifyNodeAncestry(node, policy);
    }
  }
  if (result['command'] == 'subsystem') {
    if (payload['mode'] == 'catalogue') {
      _verifySubsystemCatalogue(payload, policy);
    } else {
      _verifySubsystemDetail(
        payload['subsystem'] as Map<String, Object?>,
        policy,
      );
    }
  }
  if (result['command'] == 'check') {
    require(
      payload.containsKey('coverage') &&
          payload.containsKey('facts') &&
          payload.containsKey('input_identity'),
      'linked inspection requires full evidence',
    );
    _verifyOwnedSources(payload, policy);
    _verifyReachabilityRoute(result, policy, reachabilityInventory);
    _verifyCheckDiagnostics(
      result,
      policy,
      (keys: namedKeys, files: indexNamedFiles(namedFiles)),
      (declarations: declarations, scans: declarationScans),
      expectedCycleEdges,
      operands,
    );
  }
}

void _verifyOwnedSources(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
) {
  // This finite oracle covers owned sources; compiler discovery is separate.
  final facts = payload['facts'] as Map<String, Object?>;
  require(
    (facts['edges'] as List<Object?>).cast<Map<String, Object?>>().every(
      (edge) => ownership(policy, edge['source'] as String).$1 != null,
    ),
    'linked fixture requires owned sources',
  );
}

// Keep inventory, rule identity and route validation in one admission barrier.
// Checking findings first could accept a partial finite judgment.
// ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code
void _verifyReachabilityRoute(
  Map<String, Object?> result,
  Map<String, Object?> policy,
  ReachabilityInventory? inventory,
) {
  final payload = result['payload'] as Map<String, Object?>;
  final rules = policy['forbidden_reachability'] as Map<String, Object?>?;
  if (inventory == null) {
    require(
      rules?.isEmpty ?? true,
      'active policy requires independent reachability inventory',
    );
    for (final channel in [
      'diagnostics',
      'violations',
      'warnings',
      'unknowns',
      'tool_errors',
    ]) {
      final rows =
          (channel == 'diagnostics' ? result : payload)[channel]
              as List<Object?>;
      require(
        !rows.cast<Map<String, Object?>>().any(isReachabilityDiagnostic),
        'unauthorized reachability diagnostic without inventory',
      );
    }
    return;
  }
  final expectedRuleIdentities = {
    for (final id in rules?.keys ?? <String>[])
      (id, '/forbidden_reachability/${escapePointerSegment(id)}'),
  };
  require(
    inventory.rules.length == expectedRuleIdentities.length &&
        inventory.rules.every(
          (rule) => expectedRuleIdentities.remove((rule.id, rule.pointer)),
        ),
    'reachability authored rules differ from active policy',
  );
  verifyReachability(
    result,
    ReachabilityInventory(
      facts: [
        for (final fact in inventory.facts)
          _ownedReachabilityFact(policy, fact),
      ],
      rules: inventory.rules,
      complete: inventory.complete,
    ),
  );
}

ReachabilityFact _ownedReachabilityFact(
  Map<String, Object?> policy,
  ReachabilityFact fact,
) {
  final namedKeys = <String, String>{};
  if (fact.provedKey case final key?) {
    namedKeys[(fact.wire['resolution'] as Map<String, Object?>)['identity']
            as String] =
        key;
  }
  final dependency = finiteDependency(policy, fact.wire, namedKeys);
  return ReachabilityFact(
    fact.wire,
    provedKey: fact.provedKey,
    branch: dependency['branch'] == null ? null : fact.branch,
    sourceOwner: dependency['source_module_id'] as String?,
    targetOwner: dependency['target_module_id'] as String?,
  );
}

void _verifyCycleDiagnosticChannels(
  Map<String, Object?> result,
  Map<String, Object?> payload,
) {
  for (final (container, channel) in [
    (result, 'diagnostics'),
    (payload, 'warnings'),
    (payload, 'unknowns'),
    (payload, 'tool_errors'),
  ]) {
    final rows = (container[channel] as List<Object?>)
        .cast<Map<String, Object?>>();
    require(
      !rows.any(isCodeCycleDiagnostic),
      'code cycle diagnostic outside payload.violations ($channel)',
    );
  }
}

// Finite declaration comparison checks complete context independently of Plan.
void _verifySubsystemDetail(
  Map<String, Object?> detail,
  Map<String, Object?> policy,
) {
  final subsystems = (policy['subsystems'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final declaration = subsystems
      .where((s) => s['id'] == detail['id'])
      .firstOrNull;
  require(declaration != null, 'selected declared subsystem');
  final selected = declaration as Map<String, Object?>;
  _verifyAncestry(detail, selected, policy);
  require(
    detail['responsibility'] == selected['responsibility'],
    'selected subsystem responsibility',
  );
  require(
    sameJson(detail['children'], _subsystemChildren(policy, selected['id'])) &&
        sameJson(detail['layers'], _subsystemLayers(selected)),
    'complete immediate children and declared ordered layers',
  );
}

List<Object?>? _subsystemLayers(Map<String, Object?> selected) {
  return (selected['layers'] as List<Object?>?)?.map((raw) {
    final group = raw as Map<String, Object?>;
    return {
      'id': group['id'],
      'members': [...group['members'] as List<Object?>]
        ..sort((a, b) => (a as String).compareTo(b as String)),
    };
  }).toList();
}

List<Object?> _subsystemChildren(Map<String, Object?> policy, Object? id) {
  final children = <Object?>[];
  for (final (kind, entities) in [
    ('module', policy['nodes']),
    ('subsystem', policy['subsystems']),
  ]) {
    for (final e in (entities as List<Object?>).cast<Map<String, Object?>>()) {
      if (e['parent'] == id) {
        children.add({
          'id': e['id'],
          'kind': kind,
          'responsibility': e['responsibility'],
        });
      }
    }
  }
  children.sort(
    (a, b) => ((a as Map<String, Object?>)['id'] as String).compareTo(
      (b as Map<String, Object?>)['id'] as String,
    ),
  );
  return children;
}

void _verifySubsystemCatalogue(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
) {
  final declarations = {
    for (final s
        in (policy['subsystems'] as List<Object?>).cast<Map<String, Object?>>())
      s['id']: s,
  };
  require(
    sameJson(payload['root_layers'], _subsystemLayers(policy)),
    'ordered root layers',
  );
  final rows = (payload['subsystems'] as List<Object?>)
      .cast<Map<String, Object?>>();
  require(
    rows.length == declarations.length,
    'complete linked subsystem catalogue',
  );
  for (final row in rows) {
    final declared = declarations.remove(row['id']);
    require(
      declared != null &&
          row['responsibility'] == declared['responsibility'] &&
          row['parent_id'] == declared['parent'],
      'subsystem context differs from linked policy',
    );
  }
}

void _verifyAllowsDecision(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
) {
  if (payload['mode'] != 'ids' &&
      (policy['version'] == 5 || payload['mode'] == 'dependency')) {
    _verifyPossibleKinds(payload, policy);
    return;
  }
  final mode = payload['mode'] as String;
  final (source, target) = mode == 'ids'
      ? (payload['from_id'] as String, payload['to_id'] as String)
      : (
          (payload['from'] as Map<String, Object?>)['path'] as String,
          (payload['to'] as Map<String, Object?>)['path'] as String,
        );
  final expected = decide(policy, source, target, mode: mode);
  if ((payload['policy_decision'], payload['reason']) !=
      (expected.$1, expected.$2)) {
    throw const EntrypointRuleFailure(
      EntrypointRule.linkedAllowsDecision,
      'decision differs from linked policy',
    );
  }
  require(
    payload['rule_pointer'] == expected.$3,
    'rule pointer differs from linked policy',
  );
}

void _verifyEndpointOwnership(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
) {
  for (final side in ['from', 'to']) {
    final endpoint = payload[side] as Map<String, Object?>;
    require(
      (endpoint['owner_id'], endpoint['ownership']) ==
          ownership(policy, endpoint['path'] as String),
      'ownership differs from linked policy',
    );
  }
}

// Compare principal violations and independent target unknowns in one finite contract.
// Same-pass declaration outcomes and owned pointer scopes avoid reevaluation.
// Independent cycle inventory and findings remain explicit beside the existing
// access/declaration comparison; splitting this orchestration obscures its scope.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity, number-of-parameters
void _verifyCheckDiagnostics(
  Map<String, Object?> result,
  Map<String, Object?> policy,
  ({Map<String, String> keys, Map<Object, String?> files}) named,
  ({List<Map<String, Object?>> declarations, List<Map<String, Object?>> scans})
  declarationEvidence,
  List<Map<String, Object?>>? expectedCycleEdges,
  List<Map<String, Object?>>? operands,
) {
  final payload = result['payload'] as Map<String, Object?>;
  _verifyCycleDiagnosticChannels(result, payload);
  final facts = payload['facts'] as Map<String, Object?>;
  final edges = (facts['edges'] as List<Object?>).cast<Map<String, Object?>>();
  if (expectedCycleEdges != null) {
    verifyCycleInventory(expectedCycleEdges, edges);
  }
  if (expectedCycleEdges != null) {
    verifyCycleDiagnostics(codeCycleDiagnostics(policy, expectedCycleEdges), [
      for (final diagnostic
          in (payload['violations'] as List<Object?>)
              .cast<Map<String, Object?>>())
        if (isCodeCycleDiagnostic(diagnostic)) diagnostic,
    ]);
  }
  if (operands != null) {
    final unique = <Map<String, Object?>>[];
    for (final operand in operands) {
      final wire = {
        for (final entry in operand.entries)
          if (entry.key != 'branch') entry.key: entry.value,
      };
      if (!unique.any((edge) => sameJson(edge, wire))) unique.add(wire);
    }
    verifyCycleInventory(unique, edges);
  }
  final edgeDiagnostics = expectedEdgeDiagnostics(
    policy,
    operands ?? edges,
    named,
  );
  final declarations = declarationDiagnostics(
    policy,
    declarationEvidence.declarations,
  );
  final expected = [
    ...edgeDiagnostics.violations,
    ...declarations.violations,
    ...requiredDiagnostics(
      policy,
      declarationEvidence.declarations,
      declarationEvidence.scans,
    ),
  ];
  final actual = [
    for (final diagnostic
        in (payload['violations'] as List<Object?>)
            .cast<Map<String, Object?>>())
      if (!isReachabilityDiagnostic(diagnostic) &&
          (expectedCycleEdges == null || !isCodeCycleDiagnostic(diagnostic)))
        [
          diagnostic['code'],
          diagnostic['rule_pointer'],
          diagnostic['path'],
          diagnostic['source_range'],
          diagnostic['project_id'],
          diagnostic['message'],
          diagnostic['dependency'],
        ],
  ];
  _compareDiagnosticMultisets(expected, actual);
  // The builder renders every owned constraint scope at the same structural
  // depth. Inspect one prefix per actual pointer; acquisition failures outside
  // those supplied scopes remain the native adapter's concern.
  final scopeDepth = declarations.pathScopes.isEmpty
      ? 0
      : declarations.pathScopes.first.split('/').length;
  bool pathUnknown(Map<String, Object?> diagnostic) {
    final pointer = diagnostic['rule_pointer'];
    return scopeDepth > 0 &&
        diagnostic['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED' &&
        pointer is String &&
        declarations.pathScopes.contains(
          pointer.split('/').take(scopeDepth).join('/'),
        );
  }

  _compareDiagnosticMultisets(declarations.unknowns, [
    for (final diagnostic
        in (payload['unknowns'] as List<Object?>).cast<Map<String, Object?>>())
      if (pathUnknown(diagnostic))
        [
          diagnostic['code'],
          diagnostic['rule_pointer'],
          diagnostic['path'],
          diagnostic['source_range'],
          diagnostic['project_id'],
          diagnostic['message'],
        ],
  ]);
  _compareDiagnosticMultisets(edgeDiagnostics.unknowns, [
    for (final diagnostic
        in (payload['unknowns'] as List<Object?>).cast<Map<String, Object?>>())
      if (diagnostic['code'] == 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED')
        [
          diagnostic['code'],
          diagnostic['rule_pointer'],
          diagnostic['path'],
          diagnostic['source_range'],
          diagnostic['project_id'],
        ],
  ]);
}

void _compareDiagnosticMultisets(
  List<List<Object?>> expected,
  List<List<Object?>> actual,
) {
  // Compare multisets, retaining duplicate diagnostics as evidence mismatches.
  final remaining = [...expected];
  for (final diagnostic in actual) {
    final index = remaining.indexWhere(
      (value) =>
          sameJson(value.take(5).toList(), diagnostic.take(5).toList()) &&
          (value.length == 5 ||
              (value[5] is Map<String, Object?>
                  ? sameJson(value[5], diagnostic[6])
                  : ((diagnostic[5] as String).startsWith(
                          'Dependency ${value[5]} in ${value[6]} ',
                        ) &&
                        (value.length == 7 ||
                            (diagnostic[5] as String).endsWith(
                              'cannot satisfy ${value[7]}.',
                            ))))),
    );
    require(
      index >= 0,
      'diagnostic evidence differs from linked resolved-edge policy',
    );
    remaining.removeAt(index);
  }
  require(
    remaining.isEmpty,
    'diagnostic evidence differs from linked resolved-edge policy',
  );
}

// Linked ancestry is a finite parent walk, independent of production Plan views.
void _verifyNodeAncestry(
  Map<String, Object?> node,
  Map<String, Object?> policy,
) {
  final declaration = (policy['nodes'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .singleWhere((value) => value['id'] == node['id']);
  _verifyAncestry(node, declaration, policy);
}

void _verifyAncestry(
  Map<String, Object?> node,
  Map<String, Object?> declaration,
  Map<String, Object?> policy,
) {
  final subsystems = (policy['subsystems']) as List<Object?>;
  final ancestors = <String>[];
  var parent = declaration['parent'] as String?;
  while (parent != null) {
    ancestors.insert(0, parent);
    parent =
        subsystems.cast<Map<String, Object?>>().singleWhere(
              (value) => value['id'] == parent,
            )['parent']
            as String?;
  }
  require(
    node['parent_id'] == declaration['parent'] &&
        (node['ancestor_ids'] as List<Object?>).join('/') ==
            ancestors.join('/'),
    'ancestry differs from linked policy',
  );
}

typedef _Decision = (String, String, String?, bool);

void _verifyPossibleKinds(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
) {
  final from = payload['from'] as Map<String, Object?>;
  final source = from['path'] as String;
  require(
    (from['owner_id'], from['ownership']) == ownership(policy, source),
    'source ownership',
  );
  final target = payload['to'] as Map<String, Object?>;
  _Decision evaluate(bool typeOnly) =>
      _oneKind(forUseKind(policy, typeOnly), source, target, payload['mode']);
  final runtime = evaluate(false);
  final expected = _allowsTypeUse(policy, source)
      ? _combine(runtime, evaluate(true))
      : runtime;
  require(
    (
          payload['policy_decision'],
          payload['reason'],
          payload['rule_pointer'],
          payload['priority_unknown'],
        ) ==
        expected,
    'possible kinds differ from linked policy',
  );
}

_Decision _oneKind(
  Map<String, Object?> policy,
  String source,
  Map<String, Object?> target,
  Object? mode,
) {
  if (mode == 'dependency') return decideNamed(policy, source, target);
  final (decision, reason, pointer) = decide(
    policy,
    source,
    target['path'] as String,
  );
  return (decision, reason, pointer, false);
}

_Decision _combine(_Decision a, _Decision b) {
  if (a.$1 != b.$1) return ('undetermined', 'use_kind_unknown', null, false);
  final denied = a.$1 == 'denied';
  final same = a.$2 == b.$2;
  return (
    a.$1,
    same
        ? a.$2
        : denied
        ? 'not_allowed'
        : 'use_kind_unknown',
    same && a.$3 == b.$3 ? a.$3 : null,
    denied && (!same || a.$4 || b.$4),
  );
}

bool _allowsTypeUse(Map<String, Object?> policy, String source) {
  if (policy['version'] != 5) return false;
  final languages = (policy['projects'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .map((p) => p['adapter'])
      .toSet();
  return languages.contains('typescript') &&
      !(languages.contains('dart') && RegExp(r'[^/]\.dart$').hasMatch(source));
}
