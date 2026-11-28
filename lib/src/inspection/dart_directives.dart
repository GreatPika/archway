// Directive resolution joins compiler states with part, SDK, pub and physical-path evidence at this boundary.
// ignore_for_file: number-of-external-imports, number-of-imports

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:unorm_dart/unorm_dart.dart' as unicode;
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart' as ast;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/file_state.dart' as state;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/sdk/sdk.dart';

import '../io/physical_paths.dart' as native_paths;
import '../plan/repository_path.dart';
import 'project_evidence.dart';
import 'dart_resources.dart';
import 'dart_parts.dart';
import 'dart_packages.dart';
import 'dart_flutter.dart';
import 'dart_provenance.dart';
import 'physical_paths.dart';

/// Per-project directive acquisition. Evidence is appended immediately so that
/// a later failed directive does not discard earlier factual observations.
// One directive owner coordinates compiler branches, part membership and independent target provenance.
// ignore: coupling-between-object-classes, weighted-methods-per-class
class DartDirectives {
  final ProjectRequest _request;
  final DartResources _resources;
  final String _sdkPath;
  final FolderBasedDartSdk _verifiedSdk;
  final FlutterSdk? _flutterSdk;
  final AnalysisContextCollection _collection;
  final List<Map<String, Object?>> _facts;
  final List<Map<String, Object?>> _unknowns;
  DartParts? _partIndex;
  bool _complete = true;
  bool get complete => _complete;

  DartDirectives(
    this._request,
    this._resources,
    this._sdkPath,
    this._verifiedSdk,
    this._flutterSdk,
    this._collection,
    this._facts,
    this._unknowns,
  );

  // The diagnostic fields mirror one public unknown-evidence entry without an intermediate mutable object.
  // ignore: number-of-parameters
  void _issue(
    String code,
    String message, [
    String? file,
    Object? range,
    List<String> hints = const [],
  ]) => _unknowns.add({
    'code': code,
    'message': message,
    'path': file,
    'source_range': range,
    'recovery_hints': hints,
  });

  void _provenanceIssue(DartProvenance outcome, String file, Object range) {
    _complete = false;
    final labels =
        outcome.causes
            .map((cause) => _failureLabel(cause.failure))
            .toSet()
            .toList()
          ..sort();
    final message = labels.isEmpty
        ? 'Dart target provenance is not proven.'
        : 'Dart target provenance is not proven: ${labels.join('; ')}.';
    final hints = <String>[];
    for (final cause in outcome.causes) {
      final path = _safeInputPath(_request.selection.root, cause.inputPath);
      final input = _ownerLabel(cause.owner);
      hints.add(path == null ? 'Check $input.' : 'Check $input at $path.');
    }
    _issue('UNRESOLVED_IMPORT', message, file, range, hints);
  }

