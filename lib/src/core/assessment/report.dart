import 'dart:convert';

import '../plan/repository_path.dart';
import 'project_evidence.dart';

/// Inspection-owned result; CLI supplies the versioned transport envelope.
class Report {
  // Optional detached inventory for consumers that need manifest occurrences.
  // Check JSON retains its existing facts schema.
  final List<Map<String, String>> declarations;
  final String status;
  final String? policyHash;
  final Map<String, Object?> payload;
  final List<Map<String, Object?>> diagnostics;
  final List<Map<String, Object?>> projectVersions;

  Iterable<InspectionFactRow> get edges {
    final facts = payload['facts'] as Map<String, Object?>;
    return (facts['edges'] as List<Object?>).cast<InspectionFactRow>();
  }

  /// Distinct failed source assignments from the finalized unique coverage rows.
  int get failedAssignmentCount => _failedCoverageRows(payload).length;

  Report(
    this.status,
    this.policyHash,
    this.payload,
    this.diagnostics, {
    this.declarations = const [],
    List<Map<String, Object?>> projectVersions = const [],
  }) : projectVersions = List.unmodifiable(
         projectVersions.map((row) => Map<String, Object?>.unmodifiable(row)),
       );
}

/// The mandatory file-assignment role shared with its Assessment publisher.
const failedAssignmentCode = 'ANALYSIS_CONTEXT_DISCOVERY_FAILED';
const failedAssignmentMessage = 'Source assignment is failed.';

/// Projects finalized findings without retaining state or changing full evidence.
Map<String, Object?> compactInspection(Map<String, Object?> payload) => {
  for (final field in payload.entries)
    if (!const {'coverage', 'facts', 'input_identity'}.contains(field.key))
      field.key: field.key == 'unknowns' && payload['policy_valid'] == true
          ? _compactUnknowns(payload)
          : field.value,
};

// One ordered projection and its path sets share a traversal so independent
// rows retain their positions; splitting that state obscures first occurrence.
// ignore: halstead-volume
List<Map<String, Object?>> _compactUnknowns(Map<String, Object?> payload) {
  final failed = _failedCoverage(payload);
  final rows = <Map<String, Object?>>[];
  final groups = <String, ({Map<String, Object?> row, Set<String> paths})>{};
  for (final row
      in (payload['unknowns'] as List<Object?>).cast<Map<String, Object?>>()) {
    final path = row['path'];
    if (!_isFailedAssignment(row) || !failed.containsKey(path)) {
      rows.add(row);
      continue;
    }
    final key = _assignmentKey(row, failed[path]);
    final group = groups.putIfAbsent(key, () {
      final projected = {...row};
      rows.add(projected);
      return (row: projected, paths: <String>{});
    });
    group.paths.add(path as String);
  }
  for (final group in groups.values) {
    if (group.paths.length > 1) {
      group.row.remove('path');
      group.row['paths'] = group.paths.toList();
    }
  }
  return rows;
}

String _assignmentKey(Map<String, Object?> row, Object? projects) =>
    jsonEncode([
      _canonicalInspectionValue({
        for (final field in row.entries)
          if (field.key != 'path') field.key: field.value,
      }),
      projects,
    ]);

Iterable<Map<String, Object?>> _failedCoverageRows(
  Map<String, Object?> payload,
) {
  final coverage = payload['coverage'] as Map<String, Object?>;
  return (coverage['files'] as List<Object?>)
      .cast<Map<String, Object?>>()
      .where((row) => row['assignment'] == 'failed');
}

Map<String, Object?> _failedCoverage(Map<String, Object?> payload) => {
  for (final row in _failedCoverageRows(payload))
    row['path'] as String: row['unresolved_project_ids'],
};

bool _isFailedAssignment(Map<String, Object?> row) =>
    row['code'] == failedAssignmentCode &&
    row['message'] == failedAssignmentMessage &&
    row['project_id'] == null &&
    row['source_range'] == null &&
    row['path'] is String;

