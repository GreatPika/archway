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

import 'project_evidence.dart';
import 'dart_project_format.dart';
import 'inspection_adapter_binding.dart';
import 'dart_resources.dart';
import 'dart_declarations.dart';
import 'dart_runtime.dart';
import 'dart_context.dart';
import 'dart_compatibility.dart';
import 'dart_directives.dart';
import 'runtime_process.dart';

final dartAdapterBinding = InspectionAdapterBinding(
  format: dartProjectFormat,
  adapterVersion: '0.1.0',
  repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
  open: (runtime, selectedMainRepositoryRoot) {
    final adapter = DartAdapter(
      runtime,
      selectedMainRepositoryRoot: selectedMainRepositoryRoot,
    );
    return InspectionAdapter(
      admit: adapter.admit,
      analysisRuntimeVersion: () => adapter.sdkVersion,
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
// Their integrated response and complexity avoid a second compiler-state authority.
// Neutral project operations retain the private session until terminal retirement.
// ignore: coupling-between-object-classes, response-for-class, weighted-methods-per-class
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
  // Preflight, one collection creation, sibling admission recovery and session
  // handoff share one failure bracket and must retain the returned collection.
  // Context staging and listing-failure accumulation have independent owners below.
  // The independent native demand reasons belong in this same preflight bracket.
  // Admission tracing stays at the candidate and publication points in this bracket.
  // ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
  Future<ProjectSession> admit(ProjectRequest request) async {
    // Private zone observers see actual objects and never supply admission facts.
    final observe =
        Zone.current[#archwayDartContextAdmission]
            as _ContextAdmissionObserver?;
    final resources = DartResources(
      request.project.id,
      repositoryRoot: _selectedMainRepositoryRoot,
    );
    final admitted = <ContextAdmission>[];
    final originals = <DriverBasedAnalysisContext>[];
    final pruned = <String, Set<DartPruningEvidence>>{};
    final failures = _AdmissionFailures(resources, _dartRuntime);
    AnalysisContextCollection? collection;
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

    try {
      if (_runtime.cancelled) {
        throw const DartDiagnosticFailure('Inspection cancelled.');
      }
      await _dartRuntime.prepare(request.selection.root, resources);
      // Shared successful cold/warm continuation guard: preparation may have
      // completed while cancellation was delivered at its existing await.
      if (_runtime.cancelled) {
        throw const DartDiagnosticFailure('Inspection cancelled.');
      }
      final roots = request.project.packageRoots
          .map((s) => p.normalize(p.join(request.selection.root, s)))
          .toSet()
          .toList();
      collection = AnalysisContextCollection(
        includedPaths: roots,
        resourceProvider: resources,
        sdkPath: _dartRuntime.sdkPath,
      );
      failures.reportListing();
      final paths = _participatingPaths(request, roots);
      for (final context
          in collection.contexts.cast<DriverBasedAnalysisContext>()) {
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
    final pruningIssues = _pruningIssues(request, admitted, originals, pruned);
    final session = _DartProjectSession(
      ProjectEvidence(
        request,
        admitted,
        resources.observations,
        failures.errors,
        discoveryComplete: failures.complete && pruningIssues.isEmpty,
        declarations: declarations.index,
        selectedMains: resources.selectedMains,
      )..unknowns.addAll([...declarations.issues, ...pruningIssues]),
      resources,
      collection,
      originals,
    );
    return ProjectSession(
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
    final memberFiles = cells.map((cell) => cell.file).toSet();
    final nonmembers = request.expectedFiles
        .where((file) => !memberFiles.contains(file))
        .toList();
    return (
      atom: ContextAdmission(contextId, descriptor, cells, nonmembers),
      pruned: pruned,
    );
  }

  // Keep the original source transaction and its only extraction await in this
  // loop: cancellation is checked before each cell, while both fact and provider
  // ledgers are finalized even when parsing returns no physical unit. Remaining
  // branches are the ordered cancellation, eligibility and recovery dispositions.
  // ignore: halstead-volume
  Future<void> _acquire(
    _DartProjectSession session,
    AnalysisContextCollection collection,
  ) async {
    final observe =
        Zone.current[#archwayDartContextUse] as DartContextUseObserver?;
    final result = session.evidence;
    final directives = _directivesFor(session, collection);
    for (var index = 0; index < result.admission.length; index++) {
      if (!result.isEligible(result.admission[index])) continue;
      final context = session._contexts[index];
      for (final cell in result.admission[index].cells) {
        if (_runtime.cancelled) return;
        final beforeFailures = session._resources.failures.length;
        final beforeFacts = result.facts.length;
        cell.coverage = WorkCoverage.complete;
        try {
          final parsed = _parseCell(context, cell, result);
          if (parsed == null) continue;
          await directives.collect(parsed, context, cell, observe: observe);
          if (!directives.complete) cell.coverage = WorkCoverage.partial;
        } on Object catch (error) {
          _recordCellFailure(cell, result, beforeFacts, error);
        } finally {
          for (final failure in session._resources.failures.skip(
            beforeFailures,
          )) {
            _recordCellFailure(cell, result, beforeFacts, failure);
          }
        }
      }
    }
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
      projectAdmissionComplete: result.discoveryComplete,
      partCandidateLimitOverride: _partCandidateLimitOverride,
    );
  }

  ParsedUnitResult? _parseCell(
    DriverBasedAnalysisContext context,
    SourceCell cell,
    ProjectEvidence result,
  ) {
    final absolute = p.joinAll([
      result.request.selection.root,
      ...cell.file.split('/'),
    ]);
    final parsed = context.currentSession.getParsedUnit(absolute);
    if (parsed is! ParsedUnitResult) {
      cell.coverage = WorkCoverage.failed;
      result.unknowns.add({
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
    _checkParsedUnit(parsed, cell, result, absolute);
    return parsed;
  }

  void _checkParsedUnit(
    ParsedUnitResult parsed,
    SourceCell cell,
    ProjectEvidence result,
    String absolute,
  ) {
    final version = sdkVersion;
    if (version == null) throw StateError('Dart SDK has not been prepared.');
    for (final diagnostic in parsed.diagnostics) {
      cell.coverage = WorkCoverage.partial;
      result.unknowns.add(
        _syntaxDiagnostic(parsed, diagnostic, (
          absolute: absolute,
          file: cell.file,
        )),
      );
    }
    final language = parsed.unit.languageVersion;
    final effective = language.effective;
    final override = language.override;
    if (!supportsDartLanguageVersion(
          effective.major,
          effective.minor,
          version,
        ) ||
        (override != null && override > language.package)) {
      cell.coverage = WorkCoverage.partial;
      result.unknowns.add({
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
