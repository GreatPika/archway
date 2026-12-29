import '../core/plan/policy_definition.dart';
import '../core/plan/project_format.dart';
import '../core/assessment/project_evidence.dart';
import '../core/assessment/input_observation.dart';
import '../observations/guarded_inputs.dart';
import '../runtime/runtime_process.dart';

final class InspectionBindings {
  final Map<String, InspectionAdapterBinding> byAdapter;
  final ProjectFormats formats;

  factory InspectionBindings(Iterable<InspectionAdapterBinding> bindings) {
    final items = bindings.toList(growable: false);
    final formats = ProjectFormats(items.map((binding) => binding.format));
    return InspectionBindings._(
      Map.unmodifiable({
        for (final binding in items) binding.format.adapterId: binding,
      }),
      formats,
    );
  }

  InspectionBindings._(this.byAdapter, this.formats);
}

final class InspectionAdapterFailure implements Exception {
  final List<InputObservation> observations;
  final List<Map<String, Object?>> toolErrors;
  final String? runtimeVersion;

  InspectionAdapterFailure({
    required this.observations,
    required this.toolErrors,
    this.runtimeVersion,
  });
}

/// Private composition: configuration, presentation, and one inert invocation.
final class InspectionAdapterBinding {
  // Promises both inert opening and paired preparation start/discard operations.
  // Only this promise permits preparing the first project during discovery.
  final bool canPrepareBeforeTraversal;
  final ProjectFormat format;
  final String adapterVersion;
  final String repeatedEvidenceCode;
  final String contextDescriptorRecovery;
  final String contextMembershipRecovery;
  final InspectionAdapter Function(
    RuntimeProcesses runtime,
    String? selectedMainRepositoryRoot,
  )
  open;

  const InspectionAdapterBinding({
    required this.format,
    required this.adapterVersion,
    required this.repeatedEvidenceCode,
    required this.contextDescriptorRecovery,
    required this.contextMembershipRecovery,
    required this.open,
    this.canPrepareBeforeTraversal = false,
  });
}

/// Originals and failures still owned by a discarded, untransferred preparation.
typedef InspectionPreparationEvidence = ({
  List<InputObservation> observations,
  List<Map<String, Object?>> toolErrors,
});

/// Bound factual operations; native state never crosses the acquisition seam.
final class InspectionAdapter {
  final Future<ProjectSession> Function(ProjectRequest request) admit;

  /// Release invocation-local evidence after all sessions and preparation drain.
  final void Function()? dispose;
  final Iterable<GuardedInputs> guardedInputs;
  final ({
    Future<void> Function(String, PlanProject) start,
    Future<InspectionPreparationEvidence?> Function() discard,
  })?
  preparation;
  const InspectionAdapter({
    required this.admit,
    this.preparation,
    this.dispose,
    this.guardedInputs = const [],
  });
}
