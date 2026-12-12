import 'plan.dart';
import 'policy_definition.dart';

/// Compare admission-local examples against the candidate generation only.
/// The original rows never become Plan state and no file acquisition is needed.
List<PolicyDiagnostic> evaluatePolicyExamples(Plan plan, List<Object?> rows) {
  if (rows.isEmpty) return const [];
  final failures = <PolicyDiagnostic>[];
  for (var i = 0; i < rows.length; i++) {
    final row = rows[i] as Map<Object?, Object?>;
    final target = row['to'] as Map<Object?, Object?>;
    final permission = plan.pathPermission(
      row['from'] as String,
      target['path'] as String,
    );
    final diagnostic = _exampleDiagnostic(row, permission, '/examples/$i');
    if (diagnostic != null) failures.add(diagnostic);
  }
  return failures;
}

PolicyDiagnostic? _exampleDiagnostic(
  Map<Object?, Object?> row,
  PathPermission permission,
  String pointer,
) {
  final failure = _compareExample(row, permission.decision);
  if (failure == null) return null;
  final unknown = [
    if (permission.from.ownerId == null)
      'from ${permission.from.path}: ${permission.from.ownership}',
    if (permission.to.ownerId == null)
      'to ${permission.to.path}: ${permission.to.ownership}',
  ];
  return PolicyDiagnostic(
    unknown.isEmpty ? 'POLICY_EXAMPLE_MISMATCH' : 'POLICY_EXAMPLE_UNEVALUABLE',
    'error',
    unknown.isEmpty
        ? failure
        : '$failure Ownership unavailable: ${unknown.join('; ')}.',
    pointer,
  );
}

String? _compareExample(Map<Object?, Object?> row, PolicyDecision actual) {
  final expected = row['expect'] as String;
  final reason = row['reason'] as String?;
  if (actual.decision == expected &&
      (reason == null || actual.reason == reason)) {
    return null;
  }
  final expectation = reason == null ? expected : '$expected/$reason';
  final pointer = actual.rulePointer;
  return 'Example expected $expectation; actual ${actual.decision}/${actual.reason}. '
      'The decision or asserted reason differs.${pointer == null ? '' : ' Governing policy: $pointer.'}';
}
