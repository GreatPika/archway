// Direct compiler targets join physical identity, SDK/Flutter mappings and
// prepared pub provenance through their concrete owning libraries.
// ignore_for_file: number-of-imports

import 'package:path/path.dart' as p;
import 'package:unorm_dart/unorm_dart.dart' as unicode;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/file_state.dart' as state;
// Pinned analyzer internals supply physical context and SDK evidence.
// ignore: implementation_imports
import 'package:analyzer/src/dart/sdk/sdk.dart';

import '../plan/repository_path.dart';
import 'dart_flutter.dart';
import 'dart_packages.dart';
import 'dart_provenance.dart';
import 'dart_resources.dart';
import 'physical_paths.dart';

typedef _PhysicalTarget = ({String logical, String canonical});

class _TargetFailure implements Exception {
  final ProvenanceCause cause;
  const _TargetFailure(this.cause);
}

/// Resolves direct compiler targets against one project's selected dependencies.
/// Physical observations precede SDK, Flutter and pub provenance classification.
// One project resolver owns the physical-to-SDK-to-Flutter-to-pub precedence and
// final local projection; only Pub decoding retains extraction-local derived state.
// ignore: coupling-between-object-classes, weighted-methods-per-class
class DartTargetResolver {
  final String _root;
  final DartResources _resources;
  final String _sdkPath;
  final FolderBasedDartSdk _verifiedSdk;
  final FlutterSdk? _flutterSdk;
  final Set<String> _entryFileKeys;
  // This resolver exists only inside DartAdapter._acquire, never on the session
  // or resource provider; completion, faults and cancellation release its state.
  final _pubDecodes = DartPubDecodes();

  DartTargetResolver(
    this._root,
    this._resources,
    this._sdkPath,
    this._verifiedSdk,
    this._flutterSdk, {
    this._entryFileKeys = const {},
  });

