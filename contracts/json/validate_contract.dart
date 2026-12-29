import '../../tool/validation/json_values.dart';

/// Independently addressable semantic failures used by the finite fixtures.
enum ContractInvariant { candidateDescriptorExists, sameOwnerIsAllowed }

/// Retains the existing format error contract for other validator consumers.
class ContractInvariantFailure extends FormatException {
  const ContractInvariantFailure(this.invariant, String message)
    : super(message);

  final ContractInvariant invariant;
}

/// Structural JSON Schema validation and these semantic invariants are separate.
/// This finite specification does not execute Archway or certify compilers.
void invariants(Map<String, Object?> result) {
  final p = result['payload'];
  final command = result['command'];
  if (p is! Map<String, Object?>) return;
  if (command == 'node') _nodeInvariants(p);
  if (command == 'subsystem') _subsystemInvariants(p);
  if (command == 'allows') _allowsInvariants(p, result['schema_version'] == 7);
  if (command == 'init') _initInvariants(p);
  if (command == 'check') _checkInvariants(result, p);
  _visitRanges(result);
}

void _checkInvariants(Map<String, Object?> result, Map<String, Object?> p) {
  if (p.containsKey('coverage')) _coverageAndFactInvariants(p);
  if (p.containsKey('input_identity')) _policyHashInvariant(result, p);
  final observed = p['observed'] as Map<String, Object?>;
  _require(
    (observed['analyzed_files'] as num) <= (observed['files'] as num),
    'analyzed <= corpus',
  );
  if (p.containsKey('coverage')) {
    _completenessInvariants(result, p);
  } else {
    _incompleteStatusInvariant(result, p);
  }
  _severityInvariants(p);
}

void _subsystemInvariants(Map<String, Object?> p) {
  if (p['mode'] == 'catalogue') {
    final rows = (p['subsystems'] as List<Object?>)
        .cast<Map<String, Object?>>();
    _require(p['total'] == rows.length, 'total = complete subsystem catalogue');
    _sortedUnique([
      for (final row in rows) row['id'],
    ], 'unique sorted subsystems');
    _layerInvariants(p['root_layers']);
  }
  if (p['mode'] == 'id') {
    final detail = p['subsystem'] as Map<String, Object?>;
    _sortedUnique([
      for (final child
          in (detail['children'] as List<Object?>).cast<Map<String, Object?>>())
        child['id'],
    ], 'unique sorted immediate children');
    _layerInvariants(detail['layers']);
  }
}

void _layerInvariants(Object? layers) {
  for (final group
      in (layers as List<Object?>? ?? <Object?>[])
          .cast<Map<String, Object?>>()) {
    _sortedUnique(
      group['members'] as List<Object?>,
      'unique sorted layer members',
    );
  }
}

