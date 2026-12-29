import '../../compatibility/lexical_reference.dart' show matches, normalize;
import 'validation.dart' show escapePointerSegment, require;

import 'package:unorm_dart/unorm_dart.dart' as unicode;

/// Distinguishes finite-oracle rules which can fail at the same stage.
enum EntrypointRule {
  publicRoot,
  publicExcluded,
  publicOutsideScope,
  linkedAllowsDecision,
}

class EntrypointRuleFailure extends FormatException {
  const EntrypointRuleFailure(this.rule, String message) : super(message);

  final EntrypointRule rule;
}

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
  require(
    owners.length <= 1,
    'overlapping owners require prior policy rejection',
  );
  return owners.isEmpty ? (null, 'unowned') : (owners.single, 'owned');
}

// Path and ID queries share one ordered finite permission decision and its ownership prerequisites.
// The owner-ID/file mode shares the same independent direct/public order.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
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
  if (mode == 'owner-path') {
    require(nodes.containsKey(source), 'UNKNOWN_NODE_ID');
    a = source;
    b = ownership(policy, target).$1;
    if (b == null) return ('undetermined', 'ownership_unknown', null);
  } else if (mode == 'ids') {
    require(
      nodes.containsKey(source) && nodes.containsKey(target),
      'UNKNOWN_NODE_ID',
    );
    a = source;
    b = target;
  } else {
    require(
      [source, target].every(
        (value) =>
            !['.', '..'].contains(value.replaceAll(r'\', '/').split('/').last),
      ),
      'USAGE_ERROR',
    );
    source = normalize(source);
    target = normalize(target);
    require(!source.endsWith('/') && !target.endsWith('/'), 'USAGE_ERROR');
    a = ownership(policy, source).$1;
    b = ownership(policy, target).$1;
    if (a == null || b == null) {
      return ('undetermined', 'ownership_unknown', null);
    }
  }
  if (mode == 'paths') {
    final matches = directLocalPointers(policy, source, target);
    if (matches.isNotEmpty) return ('denied', 'not_allowed', matches.first);
    final ban = _plannedBan(policy, source, target);
    if (ban != null) return ('denied', 'not_allowed', ban);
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
  if (mode != 'ids' &&
      (nodes[b] as Map<String, Object?>)['public'] != 'all' &&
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

// Compare root-first routes in this finite specification, independently of the
// production upward LCA walk. Layer identifiers have no meaning across scopes.
// Keep route comparison in one independent finite permission specification.
// ignore: halstead-volume
String? _layerPointer(Map<String, Object?> policy, String a, String b) {
  final entities = [
    ...(policy['nodes'] as List<Object?>).cast<Map<String, Object?>>(),
    ...(policy['subsystems'] as List<Object?>).cast<Map<String, Object?>>(),
  ];
  List<Object?> route(String id) {
    final result = <Object?>[id];
    var parent = entities.singleWhere((e) => e['id'] == id)['parent'];
    while (parent != null) {
      result.insert(0, parent);
      parent = entities.singleWhere((e) => e['id'] == parent)['parent'];
    }
    return result;
  }

  final source = route(a), target = route(b);
  var common = 0;
  while (common < source.length &&
      common < target.length &&
      source[common] == target[common]) {
    common++;
  }
  final subsystems = (policy['subsystems'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final index = common == 0
      ? null
      : subsystems.indexWhere((s) => s['id'] == source[common - 1]);
  final container = index == null ? policy : subsystems[index];
  final layers = container['layers'] as List<Object?>?;
  if (layers == null) return null;
  int rank(Object? child) => layers.indexWhere(
    (g) => ((g as Map<String, Object?>)['members'] as List<Object?>).contains(
      child,
    ),
  );
  return rank(source[common]) > rank(target[common])
      ? (index == null ? '/layers' : '/subsystems/$index/layers')
      : null;
}

/// Finite hierarchy admission precedes the existing exact-public checks.
// Original-order module, binding and owner reference admission is one finite
// transaction before forest/public checks, independent of production Plan.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
void validatePolicy(Map<String, Object?> policy) {
  final external = policy['external_dependencies'] as Map<String, Object?>?;
  final modules = external?['modules'] as Map<String, Object?>?;
  final nodes = (policy['nodes'] as List<Object?>).cast<Map<String, Object?>>();
  for (final rule in modules?.entries ?? <MapEntry<String, Object?>>[]) {
    final module = rule.key;
    require(
      nodes.any((node) => node['id'] == module),
      'UNKNOWN_NODE_ID: /external_dependencies/modules/${escapePointerSegment(module)}',
    );
    _validateModuleTargets(rule.value as Map<String, Object?>);
  }
  final bindings = (external?['packages'] as List<Object?>? ?? const [])
      .cast<Map<String, Object?>>();
  final seen = <(String, String)>{};
  final projects = _admittedProjects(policy);
  for (final (index, binding) in bindings.indexed) {
    final id = binding['project'] as String;
    final project = projects[id];
    require(
      project != null,
      'UNKNOWN_PROJECT_ID: /external_dependencies/packages/$index/project',
    );
    final root = normalize('${binding['root']}/');
    require(
      ((project as Map<String, Object?>)['package_roots'] as List<Object?>).any(
        (parent) => matches(normalize('$parent/'), root),
      ),
      'PACKAGE_ROOT_OUTSIDE_PROJECT: /external_dependencies/packages/$index/root',
    );
    require(
      seen.add((id, root)),
      'DUPLICATE_PACKAGE_BINDING: /external_dependencies/packages/$index/root',
    );
    _validateBindingRole(policy, binding);
  }
  _validatePlacements(policy, bindings);
  _validatePathConstraints(policy, bindings);
  final owners = external?['owners'] as Map<String, Object?>?;
  for (final entry in owners?.entries ?? <MapEntry<String, Object?>>[]) {
    require(
      nodes.any((node) => node['id'] == entry.value),
      'UNKNOWN_NODE_ID: /external_dependencies/owners/${escapePointerSegment(entry.key)}',
    );
  }
  _validateGrantTargets(nodes);
  _validateForest(policy);
  _validateLayers(policy);
  _validateLayerGrants(policy, nodes);
  validatePublic(policy);
}

void _validateGrantTargets(List<Map<String, Object?>> nodes) {
  final ids = nodes.map((node) => node['id']).toSet();
  for (final (index, node) in nodes.indexed) {
    final targets = node['allows'] as List<Object?>;
    for (final (item, target) in targets.indexed) {
      require(
        ids.contains(target),
        'UNKNOWN_NODE_ID: /nodes/$index/allows/$item',
      );
    }
  }
}

void _validateLayerGrants(
  Map<String, Object?> policy,
  List<Map<String, Object?>> nodes,
) {
  final subsystems = (policy['subsystems'] as List<Object?>)
      .cast<Map<String, Object?>>();
  if (policy['layers'] == null &&
      subsystems.every((subsystem) => subsystem['layers'] == null)) {
    return;
  }
  for (final (index, node) in nodes.indexed) {
    final source = node['id'] as String;
    for (final (item, target)
        in (node['allows'] as List<Object?>).cast<String>().indexed) {
      if (source == target) continue;
      final boundary = _layerPointer(policy, source, target);
      require(
        boundary == null,
        'POLICY_ALLOW_DENIED_BY_LAYER: /nodes/$index/allows/$item ($boundary)',
      );
    }
  }
}

// Target lists admit normalized equivalent files, never directory operands.
void _validateModuleTargets(Map<String, Object?> module) {
  final entries = module['entrypoints'] as Map<String, Object?>? ?? const {};
  for (final value in entries.values) {
    final entry = value as Map<String, Object?>;
    final targets = entry['targets'] as Map<String, Object?>? ?? const {};
    for (final role in ['allow', 'deny']) {
      for (final operand in targets[role] as List<Object?>? ?? const []) {
        _normalizeExactFile(operand);
      }
    }
  }
}

// The independent lexical model supplies portability and normalization. A
// terminal separator or dot-only component still denotes a directory operand.
String _normalizeExactFile(Object? operand) {
  final file = normalize(operand);
  require(
    file != './' && !RegExp(r'(?:^|[\\/])\.{0,2}$').hasMatch(operand as String),
    'Expected an exact portable file.',
  );
  return file;
}

// The finite specification scans explicit refs independently of Plan indexes.
// Keep source role, exact file and every target reference in one finite admission.
// ignore: halstead-volume, source-lines-of-code
void _validatePathConstraints(
  Map<String, Object?> policy,
  List<Map<String, Object?>> bindings,
) {
  for (final binding in bindings) {
    for (final section in [
      ...requiredSections(policy, binding),
      if (!isTypeScriptProject(policy, binding['project']))
        'dependency_overrides',
    ]) {
      final rules = binding[section] as Map<String, Object?>? ?? const {};
      final constraints =
          rules['constraints'] as Map<String, Object?>? ?? const {};
      for (final value in constraints.values) {
        final constraint = value as Map<String, Object?>;
        require(
          manifestRole(policy, binding) != null,
          'Unresolved path source role',
        );
        require(
          (constraint['roots'] as List<Object?>).isNotEmpty,
          'Empty path roots',
        );
        final entry = _normalizeExactFile(constraint['entrypoint']);
        require(
          entry == constraint['entrypoint'],
          'Path constraint entrypoint must be an exact portable file.',
        );
        for (final raw in constraint['roots'] as List<Object?>) {
          final ref = raw as Map<String, Object?>;
          final target = bindings
              .where(
                (candidate) =>
                    candidate['project'] == ref['project'] &&
                    normalize('${candidate['root']}/') ==
                        normalize('${ref['root']}/'),
              )
              .firstOrNull;
          require(
            target != null && manifestRole(policy, target) != null,
            'Unresolved path target binding/role',
          );
        }
      }
    }
  }
}

Map<Object?, Map<String, Object?>> _admittedProjects(
  Map<String, Object?> policy,
) => {
  for (final project
      in (policy['projects'] as List<Object?>).cast<Map<String, Object?>>())
    if (project['adapter'] == 'dart' ||
        policy['version'] == 5 && project['adapter'] == 'typescript')
      project['id']: project,
};

bool isTypeScriptProject(Map<String, Object?> policy, Object? id) =>
    policy['version'] == 5 &&
    (policy['projects'] as List<Object?>).cast<Map<String, Object?>>().any(
      (project) => project['id'] == id && project['adapter'] == 'typescript',
    );

String manifestPath(Map<String, Object?> policy, Map<String, Object?> binding) {
  final root = normalize('${binding['root']}/');
  final basename = isTypeScriptProject(policy, binding['project'])
      ? 'package.json'
      : 'pubspec.yaml';
  return '${root == './' ? '' : root}$basename';
}

List<String> requiredSections(
  Map<String, Object?> policy,
  Map<String, Object?> binding,
) => isTypeScriptProject(policy, binding['project'])
    ? const [
        'dependencies',
        'dev_dependencies',
        'optional_dependencies',
        'peer_dependencies',
      ]
    : const ['dependencies', 'dev_dependencies'];

String packageSelector(
  Map<String, Object?> policy,
  Map<String, Object?> binding,
  Object? name,
) => isTypeScriptProject(policy, binding['project'])
    ? 'npm:$name'
    : 'package:$name';

String? manifestRole(
  Map<String, Object?> policy,
  Map<String, Object?> binding,
) {
  return binding['owner'] as String? ??
      ownership(policy, manifestPath(policy, binding)).$1;
}

// Independent finite placement admission deliberately scans the small registry.
// Finite reference scans retain independence from production indexes.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
void _validatePlacements(
  Map<String, Object?> policy,
  List<Map<String, Object?>> bindings,
) {
  final external = policy['external_dependencies'] as Map<String, Object?>?;
  final declarations =
      external?['declarations'] as Map<String, Object?>? ?? const {};
  for (final entry in declarations.entries) {
    for (final reference
        in (entry.value as List<Object?>).cast<Map<String, Object?>>()) {
      final selected = bindings
          .where(
            (binding) =>
                binding['project'] == reference['project'] &&
                normalize('${binding['root']}/') ==
                    normalize('${reference['root']}/'),
          )
          .firstOrNull;
      require(selected != null, 'Unknown placement binding');
      final binding = selected as Map<String, Object?>;
      require(
        manifestRole(policy, binding) != null,
        'Unresolved placement manifest role',
      );
    }
  }
  for (final binding in bindings) {
    for (final section in requiredSections(policy, binding)) {
      final rules = binding[section] as Map<String, Object?>?;
      for (final name in rules?['required'] as List<Object?>? ?? const []) {
        final allowed =
            declarations[packageSelector(policy, binding, name)]
                as List<Object?>?;
        require(
          allowed == null ||
              allowed.cast<Map<String, Object?>>().any(
                (reference) =>
                    reference['project'] == binding['project'] &&
                    normalize('${reference['root']}/') ==
                        normalize('${binding['root']}/'),
              ),
          'Impossible required placement',
        );
      }
    }
  }
}

// Independent finite role validation deliberately shares no production classifier.
// Scope-aware ownership, role and required compatibility form one admission.
// ignore: halstead-volume, cyclomatic-complexity
void _validateBindingRole(
  Map<String, Object?> policy,
  Map<String, Object?> binding,
) {
  final explicit = binding['owner'];
  final lexical = ownership(policy, manifestPath(policy, binding)).$1;
  require(
    explicit == null ||
        (policy['nodes'] as List<Object?>).cast<Map<String, Object?>>().any(
          (node) => node['id'] == explicit,
        ),
    'Unknown manifest module owner',
  );
  require(
    explicit == null || lexical == null || explicit == lexical,
    'Contradicting manifest module owner',
  );
  for (final section in requiredSections(policy, binding)) {
    final rules = binding[section] as Map<String, Object?>?;
    final required = rules?['required'] as List<Object?>? ?? const [];
    require(
      required.isEmpty || explicit != null || lexical != null,
      'Unresolved required manifest role',
    );
    final denied = rules?['deny'] as List<Object?>? ?? const [];
    final allowed = rules?['allow'] as List<Object?>?;
    for (final name in required) {
      require(
        !denied.contains(name) && (allowed == null || allowed.contains(name)),
        'Impossible required declaration',
      );
    }
  }
}

// This finite oracle deliberately walks each declaration independently; it does
// not share the production forest algorithm, normalized model or sparse indexes.
// ignore: halstead-volume, cyclomatic-complexity
void _validateForest(Map<String, Object?> policy) {
  final nodes = (policy['nodes'] as List<Object?>).cast<Map<String, Object?>>();
  final subsystems = (policy['subsystems'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final ids = <Object?>[];
  for (final (kind, values) in [('nodes', nodes), ('subsystems', subsystems)]) {
    for (var i = 0; i < values.length; i++) {
      require(
        !ids.contains(values[i]['id']),
        '${kind == 'nodes' ? 'DUPLICATE_NODE_ID' : 'DUPLICATE_ARCHITECTURE_ID'}: /$kind/$i/id',
      );
      ids.add(values[i]['id']);
    }
  }
  for (final (kind, values) in [('nodes', nodes), ('subsystems', subsystems)]) {
    for (var i = 0; i < values.length; i++) {
      final parent = values[i]['parent'];
      if (parent == null) continue;
      require(
        subsystems.any((s) => s['id'] == parent),
        '${nodes.any((n) => n['id'] == parent) ? 'PARENT_NOT_SUBSYSTEM' : 'UNKNOWN_SUBSYSTEM_ID'}: /$kind/$i/parent',
      );
    }
  }
  // A declaration participates exactly when its own parent walk returns to it.
  // Original declaration order therefore selects the required global minimum.
  for (var i = 0; i < subsystems.length; i++) {
    final start = subsystems[i]['id'];
    final visited = <Object?>{start};
    var parent = subsystems[i]['parent'];
    while (parent != null && !visited.contains(parent)) {
      visited.add(parent);
      parent = subsystems.singleWhere((s) => s['id'] == parent)['parent'];
    }
    require(parent != start, 'SUBSYSTEM_PARENT_CYCLE: /subsystems/$i/parent');
  }
}

// Finite membership checks enumerate declarations rather than production indexes.
// The finite partition pass retains original diagnostic order as one decision.
// ignore: halstead-volume
void _validateLayers(Map<String, Object?> policy) {
  final entities = [
    ...(policy['nodes'] as List<Object?>).cast<Map<String, Object?>>(),
    ...(policy['subsystems'] as List<Object?>).cast<Map<String, Object?>>(),
  ];
  final subsystems = (policy['subsystems'] as List<Object?>)
      .cast<Map<String, Object?>>();
  for (final (i, subsystem) in [...subsystems, policy].indexed) {
    final groups = subsystem['layers'] as List<Object?>?;
    if (groups == null) continue;
    final prefix = i == subsystems.length ? '/layers' : '/subsystems/$i/layers';
    final layerIds = <Object?>[], members = <Object?>[];
    for (final (j, value) in groups.indexed) {
      final group = value as Map<String, Object?>;
      require(
        !layerIds.contains(group['id']),
        'DUPLICATE_LAYER_ID: $prefix/$j/id',
      );
      layerIds.add(group['id']);
      for (final (k, member) in (group['members'] as List<Object?>).indexed) {
        final pointer = '$prefix/$j/members/$k';
        require(
          entities.any((e) => e['id'] == member),
          'UNKNOWN_ARCHITECTURE_ID: $pointer',
        );
        require(
          entities.singleWhere((e) => e['id'] == member)['parent'] ==
              subsystem['id'],
          'LAYER_MEMBER_NOT_CHILD: $pointer',
        );
        require(!members.contains(member), 'DUPLICATE_LAYER_MEMBER: $pointer');
        members.add(member);
      }
    }
    require(
      entities
          .where((e) => e['parent'] == subsystem['id'])
          .every((e) => members.contains(e['id'])),
      'LAYER_MEMBERSHIP_INCOMPLETE: $prefix',
    );
  }
}

// The oracle validates each public path with its exact node/index diagnostic pointer.
void validatePublic(Map<String, Object?> policy) {
  final nodes = (policy['nodes'] as List<Object?>).cast<Map<String, Object?>>();
  for (var i = 0; i < nodes.length; i++) {
    final node = nodes[i];
    require(
      node.containsKey('public'),
      'POLICY_SCHEMA_INVALID: /nodes/$i/public',
    );
    if (node['public'] == 'all') continue;
    final public = node['public'] as List<Object?>;
    for (var j = 0; j < public.length; j++) {
      final pointer = '/nodes/$i/public/$j';
      final path = _normalizePublicFile(public[j], pointer);
      final (owner, state) = ownership(policy, path);
      if (state == 'excluded') {
        throw EntrypointRuleFailure(
          EntrypointRule.publicExcluded,
          'PUBLIC_PATH_EXCLUDED: $pointer',
        );
      }
      if (state == 'outside_scope') {
        throw EntrypointRuleFailure(
          EntrypointRule.publicOutsideScope,
          'PUBLIC_PATH_OUTSIDE_SCOPE: $pointer',
        );
      }
      require(owner == node['id'], 'PUBLIC_PATH_NOT_OWNED: $pointer');
    }
  }
}

String _normalizePublicFile(Object? raw, String pointer) {
  final directoryIntent =
      raw is String &&
      raw.isNotEmpty &&
      const {'', '.', '..'}.contains(raw.replaceAll(r'\', '/').split('/').last);
  final notFile = 'PUBLIC_PATH_NOT_FILE: $pointer';
  // Normalize even directory entries to distinguish the publicRoot witness.
  late String path;
  try {
    path = normalize(raw);
  } on FormatException catch (_, stackTrace) {
    Error.throwWithStackTrace(
      FormatException(
        directoryIntent ? notFile : 'POLICY_PATH_INVALID: $pointer',
      ),
      stackTrace,
    );
  }
  if (path == './') {
    throw EntrypointRuleFailure(EntrypointRule.publicRoot, notFile);
  }
  require(!directoryIntent, notFile);
  return path;
}

/// Finite specification scans original rules, independently of runtime indexes.
Map<String, Object?> forUseKind(Map<String, Object?> policy, bool typeOnly) {
  if (policy['version'] != 5) return policy;
  final rules =
      policy['forbidden_dependencies'] as Map<String, Object?>? ?? const {};
  return {
    ...policy,
    'forbidden_dependencies': {
      for (final entry in rules.entries)
        if ((entry.value as Map<String, Object?>)['type_only'] == null ||
            (entry.value as Map<String, Object?>)['type_only'] == typeOnly)
          entry.key: entry.value,
    },
  };
}

List<String> directLocalPointers(
  Map<String, Object?> policy,
  String source,
  String target,
) {
  final rules =
      policy['forbidden_dependencies'] as Map<String, Object?>? ?? const {};
  final result = <String>[];
  for (final rule in rules.entries) {
    final row = rule.value as Map<String, Object?>;
    if (!_directApplies(policy, row, source)) continue;
    if ((row['to'] as List<Object?>).cast<Map<String, Object?>>().any(
      (selector) => selector.containsKey('path')
          ? matches(normalize(selector['path']), normalize(target))
          : selector.containsKey('module') &&
                selector['module'] == ownership(policy, target).$1,
    )) {
      result.add('/forbidden_dependencies/${escapePointerSegment(rule.key)}');
    }
  }
  return result;
}

String? _plannedBan(Map<String, Object?> policy, String source, String target) {
  final rules =
      policy['forbidden_reachability'] as Map<String, Object?>? ?? const {};
  for (final rule in rules.entries) {
    final row = rule.value as Map<String, Object?>;
    bool selects(String key, String path) =>
        (row[key] as List<Object?>? ?? const [])
            .cast<Map<String, Object?>>()
            .any((item) => _selectsFile(policy, item, path));
    if (!selects('from', source) ||
        selects('except_from', source) ||
        !selects('to', target)) {
      continue;
    }
    if (_ignoresPair(row, source, target)) continue;
    return '/forbidden_reachability/${escapePointerSegment(rule.key)}';
  }
  return null;
}

bool _ignoresPair(Map<String, Object?> row, String source, String target) {
  final ignored = row['ignore_edges'] as List<Object?>? ?? const [];
  for (final edge in ignored.cast<Map<String, Object?>>()) {
    final to = edge['to'] as Map<String, Object?>;
    if (to.containsKey('path') &&
        normalize(edge['from']) == source &&
        normalize(to['path']) == target) {
      return true;
    }
  }
  return false;
}

// Finite fixtures use an anchored expression independent of Plan's glob matcher.
bool _globMatches(String pattern, String path) {
  final parts = unicode.nfc(pattern.replaceAll(r'\', '/')).split('/');
  final expression = parts
      .where((part) => part.isNotEmpty && part != '.')
      .map(
        (part) => part == '**'
            ? r'(?:/[^/]+)*'
            : '/${part.split('*').map(RegExp.escape).join('[^/]*')}',
      )
      .join();
  return RegExp('^$expression\$', unicode: true).hasMatch('/$path');
}

bool _selectsFile(
  Map<String, Object?> policy,
  Map<String, Object?> selector,
  String source,
) {
  if (selector.containsKey('dependency')) return false;
  if (selector['path'] case final String path when path.contains('*')) {
    return _globMatches(path, source);
  }
  if (selector.containsKey('path')) {
    return matches(normalize(selector['path']), normalize(source));
  }
  final owner = ownership(policy, source).$1;
  if (owner == null) return false;
  if (selector.containsKey('module')) return selector['module'] == owner;
  return _inSubsystem(policy, owner, selector['subsystem']);
}

bool _inSubsystem(
  Map<String, Object?> policy,
  String owner,
  Object? subsystem,
) {
  final entities = [
    ...policy['nodes'] as List<Object?>,
    ...policy['subsystems'] as List<Object?>,
  ].cast<Map<String, Object?>>();
  var current = entities.singleWhere((row) => row['id'] == owner)['parent'];
  while (current != null) {
    if (current == subsystem) return true;
    current = entities.singleWhere((row) => row['id'] == current)['parent'];
  }
  return false;
}

// Each original rule settles its own whole-key alternative and file uncertainty together.
// Keep this finite unindexed specification independent of the runtime target indexes.
// ignore: halstead-volume, cyclomatic-complexity
({List<String> pointers, bool unknown}) directNamedPointers(
  Map<String, Object?> policy,
  String source,
  String key,
  String? file,
) {
  final rules =
      policy['forbidden_dependencies'] as Map<String, Object?>? ?? const {};
  final pointers = <String>[];
  var unknown = false;
  for (final rule in rules.entries) {
    final row = rule.value as Map<String, Object?>;
    if (!_directApplies(policy, row, source)) continue;
    var matched = false;
    var pending = false;
    for (final selector
        in (row['to'] as List<Object?>).cast<Map<String, Object?>>()) {
      if (selector['dependency'] != key) continue;
      if (!selector.containsKey('target_file')) {
        matched = true;
      } else if (file == null) {
        pending = true;
      } else if (normalize(selector['target_file']) == file) {
        matched = true;
      }
    }
    if (matched) {
      pointers.add('/forbidden_dependencies/${escapePointerSegment(rule.key)}');
    }
    unknown |= pending && !matched;
  }
  return (pointers: pointers, unknown: unknown);
}

bool _directApplies(
  Map<String, Object?> policy,
  Map<String, Object?> row,
  String source,
) {
  final except = row['except_from'] as List<Object?>? ?? const [];
  return !except.cast<Map<String, Object?>>().any(
        (item) => normalize(item['path']) == normalize(source),
      ) &&
      (row['from'] as List<Object?>).cast<Map<String, Object?>>().any(
        (selector) => _selectsFile(policy, selector, source),
      );
}

/// Finite hypothetical query specification from raw policy declarations.
// One ordered raw-policy specification preserves direct, owner, name, target,
// and literal precedence alongside unresolved evidence. Splitting the verdict
// would scatter that independent oracle across helpers mirroring production.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
(String, String, String?, bool) decideNamed(
  Map<String, Object?> policy,
  String source,
  Map<String, Object?> target,
) {
  final module = ownership(policy, source).$1;
  if (module == null) return ('undetermined', 'ownership_unknown', null, false);
  final key = target['dependency'] as String;
  final file = target['target_file'] as String?;
  final direct = directNamedPointers(policy, source, key, file);
  if (direct.pointers.isNotEmpty) {
    return ('denied', 'not_allowed', direct.pointers.first, false);
  }
  final external = policy['external_dependencies'] as Map<String, Object?>?;
  final owners = external?['owners'] as Map<String, Object?>?;
  if (owners?[key] != null && owners?[key] != module) {
    return (
      'denied',
      'external_owned_by_other',
      '/external_dependencies/owners/${escapePointerSegment(key)}',
      direct.unknown,
    );
  }
  final modules = external?['modules'] as Map<String, Object?>?;
  final rules = modules?[module] as Map<String, Object?>?;
  final prefix =
      '/external_dependencies/modules/${escapePointerSegment(module)}';
  final principal = _namedRule(rules, key, prefix);
  if (principal != null) {
    return ('denied', principal.$1, principal.$2, direct.unknown);
  }
  final entries = rules?['entrypoints'] as Map<String, Object?>?;
  final entry = entries?[key] as Map<String, Object?>?;
  final targets = entry?['targets'] as Map<String, Object?>?;
  final literals = entry?['specifiers'] as Map<String, Object?>?;
  final base = '$prefix/entrypoints/${escapePointerSegment(key)}';
  final targetUnknown =
      _activeNamedRule(targets) &&
      file == null &&
      (targets?['allow'] as List<Object?>?)?.isEmpty != true;
  final targetDenial = targetUnknown
      ? null
      : _namedRule(targets, file ?? '', '$base/targets', paths: true);
  if (targetDenial != null) {
    return ('denied', targetDenial.$1, targetDenial.$2, direct.unknown);
  }
  final literal = target['specifier'] as String?;
  final literalDenial = literal == null
      ? null
      : _namedRule(literals, literal, '$base/specifiers');
  if (literalDenial != null) {
    return (
      'denied',
      literalDenial.$1,
      literalDenial.$2,
      direct.unknown || targetUnknown,
    );
  }
  if (direct.unknown || targetUnknown) {
    return ('undetermined', 'external_target_unknown', null, false);
  }
  if (_activeNamedRule(literals) && literal == null) {
    return ('undetermined', 'external_specifier_unknown', null, false);
  }
  return ('allowed', 'external_unrestricted', null, false);
}

bool _activeNamedRule(Map<String, Object?>? rule) =>
    rule?['allow'] != null ||
    (rule?['deny'] as List<Object?>? ?? const []).isNotEmpty;

(String, String)? _namedRule(
  Map<String, Object?>? rule,
  String value,
  String pointer, {
  bool paths = false,
}) {
  final deny = rule?['deny'] as List<Object?>? ?? const [];
  final allow = rule?['allow'] as List<Object?>?;
  final index = (paths ? deny.map(normalize).toList() : deny).indexOf(value);
  if (index >= 0) return ('external_denied', '$pointer/deny/$index');
  final permitted = paths ? allow?.map<Object?>(normalize) : allow;
  if (permitted != null && !permitted.contains(value)) {
    return ('external_not_allowed', '$pointer/allow');
  }
  return null;
}