  // Source-order acquisition publishes each directive immediately so later failures cannot discard earlier facts.
  // ignore: cyclomatic-complexity, halstead-volume, maintainability-index, maximum-nesting-level, source-lines-of-code
  Future<void> collect(
    ParsedUnitResult parsed,
    DriverBasedAnalysisContext context,
    String file,
    String contextId,
  ) async {
    final absolute = p.joinAll([_request.selection.root, ...file.split('/')]);
    _complete = true;
    final sourceState = context.driver.fsState.getFileForPath(absolute);
    var importIndex = 0, exportIndex = 0, partIndexInFile = 0;
    for (final directive in parsed.unit.directives) {
      if (directive is ast.PartDirective || directive is ast.PartOfDirective) {
        final range = _dartRange(parsed, file, directive);
        var resolution = <String, Object?>{'kind': 'unresolved'};
        DartProvenance? provenance;
        var membershipProven = false;
        String specifier;
        String kind;
        String? ownerExhaustionCause;
        if (directive is ast.PartDirective) {
          kind = 'part';
          specifier = directive.uri.stringValue ?? '';
          final part = sourceState.kind.partIncludes[partIndexInFile++];
          if (part is state.PartIncludeWithFile && part.includedPart != null) {
            final target = part.includedFile;
            final branch = part.uris.primary;
            final result = _dartResolution(
              target,
              branch is state.DirectiveUriWithUri ? branch.relativeUri : null,
              branch.source?.uri,
              _request,
              _resources,
              _sdkPath,
              verifiedSdk: _verifiedSdk,
              context: context,
              sourcePath: absolute,
              flutterSdk: _flutterSdk,
              libraryTarget: false,
            );
            provenance = result.outcome;
            resolution = result.resolution;
            try {
              final targetPath = File(target.path).resolveSymbolicLinksSync();
              if (part.includedPart is state.PartOfUriFileKind) {
                membershipProven =
                    dartUriPartOwner(targetPath, _collection, _resources) ==
                    File(absolute).resolveSymbolicLinksSync();
              } else {
                final index = _partIndex ??= DartParts(_collection, _resources);
                membershipProven = index.hasUniqueOwner(targetPath);
                ownerExhaustionCause = index.exhaustionCause;
              }
            } on Object catch (_) {
              // Membership discovery is independent of known target origin.
            }
          }
        } else {
          directive as ast.PartOfDirective;
          kind = 'part_of';
          specifier =
              directive.uri?.stringValue ??
              directive.libraryName?.toSource() ??
              '';
          String? owner;
          try {
            if (directive.uri != null) {
              owner = dartUriPartOwner(absolute, _collection, _resources);
            } else {
              final index = _partIndex ??= DartParts(_collection, _resources);
              owner = await index.uniqueOwner(absolute, context);
              ownerExhaustionCause = index.exhaustionCause;
            }
          } on Object catch (_) {
            // An unproven owner has no target to classify.
          }
          if (owner != null) {
            membershipProven = true;
            state.FileState? ownerState;
            try {
              ownerState = context.driver.fsState.getFileForPath(owner);
            } on Object catch (_) {
              provenance = DartProvenance.unresolved([
                ProvenanceCause(
                  ProvenanceOwner.target,
                  ProvenanceFailure.pathFailure,
                  owner,
                ),
              ]);
            }
            if (ownerState != null) {
              Uri? actualUri;
              if (directive.uri != null) {
                try {
                  actualUri = Uri.parse(
                    (directive.uri as ast.StringLiteral).stringValue ?? '',
                  );
                } on Object catch (_) {
                  provenance = DartProvenance.unresolved([
                    ProvenanceCause(
                      ProvenanceOwner.target,
                      ProvenanceFailure.mappingConflict,
                      owner,
                    ),
                  ]);
                  actualUri = null;
                }
              } else {
                actualUri = ownerState.source.uri;
              }
              if (actualUri != null) {
                final result = _dartResolution(
                  ownerState,
                  actualUri,
                  ownerState.source.uri,
                  _request,
                  _resources,
                  _sdkPath,
                  verifiedSdk: _verifiedSdk,
                  context: context,
                  sourcePath: absolute,
                  flutterSdk: _flutterSdk,
                  expectedCanonical: owner,
                );
                provenance = result.outcome;
                resolution = result.resolution;
              }
            }
          }
        }
        if (provenance != null && provenance.origin == null) {
          _provenanceIssue(provenance, file, range);
        }
        if (!membershipProven) {
          _complete = false;
          _issue(
            'DART_PART_OWNER_UNPROVEN',
            'A unique compatible physical part owner is not proven.${ownerExhaustionCause == null ? '' : ' $ownerExhaustionCause'}',
            file,
            range,
          );
        }
        _facts.add({
          'context_id': contextId,
          'source': file,
          'source_range': range,
          'kind': kind,
          'specifier': specifier,
          'type_only': false,
          'resolution': resolution,
        });
        continue;
      }
      if (directive is! ast.NamespaceDirective) continue;
      final kind = directive is ast.ImportDirective ? 'import' : 'export';
      final uris = directive is ast.ImportDirective
          ? sourceState.kind.libraryImports[importIndex++].uris
          : sourceState.kind.libraryExports[exportIndex++].uris;
      final branches = [uris.primary, ...uris.configurations];
      final specifiers = [
        directive.uri.stringValue,
        ...directive.configurations.map((c) => c.uri.stringValue),
      ];
      if (branches.length != specifiers.length) {
        throw const FormatException(
          'Compiler conditional URI evidence is inconsistent.',
        );
      }
      final range = _dartRange(parsed, file, directive);
      for (var i = 0; i < branches.length; i++) {
        final branch = branches[i];
        final result = _dartResolution(
          branch is state.DirectiveUriWithFile ? branch.file : null,
          branch is state.DirectiveUriWithUri ? branch.relativeUri : null,
          branch.source?.uri,
          _request,
          _resources,
          _sdkPath,
          verifiedSdk: _verifiedSdk,
          context: context,
          sourcePath: absolute,
          flutterSdk: _flutterSdk,
        );
        if (result.outcome.origin == null) {
          _provenanceIssue(result.outcome, file, range);
        }
        _facts.add({
          'context_id': contextId,
          'source': file,
          'source_range': range,
          'kind': kind,
          'specifier': specifiers[i] ?? '',
          'type_only': false,
          'resolution': result.resolution,
        });
      }
    }
  }
}

