import '../../tool/validation/json_values.dart';

/// Structural JSON Schema validation and these semantic invariants are separate.
/// This finite specification does not execute Archway or certify compilers.
// The finite oracle checks related envelope, coverage, identity, and edge invariants against the same result.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void invariants(Map<String, Object?> result) {
  final p = result['payload'];
  final command = result['command'];
  if (p is! Map<String, Object?>) return;
  if (command == 'node') {
    if (p['mode'] != 'catalogue' && p['node'] != null) {
      _sortedUnique(
        (p['node'] as Map<String, Object?>)['public'] as List<Object?>,
        'unique sorted normalized public',
      );
    }
    if (p['mode'] == 'catalogue') {
      _require(
        p['total'] ==
            (p['nodes'] as List<Object?>).length + (p['omitted'] as num),
        'total = returned + omitted',
      );
      _sortedUnique([
        for (final node
            in (p['nodes'] as List<Object?>).cast<Map<String, Object?>>())
          node['id'],
      ], 'unique sorted catalogue');
    }
    if (p['mode'] == 'path') {
      _require(
        (p['node'] != null) ==
            ((p['ownership'] as Map<String, Object?>)['ownership'] == 'owned'),
        'node presence follows ownership',
      );
    }
  }
  if (command == 'allows') {
    final from = p['from'] as Map<String, Object?>?;
    final to = p['to'] as Map<String, Object?>?;
    final same = p['mode'] == 'ids'
        ? p['from_id'] == p['to_id']
        : (from as Map<String, Object?>)['owner_id'] != null &&
              from['owner_id'] == (to as Map<String, Object?>)['owner_id'];
    if (same) {
      _require(p['policy_decision'] == 'allowed', 'same owner is allowed');
    }
    _require(
      (p['reason'] == 'same_owner') == same,
      'same_owner reason exactly matches ownership',
    );
  }
  if (command == 'init') {
    final created = (p['created_paths'] as List<Object?>).toSet();
    _require(
      created.containsAll(p['residual_paths'] as List<Object?>),
      'residual subset of created',
    );
    _require(
      created
          .intersection((p['conflicting_paths'] as List<Object?>).toSet())
          .isEmpty,
      'never create existing target',
    );
    _require(
      p['dry_run'] != true ||
          sameJson([
            for (final file
                in (p['planned_files'] as List<Object?>)
                    .cast<Map<String, Object?>>())
              file['path'],
          ], p['planned_paths']),
      'dry-run contains each planned file in order',
    );
  }
  if (command == 'check') {
    final observed = p['observed'] as Map<String, Object?>;
    final coverage = p['coverage'] as Map<String, Object?>;
    final files = (coverage['files'] as List<Object?>)
        .cast<Map<String, Object?>>();
    final projects = (coverage['projects'] as List<Object?>)
        .cast<Map<String, Object?>>();
    final facts = p['facts'] as Map<String, Object?>;
    final edges = (facts['edges'] as List<Object?>)
        .cast<Map<String, Object?>>();
    _require(observed['files'] == files.length, 'corpus count');
    _require(
      observed['analyzed_files'] ==
          files
              .where(
                (file) => ['complete', 'partial'].contains(file['analysis']),
              )
              .length,
      'analyzed count',
    );
    _require(observed['edges'] == edges.length, 'edge count');
    for (final edge in edges) {
      final range = edge['source_range'] as Map<String, Object?>;
      _require(
        _positionOrder(
              range['start'] as Map<String, Object?>,
              range['end'] as Map<String, Object?>,
            ) <
            0,
        'nonempty edge span',
      );
      _require(range['path'] == edge['source'], 'edge range source match');
    }
    _require(
      (observed['analyzed_files'] as num) <= (observed['files'] as num),
      'analyzed <= corpus',
    );
    _require(p['projects'] == projects.length, 'project count');
    final known = {
      for (final project in projects)
        for (final context
            in (project['contexts'] as List<Object?>)
                .cast<Map<String, Object?>>())
          (project['project_id'], context['context_id']),
    };
    for (final file in files) {
      _require(
        (file['candidates'] as List<Object?>)
            .cast<Map<String, Object?>>()
            .every(
              (candidate) => known.contains((
                candidate['project_id'],
                candidate['context_id'],
              )),
            ),
        'candidate descriptor exists',
      );
    }
    _require(
      edges.every(
        (edge) => known.contains((edge['project_id'], edge['context_id'])),
      ),
      'edge descriptor exists',
    );
    final byPath = {for (final file in files) file['path']: file};
    for (final edge in edges) {
      _require(byPath.containsKey(edge['source']), 'edge source in corpus');
      _require(
        ((byPath[edge['source']] as Map<String, Object?>)['candidates']
                as List<Object?>)
            .cast<Map<String, Object?>>()
            .any(
              (candidate) => sameJson(candidate, {
                'project_id': edge['project_id'],
                'context_id': edge['context_id'],
              }),
            ),
        'fact context must be source candidate',
      );
    }
    if (p['policy_valid'] == true) {
      _require(
        ((p['input_identity'] as Map<String, Object?>)['inputs']
                as List<Object?>)
            .cast<Map<String, Object?>>()
            .any(
              (input) =>
                  input['kind'] == 'policy' &&
                  input['presence'] == 'present' &&
                  input['hash'] == result['policy_hash'],
            ),
        'valid policy evidence matches envelope hash',
      );
    }
    for (final file in files) {
      if (file['assignment'] == 'assigned') {
        _require(
          sameJson(file['candidates'], [
            {
              'project_id': file['project_id'],
              'context_id': file['context_id'],
            },
          ]),
          'selected candidate',
        );
      }
    }
    if (p['analysis_complete'] == true) {
      _require(
        files.every(
          (file) =>
              file['assignment'] == 'assigned' &&
              file['analysis'] == 'complete',
        ),
        'complete file coverage',
      );
      _require(
        projects.every((project) => project['status'] == 'complete'),
        'complete projects',
      );
      _require(
        (p['input_identity'] as Map<String, Object?>)['rechecked'] == true &&
            ((p['input_identity'] as Map<String, Object?>)['changed_inputs']
                    as List<Object?>)
                .isEmpty,
        'complete stable identity',
      );
    }
    if (result['status'] == 'incomplete') {
      _require(
        (p['unknowns'] as List<Object?>).isNotEmpty ||
            (p['tool_errors'] as List<Object?>).isNotEmpty,
        'incomplete requires reason',
      );
    }
    _require(
      (p['warnings'] as List<Object?>).cast<Map<String, Object?>>().every(
        (d) => d['severity'] == 'warning',
      ),
      'warning severity',
    );
    for (final key in ['violations', 'unknowns', 'tool_errors']) {
      _require(
        (p[key] as List<Object?>).cast<Map<String, Object?>>().every(
          (d) => d['severity'] == 'error',
        ),
        'error severity',
      );
    }
  }
  _visitRanges(result);
}

