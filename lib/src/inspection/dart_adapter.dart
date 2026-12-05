// Compiler acquisition intentionally joins analyzer interfaces, SDK verification and evidence owners in this adapter.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/sdk/sdk.dart';

import 'project_evidence.dart';
import 'dart_resources.dart';
import 'dart_declarations.dart';
import 'dart_runtime.dart';
import 'dart_context.dart';
import 'dart_compatibility.dart';
import 'dart_directives.dart';
import 'runtime_process.dart';

/// Pinned analyzer implementation seams are intentional: see Dart feasibility
/// evidence. Upgrading analyzer requires re-verifying these source contracts.
// The adapter is the integration boundary for compiler contexts, SDK selection and evidence acquisition.
// Admission and acquisition reuse this same SDK preparation and original contexts.
// Their integrated response and complexity avoid a second compiler-state authority.
// The returned handle retains the terminal retirement operation.
// ignore: coupling-between-object-classes, response-for-class, weighted-methods-per-class
class DartAdapter {
  final RuntimeProcesses _runtime;
  final DartRuntime _dartRuntime;
  final Object? _partCandidateLimitOverride;
  final String? _selectedMainRepositoryRoot;
  DartAdapter(
    this._runtime, {
    this._partCandidateLimitOverride,
    this._selectedMainRepositoryRoot,
  }) : _dartRuntime = DartRuntime(_runtime);
  String? get sdkVersion => _dartRuntime.sdkVersion;