// This factory owns the diagnostic wire fields; named optional fields avoid
// a parallel mutable builder or an additional transport representation.
// ignore: number-of-parameters
Map<String, Object?> inspectionDiagnostic(
  String code,
  String message, {
  String severity = 'error',
  String? path,
  String? pointer,
  String? project,
  Object? range,
  List<String> recoveryHints = const [],
  Map<String, Object?>? dependency,
  List<Map<String, Object?>>? witness,
}) => {
  'dependency': ?dependency,
  'witness': ?witness,
  'code': code,
  'severity': severity,
  'message': message,
  'rule_pointer': pointer,
  'source_range': range,
  'project_id': project,
  'path': path,
  'recovery_hints': List<String>.unmodifiable(recoveryHints),
};

/// Project admitted endpoints only; raw compiler URIs never enter findings.
Map<String, Object?> dependencyWire(
  DirectDependencyFact fact,
  String? sourceOwner,
  String? targetOwner,
) => {
  'source': fact.source,
  'target': switch (fact.target) {
    DirectLocalTarget(:final path) => path,
    DirectNamedTarget(:final dependencyKey) => dependencyKey,
    DirectUnresolvedTarget() => null,
  },
  'source_module_id': sourceOwner,
  'target_module_id': targetOwner,
  'kind': fact.kind.label,
  'branch': fact.branch,
};

/// Admit only the original portable spelling; diagnostics never repair identity.
String? portableDiagnosticPath(String? path) {
  if (path == null || path.contains('\\')) return null;
  try {
    return normalizeRepositoryPath(path, file: true) == path ? path : null;
  } on FormatException {
    return null;
  }
}

/// Coordinates belong only to their proven source and use one-based UTF-16 units.
Map<String, Object?>? diagnosticSourceRange(String? path, Object? value) {
  if (path == null || value is! Map<String, Object?> || value['path'] != path) {
    return null;
  }
  final start = _diagnosticPosition(value['start']);
  final end = _diagnosticPosition(value['end']);
  if (start == null ||
      end == null ||
      end.line < start.line ||
      end.line == start.line && end.column < start.column) {
    return null;
  }
  return {
    'path': path,
    'start': {'line': start.line, 'column': start.column},
    'end': {'line': end.line, 'column': end.column},
  };
}

({int line, int column})? _diagnosticPosition(Object? value) {
  if (value is! Map<String, Object?>) return null;
  final line = value['line'], column = value['column'];
  if (line is! int || column is! int || line < 1 || column < 1) return null;
  return (line: line, column: column);
}

/// Safe display of already available coordinates when wire anchors are null.
String diagnosticCoordinates(Map<String, Object?> range) {
  final start = range['start'] as Map<String, Object?>;
  final end = range['end'] as Map<String, Object?>;
  return ":${start['line']}:${start['column']}-${end['line']}:${end['column']}";
}

int _nullableCompare(Object? a, Object? b) => a == null
    ? (b == null ? 0 : -1)
    : b == null
    ? 1
    : a is int && b is int
    ? a.compareTo(b)
    : comparePlanText(a.toString(), b.toString());
int _compareRanges(Object? a, Object? b) {
  if (a == null || b == null) return _nullableCompare(a, b);
  final left = a as Map<String, Object?>, right = b as Map<String, Object?>;
  for (final end in ['start', 'end']) {
    for (final coordinate in ['line', 'column']) {
      final c = _nullableCompare(
        (left[end] as Map<String, Object?>)[coordinate],
        (right[end] as Map<String, Object?>)[coordinate],
      );
      if (c != 0) return c;
    }
  }
  return 0;
}

int compareInspectionDiagnostics(
  Map<String, Object?> a,
  Map<String, Object?> b,
) {
  for (final key in [
    'path',
    'source_range',
    'code',
    'rule_pointer',
    'project_id',
    'message',
  ]) {
    final c = key == 'source_range'
        ? _compareRanges(a[key], b[key])
        : _nullableCompare(a[key], b[key]);
    if (c != 0) return c;
  }
  final left = a['dependency'], right = b['dependency'];
  return left is Map<String, Object?> && right is Map<String, Object?>
      ? _nullableCompare(left['branch'], right['branch'])
      : 0;
}

