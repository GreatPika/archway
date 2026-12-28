import '../../compatibility/lexical_reference.dart' show normalize;
import 'policy.dart' show bindingFormat, decide, manifestRole, ownership;
import 'validation.dart' show escapePointerSegment, require;

// These are independently supplied finite complete-scan facts, not native proof.
// Presence must be from the exact main file, binding and native collection.
// Finite exact binding/file/section absence and first pointers form one oracle.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
List<List<Object?>> requiredDiagnostics(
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
    final format = bindingFormat(policy, binding);
    final file = '${root == './' ? '' : root}${format.mainManifestBasename}';
    for (final section
        in format.declarationSections.entries
            .where((section) => section.value)
            .map((section) => section.key)) {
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
declarationDiagnostics(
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
    require(
      index >= 0 &&
          row['file'] != null &&
          bindingFormat(
            policy,
            bindings[index],
          ).declarationSections.containsKey(row['section']) &&
          (placements.isNotEmpty ||
              bindings[index].containsKey(row['section'])),
      'finite declaration requires an explicit selected binding/section',
    );
    final rule =
        bindings[index][row['section']] as Map<String, Object?>? ?? const {};
    final constraints = rule['constraints'] as Map<String, Object?>?;
    final constraint = constraints?[row['name']] as Map<String, Object?>?;
    final pathPointer =
        '/external_dependencies/packages/$index/${row['section']}/constraints/${escapePointerSegment(row['name'] as String)}';
    if (constraint != null) pathScopes.add(pathPointer);
    final key = bindingFormat(
      policy,
      bindings[index],
    ).packageKey(row['name'] as String);
    final allowed = placements[key] as List<Object?>?;
    if (allowed != null &&
        !allowed.cast<Map<String, Object?>>().any(
          (reference) =>
              reference['project'] == row['project'] &&
              normalize('${reference['root']}/') == root,
        )) {
      violations.add([
        'PACKAGE_DEPENDENCY_WRONG_ROOT',
        '/external_dependencies/declarations/${escapePointerSegment(key)}',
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
  require(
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
    require(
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
  require(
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
    if (manifestRole(policy, binding) != target.$1) {
      return (violation, '$pointer/entrypoint');
    }
  }
  if (fact['source_role_admitted'] != true) {
    return (unknown, '$pointer/entrypoint');
  }
  final permission = decide(
    policy,
    manifestRole(policy, source) ??
        (throw const FormatException('Unresolved source role.')),
    entry,
    mode: 'owner-path',
  );
  if (permission.$1 != 'denied') return (null, null);
  return (
    switch (permission.$2) {
      'target_not_public' => 'TARGET_NOT_PUBLIC',
      _ => 'DEPENDENCY_NOT_ALLOWED',
    },
    permission.$3,
  );
}
