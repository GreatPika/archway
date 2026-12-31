import '../../core/assessment/project_evidence.dart';
import '../../inspection/inspection_adapter_binding.dart';
import '../../observations/guarded_inputs.dart';
import '../../runtime/runtime_process.dart';
import '../guarded_node/guarded_process.dart';
import '../scip/scip.dart';
import 'acquisition.dart';

typedef GuardedProject = ({
  ProjectEvidence evidence,
  Object indexData,
  Iterable<MapEntry<String, SourceRoute>> routes,
  RetainReference retainReference,
  Future<Map<SourceCell, CellEvidence>> Function(GuardedProfile) profile,
  GapDiagnostics diagnostics,
});

const nodePreflightStage = 'Node preflight';

typedef GuardedFailure = Map<String, Object?> Function(
  String stage,
  Exception error,
);

typedef OpenGuardedTool = (GuardedProcess, String) Function(String root);

Future<(GuardedProcess, String)> _prepare(
  OpenGuardedTool openTool,
  String root,
) async {
  final (tool, requiredNode) = openTool(root);
  return (tool, await preflightNode(tool, root, requiredNode));
}

InspectionAdapter guardedAdapter({
  required OpenGuardedTool openTool,
  required GuardedInputs Function(String root) inputsFor,
  required Future<GuardedProject> Function(
    ProjectRequest,
    GuardedProcess,
    GuardedInputs,
    String,
  )
  admit,
  required GuardedFailure failure,
}) {
  final ledger = <GuardedInputs>[];
  Future<(GuardedProcess, String)>? preflight;
  return InspectionAdapter(
    guardedInputs: ledger,
    admit: (request) async {
      final inputs = inputsFor(request.selection.root);
      ledger.add(inputs);
      String? version;
      try {
        final (tool, observed) = await (preflight ??= _prepare(
          openTool,
          inputs.root,
        ));
        version = observed;
        if (tool.processes.cancelled) throw const FormatException();
        final project = await admit(request, tool, inputs, observed);
        if (tool.processes.cancelled) throw const FormatException();
        return _session(
          GuardedAcquisition(project.evidence, inputs, tool),
          project,
          failure,
        );
      } on Exception catch (error, stack) {
        Error.throwWithStackTrace(
          _admissionFailure(failure, version, error),
          stack,
        );
      }
    },
  );
}

InspectionAdapterFailure _admissionFailure(
  GuardedFailure failure,
  String? version,
  Exception error,
) => InspectionAdapterFailure(
  observations: [],
  runtimeVersion: version,
  toolErrors: _errors(
    failure,
    version == null ? nodePreflightStage : 'admission',
    error,
  ),
);

List<Map<String, Object?>> _errors(
  GuardedFailure failure,
  String stage,
  Exception error,
) => [
  if (error is RuntimeFailure) ?error.cleanupDiagnostic,
  {
    ...failure(stage, error),
    if (error is RuntimeFailure && error.limitCode != null)
      'code': error.limitCode,
  },
];

ProjectSession _session(
  GuardedAcquisition acquisition,
  GuardedProject project,
  GuardedFailure failure,
) {
  GuardedProject? pending = project;
  Future<void>? active;
  return ProjectSession(
    acquisition.evidence,
    acquire: () {
      final current = pending;
      if (current == null) {
        return Future<void>.error(StateError('Session already acquired.'));
      }
      pending = null;
      // Retirement may re-enter synchronously from the process launcher.
      return active = Future.microtask(
        () => _acquire(acquisition, current, failure),
      );
    },
    retire: () async {
      pending = null;
      await active;
    },
  );
}

Future<void> _acquire(
  GuardedAcquisition acquisition,
  GuardedProject project,
  GuardedFailure failure,
) async {
  final runtime = acquisition.tool.processes;
  final evidence = acquisition.evidence;
  if (runtime.cancelled || evidence.cells.isEmpty) return;
  var stage = 'index';
  try {
    final profile = await acquisition.index(
      data: project.indexData,
      routes: project.routes,
      retainReference: project.retainReference,
    );
    if (runtime.cancelled) return;
    stage = 'profile';
    final batch = await project.profile(profile);
    if (runtime.cancelled) return;
    stage = 'input validation';
    acquisition.publish(batch, project.diagnostics);
  } on Exception catch (error) {
    evidence.toolErrors.addAll(_errors(failure, stage, error));
    if (runtime.cancelled) return;
    for (final cell in evidence.cells) {
      cell.coverage = WorkCoverage.failed;
    }
  }
}
