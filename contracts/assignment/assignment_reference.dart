/// Finite raw decision model, not a simulation or certification of a language SDK.
// Keep lexical eligibility, uncertainty and distinct pairs in one independent
// oracle: splitting them would pass three related accumulators between helpers
// without a separate decision boundary. Production helpers cannot supply this proof.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Map<String, Object?> assign(Map<String, Object?> file) {
  final path = file['path'] as String;
  final extension =
      RegExp(r'[^/](\.[^./]*)$', unicode: true).firstMatch(path)?.group(1) ??
      '';
  final projects = (file['projects'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .where(
        (project) =>
            (project['source_extensions'] as List<Object?>).contains(extension),
      );
  final observations = (file['observations'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final conflicts = (file['conflicted_project_ids'] as List<Object?>? ?? []);
  final unresolved = <String>{};
  final pairs = <(String, String)>{};
  final plural = <String>{};
  var supported = false;
  for (final project in projects) {
    supported = true;
    final id = project['id'] as String;
    if (project['allows_multiple_contexts'] == true) plural.add(id);
    final matching = observations.where((item) => item['project_id'] == id);
    if (matching.isEmpty ||
        matching.any((item) => item['discovery_complete'] != true) ||
        conflicts.contains(id)) {
      unresolved.add(id);
    }
    for (final observation in matching) {
      for (final cell
          in (observation['cells'] as List<Object?>)
              .cast<Map<String, Object?>>()) {
        if (cell['source'] == path) {
          pairs.add((id, cell['context_id'] as String));
        }
      }
    }
  }
  final candidates = pairs.toList()
    ..sort((left, right) {
      final project = _compareText(left.$1, right.$1);
      return project == 0 ? _compareText(left.$2, right.$2) : project;
    });
  return {
    'assignment': !supported
        ? 'unsupported'
        : unresolved.isNotEmpty
        ? 'failed'
        : candidates.isEmpty
        ? 'missing'
        : candidates.length == 1 ||
              (plural.contains(candidates.first.$1) &&
                  candidates.every((pair) => pair.$1 == candidates.first.$1))
        ? 'assigned'
        : 'ambiguous',
    'candidates': [
      for (final pair in candidates)
        {'project_id': pair.$1, 'context_id': pair.$2},
    ],
    'unresolved_project_ids': unresolved.toList()..sort(_compareText),
  };
}

int _compareText(String left, String right) {
  final a = left.runes.iterator;
  final b = right.runes.iterator;
  while (a.moveNext()) {
    if (!b.moveNext()) return 1;
    final order = a.current.compareTo(b.current);
    if (order != 0) return order;
  }
  return b.moveNext() ? -1 : 0;
}