int _compareFactRanges(Map<String, Object?> a, Map<String, Object?> b) {
  if (a is! InspectionFactRow || b is! InspectionFactRow) {
    return _compareRanges(a['source_range'], b['source_range']);
  }
  final left = a.span;
  final right = b.span;
  final startLine = left.startLine.compareTo(right.startLine);
  if (startLine != 0) return startLine;
  final startColumn = left.startColumn.compareTo(right.startColumn);
  if (startColumn != 0) return startColumn;
  final endLine = left.endLine.compareTo(right.endLine);
  return endLine != 0 ? endLine : left.endColumn.compareTo(right.endColumn);
}

int compareInspectionFacts(Map<String, Object?> a, Map<String, Object?> b) {
  for (final key in [
    'source',
    'source_range',
    'kind',
    'specifier',
    'resolution',
    'project_id',
    'context_id',
  ]) {
    final c = key == 'source_range'
        ? _compareFactRanges(a, b)
        : _nullableCompare(a[key], b[key]);
    if (c != 0) return c;
  }
  return 0;
}

/// Source and range lead [compareInspectionFacts]. A distinct prefix proves
/// uniqueness without making a canonical JSON copy of the whole fact.
void finalizeInspectionFacts(List<Map<String, Object?>> facts) {
  if (_strictlyIncreasingPositions(facts)) return;
  final bySource = <String, List<Map<String, Object?>>>{};
  for (final fact in facts) {
    (bySource[fact['source'] as String] ??= []).add(fact);
  }
  final sources = bySource.keys.toList()..sort(comparePlanText);
  facts.clear();
  for (final source in sources) {
    final rows = bySource[source]!;
    if (_strictlyIncreasingPositions(rows)) {
      facts.addAll(rows);
    } else {
      _appendOrderedRanges(rows, facts);
    }
  }
}

bool _strictlyIncreasingPositions(List<Map<String, Object?>> rows) {
  for (var i = 1; i < rows.length; i++) {
    final left = rows[i - 1], right = rows[i];
    final a = left['source'] as String, b = right['source'] as String;
    final order = a == b
        ? _compareFactRanges(left, right)
        : comparePlanText(a, b);
    if (order >= 0) return false;
  }
  return true;
}

void _appendOrderedRanges(
  List<Map<String, Object?>> rows,
  List<Map<String, Object?>> facts,
) {
  // Sort indices, not rows: equal ranges must retain admission order until
  // whole-value deduplication chooses the first spelling of nested maps.
  int compare(int a, int b) => _compareFactRanges(rows[a], rows[b]);
  final order = List.generate(rows.length, (i) => i)
    ..sort((a, b) {
      final range = compare(a, b);
      return range != 0 ? range : a.compareTo(b);
    });
  var start = 0;
  while (start < order.length) {
    var end = start + 1;
    while (end < order.length && compare(order[start], order[end]) == 0) {
      end++;
    }
    if (end == start + 1) {
      facts.add(rows[order[start]]);
    } else {
      final tied = [for (var i = start; i < end; i++) rows[order[i]]];
      finalizeInspectionValues(tied, compareInspectionFacts);
      facts.addAll(tied);
    }
    start = end;
  }
}

/// Apply the contract order, retaining one copy of each complete JSON value.
void finalizeInspectionValues(
  List<Map<String, Object?>> values,
  int Function(Map<String, Object?>, Map<String, Object?>) compare,
) {
  if (values.length < 2) return;
  final unique = <String, Map<String, Object?>>{};
  for (final value in values) {
    unique.putIfAbsent(
      jsonEncode(_canonicalInspectionValue(value)),
      () => value,
    );
  }
  final keys = unique.keys.toList()
    ..sort((a, b) {
      final order = compare(unique[a]!, unique[b]!);
      return order != 0 ? order : comparePlanText(a, b);
    });
  values
    ..clear()
    ..addAll(keys.map((key) => unique[key]!));
}

Object? _canonicalInspectionValue(Object? value) {
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort(comparePlanText);
    return {for (final key in keys) key: _canonicalInspectionValue(value[key])};
  }
  if (value is List) return value.map(_canonicalInspectionValue).toList();
  return value;
}
