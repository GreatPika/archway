// Compiler acquisition intentionally joins analyzer interfaces, SDK verification and evidence owners in this adapter.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/sdk/sdk.dart';

import '../../core/assessment/project_evidence.dart';
import '../../core/plan/policy_definition.dart';
import 'project_format.dart';
import '../../inspection/inspection_adapter_binding.dart';
import 'resources.dart';
import 'declarations.dart';
import 'runtime.dart';
import 'context.dart';
import 'compatibility.dart';
import 'directives.dart';
import '../../runtime/runtime_process.dart';

final dartAdapterBinding = InspectionAdapterBinding(
  format: dartProjectFormat,
  canPrepareBeforeTraversal: true,
  adapterVersion: '0.1.0',
  repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
  contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
  contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
  open: (runtime, selectedMainRepositoryRoot) {
    final adapter = DartAdapter(
      runtime,
      selectedMainRepositoryRoot: selectedMainRepositoryRoot,
    );
    return InspectionAdapter(
      admit: adapter.admit,
      preparation: (start: adapter._start, discard: adapter._discard),
    );
  },
);

typedef _ContextAdmissionObserver = void Function(
  String stage,
  String project,
  Object context,
);

typedef _DartContextAdmission = ({
  ContextAdmission atom,
  Map<String, DartPruningEvidence> pruned,
});