int _positionOrder(Map<String, Object?> start, Map<String, Object?> end) {
  final line = (start['line'] as num).compareTo(end['line'] as num);
  return line != 0
      ? line
      : (start['column'] as num).compareTo(end['column'] as num);
}

void _visitRanges(Object? value) {
  if (value is Map<String, Object?>) {
    if (value.length == 3 &&
        value.keys.toSet().containsAll(['path', 'start', 'end'])) {
      _require(
        _positionOrder(
              value['start'] as Map<String, Object?>,
              value['end'] as Map<String, Object?>,
            ) <=
            0,
        'ordered source range',
      );
    }
    value.values.forEach(_visitRanges);
  } else if (value is List<Object?>) {
    value.forEach(_visitRanges);
  }
}

void _sortedUnique(List<Object?> values, String message) {
  final sorted = values.cast<String>().toSet().toList()..sort(compareUnicode);
  _require(sameJson(values, sorted), message);
}

void _require(bool valid, String message) {
  if (!valid) throw FormatException(message);
}

/// This self-contained export schema uses direct top-level definition references.
// The independent reference walk binds discovery and unreachable definitions to the same schema.
// ignore: halstead-volume
void verifyExportDefinitionReachability(Map<String, Object?> schema) {
  final definitions = schema[r'$defs'] as Map<String, Object?>;
  final reachable = <String>{};
  void visit(Object? value) {
    if (value is Map<String, Object?>) {
      if (value.containsKey(r'$ref')) {
        final reference = value[r'$ref'] as String;
        const prefix = r'#/$defs/';
        _require(
          reference.startsWith(prefix),
          'export schema reference must be local',
        );
        final name = reference.replaceFirst(prefix, '');
        _require(
          definitions.containsKey(name),
          'export schema dangling reference: $reference',
        );
        if (reachable.add(name)) visit(definitions[name]);
      }
      for (final entry in value.entries) {
        if (entry.key != r'$defs') visit(entry.value);
      }
    } else if (value is List<Object?>) {
      value.forEach(visit);
    }
  }

  visit(schema);
  final unused = definitions.keys.toSet().difference(reachable);
  _require(unused.isEmpty, 'export schema unreachable definitions: $unused');
}
