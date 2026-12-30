import '../../core/assessment/project_evidence.dart';
import '../../inspection/inspection_adapter_binding.dart';
import '../../observations/guarded_inputs.dart';
import '../../runtime/runtime_process.dart';
import '../../setup/component.dart';
import '../scip/scip.dart';
import 'admission.dart';
import 'guarded_process.dart';
import 'profile.dart';

final installedTypeScriptBinding = InspectionAdapterBinding(
  format: typeScriptProjectFormat,
  adapterVersion: '0.1.0',
  repeatedEvidenceCode: 'TYPESCRIPT_ANALYSIS_FAILED',
  contextDescriptorRecovery: 'Check TypeScript configuration identities.',
  contextMembershipRecovery: 'Check TypeScript project membership.',
  open: (runtime, _) => _open(runtime),
);

Future<(GuardedProcess, String)> _prepare(
  RuntimeProcesses runtime,
  String root,
) async {
  final tool = installedProcess(runtime, root);
  return (tool, await preflightNode(tool, root));
}

InspectionAdapter _open(RuntimeProcesses runtime) {
  final ledger = <GuardedInputs>[];
  Future<(GuardedProcess, String)>? preflight;
  return InspectionAdapter(
    guardedInputs: ledger,
    admit: (request) async {
      final inputs = GuardedInputs(request.selection.root);
      ledger.add(inputs);
      String? version;
      try {
        final (tool, observed) = await (preflight ??= _prepare(
          runtime,
          inputs.root,
        ));
        version = observed;
        if (runtime.cancelled) throw const FormatException();
        final admission = await admitTypeScript(request, tool, inputs);
        if (runtime.cancelled) throw const FormatException();
        return _session(
          _evidence(request, admission, version),
          admission,
          inputs,
          tool,
        );
      } on Exception catch (error, stack) {
        Error.throwWithStackTrace(_admissionFailure(version, error), stack);
      }
    },
  );
}

InspectionAdapterFailure _admissionFailure(String? version, Exception error) =>
    InspectionAdapterFailure(
      observations: [],
      runtimeVersion: version,
      toolErrors: _failures(
        version == null ? 'Node preflight' : 'admission',
        error,
      ),
    );

List<Map<String, Object?>> _failures(String stage, Exception error) => [
  if (error is RuntimeFailure) ?error.cleanupDiagnostic,
  {
    'code': error is RuntimeFailure && error.limitCode != null
        ? error.limitCode
        : 'TYPESCRIPT_ANALYSIS_FAILED',
    'message': stage == 'Node preflight'
        ? 'TypeScript requires system Node $requiredNode. Candidate hosts: ${candidateHosts.join(', ')}. '
              'Preflight failed: ${error is FormatException ? error.message : error.runtimeType}.'
        : 'TypeScript $stage failed (${error.runtimeType}).',
    'recovery_hints': [
      if (stage == 'Node preflight')
        'Install Node $requiredNode locally or in CI and run archway setup typescript. Move corrupt components aside first.'
      else
        'Check the prepared project and verified TypeScript component.',
    ],
  },
];

ProjectSession _session(
  ProjectEvidence evidence,
  TypeScriptAdmission admission,
  GuardedInputs inputs,
  GuardedProcess tool,
) {
  TypeScriptAdmission? pending = admission;
  Future<void>? active;
  return ProjectSession(
    evidence,
    acquire: () {
      final current = pending;
      if (current == null) {
        return Future<void>.error(
          StateError('TypeScript session already acquired.'),
        );
      }
      pending = null;
      return active = _acquire(evidence, current, inputs, tool);
    },
    retire: () async {
      pending = null;
      await active;
    },
  );
}

Future<void> _acquire(
  ProjectEvidence evidence,
  TypeScriptAdmission admission,
  GuardedInputs inputs,
  GuardedProcess tool,
) async {
  final runtime = tool.processes;
  if (runtime.cancelled || evidence.cells.isEmpty) return;
  var stage = 'index';
  try {
    final index = await _index(evidence, admission, inputs, tool);
    if (runtime.cancelled) return;
    stage = 'profile';
    final batch = await profileTypeScript(admission, index, tool, inputs);
    if (runtime.cancelled) return;
    stage = 'input validation';
    _publish(evidence, batch, inputs, runtime);
  } on Exception catch (error) {
    evidence.toolErrors.addAll(_failures(stage, error));
    if (runtime.cancelled) return;
    for (final cell in evidence.cells) {
      cell.coverage = WorkCoverage.failed;
    }
  }
}

void _publish(
  ProjectEvidence evidence,
  Map<SourceCell, CellEvidence> batch,
  GuardedInputs inputs,
  RuntimeProcesses runtime,
) {
  final ready = [
    for (final cell in evidence.cells)
      _stage(
        CellRecorder(evidence, cell).stage(),
        batch[cell] ?? (throw const FormatException()),
      ),
  ];
  if (inputs.recheck().isNotEmpty || !inputs.accepted) {
    throw const FormatException();
  }
  for (final recorder in ready) {
    if (runtime.cancelled) return;
    recorder.publish();
  }
}

Map<String, ScipSource> _sources(
  TypeScriptAdmission admission,
  GuardedInputs inputs,
) {
  final sources = <String, ScipSource>{};
  var remaining = GuardedProcess.indexLimit;
  for (final context in admission.contexts) {
    for (final entry in context.sources.entries) {
      final file = entry.key;
      final source = entry.value;
      final uri = Uri.file(source.physical).toString();
      if (sources[file] case final prior?) {
        if (prior.uri != uri) {
          throw const FormatException('Source disagreement');
        }
        continue;
      }
      final bytes = inputs.sourceBytes(
        source.route,
        source.physical,
        remaining,
      );
      remaining -= bytes.length;
      sources[file] = (file: file, uri: uri, bytes: bytes);
    }
  }
  return sources;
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

CellRecorder _stage(CellRecorder recorder, CellEvidence evidence) {
  recorder.begin();
  for (final fact in evidence.facts) {
    recorder.record(fact, fact.span.startColumn);
  }
  if (evidence.coverage == WorkCoverage.partial) {
    recorder.incomplete();
    final file = recorder.cell.file;
    if (evidence.gaps.isEmpty) {
      recorder.unknown(
        EvidenceDiagnostic(
          'TYPESCRIPT_DOCUMENT_MISSING',
          'Missing TypeScript index document.',
          path: file,
        ),
      );
    }
    for (final MapEntry(key: span, value: spec) in evidence.gaps.entries) {
      final (message, hint) = _guidance(spec);
      recorder.unknown(
        EvidenceDiagnostic(
          'TYPESCRIPT_DEPENDENCY_UNKNOWN',
          message,
          recoveryHints: [hint],
          path: file,
          range: {
            'path': file,
            'start': {'line': span.startLine, 'column': span.startColumn},
            'end': {'line': span.endLine, 'column': span.endColumn},
          },
        ),
      );
    }
  }
  return recorder;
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

Future<ScipIndex> _index(
  ProjectEvidence evidence,
  TypeScriptAdmission admission,
  GuardedInputs inputs,
  GuardedProcess tool,
) async {
  final bytes = await stockIndex(
    tool,
    inputs,
    evidence.request.project.configFile ?? (throw const FormatException()),
  );
  if (tool.processes.cancelled) throw const FormatException();
  return ScipIndex.decode(
    bytes,
    root: Uri.file(inputs.root).toString(),
    sources: _sources(admission, inputs),
    cells: evidence.cells,
    maxBytes: GuardedProcess.indexLimit,
  );
}