Map<String, Object?> _dartRange(
  ParsedUnitResult parsed,
  String file,
  ast.AstNode node,
) {
  final start = parsed.lineInfo.getLocation(node.offset);
  final end = parsed.lineInfo.getLocation(node.end);
  return {
    'path': file,
    'start': {'line': start.lineNumber, 'column': start.columnNumber},
    'end': {'line': end.lineNumber, 'column': end.columnNumber},
  };
}

// Resolution keeps physical target, SDK and pub precedence together so unproven origins never become local facts.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, number-of-parameters, source-lines-of-code
({DartProvenance outcome, Map<String, Object?> resolution}) _dartResolution(
  state.FileState? target,
  Uri? actualUri,
  Uri? sourceUri,
  ProjectRequest request,
  DartResources resources,
  String sdkPath, {
  required FolderBasedDartSdk verifiedSdk,
  required DriverBasedAnalysisContext context,
  required String sourcePath,
  FlutterSdk? flutterSdk,
  bool libraryTarget = true,
  String? expectedCanonical,
}) {
  ({DartProvenance outcome, Map<String, Object?> resolution}) unresolved(
    Iterable<ProvenanceCause> causes,
  ) => (
    outcome: DartProvenance.unresolved(causes),
    resolution: {'kind': 'unresolved'},
  );
  if (target == null || actualUri == null || sourceUri == null) {
    return unresolved([
      ProvenanceCause(
        ProvenanceOwner.target,
        ProvenanceFailure.missingTarget,
        target?.path,
      ),
    ]);
  }
  try {
    if (!target.exists) {
      return unresolved([
        ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.missingTarget,
          target.path,
        ),
      ]);
    }
    if (libraryTarget && target.kind is! state.LibraryFileKind) {
      return unresolved([
        ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.invalidTarget,
          target.path,
        ),
      ]);
    }
  } on Object catch (_) {
    return unresolved([
      ProvenanceCause(
        ProvenanceOwner.target,
        ProvenanceFailure.readFailure,
        target.path,
      ),
    ]);
  }
  final logical = target.path;
  final String canonical;
  try {
    resources.record(logical);
    canonical = File(logical).resolveSymbolicLinksSync();
  } on Object catch (_) {
    return unresolved([
      ProvenanceCause(
        ProvenanceOwner.target,
        ProvenanceFailure.pathFailure,
        logical,
      ),
    ]);
  }
  if (expectedCanonical != null && canonical != expectedCanonical) {
    return unresolved([
      ProvenanceCause(
        ProvenanceOwner.target,
        ProvenanceFailure.mappingConflict,
        logical,
      ),
    ]);
  }
  final identity = actualUri.scheme == 'dart' ? actualUri : sourceUri;
  if (identity.scheme == 'dart' && p.isWithin(sdkPath, canonical)) {
    try {
      final selected = verifiedSdk.mapDartUri(identity.toString());
      if (selected != null &&
          resources.getFile(selected.fullName).exists &&
          resources
                  .getFile(selected.fullName)
                  .resolveSymbolicLinksSync()
                  .path ==
              canonical) {
        return (
          outcome: const DartProvenance.proven(DartOrigin.builtin),
          resolution: {'kind': 'builtin', 'identity': identity.toString()},
        );
      }
    } on Object catch (_) {
      return unresolved([
        ProvenanceCause(
          ProvenanceOwner.sdk,
          ProvenanceFailure.pathFailure,
          canonical,
        ),
      ]);
    }
  }
  final flutter =
      flutterSdk?.builtin(
        actualUri,
        sourceUri,
        canonical,
        context,
        resources,
      ) ??
      const DartProvenance.notApplicable();
  if (flutter.origin == DartOrigin.builtin) {
    return (
      outcome: flutter,
      resolution: {'kind': 'builtin', 'identity': identity.toString()},
    );
  }
  if (identity.scheme == 'dart') {
    return unresolved([
      const ProvenanceCause(
        ProvenanceOwner.sdk,
        ProvenanceFailure.mappingConflict,
      ),
      ...flutter.causes,
    ]);
  }
  final pub = DartPackages(
    context,
    resources,
  ).classify(actualUri, canonical, sourcePath);
  if (pub.origin == DartOrigin.external) {
    return (
      outcome: pub,
      resolution: {'kind': 'external', 'identity': sourceUri.toString()},
    );
  }
  if (pub.origin == null && !pub.notApplicable) {
    return unresolved([...flutter.causes, ...pub.causes]);
  }
  if (pub.origin == null && !flutter.notApplicable) {
    return unresolved(flutter.causes);
  }
  if (pub.origin == null && logical != canonical) {
    return unresolved([
      ProvenanceCause(
        ProvenanceOwner.target,
        ProvenanceFailure.mappingConflict,
        logical,
      ),
    ]);
  }
  final relative = repositoryRelativePath(request.selection.root, canonical);
  if (relative != null) {
    try {
      if (normalizeRepositoryPath(relative) != relative ||
          unicode.nfc(relative) != relative) {
        return unresolved([
          ProvenanceCause(
            ProvenanceOwner.target,
            ProvenanceFailure.pathFailure,
            canonical,
          ),
        ]);
      }
    } on FormatException {
      return unresolved([
        ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.pathFailure,
          canonical,
        ),
      ]);
    }
  }
  try {
    return (
      outcome: const DartProvenance.proven(DartOrigin.local),
      resolution: {
        'kind': 'local',
        'path': relative,
        'canonical_file_uri': fileUri(canonical),
        'via_path': logical == canonical ? null : fileUri(logical),
      },
    );
  } on Object catch (_) {
    return unresolved([
      ProvenanceCause(
        ProvenanceOwner.target,
        ProvenanceFailure.pathFailure,
        canonical,
      ),
    ]);
  }
}

