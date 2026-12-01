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
import 'dart_runtime.dart';
import 'dart_context.dart';
import 'dart_compatibility.dart';
import 'dart_directives.dart';
import 'runtime_process.dart';

/// Pinned analyzer implementation seams are intentional: see Dart feasibility
/// evidence. Upgrading analyzer requires re-verifying these source contracts.
// The adapter is the integration boundary for compiler contexts, SDK selection and evidence acquisition.
// ignore: coupling-between-object-classes
class DartAdapter {
  final RuntimeProcesses _runtime;
  final DartRuntime _dartRuntime;
  final Object? _partCandidateLimitOverride;
  DartAdapter(this._runtime, {this._partCandidateLimitOverride})
    : _dartRuntime = DartRuntime(_runtime);
  String? get sdkVersion => _dartRuntime.sdkVersion;

  /// Admission owns the original collection until terminal retirement. No
  /// dependency collector is run until Inspection has frozen every project.
  Future<DartProjectHandle> admit(ProjectRequest request) async {
    final resources = DartResources(request.project.id);
    final admitted = <ContextAdmission>[];
    final originals = <DriverBasedAnalysisContext>[];
    final errors = <Map<String, Object?>>[];
    AnalysisContextCollection? collection;
    var complete = true;
    var reportedFailures = 0;
    void failure(Object error) {
      complete = false;
      if (error case RuntimeFailure(cleanupDiagnostic: final diagnostic?)) {
        errors.add(diagnostic);
      }
      errors.add({
        'code': sdkVersion == null
            ? 'DART_SDK_UNAVAILABLE'
            : 'DART_ANALYSIS_FAILED',
        'message': error.toString(),
      });
    }

    void listingFailures() {
      if (resources.failures.length == reportedFailures) return;
      failure(
        FormatException(resources.failures.skip(reportedFailures).join('; ')),
      );
      reportedFailures = resources.failures.length;
    }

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
      listingFailures();
      for (final context
          in collection.contexts.cast<DriverBasedAnalysisContext>()) {
        final before = resources.failures.length;
        try {
          final descriptor = describeDartContext(
            context,
            request,
            resources,
            sdkVersion!,
          );
          final contextId =
              'dart:${request.project.id}:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
          for (final _ in context.contextRoot.analyzedFiles()) {
            // Drain the inventory for its observations, not its paths.
          }
          final cells = <SourceCell>[];
          final nonmembers = <String>[];
          for (final file in request.expectedFiles) {
            final absolute = p.joinAll([
              request.selection.root,
              ...file.split('/'),
            ]);
            final participates = roots.any(
              (r) => r == absolute || p.isWithin(r, absolute),
            );
            if (participates && context.contextRoot.isAnalyzed(absolute)) {
              cells.add(SourceCell(file, contextId));
            } else {
              nonmembers.add(file);
            }
          }
          if (resources.failures.length != before) {
            listingFailures();
            continue;
          }
          // This is the only publication point, after every fallible stage.
          admitted.add(
            ContextAdmission(contextId, descriptor, cells, nonmembers),
          );
          originals.add(context);
        } on Object catch (error) {
          failure(error);
        }
        listingFailures();
      }
    } on Object catch (error) {
      failure(error);
    }
    listingFailures();
    return DartProjectHandle._(
      ProjectEvidence(
        request,
        admitted,
        resources.observations,
        errors,
        discoveryComplete: complete,
      ),
      resources,
      collection,
      originals,
    );
  }

  Future<void> acquire(DartProjectHandle handle) async {
    final result = handle.evidence;
    final collection = handle._collection;
    if (collection == null || _runtime.cancelled) return;
    final sdkPath = _dartRuntime.sdkPath!;
    final directives = DartDirectives(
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
    for (var index = 0; index < result.admission.length; index++) {
      if (!result.isEligible(result.admission[index])) continue;
      final context = handle._contexts[index];
      for (final cell in result.admission[index].cells) {
        if (_runtime.cancelled) return;
        final beforeFailures = handle._resources.failures.length;
        final beforeFacts = result.facts.length;
        cell.coverage = WorkCoverage.complete;
        try {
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
            continue;
          }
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
                sdkVersion!,
              ) ||
              (override != null && override > language.package)) {
            issue(
              'UNSUPPORTED_ANALYSIS_CONFIGURATION',
              'Dart language version exceeds the supported SDK, analyzer or package envelope.',
            );
          }
          await directives.collect(
            parsed,
            context,
            cell.file,
            cell.contextId,
            repeatedCell: cell.repeated ? cell : null,
          );
          if (!directives.complete) cell.coverage = WorkCoverage.partial;
        } on Object catch (error) {
          cell.coverage = result.facts.length > beforeFacts
              ? WorkCoverage.partial
              : WorkCoverage.failed;
          result.toolErrors.add({
            'code': 'DART_ANALYSIS_FAILED',
            'message': error.toString(),
          });
        } finally {
          if (handle._resources.failures.length != beforeFailures) {
            cell.coverage = result.facts.length > beforeFacts
                ? WorkCoverage.partial
                : WorkCoverage.failed;
            result.toolErrors.add({
              'code': 'DART_ANALYSIS_FAILED',
              'message': handle._resources.failures
                  .skip(beforeFailures)
                  .join('; '),
            });
          }
        }
      }
    }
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
