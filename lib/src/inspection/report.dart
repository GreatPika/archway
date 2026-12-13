import 'dart:convert';

import '../plan/repository_path.dart';

/// Inspection-owned result; CLI supplies the versioned transport envelope.
class Report {
  final String status;
  final String? policyHash;
  final Map<String, Object?> payload;
  final List<Map<String, Object?>> diagnostics;
  final String? adapterVersion;
  final String? analysisRuntimeVersion;

  /// Distinct failed source assignments from the finalized unique coverage rows.
  int get failedAssignmentCount {
    final coverage = payload['coverage'] as Map<String, Object?>;
    final files = coverage['files'] as List<Object?>;
    return files
        .where((row) => (row as Map<String, Object?>)['assignment'] == 'failed')
        .length;
  }

  Report(
    this.status,
    this.policyHash,
    this.payload,
    this.diagnostics, {
    this.adapterVersion,
    this.analysisRuntimeVersion,
  });
}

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
}) => {
  'code': code,
  'severity': severity,
  'message': message,
  'rule_pointer': pointer,
  'source_range': range,
  'project_id': project,
  'path': path,
  'recovery_hints': List<String>.unmodifiable(recoveryHints),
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
  return 0;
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
        ? _compareRanges(a[key], b[key])
        : _nullableCompare(a[key], b[key]);
    if (c != 0) return c;
  }
  return 0;
}

/// Apply the contract order, retaining one copy of each complete JSON value.
void finalizeInspectionValues(
  List<Map<String, Object?>> values,
  int Function(Map<String, Object?>, Map<String, Object?>) compare,
) {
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
