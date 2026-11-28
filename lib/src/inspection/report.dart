import 'dart:convert';

import '../plan/repository_path.dart';

/// Inspection-owned result; CLI supplies the versioned transport envelope.
class Report {
  final String status;
  final String? policyHash;
  final Map<String, Object?> payload;
  final List<Map<String, Object?>> diagnostics;
  final Map<String, Object?> toolVersions;
  Report(
    this.status,
    this.policyHash,
    this.payload,
    this.diagnostics,
    this.toolVersions,
  );
  int get exitCode => status == 'ok'
      ? 0
      : status == 'negative'
      ? 1
      : 2;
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