String _failureLabel(ProvenanceFailure failure) => switch (failure) {
  ProvenanceFailure.missingTarget => 'physical target is missing',
  ProvenanceFailure.invalidTarget =>
    'physical target is not a compatible library',
  ProvenanceFailure.missingLock => 'required pub lock is missing',
  ProvenanceFailure.versionConflict =>
    'installed version conflicts with selected metadata',
  ProvenanceFailure.mappingConflict =>
    'package or SDK mapping conflicts with the physical target',
  ProvenanceFailure.readFailure => 'required input could not be read',
  ProvenanceFailure.parseFailure => 'required input could not be parsed',
  ProvenanceFailure.pathFailure => 'physical path could not be verified',
};

// This exhaustive owner-to-recovery-label mapping keeps every provenance category explicit.
// ignore: cyclomatic-complexity
String _ownerLabel(ProvenanceOwner owner) => switch (owner) {
  ProvenanceOwner.target => 'the physical target',
  ProvenanceOwner.packageConfig => 'the selected package configuration',
  ProvenanceOwner.targetManifest => 'the installed target manifest',
  ProvenanceOwner.sourceManifest => 'the source package manifest',
  ProvenanceOwner.sourceOverrides => 'the effective package overrides',
  ProvenanceOwner.workspaceManifest => 'the workspace manifest',
  ProvenanceOwner.lock => 'the selected pub lock',
  ProvenanceOwner.gitMetadata => 'the installed Git metadata',
  ProvenanceOwner.flutterManifest => 'the selected Flutter package manifest',
  ProvenanceOwner.flutterEmbedder => 'the selected Flutter embedder mapping',
  ProvenanceOwner.sdk => 'the verified Dart SDK mapping',
};

String? _safeInputPath(String root, String? native) {
  if (native == null) return null;
  try {
    final relative = repositoryRelativePath(root, native);
    if (relative != null &&
        !relative.contains('\\') &&
        !relative.contains('\x00') &&
        unicode.nfc(relative) == relative &&
        normalizeRepositoryPath(relative) == relative) {
      return relative;
    }
    final uri = File(native).uri;
    if (native_paths.PhysicalPaths.fromFileUri(uri) == native) {
      return uri.toString();
    }
  } on Object catch (_) {
    // Recovery presentation cannot change the factual outcome.
  }
  return null;
}
