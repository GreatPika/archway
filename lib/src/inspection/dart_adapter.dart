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

import '../plan/repository_path.dart';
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

  // One acquisition lifetime keeps context disposal and partial evidence retention tied to the same request.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level, source-lines-of-code
  Future<ProjectEvidence> inspect(ProjectRequest request) async {
    final resources = DartResources(request.project.id);
    final files = <String, Map<String, Object?>>{
      for (final file in request.expectedFiles)
        file: {'membership': 'unknown', 'coverage': 'not_attempted'},
    };
    final contexts = <Map<String, Object?>>[];
    final facts = <Map<String, Object?>>[];
    final unknowns = <Map<String, Object?>>[];
    final errors = <Map<String, Object?>>[];
    AnalysisContextCollection? collection;
    void issue(String code, String message, [String? file, Object? range]) =>
        unknowns.add({
          'code': code,
          'message': message,
          'path': file,
          'source_range': range,
        });
    try {
      if (_runtime.cancelled) {
        throw const FormatException('Inspection cancelled.');
      }
      await _dartRuntime.prepare(request.selection.root, resources);
      final sdkPath = _dartRuntime.sdkPath as String;
      final sdkVersion = _dartRuntime.sdkVersion as String;
      final verifiedSdk = FolderBasedDartSdk(
        resources,
        resources.getFolder(sdkPath),
      );
      final roots = request.project.packageRoots
          .map((s) => p.normalize(p.join(request.selection.root, s)))
          .toSet()
          .toList();
      collection = AnalysisContextCollection(
        includedPaths: roots,
        resourceProvider: resources,
        sdkPath: _dartRuntime.sdkPath,
      );
      final directives = DartDirectives(
        request,
        resources,
        sdkPath,
        verifiedSdk,
        _dartRuntime.flutterSdk,
        collection,
        facts,
        unknowns,
        partCandidateLimitOverride: _partCandidateLimitOverride,
      );
      for (final context
          in collection.contexts.cast<DriverBasedAnalysisContext>()) {
        final descriptor = describeDartContext(
          context,
          request,
          resources,
          sdkVersion,
        );
        final contextId =
            'dart:${request.project.id}:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
        contexts.add({'context_id': contextId, 'descriptor': descriptor});
        // Force the real context inventory; independent corpus remains authoritative.
        context.contextRoot.analyzedFiles().toList();
        for (final file in request.expectedFiles) {
          final fileEvidence = files[file] as Map<String, Object?>;
          final absolute = p.joinAll([
            request.selection.root,
            ...file.split('/'),
          ]);
          final participates = roots.any(
            (r) => r == absolute || p.isWithin(r, absolute),
          );
          if (!participates || !context.contextRoot.isAnalyzed(absolute)) {
            if (fileEvidence['membership'] == 'unknown') {
              fileEvidence['membership'] = 'non_member';
            }
            continue;
          }
          final associations = fileEvidence.putIfAbsent(
            'contexts',
            () => <Map<String, Object?>>[],
          ) as List<Map<String, Object?>>;
          final membership = <String, dynamic>{
            'context_id': contextId,
            'coverage': 'complete',
          };
          associations.add(membership);
          fileEvidence['membership'] = 'member';
          final parsed = context.currentSession.getParsedUnit(absolute);
          if (parsed is! ParsedUnitResult) {
            membership['coverage'] = 'failed';
            issue('DART_ANALYSIS_FAILED', 'No physical parsed unit.', file);
            continue;
          }
          if (parsed.diagnostics.isNotEmpty) {
            membership['coverage'] = 'partial';
            issue('DART_PARSE_ERROR', 'Source has syntax errors.', file);
          }
          final language = parsed.unit.languageVersion;
          final effective = language.effective;
          final override = language.override;
          if (!supportsDartLanguageVersion(
                effective.major,
                effective.minor,
                sdkVersion,
              ) ||
              (override != null && override > language.package)) {
            membership['coverage'] = 'partial';
            issue(
              'UNSUPPORTED_ANALYSIS_CONFIGURATION',
              'Dart language version exceeds the supported SDK, analyzer or package envelope.',
              file,
            );
          }
          try {
            await directives.collect(parsed, context, file, contextId);
          } finally {
            if (!directives.complete) membership['coverage'] = 'partial';
          }
        }
      }
      if (resources.failures.isNotEmpty) {
        throw FormatException(resources.failures.join('; '));
      }
    } on Object catch (error) {
      if (error case RuntimeFailure(cleanupDiagnostic: final diagnostic?)) {
        errors.add(diagnostic);
      }
      errors.add({
        'code': sdkVersion == null
            ? 'DART_SDK_UNAVAILABLE'
            : 'DART_ANALYSIS_FAILED',
        'message': error.toString(),
      });
    } finally {
      await collection?.dispose();
    }
    contexts.sort(
      (a, b) =>
          comparePlanText(a['context_id'] as String, b['context_id'] as String),
    );
    return ProjectEvidence(
      request,
      errors.isNotEmpty
          ? 'failed'
          : unknowns.isNotEmpty
          ? 'partial'
          : 'complete',
      contexts,
      files,
      facts,
      resources.observations,
      unknowns,
      errors,
    );
  }
}
