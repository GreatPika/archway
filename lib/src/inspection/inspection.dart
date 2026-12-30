// Orchestration depends on neutral acquisition and policy owners; these
// imports keep leaf responsibilities separate instead of introducing a barrel.
// ignore_for_file: number-of-imports

import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../core/plan/policy_definition.dart';
import '../policy_loading/policy_loader.dart';
import '../core/plan/repository_path.dart';
import '../io/physical_paths.dart';
import '../core/assessment/assessment.dart';
import 'corpus.dart';
import 'inspection_adapter_binding.dart';
import '../core/assessment/input_observation.dart';
import '../observations/observations.dart';
import '../observations/observed_inputs.dart';
import '../observations/physical_paths.dart';
import '../core/assessment/project_evidence.dart';
import '../core/assessment/report.dart';
import '../core/assessment/required_files.dart';
import '../runtime/runtime_process.dart';

export '../core/assessment/report.dart' show Report;

/// Revalidate the recorded routes of a complete inspection, one call at a time.
typedef InputRecheck = Future<bool> Function();

typedef _InspectionOpening = ({
  InspectionAdapter? adapter,
  InspectionAdapterFailure? failure,
});

// This facade coordinates acquisition, assessment, and revalidation in their
// required order; the leaf owners supply the work rather than a second pipeline.
// Policy, corpus, runtime, bound acquisition, evidence and report types are
// coordinated here; a facade would duplicate this required acquisition sequence.
// ignore: response-for-class, coupling-between-object-classes
class Inspection {
  final Future<Process> Function(
    String,
    List<String>, {
    required String workingDirectory,
    required Map<String, String> environment,
  })?
  startProcess;
  final Future<void>? cancelled;
  final InspectionBindings Function() _bindings;
  late final InspectionBindings bindings = _bindings();
  final void Function(InputRecheck)? onCheckedInputs;
  Inspection({
    required InspectionBindings bindings,
    this.startProcess,
    this.cancelled,
    this.onCheckedInputs,
  }) : _bindings = (() => bindings);

  Inspection.deferred(
    this._bindings, {
    this.startProcess,
    this.cancelled,
    this.onCheckedInputs,
  });

