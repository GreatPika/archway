import '../../tool/validation/json_values.dart';
import '../compatibility/lexical_reference.dart';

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
  _require(
    owners.length <= 1,
    'overlapping owners require prior policy rejection',
  );
  return owners.isEmpty ? (null, 'unowned') : (owners.single, 'owned');
}

// Path and ID queries share one ordered finite permission decision and its ownership prerequisites.
// The owner-ID/file mode shares the same independent direct/layer/public order.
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
    _require(nodes.containsKey(source), 'UNKNOWN_NODE_ID');
    a = source;
    b = ownership(policy, target).$1;
    if (b == null) return ('undetermined', 'ownership_unknown', null);
  } else if (mode == 'ids') {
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
  final layer = _layerPointer(policy, a, b);
  if (layer != null) return ('denied', 'layer_not_allowed', layer);
  if (mode != 'ids' &&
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
    ...((policy['subsystems'] ?? <Object?>[]) as List<Object?>)
        .cast<Map<String, Object?>>(),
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
  if (common == 0) return null;
  final subsystems = (policy['subsystems'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final index = subsystems.indexWhere((s) => s['id'] == source[common - 1]);
  final layers = subsystems[index]['layers'] as List<Object?>?;
  if (layers == null) return null;
  int rank(Object? child) => layers.indexWhere(
    (g) => ((g as Map<String, Object?>)['members'] as List<Object?>).contains(
      child,
    ),
  );
  return rank(source[common]) > rank(target[common])
      ? '/subsystems/$index/layers'
      : null;
}

String _pointerSegment(String value) =>
    value.replaceAll('~', '~0').replaceAll('/', '~1');

void _require(bool valid, String message) {
  if (!valid) throw FormatException(message);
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
    _require(
      nodes.any((node) => node['id'] == module),
      'UNKNOWN_NODE_ID: /external_dependencies/modules/${_pointerSegment(module)}',
    );
    _validateModuleTargets(rule.value as Map<String, Object?>);
  }
  final bindings = (external?['packages'] as List<Object?>? ?? const [])
      .cast<Map<String, Object?>>();
  final seen = <(String, String)>{};
  final projects = (policy['projects'] as List<Object?>)
      .cast<Map<String, Object?>>();
  for (final (index, binding) in bindings.indexed) {
    final id = binding['project'] as String;
    final project = projects
        .where(
          (candidate) =>
              candidate['id'] == id && candidate['adapter'] == 'dart',
        )
        .firstOrNull;
    _require(
      project != null,
      'UNKNOWN_PROJECT_ID: /external_dependencies/packages/$index/project',
    );
    final root = normalize('${binding['root']}/');
    _require(
      ((project as Map<String, Object?>)['package_roots'] as List<Object?>).any(
        (parent) => matches(normalize('$parent/'), root),
      ),
      'PACKAGE_ROOT_OUTSIDE_PROJECT: /external_dependencies/packages/$index/root',
    );
    _require(
      seen.add((id, root)),
      'DUPLICATE_PACKAGE_BINDING: /external_dependencies/packages/$index/root',
    );
    _validateBindingRole(policy, binding, root);
  }
  _validatePlacements(policy, bindings);
  _validatePathConstraints(policy, bindings);
  final owners = external?['owners'] as Map<String, Object?>?;
  for (final entry in owners?.entries ?? <MapEntry<String, Object?>>[]) {
    _require(
      nodes.any((node) => node['id'] == entry.value),
      'UNKNOWN_NODE_ID: /external_dependencies/owners/${_pointerSegment(entry.key)}',
    );
  }
  if (policy['version'] == 2) {
    _validateForest(policy);
    _validateLayers(policy);
  }
  validatePublic(policy);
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
  _require(
    file != './' && !RegExp(r'(?:^|[\\/])\.{0,2}$').hasMatch(operand as String),
    'Expected an exact portable file.',
  );
  return file;
}

// The finite specification scans explicit refs independently of Plan indexes.
// Keep source role, exact file and every target reference in one finite admission.
// ignore: halstead-volume, source-lines-of-code, cyclomatic-complexity
void _validatePathConstraints(
  Map<String, Object?> policy,
  List<Map<String, Object?>> bindings,
) {
  for (final binding in bindings) {
    for (final section in [
      'dependencies',
      'dev_dependencies',
      'dependency_overrides',
    ]) {
      final rules = binding[section] as Map<String, Object?>? ?? const {};
      final constraints =
          rules['constraints'] as Map<String, Object?>? ?? const {};
      for (final value in constraints.values) {
        final constraint = value as Map<String, Object?>;
        _require(
          _manifestRole(policy, binding) != null,
          'Unresolved path source role',
        );
        _require(
          (constraint['roots'] as List<Object?>).isNotEmpty,
          'Empty path roots',
        );
        final entry = _normalizeExactFile(constraint['entrypoint']);
        _require(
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
          _require(
            target != null && _manifestRole(policy, target) != null,
            'Unresolved path target binding/role',
          );
        }
      }
    }
  }
}

String? _manifestRole(
  Map<String, Object?> policy,
  Map<String, Object?> binding,
) {
  final root = normalize('${binding['root']}/');
  return binding['owner'] as String? ??
      ownership(policy, '${root == './' ? '' : root}pubspec.yaml').$1;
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
      _require(selected != null, 'Unknown placement binding');
      final binding = selected as Map<String, Object?>;
      final root = normalize('${binding['root']}/');
      _require(
        binding['owner'] != null ||
            ownership(policy, '${root == './' ? '' : root}pubspec.yaml').$1 !=
                null,
        'Unresolved placement manifest role',
      );
    }
  }
  for (final binding in bindings) {
    for (final section in ['dependencies', 'dev_dependencies']) {
      final rules = binding[section] as Map<String, Object?>?;
      for (final name in rules?['required'] as List<Object?>? ?? const []) {
        final allowed = declarations['package:$name'] as List<Object?>?;
        _require(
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
  String root,
) {
  final explicit = binding['owner'];
  final lexical = ownership(
    policy,
    '${root == './' ? '' : root}pubspec.yaml',
  ).$1;
  _require(
    explicit == null ||
        (policy['nodes'] as List<Object?>).cast<Map<String, Object?>>().any(
          (node) => node['id'] == explicit,
        ),
    'Unknown manifest module owner',
  );
  _require(
    explicit == null || lexical == null || explicit == lexical,
    'Contradicting manifest module owner',
  );
  for (final section in ['dependencies', 'dev_dependencies']) {
    final rules = binding[section] as Map<String, Object?>?;
    final required = rules?['required'] as List<Object?>? ?? const [];
    _require(
      required.isEmpty || explicit != null || lexical != null,
      'Unresolved required manifest role',
    );
    final denied = rules?['deny'] as List<Object?>? ?? const [];
    final allowed = rules?['allow'] as List<Object?>?;
    for (final name in required) {
      _require(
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
      _require(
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
      _require(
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
    _require(parent != start, 'SUBSYSTEM_PARENT_CYCLE: /subsystems/$i/parent');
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
  for (final (i, subsystem) in subsystems.indexed) {
    final groups = subsystem['layers'] as List<Object?>?;
    if (groups == null) continue;
    final prefix = '/subsystems/$i/layers';
    final layerIds = <Object?>[], members = <Object?>[];
    for (final (j, value) in groups.indexed) {
      final group = value as Map<String, Object?>;
      _require(
        !layerIds.contains(group['id']),
        'DUPLICATE_LAYER_ID: $prefix/$j/id',
      );
      layerIds.add(group['id']);
      for (final (k, member) in (group['members'] as List<Object?>).indexed) {
        final pointer = '$prefix/$j/members/$k';
        _require(
          entities.any((e) => e['id'] == member),
          'UNKNOWN_ARCHITECTURE_ID: $pointer',
        );
        _require(
          entities.singleWhere((e) => e['id'] == member)['parent'] ==
              subsystem['id'],
          'LAYER_MEMBER_NOT_CHILD: $pointer',
        );
        _require(!members.contains(member), 'DUPLICATE_LAYER_MEMBER: $pointer');
        members.add(member);
      }
    }
    _require(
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
    _require(
      node.containsKey('public'),
      'POLICY_SCHEMA_INVALID: /nodes/$i/public',
    );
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
      _require(owner == node['id'], 'PUBLIC_PATH_NOT_OWNED: $pointer');
    }
  }
}

String _normalizePublicFile(Object? raw, String pointer) {
  late String path;
  try {
    path = normalize(raw);
  } on FormatException catch (_, stackTrace) {
    Error.throwWithStackTrace(
      FormatException('POLICY_PATH_INVALID: $pointer'),
      stackTrace,
    );
  }
  if (path == './') {
    throw EntrypointRuleFailure(
      EntrypointRule.publicRoot,
      'PUBLIC_PATH_NOT_FILE: $pointer',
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
  return path;
}

String? edgeViolation(Map<String, Object?> policy, Map<String, Object?> edge) =>
    _edgeDecision(policy, edge).$1;

// Local and named outcomes share one independent finite tuple boundary.
// ignore: halstead-volume
(String?, String?, bool) _edgeDecision(
  Map<String, Object?> policy,
  Map<String, Object?> edge, [
  Map<String, String> namedKeys = const {},
  Map<Object, String?> namedFiles = const {},
]) {
  // Only a resolved, known local edge is eligible for a boundary decision.
  final resolution = edge['resolution'] as Map<String, Object?>;
  if (resolution['kind'] != 'local') {
    return _namedDecision(policy, edge, namedKeys, namedFiles);
  }
  final target = resolution['path'] as String?;
  if (target == null) return ('LOCAL_TARGET_OUTSIDE_SCOPE', null, false);
  final (_, state) = ownership(policy, target);
  if (state != 'owned') {
    return (
      {
        'excluded': 'LOCAL_TARGET_EXCLUDED',
        'outside_scope': 'LOCAL_TARGET_OUTSIDE_SCOPE',
        'unowned': 'LOCAL_TARGET_UNOWNED',
      }[state],
      null,
      false,
    );
  }
  // SOURCE_UNOWNED is a separate file diagnostic, not duplicated per edge.
  if (ownership(policy, edge['source'] as String).$1 == null) {
    return (null, null, false);
  }
  final (_, reason, pointer) = decide(policy, edge['source'] as String, target);
  return (
    {
      'not_allowed': 'DEPENDENCY_NOT_ALLOWED',
      'layer_not_allowed': 'LAYER_DEPENDENCY_NOT_ALLOWED',
      'target_not_public': 'TARGET_NOT_PUBLIC',
    }[reason],
    pointer,
    false,
  );
}

// Explicit finite proof inputs are separate from public identities and compiler truth.
// Keep eligibility, first original rule index and principal diagnostic provenance
// together in this independent decision without sharing production policy truth.
// Keep eligibility, owner/name denial and literal comparison in one independent
// principal decision, preserving first-pointer order without a second evaluator.
// ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code, maintainability-index
(String?, String?, bool) _namedDecision(
  Map<String, Object?> policy,
  Map<String, Object?> edge,
  Map<String, String> namedKeys,
  Map<Object, String?> namedFiles,
) {
  final resolution = edge['resolution'] as Map<String, Object?>;
  if (!['external', 'builtin'].contains(resolution['kind'])) {
    return (null, null, false);
  }
  final external = policy['external_dependencies'] as Map<String, Object?>?;
  final modules = external?['modules'] as Map<String, Object?>?;
  final owners = external?['owners'] as Map<String, Object?>?;
  if ((modules == null || modules.isEmpty) &&
      (owners == null || owners.isEmpty)) {
    return (null, null, false);
  }
  final module = ownership(policy, edge['source'] as String).$1;
  if (module == null) return (null, null, false);
  final rules = modules?[module] as Map<String, Object?>?;
  final deny = (rules?['deny'] ?? <Object?>[]) as List<Object?>;
  final allow = rules?['allow'] as List<Object?>?;
  final entries = rules?['entrypoints'] as Map<String, Object?>?;
  final activeEntries = (entries?.values ?? const <Object?>[]).any((value) {
    final entry = value as Map<String, Object?>;
    return ['targets', 'specifiers'].any((role) {
      final rule = entry[role] as Map<String, Object?>?;
      return rule?.containsKey('allow') == true ||
          (rule?['deny'] as List<Object?>? ?? const []).isNotEmpty;
    });
  });
  if ((owners == null || owners.isEmpty) &&
      deny.isEmpty &&
      allow == null &&
      !activeEntries) {
    return (null, null, false);
  }
  final key = namedKeys[resolution['identity']];
  if (key == null) {
    throw const FormatException(
      'finite named edge requires an explicit proof key',
    );
  }
  final assigned = owners?[key];
  if (assigned != null && assigned != module) {
    return (
      'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER',
      '/external_dependencies/owners/${_pointerSegment(key)}',
      false,
    );
  }
  final index = deny.indexOf(key);
  final base = '/external_dependencies/modules/${_pointerSegment(module)}';
  if (index >= 0) {
    return ('EXTERNAL_DEPENDENCY_NOT_ALLOWED', '$base/deny/$index', false);
  }
  if (allow != null && !allow.contains(key)) {
    return ('EXTERNAL_DEPENDENCY_NOT_ALLOWED', '$base/allow', false);
  }
  final entry = entries?[key] as Map<String, Object?>?;
  final target = entry?['targets'] as Map<String, Object?>?;
  final forbiddenFiles = target?['deny'] as List<Object?>? ?? const [];
  final permittedFiles = target?['allow'] as List<Object?>?;
  String? file;
  if (forbiddenFiles.isNotEmpty || permittedFiles?.isNotEmpty == true) {
    final selector = _namedFileSelector(edge);
    _require(
      namedFiles.containsKey(selector),
      'finite target edge requires an explicit occurrence file fact',
    );
    file = namedFiles[selector];
  }
  final needsFile =
      forbiddenFiles.isNotEmpty || permittedFiles?.isNotEmpty == true;
  final unknown = needsFile && file == null && permittedFiles?.isEmpty != true;
  final targetPointer = '$base/entrypoints/${_pointerSegment(key)}/targets';
  if (file != null) {
    final deniedFile = forbiddenFiles.map(normalize).toList().indexOf(file);
    if (deniedFile >= 0) {
      return (
        'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
        '$targetPointer/deny/$deniedFile',
        false,
      );
    }
    if (permittedFiles != null &&
        !permittedFiles.map(normalize).contains(file)) {
      return ('EXTERNAL_DEPENDENCY_NOT_ALLOWED', '$targetPointer/allow', false);
    }
  }
  if (permittedFiles?.isEmpty == true) {
    return ('EXTERNAL_DEPENDENCY_NOT_ALLOWED', '$targetPointer/allow', false);
  }
  final literals = entry?['specifiers'] as Map<String, Object?>?;
  final forbidden = literals?['deny'] as List<Object?>? ?? const [];
  final permitted = literals?['allow'] as List<Object?>?;
  final position = forbidden.indexOf(edge['specifier']);
  final pointer = '$base/entrypoints/${_pointerSegment(key)}/specifiers';
  if (position >= 0) {
    return (
      'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
      '$pointer/deny/$position',
      unknown,
    );
  }
  return permitted != null && !permitted.contains(edge['specifier'])
      ? ('EXTERNAL_DEPENDENCY_NOT_ALLOWED', '$pointer/allow', unknown)
      : (null, null, unknown);
}

// Finite supplied facts identify one wire-distinguishable occurrence, never a URI.
Object _namedFileSelector(Map<String, Object?> edge) {
  final range = edge['source_range'] as Map<String, Object?>;
  final start = range['start'] as Map<String, Object?>;
  final end = range['end'] as Map<String, Object?>;
  final resolution = edge['resolution'] as Map<String, Object?>;
  return (
    edge['project_id'],
    edge['context_id'],
    edge['source'],
    (range['path'], start['line'], start['column'], end['line'], end['column']),
    edge['kind'],
    edge['specifier'],
    edge['type_only'],
    resolution['kind'],
    resolution['identity'],
  );
}

Map<Object, String?> _indexNamedFiles(List<Map<String, Object?>> facts) {
  final index = <Object, String?>{};
  for (final fact in facts) {
    final selector = _namedFileSelector(fact['edge'] as Map<String, Object?>);
    _require(
      !index.containsKey(selector),
      'duplicate finite occurrence file fact',
    );
    index[selector] = fact['file'] as String?;
  }
  return index;
}

// Each independently supplied finite evidence role remains explicit.
// ignore: number-of-parameters
void verifyLinked(
  Map<String, Object?> result,
  Map<String, Object?> policy, {
  Map<String, String> namedKeys = const {},
  List<Map<String, Object?>> namedFiles = const [],
  List<Map<String, Object?>> declarations = const [],
  List<Map<String, Object?>> declarationScans = const [],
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
    _verifyCheckDiagnostics(
      payload,
      policy,
      (keys: namedKeys, files: _indexNamedFiles(namedFiles)),
      (declarations: declarations, scans: declarationScans),
    );
  }
}

// Finite declaration comparison checks complete context independently of Plan.
void _verifySubsystemDetail(
  Map<String, Object?> detail,
  Map<String, Object?> policy,
) {
  final subsystems = ((policy['subsystems'] ?? <Object?>[]) as List<Object?>)
      .cast<Map<String, Object?>>();
  final declaration = subsystems
      .where((s) => s['id'] == detail['id'])
      .firstOrNull;
  _require(declaration != null, 'selected declared subsystem');
  final selected = declaration as Map<String, Object?>;
  _verifyAncestry(detail, selected, policy);
  _require(
    detail['responsibility'] == selected['responsibility'],
    'selected subsystem responsibility',
  );
  _require(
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
    ('subsystem', policy['subsystems'] ?? <Object?>[]),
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
        in ((policy['subsystems'] ?? <Object?>[]) as List<Object?>)
            .cast<Map<String, Object?>>())
      s['id']: s,
  };
  final rows = (payload['subsystems'] as List<Object?>)
      .cast<Map<String, Object?>>();
  _require(
    rows.length == declarations.length,
    'complete linked subsystem catalogue',
  );
  for (final row in rows) {
    final declared = declarations.remove(row['id']);
    _require(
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
  _require(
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
    _require(
      (endpoint['owner_id'], endpoint['ownership']) ==
          ownership(policy, endpoint['path'] as String),
      'ownership differs from linked policy',
    );
  }
}

// Compare principal violations and independent target unknowns in one finite contract.
// Same-pass declaration outcomes and owned pointer scopes avoid reevaluation.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void _verifyCheckDiagnostics(
  Map<String, Object?> payload,
  Map<String, Object?> policy,
  ({Map<String, String> keys, Map<Object, String?> files}) named,
  ({List<Map<String, Object?>> declarations, List<Map<String, Object?>> scans})
  declarationEvidence,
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
  final edgeDiagnostics = _edgeDiagnostics(policy, edges, named);
  final declarations = _declarationDiagnostics(
    policy,
    declarationEvidence.declarations,
  );
  final expected = [
    ...edgeDiagnostics.violations,
    ...declarations.violations,
    ..._requiredDiagnostics(
      policy,
      declarationEvidence.declarations,
      declarationEvidence.scans,
    ),
  ];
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
        diagnostic['message'],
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

// These are independently supplied finite complete-scan facts, not native proof.
// Presence must be from the exact main file, binding and native collection.
// Finite exact binding/file/section absence and first pointers form one oracle.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
List<List<Object?>> _requiredDiagnostics(
  Map<String, Object?> policy,
  List<Map<String, Object?>> declarations,
  List<Map<String, Object?>> scans,
) {
  final external = policy['external_dependencies'] as Map<String, Object?>?;
  final bindings = (external?['packages'] as List<Object?>? ?? const [])
      .cast<Map<String, Object?>>();
  final expected = <List<Object?>>[];
  for (final (index, binding) in bindings.indexed) {
    final root = normalize('${binding['root']}/');
    final file = '${root == './' ? '' : root}pubspec.yaml';
    for (final section in ['dependencies', 'dev_dependencies']) {
      final rule = binding[section] as Map<String, Object?>?;
      final required = rule?['required'] as List<Object?>? ?? const [];
      final complete = scans.any(
        (scan) =>
            scan['project'] == binding['project'] &&
            normalize('${scan['root']}/') == root &&
            scan['file'] == file &&
            scan['section'] == section &&
            scan['names_complete'] == true,
      );
      if (!complete) continue;
      for (var position = 0; position < required.length; position++) {
        final name = required[position];
        if (required.indexOf(name) != position) continue;
        final present = declarations.any(
          (row) =>
              row['project'] == binding['project'] &&
              normalize('${row['root']}/') == root &&
              row['file'] == file &&
              row['section'] == section &&
              row['name'] == name,
        );
        if (present) continue;
        expected.add([
          'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
          '/external_dependencies/packages/$index/$section/required/$position',
          file,
          null,
          binding['project'],
          name,
          section,
        ]);
      }
    }
  }
  return expected;
}

// Bounded independently supplied raw names are separate from source proof keys.
// The finite binding/section/name decision retains one principal allow/deny
// pointer and actual-file diagnostic attribution, without a production predicate.
// Keep this independent finite decision and its complete expected evidence together.
// ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code, maintainability-index
({
  List<List<Object?>> violations,
  List<List<Object?>> unknowns,
  Set<String> pathScopes,
})
_declarationDiagnostics(
  Map<String, Object?> policy,
  List<Map<String, Object?>> declarations,
) {
  final external = policy['external_dependencies'] as Map<String, Object?>?;
  final bindings = (external?['packages'] as List<Object?>? ?? const [])
      .cast<Map<String, Object?>>()
      .toList();
  final placements =
      external?['declarations'] as Map<String, Object?>? ?? const {};
  final violations = <List<Object?>>[];
  final unknowns = <List<Object?>>[];
  final pathScopes = <String>{};
  for (final row in declarations) {
    final root = normalize('${row['root']}/');
    final index = bindings.indexWhere(
      (binding) =>
          binding['project'] == row['project'] &&
          normalize('${binding['root']}/') == root,
    );
    _require(
      index >= 0 &&
          row['file'] != null &&
          [
            'dependencies',
            'dev_dependencies',
            'dependency_overrides',
          ].contains(row['section']) &&
          (placements.isNotEmpty ||
              bindings[index].containsKey(row['section'])),
      'finite declaration requires an explicit selected binding/section',
    );
    final rule =
        bindings[index][row['section']] as Map<String, Object?>? ?? const {};
    final constraints = rule['constraints'] as Map<String, Object?>?;
    final constraint = constraints?[row['name']] as Map<String, Object?>?;
    final pathPointer =
        '/external_dependencies/packages/$index/${row['section']}/constraints/${row['name']}';
    if (constraint != null) pathScopes.add(pathPointer);
    final allowed = placements['package:${row['name']}'] as List<Object?>?;
    if (allowed != null &&
        !allowed.cast<Map<String, Object?>>().any(
          (reference) =>
              reference['project'] == row['project'] &&
              normalize('${reference['root']}/') == root,
        )) {
      violations.add([
        'PACKAGE_DEPENDENCY_WRONG_ROOT',
        '/external_dependencies/declarations/package:${row['name']}',
        row['file'],
        null,
        row['project'],
        row['name'],
        row['section'],
      ]);
      continue;
    }
    final deny = rule['deny'] as List<Object?>? ?? const [];
    final allow = rule['allow'] as List<Object?>?;
    final denied = deny.indexOf(row['name']);
    String? code = 'PACKAGE_DEPENDENCY_NOT_ALLOWED';
    String? pointer =
        '/external_dependencies/packages/$index/${row['section']}/${denied >= 0 ? 'deny/$denied' : 'allow'}';
    if (denied < 0 && (allow == null || allow.contains(row['name']))) {
      if (constraint == null) continue;
      final result = _pathDeclarationDecision(
        policy,
        bindings[index],
        bindings,
        row,
        constraint,
        pathPointer,
      );
      code = result.$1;
      pointer = result.$2;
      if (code == null) continue;
    }
    final expected = code == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED'
        ? unknowns
        : violations;
    expected.add([
      code,
      pointer,
      row['file'],
      null,
      row['project'],
      row['name'],
      row['section'],
      if (code == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED')
        pointer == pathPointer ? 'name' : (pointer ?? '').split('/').last,
    ]);
  }
  return (violations: violations, unknowns: unknowns, pathScopes: pathScopes);
}

// Physical statuses are independent finite inputs, not inferred from URI spelling.
// One principal-stage chain keeps the independent finite oracle and original
// occurrence attribution together; no production predicate supplies expectations.
// ignore: number-of-parameters, source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
(String?, String?) _pathDeclarationDecision(
  Map<String, Object?> policy,
  Map<String, Object?> source,
  List<Map<String, Object?>> bindings,
  Map<String, Object?> row,
  Map<String, Object?> constraint,
  String pointer,
) {
  final detail = row['detail'] as Map<String, Object?>?;
  _require(
    detail != null,
    'finite constrained declaration needs independent details',
  );
  final fact =
      detail ?? (throw const FormatException('Missing independent details.'));
  const violation = 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION';
  const unknown = 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED';
  if (fact['source_form'] == 'unknown') return (unknown, '$pointer/source');
  if (fact['source_form'] != 'path') return (violation, '$pointer/source');
  for (final stage in ['root', 'target_name', 'entry']) {
    final status = fact['${stage}_status'];
    _require(
      ['valid', 'invalid', 'unknown'].contains(status),
      'finite detail status',
    );
    final stagePointer = stage == 'root'
        ? '$pointer/roots'
        : stage == 'entry'
        ? '$pointer/entrypoint'
        : pointer;
    if (status == 'unknown') return (unknown, stagePointer);
    if (status == 'invalid' ||
        (stage == 'target_name' && fact['target_name'] != row['name'])) {
      return (violation, stagePointer);
    }
  }
  final matched = (fact['matched_bindings'] as List<Object?>)
      .cast<Map<String, Object?>>();
  _require(
    matched.isNotEmpty,
    'finite admitted root needs actual matched bindings',
  );
  final permitted = (constraint['roots'] as List<Object?>)
      .cast<Map<String, Object?>>();
  if (matched.any(
    (actual) => !permitted.any(
      (ref) =>
          ref['project'] == actual['project'] &&
          normalize('${ref['root']}/') == normalize('${actual['root']}/'),
    ),
  )) {
    return (violation, '$pointer/roots');
  }
  final entry = fact['entry_path'] as String;
  final target = ownership(policy, entry);
  if (target.$2 != 'owned') {
    return (
      switch (target.$2) {
        'excluded' => 'LOCAL_TARGET_EXCLUDED',
        'outside_scope' => 'LOCAL_TARGET_OUTSIDE_SCOPE',
        _ => 'LOCAL_TARGET_UNOWNED',
      },
      null,
    );
  }
  if (fact['target_roles_admitted'] != true) {
    return (unknown, '$pointer/entrypoint');
  }
  for (final ref in matched) {
    final binding = bindings.singleWhere(
      (binding) =>
          binding['project'] == ref['project'] &&
          normalize('${binding['root']}/') == normalize('${ref['root']}/'),
    );
    if (_manifestRole(policy, binding) != target.$1) {
      return (violation, '$pointer/entrypoint');
    }
  }
  if (fact['source_role_admitted'] != true) {
    return (unknown, '$pointer/entrypoint');
  }
  final permission = decide(
    policy,
    _manifestRole(policy, source) ??
        (throw const FormatException('Unresolved source role.')),
    entry,
    mode: 'owner-path',
  );
  if (permission.$1 != 'denied') return (null, null);
  return (
    switch (permission.$2) {
      'target_not_public' => 'TARGET_NOT_PUBLIC',
      'layer_not_allowed' => 'LAYER_DEPENDENCY_NOT_ALLOWED',
      _ => 'DEPENDENCY_NOT_ALLOWED',
    },
    permission.$3,
  );
}

({List<List<Object?>> violations, List<List<Object?>> unknowns})
_edgeDiagnostics(
  Map<String, Object?> policy,
  List<Map<String, Object?>> edges,
  ({Map<String, String> keys, Map<Object, String?> files}) named,
) {
  final violations = <List<Object?>>[];
  final unknowns = <List<Object?>>[];
  for (final edge in edges) {
    final (code, pointer, fileUnknown) = _edgeDecision(
      policy,
      edge,
      named.keys,
      named.files,
    );
    if (code != null) {
      violations.add([
        code,
        pointer,
        edge['source'],
        edge['source_range'],
        edge['project_id'],
      ]);
    }
    if (fileUnknown) {
      unknowns.add([
        'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
        null,
        edge['source'],
        edge['source_range'],
        edge['project_id'],
      ]);
    }
  }
  return (violations: violations, unknowns: unknowns);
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
              ((diagnostic[5] as String).startsWith(
                    'Dependency ${value[5]} in ${value[6]} ',
                  ) &&
                  (value.length == 7 ||
                      (diagnostic[5] as String).endsWith(
                        'cannot satisfy ${value[7]}.',
                      )))),
    );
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
  final subsystems = (policy['subsystems'] ?? <Object?>[]) as List<Object?>;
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
  _require(
    node['parent_id'] == declaration['parent'] &&
        (node['ancestor_ids'] as List<Object?>).join('/') ==
            ancestors.join('/'),
    'ancestry differs from linked policy',
  );
}