  // Each call supplies distinct compiler target/URI/context evidence and its
  // library/part constraints; project dependencies are immutable resolver fields.
  // Physical observation, complete origin proof and guarded named projection
  // remain one target-resolution transaction with no alternate identity source.
  // ignore: number-of-parameters, halstead-volume
  DartTargetResolution resolve(
    state.FileState? target,
    Uri? actualUri,
    Uri? sourceUri, {
    required DriverBasedAnalysisContext context,
    required String sourcePath,
    bool libraryTarget = true,
    String? expectedCanonical,
  }) {
    if (target == null || actualUri == null || sourceUri == null) {
      return DartUnresolvedTarget([
        ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.compilerTargetUnavailable,
          target?.path,
        ),
      ]);
    }
    final _PhysicalTarget physical;
    try {
      physical = _observeTarget(target, libraryTarget, expectedCanonical);
    } on _TargetFailure catch (error) {
      return DartUnresolvedTarget([error.cause]);
    }
    final origin = _classify(
      actualUri,
      sourceUri,
      physical,
      context,
      sourcePath,
    );
    final key = origin.dependencyKey;
    return switch (origin.origin) {
      DartOrigin.builtin when key != null => DartBuiltinTarget(
        (actualUri.scheme == 'dart' ? actualUri : sourceUri).toString(),
        key,
        entryFile: origin.entryFile,
        entryFileFailure: origin.entryFileFailure,
      ),
      DartOrigin.external when key != null => DartExternalTarget(
        sourceUri.toString(),
        key,
        entryFile: origin.entryFile,
        entryFileFailure: origin.entryFileFailure,
      ),
      DartOrigin.local => _localResolution(physical),
      _ => DartUnresolvedTarget(origin.causes),
    };
  }

  _PhysicalTarget _observeTarget(
    state.FileState target,
    bool libraryTarget,
    String? expectedCanonical,
  ) {
    final invalid = _validateTarget(target, libraryTarget);
    if (invalid != null) throw _TargetFailure(invalid);
    final logical = target.path;
    final String canonical;
    const operation = 'DartResources.record';
    try {
      canonical = _resources
          .recordInput(logical)
          .canonicalPath(expectedKind: 'file');
    } on Object catch (error, stackTrace) {
      Error.throwWithStackTrace(
        _TargetFailure(
          ProvenanceCause(
            ProvenanceOwner.target,
            ProvenanceFailure.pathFailure,
            logical,
            operation,
            safeDartFailure(error, operation),
          ),
        ),
        stackTrace,
      );
    }
    if (expectedCanonical != null && canonical != expectedCanonical) {
      throw _TargetFailure(
        ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.mappingConflict,
          logical,
        ),
      );
    }
    return (logical: logical, canonical: canonical);
  }

  ProvenanceCause? _validateTarget(state.FileState target, bool libraryTarget) {
    var operation = 'FileState.exists';
    try {
      if (!target.exists) {
        return ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.compilerTargetUnavailable,
          target.path,
        );
      }
      operation = 'FileState.kind';
      if (libraryTarget && target.kind is! state.LibraryFileKind) {
        return ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.invalidTarget,
          target.path,
        );
      }
    } on Object catch (error) {
      return ProvenanceCause(
        ProvenanceOwner.target,
        ProvenanceFailure.readFailure,
        target.path,
        operation,
        safeDartFailure(error, operation),
      );
    }
    return null;
  }

  // The selected mapping, real failed operation, fallback-only rejection and
  // optional entry facet must remain one ordered SDK proof transaction.
  // ignore: source-lines-of-code, halstead-volume
  DartProvenance _sdkOrigin(Uri identity, String canonical) {
    if (identity.scheme == 'dart' && p.isWithin(_sdkPath, canonical)) {
      var operation = 'FolderBasedDartSdk.mapDartUri';
      String? input;
      try {
        final selected = _verifiedSdk.mapDartUri(identity.toString());
        if (selected != null) {
          input = selected.fullName;
          operation = 'DartResources.canonicalPath(file)';
          if (_resources.canonicalPath(input, expectedKind: 'file') ==
              canonical) {
            final key = identity.toString().split('/').first;
            final entry = demandedEntryFile(
              _entryFileKeys,
              key,
              _sdkPath,
              canonical,
            );
            return DartProvenance.proven(
              DartOrigin.builtin,
              key,
              entry?.file,
              entry?.failure,
            );
          }
        }
      } on NativeInputKindMismatch catch (error) {
        return DartProvenance.notApplicable(
          List.unmodifiable([
            ProvenanceCause(
              ProvenanceOwner.sdk,
              nativeKindFailure(error.observedKind),
              error.path,
              operation,
              safeDartFailure(error, operation),
            ),
          ]),
        );
      } on Object catch (error) {
        return DartProvenance.unresolved([
          ProvenanceCause(
            ProvenanceOwner.sdk,
            ProvenanceFailure.pathFailure,
            input,
            operation,
            safeDartFailure(error, operation),
          ),
        ]);
      }
    }
    return const DartProvenance.notApplicable();
  }

  // Compiler URI identity, observed physical target and source context jointly
  // determine SDK/Flutter admission before package provenance is attempted.
  // ignore: number-of-parameters
  DartProvenance _classify(
    Uri actualUri,
    Uri sourceUri,
    _PhysicalTarget physical,
    DriverBasedAnalysisContext context,
    String sourcePath,
  ) {
    final identity = actualUri.scheme == 'dart' ? actualUri : sourceUri;
    final sdk = _sdkOrigin(identity, physical.canonical);
    if (!sdk.notApplicable) return sdk;
    final flutter =
        _flutterSdk?.builtin(
          actualUri,
          sourceUri,
          physical.canonical,
          context,
          _resources,
          entryFileKeys: _entryFileKeys,
        ) ??
        const DartProvenance.notApplicable();
    if (flutter.origin == DartOrigin.builtin) return flutter;
    if (identity.scheme == 'dart') {
      return DartProvenance.unresolved([
        if (sdk.causes.isEmpty)
          const ProvenanceCause(
            ProvenanceOwner.sdk,
            ProvenanceFailure.mappingConflict,
          ),
        ...sdk.causes,
        ...flutter.causes,
      ]);
    }
    return _packageOrigin(actualUri, physical, context, sourcePath, flutter);
  }

  // Pub's contextual source/target join needs the preceding Flutter outcome to
  // distinguish non-applicability from unresolved provenance without rechecking it.
  // ignore: number-of-parameters
  DartProvenance _packageOrigin(
    Uri actualUri,
    _PhysicalTarget physical,
    DriverBasedAnalysisContext context,
    String sourcePath,
    DartProvenance flutter,
  ) {
    final pub = DartPackages(
      context,
      _resources,
      _pubDecodes,
      entryFileKeys: _entryFileKeys,
    ).classify(actualUri, physical.canonical, sourcePath);
    if (pub.origin == DartOrigin.external) return pub;
    if (pub.origin == null && !pub.notApplicable) {
      return DartProvenance.unresolved([...flutter.causes, ...pub.causes]);
    }
    if (pub.origin == null && !flutter.notApplicable) {
      return DartProvenance.unresolved(flutter.causes);
    }
    if (pub.origin == null && physical.logical != physical.canonical) {
      return DartProvenance.unresolved([
        ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.mappingConflict,
          physical.logical,
        ),
      ]);
    }
    return const DartProvenance.proven(DartOrigin.local);
  }

  // Validate canonical repository spelling before the URI projection, retaining
  // the separate lexical-format and physical-URI failure boundaries.
  DartTargetResolution _localResolution(_PhysicalTarget physical) {
    final relative = repositoryRelativePath(_root, physical.canonical);
    if (relative != null) {
      try {
        if (normalizeRepositoryPath(relative) != relative ||
            unicode.nfc(relative) != relative) {
          return DartUnresolvedTarget([
            ProvenanceCause(
              ProvenanceOwner.target,
              ProvenanceFailure.pathFailure,
              physical.canonical,
            ),
          ]);
        }
      } on FormatException {
        return DartUnresolvedTarget([
          ProvenanceCause(
            ProvenanceOwner.target,
            ProvenanceFailure.pathFailure,
            physical.canonical,
          ),
        ]);
      }
    }
    try {
      return DartLocalTarget(
        path: relative,
        canonicalFileUri: fileUri(physical.canonical),
        viaPath: physical.logical == physical.canonical
            ? null
            : fileUri(physical.logical),
      );
    } on Object catch (_) {
      return DartUnresolvedTarget([
        ProvenanceCause(
          ProvenanceOwner.target,
          ProvenanceFailure.pathFailure,
          physical.canonical,
        ),
      ]);
    }
  }
}