  // Keep the acquire-assess-revalidate lifetime together so late input changes
  // cannot erase independently retained violations or bypass completeness checks.
  // All returned sessions retire in finally before raw observation merge and F.
  // Only the independent G recheck permits the final completeness decision.
  // All admissions precede extraction and returned sessions retire before merge and independent replay; keep that failure bracket together.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
  Future<Report> check(
    RepositorySelection selection, {
    bool includeDeclarations = false,
  }) async {
    final declarations = includeDeclarations ? <Map<String, String>>[] : null;
    final loaded = await loadPlanWithFormats(
      selection,
      formats: () => bindings.formats,
      cancelled: cancelled,
      evaluateExamples: true,
    );
    final plan = loaded.plan;
    final diagnostics = loaded.diagnostics
        .map(
          (d) => inspectionDiagnostic(
            d.code,
            d.message,
            severity: d.severity,
            path: d.path,
            pointer: d.rulePointer,
          ),
        )
        .toList();
    final violations = <Map<String, Object?>>[];
    final unknowns = <Map<String, Object?>>[];
    final warnings = <Map<String, Object?>>[];
    final errors = <Map<String, Object?>>[];
    final files = <Map<String, Object?>>[];
    final projects = <Map<String, Object?>>[];
    final facts = <Map<String, Object?>>[];
    final inputs = ObservedInputs(selection.root);
    final orderedProjects = plan?.projects.toList() ?? <PlanProject>[];
    orderedProjects.sort((a, b) => comparePlanText(a.id, b.id));
    final evidence = <String, ProjectEvidence>{};
    final runtime = plan == null
        ? null
        : RuntimeProcesses(startProcess, cancelled);
    var stage = 'policy observation';
    String? cancellationStage;
    // Sample at existing boundaries before advancing: cancellation during an
    // awaited operation belongs to that operation, without another listener.
    void reachStage(String next) {
      if (runtime?.cancelled ?? false) cancellationStage ??= stage;
      stage = next;
    }

    // An accepted-byte baseline still belongs to a load that returned no Plan.
    await _observePolicy(selection, loaded, inputs, errors);
    var complete = false;
    var analyzedFiles = 0;
    if (plan != null && runtime != null) {
      warnings.addAll(diagnostics.where((d) => d['severity'] == 'warning'));
      diagnostics.removeWhere((d) => d['severity'] == 'warning');
      reachStage('source enumeration');
      final firstBinding = bindings.byAdapter[orderedProjects.first.adapter]!;
      final early =
          firstBinding.canPrepareBeforeTraversal &&
          canIsolateObservations &&
          !runtime.cancelled;
      Future<CanonicalCorpus> localCorpus() => enumerateCorpus(
        plan,
        inputs,
        unknowns,
        warnings,
        isCancelled: () => runtime.cancelled,
      );
      late final CanonicalCorpus corpus;
      if (!early) {
        corpus = await localCorpus();
        reachStage('project admission');
      }
      final opened = <String, _InspectionOpening>{};
      // An opening failure belongs to every affected project, but its original
      // inputs enter the ordered ledger only at that binding's first project.
      final retainedOpeningOriginals = <String>{};
      final usedBindings = {
        for (final project in orderedProjects)
          bindings.byAdapter[project.adapter]!,
      };
      final mainBindings = <InspectionAdapterBinding>{};
      for (final binding in usedBindings) {
        for (final rule in plan.structure.forbiddenPaths) {
          final profile = rule.profile;
          if ((profile == null ||
                  identical(profile.project.format, binding.format)) &&
              rule.select.any((branch) => branch.selectsMain)) {
            mainBindings.add(binding);
            break;
          }
        }
      }
      _InspectionOpening openBinding(InspectionAdapterBinding binding) {
        final opening = opened.putIfAbsent(binding.format.adapterId, () {
          final InspectionAdapter adapter;
          try {
            adapter = binding.open(
              runtime,
              mainBindings.contains(binding) ? selection.root : null,
            );
          } on InspectionAdapterFailure catch (failure) {
            return (adapter: null, failure: failure);
          }
          return (adapter: adapter, failure: null);
        });
        final adapter = opening.adapter;
        if (binding.canPrepareBeforeTraversal &&
            adapter != null &&
            adapter.preparation == null) {
          throw StateError(
            'Preparation capability requires paired start and discard operations.',
          );
        }
        return opening;
      }

      final sessions = <ProjectSession>[];
      Future<InspectionPreparationEvidence?> Function()? pendingDiscard;
      InspectionPreparationEvidence? preparationEvidence;
      late final InspectionAssessment assessment;
      var failedBeforeRetirement = false;
      try {
        final preparation = early
            ? openBinding(firstBinding).adapter?.preparation
            : null;
        final overlap = early && preparation != null;
        if (overlap) {
          await Future.wait<void>([
            enumerateDetached(
              plan,
              inputs,
              (unknowns: unknowns, warnings: warnings),
              (signal: cancelled, isCancelled: () => runtime.cancelled),
            ).then<void>((discovered) {
              corpus = discovered;
            }),
            Future<void>.sync(() {
              pendingDiscard = preparation.discard;
              return preparation.start(selection.root, orderedProjects.first);
            }),
          ]);
        } else if (early) {
          corpus = await localCorpus();
        }
        if (early) reachStage('project admission');
        final sourceViews = corpus.sourceViews(plan.formatsByNamespace.values);
        final structuralRoots = <String, Set<String>>{};
        final mainPresenceRoots = <String, Set<String>>{};
        // Additional noncandidate MAINs need names, not package-directory identity.
        final mainNameRoots = <String, Set<String>>{};
        for (final entry in plan.structure.discovery.entries) {
          final roots = structuralRoots.putIfAbsent(
            entry.value.project.id,
            () => {},
          );
          roots.addAll(entry.value.bindings.map((binding) => binding.root));
          for (final rule
              in entry.value.membership?.declarationPresence ??
                  <DeclarationPresenceObligation>[]) {
            if (rule.mainRequired.isEmpty) continue;
            mainPresenceRoots
                .putIfAbsent(entry.value.project.id, () => {})
                .add(rule.binding.root);
          }
          roots.addAll(
            corpus.packageSearches[entry.key]!.packages.entries
                .where((package) => package.value.isCandidate)
                .map((package) => package.key),
          );
        }
        for (final rule in plan.structure.requiredFiles) {
          if (rule.template?.needsName ?? false) {
            structuralRoots
                .putIfAbsent(rule.project.id, () => {})
                .add(rule.binding.root);
          }
        }
        final mainNameProfiles = {
          for (final rule in plan.structure.forbiddenPaths)
            if (rule.profile case final profile?
                when rule.select.any(
                  (branch) => branch.selectsMain && branch.packageName != null,
                ))
              profile,
        };
        for (final entry in plan.structure.discovery.entries) {
          if (!mainNameProfiles.contains(entry.value)) continue;
          final roots = mainNameRoots.putIfAbsent(
            entry.value.project.id,
            () => {},
          );
          roots.addAll(
            corpus.packageSearches[entry.key]!.packages.entries
                .where(
                  (package) =>
                      package.value.mainFile && package.value.mainInSearch,
                )
                .map((package) => package.key),
          );
        }

        for (final project in orderedProjects) {
          reachStage('project admission');
          final binding = bindings.byAdapter[project.adapter]!;
          final request = ProjectRequest(
            selection,
            project,
            sourceViews[project.format]!,
            selectedDependencies: plan.selectedDependencies(project.id),
            structuralPackageRoots:
                structuralRoots.remove(project.id) ?? const {},
            mainPresenceRoots: mainPresenceRoots.remove(project.id) ?? const {},
            mainNameRoots: mainNameRoots.remove(project.id) ?? const {},
            option: plan.structure.inspectionOptions[project.adapter],
            entryFileKeys: plan.entryFileKeysFor(project.id),
            adapterLabel: project.format.adapterLabel,
            repeatedEvidenceCode: binding.repeatedEvidenceCode,
            contextDescriptorRecovery: binding.contextDescriptorRecovery,
            contextMembershipRecovery: binding.contextMembershipRecovery,
          );
          final opening = runtime.cancelled
              ? opened[project.adapter]
              : openBinding(binding);
          final openingFailure = opening?.failure;
          if (openingFailure != null) {
            evidence[project.id] = ProjectEvidence(
              request,
              const [],
              retainedOpeningOriginals.add(project.adapter)
                  ? openingFailure.observations
                  : const [],
              openingFailure.toolErrors,
              discoveryComplete: false,
            );
            continue;
          }
          final adapter = opening?.adapter;
          if (runtime.cancelled || adapter == null) {
            evidence[project.id] = ProjectEvidence(
              request,
              const [],
              const [],
              const [],
              discoveryComplete: false,
            );
            continue;
          }
          // Private deterministic fault seam for cross-project input changes.
          // No CLI or environment control; absent in ordinary execution.
          (Zone.current[#archwayBeforeProjectInspection]
                  as void Function(String)?)
              ?.call(project.id);
          final ProjectSession nativeSession;
          try {
            nativeSession = await adapter.admit(request);
          } on InspectionAdapterFailure catch (failure) {
            evidence[project.id] = ProjectEvidence(
              request,
              const [],
              failure.observations,
              failure.toolErrors,
              discoveryComplete: false,
              runtimeVersion: failure.runtimeVersion,
            );
            continue;
          }
          final session = ProjectSession.forRequest(request, nativeSession);
          sessions.add(session);
          evidence[project.id] = session.evidence;
        }
        // C/D: all factual admissions are frozen before pure semantic assignment.
        reachStage('assignment');
        assessment = assignEvidence(plan, corpus.files, evidence);
        reachStage('source acquisition');
        for (final session in sessions) {
          if (runtime.cancelled) break;
          await session.acquire();
        }
      } catch (_) {
        failedBeforeRetirement = true;
        rethrow;
      } finally {
        // Detach every returned handle before any native callback can reenter
        // a sibling. Pop callbacks in admission order to release their owners
        // as work settles, including when another release fails.
        final cleanup = <Future<void> Function()>[
          for (final session in sessions.reversed) ?session.takeRetirement(),
        ];
        sessions.clear();
        final discard = pendingDiscard;
        pendingDiscard = null;
        reachStage('session retirement');
        ({Object error, StackTrace stack})? cleanupFailure;
        if (discard != null) {
          try {
            preparationEvidence = await discard();
          } on Object catch (error, stack) {
            cleanupFailure = (error: error, stack: stack);
          }
        }
        while (cleanup.isNotEmpty) {
          try {
            await cleanup.removeLast()();
          } on Object catch (error, stack) {
            cleanupFailure ??= (error: error, stack: stack);
          }
        }
        // Only opened bindings retain invocation state. Release after all
        // issued preparation and sessions settle, even if another release failed.
        for (final opening in opened.values) {
          try {
            final adapter = opening.adapter;
            if (adapter == null) continue;
            inputs.guarded.addAll(adapter.guardedInputs);
            adapter.dispose?.call();
          } on Object catch (error, stack) {
            cleanupFailure ??= (error: error, stack: stack);
          }
        }
        opened.clear();
        if (!failedBeforeRetirement && cleanupFailure != null) {
          Error.throwWithStackTrace(cleanupFailure.error, cleanupFailure.stack);
        }
      }
      reachStage('conflict qualification and assessment');
      // Untransferred preparation belongs before the first project's originals.
      if (preparationEvidence != null) {
        for (final input in preparationEvidence.observations) {
          inputs.add(input);
        }
      }
      for (final project in orderedProjects) {
        final result = evidence[project.id]!;
        for (final input in result.observations) {
          inputs.add(input);
        }
      }
      // All original native inputs are joined; pure consumers share this one
      // immutable qualification view until the later independent replay.
      var structuralConflicts =
          inputs.changed.isNotEmpty &&
              (plan.structure.needsSourceEvidence ||
                  plan.structure.requiredFiles.isNotEmpty ||
                  plan.structure.forbiddenPaths.isNotEmpty)
          ? List<String>.unmodifiable(inputs.affectedOriginalPaths)
          : const <String>[];
      final conditionalRequired = plan.structure.requiredFiles.any(
        (rule) => rule.condition != null,
      );
      var preparedMembership = conditionalRequired
          ? assessment.preparePackageMembership(
              plan,
              corpus,
              evidence,
              inputs.conflictedProjects,
              structuralConflicts,
            )
          : null;
      var required = prepareRequiredFiles(
        plan,
        evidence,
        inputs.conflictedProjects,
        preparedMembership,
        structuralConflicts,
      );
      // add is monotone for both qualification sets; an unchanged pair means
      // all original-route and project qualifications retain this same view.
      final qualification = (
        inputs.changed.length,
        inputs.conflictedProjects.length,
      );
      final requiredRefusals = <String, InputRefusal>{};
      final requiredProofs = await observeRequiredTargets(
        inputs,
        required
            .where((fact) => fact.active == true)
            .map((fact) => fact.address.value)
            .whereType<String>(),
        isCancelled: () => runtime.cancelled,
        onRefusal: (path, detail) => requiredRefusals[path] = detail,
      );
      if (qualification !=
          (inputs.changed.length, inputs.conflictedProjects.length)) {
        structuralConflicts = List<String>.unmodifiable(
          inputs.affectedOriginalPaths,
        );
        if (conditionalRequired) {
          preparedMembership = assessment.preparePackageMembership(
            plan,
            corpus,
            evidence,
            inputs.conflictedProjects,
            structuralConflicts,
          );
          required = qualifyRequiredFiles(required, preparedMembership);
        }
      }
      assessment.assessRequiredFiles(
        plan,
        required,
        requiredProofs,
        structuralConflicts,
        corpus,
        inputs.conflictedProjects,
        refusals: requiredRefusals,
      );
      assessment.assessPackageDiscovery(plan, corpus, structuralConflicts);
      assessment.assessPackageMains(
        plan,
        corpus,
        evidence,
        structuralConflicts,
      );
      assessment.assessPackageMembership(
        plan,
        corpus,
        evidence,
        inputs.conflictedProjects,
        structuralConflicts,
        prepared: preparedMembership,
      );
      assessment.assessFilePlacements(plan);
      assessment.assessForbiddenPaths(plan, corpus, (
        paths: structuralConflicts,
        originalChanged: inputs.originalChanged,
      ), evidence);
      assessment.declarations = declarations;
      final qualifiedCoverage = assessment.projectEvidence(
        plan,
        evidence,
        inputs.conflictedProjects,
      );
      analyzedFiles = qualifiedCoverage.analyzedFiles;
      for (final project in orderedProjects) {
        final failedAssignments =
            qualifiedCoverage.failedAssignmentsByProject[project.id] ?? 0;
        if (preparationEvidence != null &&
            identical(project, orderedProjects.first)) {
          for (final issue in preparationEvidence.toolErrors) {
            errors.add(
              _projectDiagnostic(project.id, issue, failedAssignments),
            );
          }
        }
        _recordProjectDiagnostics(
          (id: project.id, failedAssignments: failedAssignments),
          evidence[project.id]!,
          unknowns,
          errors,
        );
      }
      assessment.assessOccupancy(plan, corpus, structuralConflicts);
      assessment.appendFilesTo(files);
      projects.addAll(assessment.projects);
      facts.addAll(assessment.facts);
      violations.addAll(assessment.violations);
      unknowns.addAll(assessment.unknowns);
      reachStage('final input revalidation');
      final failures = InputReplayFailures();
      try {
        (Zone.current[#archwayBeforeInputRecheck] as void Function()?)?.call();
        await inputs.recheck(failures: failures);
      } on Object catch (error) {
        final detail = inputRefusal(
          'recheck input',
          selection.root,
          selection.root,
          error,
        );
        errors.add(
          inspectionDiagnostic(
            'INPUT_RECHECK_FAILED',
            detail.message,
            recoveryHints: [detail.recoveryHint],
          ),
        );
      }
      errors.addAll(
        failures.values.map(
          (detail) => inspectionDiagnostic(
            'INPUT_RECHECK_FAILED',
            detail.message,
            recoveryHints: [detail.recoveryHint],
          ),
        ),
      );
      reachStage('completion');
      for (final changed in inputs.changed.toList()..sort(comparePlanText)) {
        final detail = inputs.changeDetail(changed);
        unknowns.add(
          inspectionDiagnostic(
            'INPUT_CHANGED',
            detail.message,
            recoveryHints: [detail.recoveryHint],
            path: publicPhysicalPath(
              inputs.location(changed)['path'] as String?,
            ),
          ),
        );
      }
      finalizeInspectionFacts(facts);
      if (runtime.cancelled) {
        errors.add(
          inspectionDiagnostic(
            'INSPECTION_CANCELLED',
            'Inspection cancellation observed during $cancellationStage; retained known files: ${files.length}; analyzed files: $analyzedFiles; facts: ${facts.length}; projects: ${projects.length}.',
            recoveryHints: [
              'Run check again without cancellation to complete the remaining work.',
            ],
          ),
        );
      }
      complete =
          unknowns.isEmpty &&
          errors.isEmpty &&
          inputs.rechecked &&
          files.every(
            (f) => f['assignment'] == 'assigned' && f['analysis'] == 'complete',
          ) &&
          projects.every((p) => p['status'] == 'complete');
      if (complete) {
        violations.addAll(assessment.missingDependencies);
        warnings.addAll(
          assessment.unmatchedReachability.map((entry) => entry.toDiagnostic()),
        );
      }
    }
    for (final list in [violations, unknowns, warnings, errors, diagnostics]) {
      finalizeInspectionValues(list, compareInspectionDiagnostics);
    }
    final status = plan == null
        ? loaded.status
        : !complete
        ? 'incomplete'
        : violations.isNotEmpty
        ? 'negative'
        : 'ok';
    final report = Report(
      status,
      loaded.policyHash,
      {
        'policy_valid': plan != null,
        'analysis_complete': complete,
        'violations': violations,
        'unknowns': unknowns,
        'warnings': warnings,
        'tool_errors': errors,
        'observed': {
          'files': files.length,
          'analyzed_files': analyzedFiles,
          'edges': facts.length,
        },
        'coverage': {'projects': projects, 'files': files},
        'facts': {'edges': facts},
        'input_identity': inputs.toJson(),
        'scope': plan?.scope ?? [],
        'exclude': plan?.exclude ?? [],
        'projects': plan?.projectCount ?? 0,
        'nodes': plan?.nodeCount ?? 0,
      },
      diagnostics,
      declarations: declarations ?? const [],
      projectVersions: [
        for (final project in orderedProjects)
          {
            'project_id': project.id,
            'adapter_version':
                bindings.byAdapter[project.adapter]!.adapterVersion,
            'runtime_version': evidence[project.id]?.runtimeVersion,
          },
      ],
    );
    if (complete) onCheckedInputs?.call(_recheckInputs(inputs));
    return report;
  }
}

// Retain only the original ledger. The caller discards it after any mismatch
// or read failure and starts a new inspection before reporting another result.
InputRecheck _recheckInputs(ObservedInputs inputs) => () async {
  await inputs.recheck(failures: InputReplayFailures());
  return inputs.rechecked && inputs.changed.isEmpty;
};

// Publish the accepted-byte baseline before physical and hop evidence so any
// disagreement remains visible. Raw routes require a proved physical location.
// The accepted-byte hash survives independently when acquisition fails. Keep this original baseline/hop chronology together; splitting its state only to lower a metric obscures acquisition precedence.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> _observePolicy(
  RepositorySelection selection,
  PlanLoad loaded,
  ObservedInputs inputs,
  List<Map<String, Object?>> errors,
) async {
  final policyHash = loaded.policyHash;
  if (policyHash != null) {
    final policyNative = p.join(selection.root, selection.policyPath);
    final policyUri = observedFileUri(policyNative);
    InputObservation? physical;
    InputRefusal? refusal;
    if (loaded.plan != null) {
      try {
        physical = await observeInput(
          policyNative,
          'policy',
          null,
          (detail) => refusal ??= detail,
        );
      } on Object catch (error) {
        final detail =
            refusal ??
            inputRefusal('observe input', policyNative, selection.root, error);
        errors.add(_policyObservationDiagnostic(detail, selection.policyPath));
      }
    }
    if (physical == null && hasNativeDotSegments(policyNative)) return;
    if (loaded.plan != null && physical == null) {
      inputs.add(
        AcceptedPolicyDigest(
          policyNative,
          policyUri,
          policyHash.replaceFirst('sha256:', ''),
        ),
      );
      return;
    }
    inputs.add(
      InputObservation(
        policyNative,
        'file',
        policyUri,
        physical?.canonical ?? policyUri,
        policyHash.replaceFirst('sha256:', ''),
        'policy',
        null,
        physical?.symlinkHops ?? [],
      ),
    );
    if (physical != null) {
      inputs.add(physical);
      var attempted = policyNative;
      refusal = null;
      try {
        for (final hop in physical.symlinkHops) {
          attempted = PhysicalPaths.fromFileUri(
            Uri.parse(hop['observed_uri']!),
          );
          inputs.add(
            await observeInput(
              attempted,
              'policy',
              null,
              (detail) => refusal ??= detail,
            ),
          );
        }
      } on Object catch (error) {
        final detail =
            refusal ??
            inputRefusal('observe input', attempted, selection.root, error);
        errors.add(_policyObservationDiagnostic(detail, selection.policyPath));
      }
    }
  }
}

Map<String, Object?> _policyObservationDiagnostic(
  InputRefusal detail,
  String path,
) => inspectionDiagnostic(
  detail.operation == 'read file'
      ? 'INPUT_READ_FAILED'
      : 'INPUT_OBSERVATION_FAILED',
  detail.message,
  path: path,
  recoveryHints: [detail.recoveryHint],
);

void _recordProjectDiagnostics(
  ({String id, int failedAssignments}) project,
  ProjectEvidence result,
  List<Map<String, Object?>> unknowns,
  List<Map<String, Object?>> errors,
) {
  unknowns.addAll(
    result.unknowns.map(
      (issue) =>
          _projectDiagnostic(project.id, issue, project.failedAssignments),
    ),
  );
  errors.addAll(
    result.toolErrors.map(
      (issue) =>
          _projectDiagnostic(project.id, issue, project.failedAssignments),
    ),
  );
}

// One projection preserves the complete eight-field issue across both sinks.
// ignore: halstead-volume
Map<String, Object?> _projectDiagnostic(
  String projectId,
  Map<String, Object?> issue,
  int failedAssignments,
) {
  final rawPath = issue['path'] as String?;
  final source = issue['source_range'];
  final path = portableDiagnosticPath(rawPath);
  final range = diagnosticSourceRange(rawPath, source);
  var message = issue['message'] as String;
  if (issue['assignment_failure_summary'] == true) {
    message =
        '$message Failed source assignments for this project: $failedAssignments.';
  }
  if (rawPath != null && path == null) {
    final identity = p.isAbsolute(rawPath)
        ? observedFileUri(rawPath)
        : rawPath.split('/').map(Uri.encodeComponent).join('/');
    final coordinates = range == null ? '' : diagnosticCoordinates(range);
    message = '$message Resource: $identity$coordinates.';
  }
  return inspectionDiagnostic(
    issue['code'] as String,
    message,
    severity: issue['severity'] as String? ?? 'error',
    project: projectId,
    path: path,
    range: path == null ? null : range,
    pointer: issue['rule_pointer'] as String?,
    recoveryHints:
        (issue['recovery_hints'] as List<Object?>?)?.cast<String>() ?? const [],
  );
}
