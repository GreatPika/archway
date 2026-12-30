import '../../compatibility/lexical_reference.dart' show normalize;
import 'policy.dart'
    show
        decide,
        forUseKind,
        isTypeScriptProject,
        ownership,
        directLocalPointers,
        directNamedPointers;
import 'validation.dart' show escapePointerSegment, require;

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
  final (_, reason, pointer) = decide(
    policy,
    edge['source'] as String,
    target,
    mode: 'local-edge',
  );
  return (
    {
      'not_allowed': 'DEPENDENCY_NOT_ALLOWED',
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
      '/external_dependencies/owners/${escapePointerSegment(key)}',
      false,
    );
  }
  final index = deny.indexOf(key);
  final base = '/external_dependencies/modules/${escapePointerSegment(module)}';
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
    require(
      namedFiles.containsKey(selector),
      'finite target edge requires an explicit occurrence file fact',
    );
    file = namedFiles[selector];
  }
  final needsFile =
      forbiddenFiles.isNotEmpty || permittedFiles?.isNotEmpty == true;
  final unknown = needsFile && file == null && permittedFiles?.isEmpty != true;
  final targetPointer =
      '$base/entrypoints/${escapePointerSegment(key)}/targets';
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
  final pointer = '$base/entrypoints/${escapePointerSegment(key)}/specifiers';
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

Map<Object, String?> indexNamedFiles(List<Map<String, Object?>> facts) {
  final index = <Object, String?>{};
  for (final fact in facts) {
    final selector = _namedFileSelector(fact['edge'] as Map<String, Object?>);
    require(
      !index.containsKey(selector),
      'duplicate finite occurrence file fact',
    );
    index[selector] = fact['file'] as String?;
  }
  return index;
}

({List<List<Object?>> violations, List<List<Object?>> unknowns})
expectedEdgeDiagnostics(
  Map<String, Object?> policy,
  List<Map<String, Object?>> edges,
  ({Map<String, String> keys, Map<Object, String?> files}) named,
) {
  final violations = <List<Object?>>[];
  final unknowns = <List<Object?>>[];
  for (final edge in edges) {
    final direct = _directEdgeMatches(policy, edge, named);
    for (final pointer in direct.pointers) {
      violations.add(
        _edgeDiagnostic(
          'DEPENDENCY_FORBIDDEN',
          pointer,
          edge,
          finiteDependency(policy, edge, named.keys),
        ),
      );
    }
    final (code, pointer, fileUnknown) = _edgeDecision(
      policy,
      edge,
      named.keys,
      named.files,
    );
    if (code != null) {
      violations.add(
        _edgeDiagnostic(
          code,
          pointer,
          edge,
          finiteDependency(policy, edge, named.keys),
        ),
      );
    }
    if (fileUnknown || direct.unknown) {
      unknowns.add(
        _edgeDiagnostic('EXTERNAL_DEPENDENCY_ANALYSIS_FAILED', null, edge),
      );
    }
  }
  return (violations: violations, unknowns: unknowns);
}

List<Object?> _edgeDiagnostic(
  String code,
  String? pointer,
  Map<String, Object?> edge, [
  Map<String, Object?>? dependency,
]) => [
  code,
  pointer,
  edge['source'],
  edge['source_range'],
  edge['project_id'],
  ?dependency,
];

// Finite local eligibility and independently supplied named proof inputs share one result boundary.
// Splitting this dispatch would duplicate its unknown/key admission rules.
// ignore: halstead-volume
({List<String> pointers, bool unknown}) _directEdgeMatches(
  Map<String, Object?> policy,
  Map<String, Object?> edge,
  ({Map<String, String> keys, Map<Object, String?> files}) named,
) {
  policy = forUseKind(policy, edge['type_only'] == true);
  final resolution = edge['resolution'] as Map<String, Object?>;
  if (resolution['kind'] == 'local' && resolution['path'] is String) {
    return (
      pointers: directLocalPointers(
        policy,
        edge['source'] as String,
        resolution['path'] as String,
      ),
      unknown: false,
    );
  }
  final rules =
      policy['forbidden_dependencies'] as Map<String, Object?>? ?? const {};
  final hasNamed = rules.values.cast<Map<String, Object?>>().any(
    (rule) => (rule['to'] as List<Object?>).cast<Map<String, Object?>>().any(
      (selector) => selector.containsKey('dependency'),
    ),
  );
  if (!hasNamed || !['external', 'builtin'].contains(resolution['kind'])) {
    return (pointers: const [], unknown: false);
  }
  final key = named.keys[resolution['identity']];
  require(key != null, 'direct named facts require independent proved keys');
  final selector = _namedFileSelector(edge);
  final verdict = directNamedPointers(
    policy,
    edge['source'] as String,
    key as String,
    named.files[selector],
  );
  require(
    !verdict.unknown || named.files.containsKey(selector),
    'finite direct target edge requires an explicit occurrence file fact',
  );
  return verdict;
}

/// Independent projection from finite policy and explicitly authored arm identity.
Map<String, Object?> finiteDependency(
  Map<String, Object?> policy,
  Map<String, Object?> edge, [
  Map<String, String> namedKeys = const {},
]) {
  final resolution = edge['resolution'] as Map<String, Object?>;
  final local = resolution['kind'] == 'local';
  final target = local
      ? resolution['path'] as String?
      : namedKeys[resolution['identity']];
  final external = policy['external_dependencies'] as Map<String, Object?>?;
  final owners = external?['owners'] as Map<String, Object?>?;
  return {
    'source': edge['source'],
    'target': target,
    'source_module_id': ownership(policy, edge['source'] as String).$1,
    'target_module_id': target == null
        ? null
        : local
        ? ownership(policy, target).$1
        : owners?[target],
    'kind': edge['kind'],
    'branch':
        isTypeScriptProject(policy, edge['project_id']) ||
            RegExp(r'[^/]\.(?:tsx?|[mc]ts)$')
                .hasMatch(edge['source'] as String) ||
            ['part', 'part_of'].contains(edge['kind'])
        ? null
        : edge['branch'] ?? 0,
  };
}