void _nodeInvariants(Map<String, Object?> p) {
  final public = (p['node'] as Map<String, Object?>?)?['public'];
  if (public is List<Object?>) {
    _sortedUnique(public, 'unique sorted normalized public');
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

void _allowsInvariants(Map<String, Object?> p, bool extended) {
  if (p['mode'] == 'dependency') return;
  final from = p['from'] as Map<String, Object?>?;
  final to = p['to'] as Map<String, Object?>?;
  final same = p['mode'] == 'ids'
      ? p['from_id'] == p['to_id']
      : (from as Map<String, Object?>)['owner_id'] != null &&
            from['owner_id'] == (to as Map<String, Object?>)['owner_id'];
  if (extended &&
      p['mode'] == 'paths' &&
      same &&
      p['policy_decision'] != 'allowed') {
    _require(
      ['use_kind_unknown', 'not_allowed'].contains(p['reason']),
      'same-owner direct prohibition',
    );
    return;
  }
  if (same && p['policy_decision'] != 'allowed') {
    throw const ContractInvariantFailure(
      ContractInvariant.sameOwnerIsAllowed,
      'same owner is allowed',
    );
  }
  _require(
    (p['reason'] == 'same_owner') == same,
    'same_owner reason exactly matches ownership',
  );
}

void _initInvariants(Map<String, Object?> p) {
  final planned = (p['planned_paths'] as List<Object?>).toSet();
  final created = (p['created_paths'] as List<Object?>).toSet();
  final conflicts = p['conflicting_paths'] as List<Object?>;
  _require(
    p['outcome'] != 'created' ||
        sameJson(p['planned_paths'], p['created_paths']),
    'create every planned file in order',
  );
  _require(
    planned.containsAll(created) && planned.containsAll(conflicts),
    'only planned files can be created or conflict',
  );
  _require(
    created.containsAll(p['residual_paths'] as List<Object?>),
    'residual subset of created',
  );
  _require(!conflicts.any(created.contains), 'never create existing target');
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

// This coordinator checks coverage arithmetic and preserves the rejection order
// across counts, edge spans, descriptor references, and source candidates.
// ignore: halstead-volume
void _coverageAndFactInvariants(Map<String, Object?> p) {
  final observed = p['observed'] as Map<String, Object?>;
  final coverage = p['coverage'] as Map<String, Object?>;
  final files = (coverage['files'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final projects = (coverage['projects'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final facts = p['facts'] as Map<String, Object?>;
  final edges = (facts['edges'] as List<Object?>).cast<Map<String, Object?>>();
  _require(observed['files'] == files.length, 'corpus count');
  _require(
    observed['analyzed_files'] ==
        files
            .where((file) => ['complete', 'partial'].contains(file['analysis']))
            .length,
    'analyzed count',
  );
  _require(observed['edges'] == edges.length, 'edge count');
  _edgeSpanInvariants(edges);
  _require(p['projects'] == projects.length, 'project count');
  _descriptorReferences(files, projects, edges);
  _sourceCandidateReferences(files, edges);
}

void _edgeSpanInvariants(List<Map<String, Object?>> edges) {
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
}

void _descriptorReferences(
  List<Map<String, Object?>> files,
  List<Map<String, Object?>> projects,
  List<Map<String, Object?>> edges,
) {
  final known = {
    for (final project in projects)
      for (final context
          in (project['contexts'] as List<Object?>)
              .cast<Map<String, Object?>>())
        (project['project_id'], context['context_id']),
  };
  for (final file in files) {
    final candidates = (file['candidates'] as List<Object?>)
        .cast<Map<String, Object?>>();
    if (candidates.any(
      (candidate) =>
          !known.contains((candidate['project_id'], candidate['context_id'])),
    )) {
      throw const ContractInvariantFailure(
        ContractInvariant.candidateDescriptorExists,
        'candidate descriptor exists',
      );
    }
  }
  _require(
    edges.every(
      (edge) => known.contains((edge['project_id'], edge['context_id'])),
    ),
    'edge descriptor exists',
  );
}

void _sourceCandidateReferences(
  List<Map<String, Object?>> files,
  List<Map<String, Object?>> edges,
) {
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
}

void _policyHashInvariant(Map<String, Object?> result, Map<String, Object?> p) {
  if (p['policy_valid'] != true) return;
  final policies =
      ((p['input_identity'] as Map<String, Object?>)['inputs'] as List<Object?>)
          .cast<Map<String, Object?>>()
          .where((input) => input['kind'] == 'policy');
  final matching = policies.any(
    (input) =>
        input['presence'] == 'present' &&
        input['hash'] == result['policy_hash'],
  );
  final unavailable = policies.isEmpty && _policyBaselineUnavailable(result, p);
  _require(
    matching || unavailable,
    'valid policy evidence matches envelope hash or has qualified baseline refusal',
  );
}

bool _policyBaselineUnavailable(
  Map<String, Object?> result,
  Map<String, Object?> p,
) =>
    result['policy_hash'] != null &&
    p['analysis_complete'] == false &&
    (p['tool_errors'] as List<Object?>).cast<Map<String, Object?>>().any(
      (error) => _policyObservationFailure(error, result['policy_path']),
    );

bool _policyObservationFailure(Map<String, Object?> error, Object? path) =>
    const {
      'INPUT_OBSERVATION_FAILED',
      'INPUT_READ_FAILED',
    }.contains(error['code']) &&
    error['path'] == path &&
    error['severity'] == 'error' &&
    error['project_id'] == null &&
    error['rule_pointer'] == null &&
    error['source_range'] == null;

void _completenessInvariants(
  Map<String, Object?> result,
  Map<String, Object?> p,
) {
  final coverage = p['coverage'] as Map<String, Object?>;
  final files = (coverage['files'] as List<Object?>)
      .cast<Map<String, Object?>>();
  final projects = (coverage['projects'] as List<Object?>)
      .cast<Map<String, Object?>>();
  _selectedCandidateInvariants(files, {
    if (result['schema_version'] == 7)
      for (final project in projects)
        if (project['adapter'] == 'typescript') project['project_id'],
  });
  _completeAnalysisInvariants(p, files, projects);
  _incompleteStatusInvariant(result, p);
}

void _selectedCandidateInvariants(
  List<Map<String, Object?>> files,
  Set<Object?> plural,
) {
  for (final file in files) {
    if (file['assignment'] == 'assigned') {
      final candidates = (file['candidates'] as List<Object?>)
          .cast<Map<String, Object?>>();
      if (candidates.length > 1 && plural.contains(file['project_id'])) {
        _require(
          file['context_id'] == null &&
              candidates.every(
                (pair) => pair['project_id'] == file['project_id'],
              ),
          'single selected project',
        );
        _sortedUnique([
          for (final pair in candidates) pair['context_id'],
        ], 'sorted plural contexts');
        continue;
      }
      _require(
        sameJson(file['candidates'], [
          {'project_id': file['project_id'], 'context_id': file['context_id']},
        ]),
        'selected candidate',
      );
    }
  }
}

void _completeAnalysisInvariants(
  Map<String, Object?> p,
  List<Map<String, Object?>> files,
  List<Map<String, Object?>> projects,
) {
  if (p['analysis_complete'] == true) {
    _require(
      files.every(
        (file) =>
            file['assignment'] == 'assigned' && file['analysis'] == 'complete',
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
}

void _incompleteStatusInvariant(
  Map<String, Object?> result,
  Map<String, Object?> p,
) {
  if (result['status'] == 'incomplete') {
    _require(
      (p['unknowns'] as List<Object?>).isNotEmpty ||
          (p['tool_errors'] as List<Object?>).isNotEmpty,
      'incomplete requires reason',
    );
  }
}

void _severityInvariants(Map<String, Object?> p) {
  _require(
    (p['warnings'] as List<Object?>).cast<Map<String, Object?>>().every(
      (d) => d['severity'] == 'warning',
    ),
    'warning severity',
  );
  for (final key in ['violations', 'unknowns', 'tool_errors']) {
    _require(
      (p[key] as List<Object?>).cast<Map<String, Object?>>().every(
        // Project contributions keep supplied severity in their original channel.
        (d) =>
            d['severity'] == 'error' ||
            key != 'violations' &&
                d['project_id'] != null &&
                const {'warning', 'info'}.contains(d['severity']),
      ),
      'error severity',
    );
  }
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
