import '../core/plan/plan.dart';
import '../core/plan/policy_definition.dart';
import '../core/plan/repository_path.dart';

/// Compare admission-local examples against the candidate generation only.
/// The original rows never become Plan state and no file acquisition is needed.
List<PolicyDiagnostic> evaluatePolicyExamples(Plan plan, List<Object?> rows) {
  if (rows.isEmpty) return const [];
  final failures = <PolicyDiagnostic>[];
  for (var i = 0; i < rows.length; i++) {
    final row = rows[i] as Map<Object?, Object?>;
    final diagnostic = _exampleDiagnostic(plan, row, '/examples/$i');
    if (diagnostic != null) failures.add(diagnostic);
  }
  return failures;
}

typedef _ExampleVerdict = ({
  PolicyDecision decision,
  List<String> unknownOwnership,
  bool priorityUnknown,
});

// One row's local or named decision carries only the ownership and priority
// evidence needed by the common comparator; splitting it would fragment admission.
_ExampleVerdict _exampleVerdict(Plan plan, Map<Object?, Object?> row) {
  final target = row['to'] as Map<Object?, Object?>;
  if (target.containsKey('path')) {
    final permission = plan.pathPermission(
      row['from'] as String,
      target['path'] as String,
    );
    return (
      decision: permission.decision,
      unknownOwnership: [
        if (permission.from.ownerId == null)
          'from ${permission.from.path}: ${permission.from.ownership}',
        if (permission.to.ownerId == null)
          'to ${permission.to.path}: ${permission.to.ownership}',
      ],
      priorityUnknown: false,
    );
  }
  return _namedExampleVerdict(plan, row);
}

// Direct precedence, ordinary denial and unavailable entry proof form one hypothetical verdict.
// Keep this arbitration together so pinned and unpinned examples share the same evidence.
// ignore: source-lines-of-code, halstead-volume
_ExampleVerdict _namedExampleVerdict(Plan plan, Map<Object?, Object?> row) {
  final target = row['to'] as Map<Object?, Object?>;
  final source = plan.owner(row['from'] as String);
  final module = source.ownerId;
  if (module == null) {
    return (
      decision: const PolicyDecision('undetermined', 'ownership_unknown'),
      unknownOwnership: ['from ${source.path}: ${source.ownership}'],
      priorityUnknown: false,
    );
  }
  final file = target['target_file'] as String?;
  final direct = plan.directNamedMatches(
    source.path,
    target['dependency'] as String,
    file == null ? null : normalizeRepositoryPath(file, file: true),
    sourceOwnership: source,
  );
  if (direct.rules.isNotEmpty) {
    return (
      decision: PolicyDecision(
        'denied',
        'not_allowed',
        direct.rules.first.pointer,
      ),
      unknownOwnership: const [],
      priorityUnknown: false,
    );
  }
  final verdict = plan.nonlocalUseVerdicts(
    module,
    target['dependency'] as String,
    example: true,
    specifier: target['specifier'] as String?,
    targetFile: file == null ? null : normalizeRepositoryPath(file, file: true),
  );
  return (
    decision: direct.needsEntry && verdict.decision.decision != 'denied'
        ? const PolicyDecision('undetermined', 'external_target_unknown')
        : verdict.decision,
    unknownOwnership: const [],
    priorityUnknown:
        (direct.needsEntry || verdict.fileUnknown) &&
        verdict.decision.decision == 'denied',
  );
}

PolicyDiagnostic? _exampleDiagnostic(
  Plan plan,
  Map<Object?, Object?> row,
  String pointer,
) {
  final verdict = _exampleVerdict(plan, row);
  final failure = _compareExample(
    row,
    verdict.decision,
    priorityUnknown: verdict.priorityUnknown,
  );
  if (failure == null) return null;
  final unevaluable =
      verdict.decision.decision == 'undetermined' ||
      (verdict.priorityUnknown && row.containsKey('reason'));
  return PolicyDiagnostic(
    unevaluable ? 'POLICY_EXAMPLE_UNEVALUABLE' : 'POLICY_EXAMPLE_MISMATCH',
    'error',
    verdict.unknownOwnership.isEmpty
        ? failure
        : '$failure Ownership unavailable: ${verdict.unknownOwnership.join('; ')}.',
    pointer,
  );
}

String? _compareExample(
  Map<Object?, Object?> row,
  PolicyDecision actual, {
  bool priorityUnknown = false,
}) {
  final expected = row['expect'] as String;
  final reason = row['reason'] as String?;
  if (actual.decision == expected &&
      (reason == null || (!priorityUnknown && actual.reason == reason))) {
    return null;
  }
  final expectation = reason == null ? expected : '$expected/$reason';
  final pointer = actual.rulePointer;
  final attribution = pointer == null
      ? ''
      : priorityUnknown
      ? ' Independent literal policy: $pointer.'
      : ' Governing policy: $pointer.';
  final uncertainty = priorityUnknown
      ? ' Independent literal denial is known; priority reason unknown because the earlier target_file decision is unavailable.'
      : '';
  return 'Example expected $expectation; actual ${actual.decision}/${actual.reason}. '
      'The decision or asserted reason differs.$attribution$uncertainty';
}
