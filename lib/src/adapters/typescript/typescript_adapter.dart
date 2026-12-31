import '../../core/assessment/project_evidence.dart';
import '../../inspection/inspection_adapter_binding.dart';
import '../../observations/guarded_inputs.dart';
import '../../setup/typescript_component.dart';
import '../guarded_node/guarded_process.dart';
import '../guarded_scip/acquisition.dart';
import '../guarded_scip/session.dart';
import '../scip/scip.dart';
import 'admission.dart';
import 'profile.dart';

final installedTypeScriptBinding = InspectionAdapterBinding(
  format: typeScriptProjectFormat,
  adapterVersion: '0.1.0',
  repeatedEvidenceCode: 'TYPESCRIPT_ANALYSIS_FAILED',
  contextDescriptorRecovery: 'Check TypeScript configuration identities.',
  contextMembershipRecovery: 'Check TypeScript project membership.',
  open: (runtime, _) => guardedAdapter(
    openTool: (root) => (
      installedProcess(runtime, root, typeScriptComponent, candidateHosts),
      requiredNode,
    ),
    inputsFor: typeScriptInputs,
    admit: _admit,
    failure: _failure,
  ),
);

Future<GuardedProject> _admit(
  ProjectRequest request,
  GuardedProcess tool,
  GuardedInputs inputs,
  String version,
) async {
  final admission = await admitTypeScript(request, tool, inputs);
  return (
    evidence: _evidence(request, admission, version),
    indexData: typeScriptIndexConfig(request),
    routes: admission.contexts.expand((c) => c.sources.entries),
    retainReference: isRequireReference,
    profile: (GuardedProfile profile) =>
        profileTypeScript(admission, profile, tool, inputs),
    diagnostics: _gapDiagnostics,
  );
}

Map<String, Object?> _failure(String stage, Exception error) {
  final isPreflight = stage == nodePreflightStage;
  return {
    'code': 'TYPESCRIPT_ANALYSIS_FAILED',
    'message': isPreflight
        ? 'TypeScript requires system Node $requiredNode. Candidate hosts: ${candidateHosts.join(', ')}. '
              'Preflight failed: ${error is FormatException ? error.message : error.runtimeType}.'
        : 'TypeScript $stage failed (${error.runtimeType}).',
    'recovery_hints': [
      if (isPreflight)
        'Install Node $requiredNode locally or in CI and run archway setup typescript. Move corrupt components aside first.'
      else
        'Check the prepared project and verified TypeScript component.',
    ],
  };
}

(String, String) _guidance(String? spec) {
  if (spec == null) {
    return (
      'The SCIP index lacks this source document.',
      'Check project inclusion and index coverage for this file.',
    );
  }
  if (spec.startsWith('node:')) {
    return (
      'Cannot verify the requested Node builtin.',
      'Check the builtin name and conflicting compiler mappings.',
    );
  }
  if (spec.startsWith('.') &&
      (spec.endsWith('.css') || spec.endsWith('.svg'))) {
    return (
      'Cannot verify a local ${spec.split('.').last.toUpperCase()} resource or source target.',
      'Check the relative file, links and TypeScript declarations.',
    );
  }
  if (spec.isNotEmpty && !spec.startsWith('.')) {
    return (
      'Cannot verify the selected package target.',
      'Check imports, exports, active conditions and the installed package against the lockfile.',
    );
  }
  return (
    'Incomplete TypeScript dependency evidence.',
    'Check the literal, source target and index coverage for this configuration.',
  );
}

Iterable<EvidenceDiagnostic> _gapDiagnostics(
  String file,
  CellEvidence evidence,
) sync* {
  if (evidence.gaps.isEmpty) {
    yield EvidenceDiagnostic(
      'TYPESCRIPT_DOCUMENT_MISSING',
      'Missing TypeScript index document.',
      path: file,
    );
  }
  for (final MapEntry(key: span, value: spec) in evidence.gaps.entries) {
    final (message, hint) = _guidance(spec);
    yield EvidenceDiagnostic(
      'TYPESCRIPT_DEPENDENCY_UNKNOWN',
      message,
      recoveryHints: [hint],
      path: file,
      range: {
        'path': file,
        'start': {'line': span.startLine, 'column': span.startColumn},
        'end': {'line': span.endLine, 'column': span.endColumn},
      },
    );
  }
}

ProjectEvidence _evidence(
  ProjectRequest request,
  TypeScriptAdmission admission,
  String version,
) => ProjectEvidence(
  request,
  [for (final c in admission.contexts) c.admission],
  [],
  [],
  discoveryComplete: true,
  runtimeVersion: version,
  declarations: admission.declarations,
)..unknowns.addAll(admission.unknowns);
