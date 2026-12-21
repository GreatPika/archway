import '../core/plan/policy_definition.dart';

class PolicyAdmissionError implements Exception {
  final PolicyDiagnostic diagnostic;
  final List<PolicyDiagnostic> related;
  const PolicyAdmissionError(this.diagnostic, [this.related = const []]);
}
