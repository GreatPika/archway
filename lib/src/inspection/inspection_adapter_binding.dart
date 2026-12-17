import '../core/plan/project_format.dart';
import '../core/assessment/project_evidence.dart';
import '../runtime/runtime_process.dart';

/// Private composition: configuration, presentation, and one inert invocation.
final class InspectionAdapterBinding {
  final ProjectFormat format;
  final String adapterVersion;
  final String repeatedEvidenceCode;
  final InspectionAdapter Function(
    RuntimeProcesses runtime,
    String? selectedMainRepositoryRoot,
  )
  open;

  const InspectionAdapterBinding({
    required this.format,
    required this.adapterVersion,
    required this.repeatedEvidenceCode,
    required this.open,
  });
}

/// Bound factual operations; native state never crosses the acquisition seam.
final class InspectionAdapter {
  final Future<ProjectSession> Function(ProjectRequest request) admit;
  final String? Function() analysisRuntimeVersion;
  const InspectionAdapter({
    required this.admit,
    required this.analysisRuntimeVersion,
  });
}