  /// Admission owns the original collection until terminal retirement. No
  /// dependency collector is run until Inspection has frozen every project.
  // Preflight, one collection creation, sibling admission recovery and handle
  // handoff share one failure bracket and must retain the returned collection.
  // Context staging and listing-failure accumulation have independent owners below.
  // The independent native demand reasons belong in this same preflight bracket.
  // ignore: source-lines-of-code, halstead-volume, maintainability-index
  Future<DartProjectHandle> admit(ProjectRequest request) async {
    final resources = DartResources(
      request.project.id,
      repositoryRoot: _selectedMainRepositoryRoot,
    );
    final admitted = <ContextAdmission>[];
    final originals = <DriverBasedAnalysisContext>[];
    final failures = _AdmissionFailures(resources, _dartRuntime);
    AnalysisContextCollection? collection;
    final declarations =
        request.selectedDependencies.isEmpty &&
            request.structuralPackageRoots.isEmpty &&
            request.mainPresenceRoots.isEmpty &&
            request.mainNameRoots.isEmpty
        ? (
            index: const <String, PackageDeclarationRoot>{},
            issues: const <Map<String, Object?>>[],
          )
        : await acquireDeclarations(
            request,
            resources,
            () => _runtime.cancelled,
          );

    try {
      if (_runtime.cancelled) {
        throw const FormatException('Inspection cancelled.');
      }
      await _dartRuntime.prepare(request.selection.root, resources);
      // Shared successful cold/warm continuation guard: preparation may have
      // completed while cancellation was delivered at its existing await.
      if (_runtime.cancelled) {
        throw const FormatException('Inspection cancelled.');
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
      for (final context
          in collection.contexts.cast<DriverBasedAnalysisContext>()) {
        final before = resources.failures.length;
        try {
          final atom = _admitContext(context, request, resources, roots);
          if (resources.failures.length != before) {
            failures.reportListing();
            continue;
          }
          // This is the only publication point, after every fallible stage.
          admitted.add(atom);
          originals.add(context);
        } on Object catch (error) {
          failures.record(error);
        }
        failures.reportListing();
      }
    } on Object catch (error) {
      failures.record(error);
    }
    failures.reportListing();
    return DartProjectHandle._(
      ProjectEvidence(
        request,
        admitted,
        resources.observations,
        failures.errors,
        discoveryComplete: failures.complete,
        declarations: declarations.index,
        selectedMains: resources.selectedMains,
      )..unknowns.addAll(declarations.issues),
      resources,
      collection,
      originals,
    );
  }

  // The descriptor, observed inventory and all memberships form one private atom.
  // The caller publishes it only after the complete resource-failure delta check.
  // ignore: halstead-volume
  ContextAdmission _admitContext(
    DriverBasedAnalysisContext context,
    ProjectRequest request,
    DartResources resources,
    List<String> roots,
  ) {
    final version = sdkVersion;
    if (version == null) throw StateError('Dart SDK has not been prepared.');
    final descriptor = describeDartContext(
      context,
      request,
      resources,
      version,
    );
    final contextId =
        'dart:${request.project.id}:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
    for (final _ in context.contextRoot.analyzedFiles()) {
      // Each iterator advance records observations; no path is retained.
      continue;
    }
    final cells = <SourceCell>[];
    final nonmembers = <String>[];
    for (final file in request.expectedFiles) {
      final absolute = p.joinAll([request.selection.root, ...file.split('/')]);
      final participates = roots.any(
        (r) => r == absolute || p.isWithin(r, absolute),
      );
      if (participates && context.contextRoot.isAnalyzed(absolute)) {
        cells.add(SourceCell(file, contextId));
      } else {
        nonmembers.add(file);
      }
    }
    return ContextAdmission(contextId, descriptor, cells, nonmembers);
  }

  // Keep the original source transaction and its only extraction await in this
  // loop: cancellation is checked before each cell, while both fact and provider
  // ledgers are finalized even when parsing returns no physical unit. Remaining
  // branches are the ordered cancellation, eligibility and recovery dispositions.
  // ignore: halstead-volume, cyclomatic-complexity
  Future<void> acquire(DartProjectHandle handle) async {
    final result = handle.evidence;
    final collection = handle._collection;
    if (collection == null || _runtime.cancelled) return;
    final directives = _directivesFor(handle, collection);
    for (var index = 0; index < result.admission.length; index++) {
      if (!result.isEligible(result.admission[index])) continue;
      final context = handle._contexts[index];
      for (final cell in result.admission[index].cells) {
        if (_runtime.cancelled) return;
        final beforeFailures = handle._resources.failures.length;
        final beforeFacts = result.facts.length;
        cell.coverage = WorkCoverage.complete;
        try {
          final parsed = _parseCell(context, cell, result);
          if (parsed == null) continue;
          await directives.collect(parsed, context, cell);
          if (!directives.complete) cell.coverage = WorkCoverage.partial;
        } on Object catch (error) {
          _recordCellFailure(cell, result, beforeFacts, error);
        } finally {
          if (handle._resources.failures.length != beforeFailures) {
            _recordCellFailure(
              cell,
              result,
              beforeFacts,
              handle._resources.failures.skip(beforeFailures).join('; '),
            );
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
      'message': error.toString(),
    });
  }

  DartDirectives _directivesFor(
    DartProjectHandle handle,
    AnalysisContextCollection collection,
  ) {
    final result = handle.evidence;
    final sdkPath = _dartRuntime.sdkPath;
    if (sdkPath == null) throw StateError('Dart SDK has not been prepared.');
    return DartDirectives(
      result.request,
      handle._resources,
      sdkPath,
      FolderBasedDartSdk(
        handle._resources,
        handle._resources.getFolder(sdkPath),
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
        'message': 'No physical parsed unit.',
        'path': cell.file,
      });
      return null;
    }
    _checkParsedUnit(parsed, cell, result);
    return parsed;
  }

  void _checkParsedUnit(
    ParsedUnitResult parsed,
    SourceCell cell,
    ProjectEvidence result,
  ) {
    final version = sdkVersion;
    if (version == null) throw StateError('Dart SDK has not been prepared.');
    void issue(String code, String message) {
      cell.coverage = WorkCoverage.partial;
      result.unknowns.add({
        'code': code,
        'message': message,
        'path': cell.file,
      });
    }

    if (parsed.diagnostics.isNotEmpty) {
      issue('DART_PARSE_ERROR', 'Source has syntax errors.');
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
      issue(
        'UNSUPPORTED_ANALYSIS_CONFIGURATION',
        'Dart language version exceeds the supported SDK, analyzer or package envelope.',
      );
    }
  }
}

/// Admission failures and listing deltas share one project-local cursor.
class _AdmissionFailures {
  final DartResources resources;
  final DartRuntime runtime;
  final errors = <Map<String, Object?>>[];
  bool complete = true;
  int _reportedListings = 0;
  _AdmissionFailures(this.resources, this.runtime);

  void record(Object error) {
    complete = false;
    if (error case RuntimeFailure(cleanupDiagnostic: final diagnostic?)) {
      errors.add(diagnostic);
    }
    errors.add({
      'code': runtime.sdkVersion == null
          ? 'DART_SDK_UNAVAILABLE'
          : 'DART_ANALYSIS_FAILED',
      'message': error.toString(),
    });
  }

  void reportListing() {
    if (resources.failures.length == _reportedListings) return;
    record(
      FormatException(resources.failures.skip(_reportedListings).join('; ')),
    );
    _reportedListings = resources.failures.length;
  }
}

/// Opaque package-internal lifetime. Only this adapter sees analyzer objects.
/// Evidence retained by Inspection has no reference back to this handle.
class DartProjectHandle {
  final ProjectEvidence evidence;
  final DartResources _resources;
  AnalysisContextCollection? _collection;
  final List<DriverBasedAnalysisContext> _contexts;
  DartProjectHandle._(
    this.evidence,
    this._resources,
    this._collection,
    this._contexts,
  );

  Future<void> retire() async {
    final collection = _collection;
    if (collection == null) return;
    try {
      await close(collection.dispose);
    } on Object catch (error) {
      String message;
      try {
        message = error.toString();
      } on Object {
        message =
            'Dart analysis context close failed (error message unavailable).';
      }
      evidence.toolErrors.add({
        'code': 'DART_ANALYSIS_FAILED',
        'message': message,
      });
    } finally {
      _contexts.clear();
      _collection = null;
    }
  }

  /// The ordinary close operation is awaited by the same recovery disposition.
  Future<void> close(Future<void> Function() operation) => operation();
}