/// Pinned analyzer implementation seams are intentional: see Dart feasibility
/// evidence. Upgrading analyzer requires re-verifying these source contracts.
// The adapter is the integration boundary for compiler contexts, SDK selection and evidence acquisition.
// Admission and acquisition reuse this same SDK preparation and original contexts.
// Original admission and SDK/directive construction keep one compiler-state authority.
// The scoped acquisition below owns window execution and ordered publication.
// Neutral project operations retain the private session until terminal retirement.
// ignore: coupling-between-object-classes
class DartAdapter {
  final RuntimeProcesses _runtime;
  final DartRuntime _dartRuntime;
  final Object? _partCandidateLimitOverride;
  final String? _selectedMainRepositoryRoot;
  DartAdapter(this._runtime, {this._selectedMainRepositoryRoot})
    : _partCandidateLimitOverride =
          Zone.current[#archwayDartPartCandidateLimit],
      _dartRuntime = DartRuntime(_runtime);
  String? get sdkVersion => _dartRuntime.sdkVersion;

  /// Admission owns the original collection until terminal retirement. No
  /// dependency collector is run until Inspection has frozen every project.
  _Preparation? _preparing;

  // Only the first project can overlap traversal. The handoff below owns
  // the collection until admission transfers it to the returned session.
  Future<void> _start(String root, PlanProject project) async {
    final state = _Preparation(
      project,
      _selectedMainRepositoryRoot,
      _dartRuntime,
    );
    _preparing = state;
    await state.prepare(root, _runtime);
  }

  Future<InspectionPreparationEvidence?> _discard() async {
    final state = _preparing;
    _preparing = null;
    return state?.discard();
  }

  // Preflight, one collection creation, sibling admission recovery and session
  // handoff share one failure bracket and must retain the returned collection.
  // Context staging and listing-failure accumulation have independent owners below.
  // The independent native demand reasons belong in this same preflight bracket.
  // Admission tracing stays at the candidate and publication points in this bracket.
  // The outer finally covers untransferred preflight ownership; the inner catch
  // preserves per-context operational recovery and publication.
  // ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity, maximum-nesting-level
  Future<ProjectSession> admit(ProjectRequest request) async {
    // Private zone observers see actual objects and never supply admission facts.
    final observe =
        Zone.current[#archwayDartContextAdmission]
            as _ContextAdmissionObserver?;
    final prepared = _preparing;
    _preparing = null;
    final state =
        prepared ??
        _Preparation(
          request.project,
          _selectedMainRepositoryRoot,
          _dartRuntime,
        );
    try {
      if (!identical(state.project, request.project)) {
        throw StateError('Prepared a different project');
      }
      final resources = state.resources;
      final admitted = <ContextAdmission>[];
      final originals = <DriverBasedAnalysisContext>[];
      final pruned = <String, Set<DartPruningEvidence>>{};
      final failures = state.failures;
      final declarations = _needsDeclarations(request)
          ? await acquireDeclarations(
              request,
              resources,
              () => _runtime.cancelled,
            )
          : (
              index: const <String, PackageDeclarationRoot>{},
              issues: const <Map<String, Object?>>[],
            );

      if (prepared == null) {
        await state.prepare(request.selection.root, _runtime);
      }
      final collection = state.collection;
      final roots = state.roots;
      try {
        failures.reportListing();
        if (_runtime.cancelled) failures.complete = false;
        final contexts = collection == null || _runtime.cancelled
            ? const <DriverBasedAnalysisContext>[]
            : collection.contexts.cast<DriverBasedAnalysisContext>();
        final paths = _participatingPaths(request, roots);
        for (final context in contexts) {
          observe?.call('candidate', request.project.id, context);
          final before = resources.failures.length;
          try {
            final discovery = _admitContext(context, request, resources, paths);
            if (resources.failures.length != before) {
              failures.reportListing();
              continue;
            }
            observe?.call('complete', request.project.id, context);
            // This is the only publication point, after every fallible stage.
            admitted.add(discovery.atom);
            originals.add(context);
            for (final MapEntry(key: file, value: pruning)
                in discovery.pruned.entries) {
              pruned.putIfAbsent(file, () => {}).add(pruning);
            }
            observe?.call('publish', request.project.id, context);
          } on Object catch (error) {
            failures.record(error);
          }
          failures.reportListing();
        }
      } on Object catch (error) {
        failures.record(error);
      }
      failures.reportListing();
      final pruningIssues = _pruningIssues(
        request,
        admitted,
        originals,
        pruned,
      );
      final session = _DartProjectSession(
        ProjectEvidence(
          request,
          admitted,
          resources.observations,
          failures.errors,
          discoveryComplete: failures.complete && pruningIssues.isEmpty,
          runtimeVersion: state.runtimeVersion,
          declarations: declarations.index,
          selectedMains: resources.selectedMains,
        )..unknowns.addAll([...declarations.issues, ...pruningIssues]),
        resources,
        collection,
        originals,
      );
      final returned = ProjectSession(
        session.evidence,
        acquire: () async {
          final collection = session._collection;
          if (collection == null || _runtime.cancelled) return;
          await resources.withExtractionDerivations(
            () => _acquire(session, collection),
          );
        },
        retire: session.retire,
      );
      state.collection = null;
      return returned;
    } finally {
      if (state.collection != null) await state.discard();
    }
  }

  bool _needsDeclarations(ProjectRequest request) =>
      request.selectedDependencies.isNotEmpty ||
      request.structuralPackageRoots.isNotEmpty ||
      request.mainPresenceRoots.isNotEmpty ||
      request.mainNameRoots.isNotEmpty;

  // The descriptor, observed inventory and all memberships form one private atom.
  // The caller publishes it only after the complete resource-failure delta check.
  _DartContextAdmission _admitContext(
    DriverBasedAnalysisContext context,
    ProjectRequest request,
    DartResources resources,
    Map<String, String> paths,
  ) {
    final version = sdkVersion;
    if (version == null) throw StateError('Dart SDK has not been prepared.');
    final inventory = DartContextInventory(context);
    final collected = inventory.collect(resources, paths);
    final members = collected.members;
    final (:descriptor, :pruned) = describeDartContext(
      context,
      resources,
      version,
      (root: request.selection.root, paths: members, pruned: collected.pruned),
    );
    final contextId =
        'dart:${request.project.id}:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
    final cells = [
      for (final path in members) SourceCell(paths[path]!, contextId),
    ];
    return (
      atom: ContextAdmission(contextId, descriptor, cells),
      pruned: pruned,
    );
  }

  Future<void> _acquire(
    _DartProjectSession session,
    AnalysisContextCollection collection,
  ) => _DartAcquisition(
    _runtime,
    session,
    _directivesFor(session, collection),
    sdkVersion,
  ).run();
  DartDirectives _directivesFor(
    _DartProjectSession session,
    AnalysisContextCollection collection,
  ) {
    final result = session.evidence;
    final sdkPath = _dartRuntime.sdkPath;
    if (sdkPath == null) throw StateError('Dart SDK has not been prepared.');
    return DartDirectives(
      result.request,
      session._resources,
      sdkPath,
      FolderBasedDartSdk(
        session._resources,
        session._resources.getFolder(sdkPath),
      ),
      _dartRuntime.flutterSdk,
      collection,
      result.facts,
      result.unknowns,
      scheduleFolderRead: _RankedFolderReads().schedule,
      projectAdmissionComplete: result.discoveryComplete,
      partCandidateLimitOverride: _partCandidateLimitOverride,
    );
  }
}

/// Dispatches already-issued package folder reads while the project drains.
class _RankedFolderReads {
  static const _maxPriorityWait = 64;
  final _ready = <({int position, int enqueuedAt, void Function() run})>[];
  int _turn = 0;
  bool _active = false;

  Future<DartResourceAdmission?> schedule(
    DartResourceAdmission? Function() read,
    int position,
  ) {
    final zone = Zone.current;
    final result = Completer<DartResourceAdmission?>();
    _ready.add((
      position: position,
      enqueuedAt: _turn,
      run: () {
        zone.run(() {
          try {
            result.complete(read());
          } on Object catch (error, stack) {
            result.completeError(error, stack);
          }
        });
      },
    ));
    if (!_active) {
      _active = true;
      Timer.run(_dispatch);
    }
    return result.future;
  }

  void _dispatch() {
    var next = 0;
    if (_turn - _ready.first.enqueuedAt < _maxPriorityWait) {
      for (var i = 1; i < _ready.length; i++) {
        if (_ready[i].position < _ready[next].position) next = i;
      }
    }
    _turn++;
    _ready.removeAt(next).run();
    if (_ready.isEmpty) {
      _active = false;
    } else {
      Timer.run(_dispatch);
    }
  }
}

/// One extraction owns its window, original contexts and ordered cell effects.
/// Compiler preparation and retirement remain with the adapter/session.
class _DartAcquisition {
  final RuntimeProcesses _runtime;
  final ProjectEvidence result;
  final DartResources resources;
  final _DartProjectSession session;
  final DartDirectives directives;
  final String? sdkVersion;
  final observe =
      Zone.current[#archwayDartContextUse] as DartContextUseObserver?;
  final window = <_CellAcquisition>[];
  final failureKey = Object();
  _DartAcquisition(
    this._runtime,
    this.session,
    this.directives,
    this.sdkVersion,
  ) : result = session.evidence,
      resources = session._resources;

  Future<void> run() async {
    final previousSink = resources.listingFailureSink;
    resources.listingFailureSink = () =>
        Zone.current[failureKey] as List<DartListingFailure>? ??
        previousSink?.call() ??
        resources.projectFailures;
    try {
      try {
        for (var index = 0; index < result.admission.length; index++) {
          if (!result.isEligible(result.admission[index])) continue;
          final context = session._contexts[index];
          for (final cell in result.admission[index].cells) {
            if (_runtime.cancelled) return;
            await _acquireCell(cell, context);
          }
          await _drainCells();
        }
      } finally {
        await _drainCells();
      }
    } finally {
      resources.listingFailureSink = previousSink;
    }
  }

  // One cell Zone spans parsing and issued work; the same transaction either
  // occupies a bounded slot or drains predecessors before its serial barrier.
  // Splitting that handoff would externalize its parsed state and failure sink.
  // ignore: halstead-volume
  Future<void> _acquireCell(
    SourceCell cell,
    DriverBasedAnalysisContext context,
  ) async {
    final pending = _CellAcquisition(cell);
    final cellZone = Zone.current.fork(
      zoneValues: {failureKey: pending.failures},
    );
    cellZone.run(() => _parsePending(context, pending));
    final parsed = pending.parsed;
    if (parsed != null && _canOverlap(pending, observe, resources)) {
      final child = DartDirectives.stage(
        directives,
        pending.facts,
        pending.unknowns,
      );
      pending.settlement = cellZone.run(
        () => _settleCell(pending, child, context, parsed),
      );
      window.add(pending);
      // Reserve room before parsing even a potential serial barrier.
      if (window.length == 128) await _drainCells(allowRefill: true);
    } else {
      await _drainCells();
      if (parsed != null && !_runtime.cancelled) {
        await _collectSerial(pending, context, parsed);
      } else {
        if (parsed != null) pending.cell.coverage = WorkCoverage.partial;
        _publishCell(pending);
      }
    }
  }

  void _parsePending(
    DriverBasedAnalysisContext context,
    _CellAcquisition pending,
  ) {
    try {
      pending.cell.coverage = WorkCoverage.complete;
      pending.parsed = _parseCell(context, pending, result.request, sdkVersion);
    } on Object catch (error) {
      pending.errors.add(error);
    }
  }

  Future<bool> _acquireNamespace(Future<bool> Function() acquire) => Future(() {
    if (_runtime.cancelled) return false;
    return acquire();
  });

  Future<void> _settleCell(
    _CellAcquisition pending,
    DartDirectives directives,
    DriverBasedAnalysisContext context,
    ParsedUnitResult parsed,
  ) async {
    try {
      await directives.collect(parsed, context, pending.cell, (
        observe: null,
        cancelled: () => _runtime.cancelled,
        scheduleNamespace: _acquireNamespace,
      ));
      if (!directives.complete) pending.cell.coverage = WorkCoverage.partial;
    } on Object catch (error) {
      pending.errors.add(error);
    } finally {
      pending.parsed = null;
      pending.settlement = null;
    }
  }

  // At capacity wait for the oldest cell and release the settled prefix.
  // Serial work, context changes and exit still drain all issued cells.
  Future<void> _drainCells({bool allowRefill = false}) async {
    if (window.isEmpty) return;
    do {
      final settlement = window.first.settlement;
      if (settlement != null) await settlement;
      _publishCell(window.removeAt(0));
    } while (window.isNotEmpty &&
        (!allowRefill || window.first.settlement == null));
    await Future<void>.delayed(Duration.zero);
  }

  void _publishCell(_CellAcquisition pending) {
    final beforeFacts = result.facts.length;
    result.facts.addAll(pending.facts);
    result.unknowns.addAll(pending.unknowns);
    for (final error in [...pending.errors, ...pending.failures]) {
      _recordCellFailure(pending.cell, result, beforeFacts, error);
    }
    resources.projectFailures.addAll(pending.failures);
    pending.original.publishFrom(pending.cell);
    pending.facts.clear();
    pending.unknowns.clear();
    pending.failures.clear();
    pending.errors.clear();
    pending.parsed = null;
  }

  Future<void> _collectSerial(
    _CellAcquisition pending,
    DriverBasedAnalysisContext context,
    ParsedUnitResult parsed,
  ) async {
    final cell = pending.original;
    result.unknowns.addAll(pending.unknowns);
    resources.projectFailures.addAll(pending.failures);
    cell.publishFrom(pending.cell);
    final beforeFailures = resources.failures.length;
    final beforeFacts = result.facts.length;
    try {
      await directives.collect(parsed, context, cell, (
        observe: observe,
        cancelled: () => _runtime.cancelled,
        scheduleNamespace: null,
      ));
      if (!directives.complete) cell.coverage = WorkCoverage.partial;
    } on Object catch (error) {
      _recordCellFailure(cell, result, beforeFacts, error);
    } finally {
      for (final error in [
        ...pending.errors,
        ...pending.failures,
        ...resources.failures.skip(beforeFailures),
      ]) {
        _recordCellFailure(cell, result, beforeFacts, error);
      }
      pending.parsed = null;
    }
  }
}

bool _canOverlap(
  _CellAcquisition pending,
  DartContextUseObserver? observe,
  DartResources resources,
) {
  final parsed = pending.parsed;
  return observe == null &&
      resources.allowsOverlappingAcquisition &&
      parsed != null &&
      pending.errors.isEmpty &&
      pending.failures.isEmpty &&
      pending.cell.coverage == WorkCoverage.complete &&
      dartNamespaceUnitCanOverlap(parsed);
}

void _recordCellFailure(
  SourceCell cell,
  ProjectEvidence result,
  int beforeFacts,
  Object error,
) {
  cell.coverage = result.facts.length > beforeFacts
      ? WorkCoverage.partial
      : WorkCoverage.failed;
  result.toolErrors.add({
    'code': 'DART_ANALYSIS_FAILED',
    'message': error is DartListingFailure
        ? 'Dart source acquisition (${error.operation}): ${error.description}'
        : error is RuntimeFailure
        ? error.safeMessage
        : safeDartFailure(error, 'Dart source acquisition'),
    'recovery_hints': error is DartListingFailure
        ? const [
            'Restore readable directory listings for the reported directory, then rerun check.',
          ]
        : const [
            'Repair the source acquisition prerequisites and retry check with stable readable inputs.',
          ],
  });
}

ParsedUnitResult? _parseCell(
  DriverBasedAnalysisContext context,
  _CellAcquisition pending,
  ProjectRequest request,
  String? version,
) {
  final cell = pending.cell;
  final unknowns = pending.unknowns;
  final absolute = p.joinAll([request.selection.root, ...cell.file.split('/')]);
  final parsed = context.currentSession.getParsedUnit(absolute);
  if (parsed is! ParsedUnitResult) {
    cell.coverage = WorkCoverage.failed;
    unknowns.add({
      'code': 'DART_ANALYSIS_FAILED',
      'message':
          'Dart source parsing returned ${parsed.runtimeType} instead of a physical parsed unit.',
      'path': cell.file,
      'recovery_hints': const [
        'Restore a physical parsed unit for this admitted source using a consistent analyzer context, then rerun check.',
      ],
    });
    return null;
  }
  _checkParsedUnit(parsed, pending, absolute, version);
  return parsed;
}

void _checkParsedUnit(
  ParsedUnitResult parsed,
  _CellAcquisition pending,
  String absolute,
  String? version,
) {
  final cell = pending.cell;
  final unknowns = pending.unknowns;
  if (version == null) throw StateError('Dart SDK has not been prepared.');
  for (final diagnostic in parsed.diagnostics) {
    cell.coverage = WorkCoverage.partial;
    unknowns.add(
      _syntaxDiagnostic(parsed, diagnostic, (
        absolute: absolute,
        file: cell.file,
      )),
    );
  }
  final language = parsed.unit.languageVersion;
  final effective = language.effective;
  final override = language.override;
  if (!supportsDartLanguageVersion(effective.major, effective.minor, version) ||
      (override != null && override > language.package)) {
    cell.coverage = WorkCoverage.partial;
    unknowns.add({
      'code': 'UNSUPPORTED_ANALYSIS_CONFIGURATION',
      'message':
          'Dart source language effective $effective, override ${override ?? 'none'}, '
          'package ${language.package}; supported: ${dartLanguageSupportDescription(version)}.',
      'path': cell.file,
      'recovery_hints': const [
        'Use a source language override within the prepared package, SDK and analyzer bounds, then rerun check.',
      ],
    });
  }
}

/// Cell buffers never contain the project observation journal or another cell's
/// mutable coverage. Settled compiler references are released before publication.
class _CellAcquisition {
  final SourceCell original;
  final SourceCell cell;
  final facts = <DirectDependencyFact>[];
  final unknowns = <Map<String, Object?>>[];
  final failures = <DartListingFailure>[];
  final errors = <Object>[];
  ParsedUnitResult? parsed;
  Future<void>? settlement;
  _CellAcquisition(this.original) : cell = original.stage();
}

Map<String, Object?> _syntaxDiagnostic(
  ParsedUnitResult parsed,
  Diagnostic diagnostic,
  ({String absolute, String file}) source,
) {
  Map<String, Object?>? range;
  final offset = diagnostic.offset;
  final end = offset + diagnostic.length;
  if (parsed.path == source.absolute &&
      diagnostic.source.fullName == source.absolute &&
      offset >= 0 &&
      diagnostic.length >= 0 &&
      end <= parsed.content.length) {
    final startLocation = parsed.lineInfo.getLocation(offset);
    final endLocation = parsed.lineInfo.getLocation(end);
    range = directRangeWire(source.file, (
      startLine: startLocation.lineNumber,
      startColumn: startLocation.columnNumber,
      endLine: endLocation.lineNumber,
      endColumn: endLocation.columnNumber,
    ));
  }
  return {
    'code': 'DART_PARSE_ERROR',
    'message':
        'Dart source parsing reported ${diagnostic.diagnosticCode.lowerCaseName}.',
    'path': source.file,
    'source_range': range,
    'recovery_hints': const [
      'Repair the reported syntax diagnostic in this source file, then rerun check.',
    ],
  };
}

/// Admission failures and listing deltas share one project-local cursor.
class _AdmissionFailures {
  final DartResources resources;
  final DartRuntime runtime;
  final errors = <Map<String, Object?>>[];
  bool complete = true;
  int _reportedListings = 0;
  final _summarizedStages = <String>{};
  _AdmissionFailures(this.resources, this.runtime);

  // One delivered event must retain its original stage, compatible family,
  // cleanup peer and classified or generic cause before returning.
  void record(Object error) {
    complete = false;
    if (error case RuntimeFailure(cleanupDiagnostic: final diagnostic?)) {
      errors.add({
        ...diagnostic,
        'message': 'Dart SDK version preflight: ${diagnostic['message']}',
      });
    }
    final stage = runtime.sdkVersion == null
        ? 'Dart runtime preparation'
        : 'Dart context admission';
    final code = runtime.sdkVersion == null
        ? 'DART_SDK_UNAVAILABLE'
        : 'DART_ANALYSIS_FAILED';
    if (error case RuntimeFailure(limitCode: final limitCode?)) {
      _recordSpecific(
        DartOperationalFailure(
          limitCode,
          'Dart SDK version preflight: ${error.safeMessage}',
          [
            'Repair or select an external Dart SDK whose version preflight finishes within the reported limits, then rerun check.',
          ],
        ),
        stage,
        code,
      );
      return;
    }
    if (_recordOperational(error, stage, code)) return;
    final message = error is RuntimeFailure
        ? '$stage (Dart SDK version preflight): ${error.safeMessage}'
        : error is DartDiagnosticFailure || error is DartListingFailure
        ? '$stage: ${safeDartFailure(error, stage)}'
        : safeDartFailure(error, stage);
    errors.add({
      'code': code,
      'message': message,
      'recovery_hints': _recoveryHints(error, runtime.sdkVersion != null),
    });
  }

  List<String> _recoveryHints(Object error, bool admittedSdk) {
    if (!admittedSdk && error is RuntimeFailure) {
      return switch (error.reason) {
        RuntimeFailureReason.spawnRefused => const [
          'Restore executable access to the external Dart SDK or select a usable external Dart SDK, then rerun check.',
        ],
        RuntimeFailureReason.nonzeroExit => const [
          'Repair or select an external Dart SDK whose version command succeeds, then rerun check.',
        ],
        RuntimeFailureReason.outputReadFailed => const [
          'Restore readable standard-output and standard-error pipes for the external Dart SDK or select a usable external Dart SDK, then rerun check.',
        ],
        RuntimeFailureReason.inputFailed => const [
          'Restore standard-input access for the external Dart SDK or select a usable external Dart SDK, then rerun check.',
        ],
        null => const [],
      };
    }
    if (error is InputTextDataFailure) {
      return const [
        'Repair the reported input UTF-8 encoding outside check, then rerun check.',
      ];
    }
    if (error is DartListingFailure) {
      return const [
        'Restore readable directory listings for the reported directory, then rerun check.',
      ];
    }
    return admittedSdk
        ? const [
            'Repair the reported context admission prerequisites, then rerun check.',
          ]
        : const [];
  }

  bool _recordOperational(Object error, String stage, String code) {
    if (error is DartOperationalFailure) {
      _recordSpecific(error, stage, code);
      return true;
    }
    if (error is! DartOperationalFailures) return false;
    for (final failure in error.failures) {
      _recordSpecific(failure, stage, code);
    }
    return true;
  }

  void _recordSpecific(
    DartOperationalFailure error,
    String stage,
    String code,
  ) {
    if (_summarizedStages.add(stage)) {
      errors.add({
        'code': code,
        'message': '$stage failed; see the specific operational causes.',
        'assignment_failure_summary': true,
      });
    }
    errors.add({
      'code': error.code,
      'message': error.message,
      'recovery_hints': error.recoveryHints,
      'path': error.path,
      'source_range': error.sourceRange,
    });
  }

  void reportListing() {
    if (resources.failures.length == _reportedListings) return;
    for (final failure in resources.failures.skip(_reportedListings)) {
      record(failure);
    }
    _reportedListings = resources.failures.length;
  }
}

/// Original compiler objects stay private until their awaited terminal close.
class _DartProjectSession {
  final ProjectEvidence evidence;
  final DartResources _resources;
  AnalysisContextCollection? _collection;
  final List<DriverBasedAnalysisContext> _contexts;
  _DartProjectSession(
    this.evidence,
    this._resources,
    this._collection,
    this._contexts,
  );

  Future<void> retire() async {
    final collection = _collection;
    if (collection == null) return;
    try {
      await collection.dispose();
    } on Object catch (error) {
      String message;
      try {
        message = safeDartFailure(error, 'Dart analysis context close');
      } on Object {
        message =
            'Dart analysis context close failed (error message unavailable).';
      }
      evidence.toolErrors.add({
        'code': 'DART_ANALYSIS_FAILED',
        'message': message,
        'recovery_hints': const [
          'Repair analyzer context disposal and rerun check in a fresh process.',
        ],
      });
    } finally {
      _contexts.clear();
      _collection = null;
    }
  }
}

Map<String, String> _participatingPaths(
  ProjectRequest request,
  List<String> roots,
) {
  final paths = <String, String>{};
  for (final file in request.expectedFiles) {
    final absolute = p.joinAll([request.selection.root, ...file.split('/')]);
    if (roots.any((r) => r == absolute || p.isWithin(r, absolute))) {
      paths[absolute] = file;
    }
  }
  return paths;
}

List<Map<String, Object?>> _pruningIssues(
  ProjectRequest request,
  List<ContextAdmission> admitted,
  List<DriverBasedAnalysisContext> originals,
  Map<String, Set<DartPruningEvidence>> pruned,
) {
  if (pruned.isEmpty) return [];
  for (var i = 0; i < admitted.length; i++) {
    for (final cell in admitted[i].cells) {
      pruned[cell.file]?.removeWhere(
        (pruning) => originals[i].contextRoot.includedPaths.any(
          (anchor) =>
              pruning.directory == anchor ||
              p.isWithin(pruning.directory, anchor),
        ),
      );
    }
  }
  return [
    for (final MapEntry(key: file, value: evidence) in pruned.entries)
      for (final pruning in evidence)
        _pruningIssue(pruning, file, request.selection.root),
  ];
}

Map<String, Object?> _pruningIssue(
  DartPruningEvidence pruning,
  String file,
  String repositoryRoot,
) => {
  'code': 'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
  'path': file,
  'recovery_hints': const [
    "If context discovery is intended, narrow the reported analyzer.exclude pattern. For an intended prepared nested package, list its root under the project's package_roots, then rerun check.",
  ],
  'message':
      'Dart Analyzer skipped context discovery under '
      '${p.split(p.relative(pruning.directory, from: repositoryRoot)).join('/')} '
      'because of analyzer.exclude pattern ${jsonEncode(pruning.pattern)}'
      '${pruning.source == null ? '' : ' declared in ${pruning.source}'}.',
};

class _Preparation {
  final PlanProject project;
  final DartResources resources;
  final DartRuntime runtime;
  late final failures = _AdmissionFailures(resources, runtime);
  List<String> roots = const [];
  AnalysisContextCollection? collection;
  String? runtimeVersion;
  _Preparation(this.project, String? root, this.runtime)
    : resources = DartResources(project.id, repositoryRoot: root);
  Future<InspectionPreparationEvidence> discard() async {
    final collection = this.collection;
    this.collection = null;
    if (collection != null) {
      try {
        await collection.dispose();
      } on Object catch (error) {
        String message;
        try {
          message = safeDartFailure(error, 'Dart analysis context close');
        } on Object {
          message =
              'Dart analysis context close failed (error message unavailable).';
        }
        failures.errors.add({
          'code': 'DART_ANALYSIS_FAILED',
          'message': message,
          'recovery_hints': const [
            'Repair analyzer context disposal and rerun check in a fresh process.',
          ],
        });
      }
    }
    return (observations: resources.observations, toolErrors: failures.errors);
  }

  Future<void> prepare(String root, RuntimeProcesses processes) async {
    try {
      if (processes.cancelled) {
        throw const DartDiagnosticFailure('Inspection cancelled.');
      }
      await runtime.prepare(root, resources);
      runtimeVersion = runtime.sdkVersion;
      if (processes.cancelled) {
        throw const DartDiagnosticFailure('Inspection cancelled.');
      }
      roots = project.packageRoots
          .map((s) => p.normalize(p.join(root, s)))
          .toSet()
          .toList();
      collection = AnalysisContextCollection(
        includedPaths: roots,
        resourceProvider: resources,
        sdkPath: runtime.sdkPath,
      );
    } on Object catch (error) {
      failures.record(error);
    }
  }
}
