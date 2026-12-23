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

import '../../core/plan/repository_path.dart';
import '../../core/assessment/project_evidence.dart';
import 'flutter.dart';
import 'packages.dart';
import 'provenance_inputs.dart';
import '../../io/physical_paths.dart';
import 'provenance.dart';
import 'resources.dart';
import '../../observations/physical_paths.dart';

typedef DartFolderReadSchedule = Future<DartResourceAdmission?> Function(
  DartResourceAdmission? Function(),
  int,
);

typedef _PhysicalTarget = ({String logical, String canonical});

typedef _TargetEvidence = ({_PhysicalTarget physical, DartProvenance builtin});

class _TargetFailure implements Exception {
  final ProvenanceCause cause;
  const _TargetFailure(this.cause);
}

/// Resolves direct compiler targets against one project's selected dependencies.
/// Physical observations precede SDK, Flutter and pub provenance classification.
// One project resolver owns the physical-to-SDK-to-Flutter-to-pub precedence and
// final local projection. Pub decodes and queued physical operations have separate lifetimes.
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
  late final FlutterBuiltinInputs _flutterInputs = (
    resources: _resources,
    json: _pubDecodes.json,
    yaml: _pubDecodes.yaml,
  );
  late final _targets = _TargetReads(_resources);
  final _pendingRoots = _PendingOperations<String, String>();
  final _PackageReads _packageReads;

  DartTargetResolver(
    this._root,
    this._resources,
    this._sdkPath,
    this._verifiedSdk,
    this._flutterSdk, {
    required DartFolderReadSchedule scheduleFolderRead,
    this._entryFileKeys = const {},
  }) : _packageReads = _PackageReads(_resources, scheduleFolderRead);

  // Each call supplies distinct compiler target/URI/context evidence and its
  // library/part constraints; project dependencies are immutable resolver fields.
  // Physical observation, complete origin proof and guarded named projection
  // remain one target-resolution transaction with no alternate identity source.
  // Physical evidence and classified target reduction remain one transaction for serial and staged consumers.
  // ignore: number-of-parameters, halstead-volume, source-lines-of-code
  DartProvenanceStep<DirectTarget> resolve(
    state.FileState? target,
    Uri? actualUri,
    Uri? sourceUri, {
    required DriverBasedAnalysisContext context,
    required String sourcePath,
    bool libraryTarget = true,
    String? expectedCanonical,
    bool Function()? cancelled,
  }) {
    if (target == null || actualUri == null || sourceUri == null) {
      return DartProvenanceStep.value(
        DartUnresolvedTarget([
          ProvenanceCause(
            ProvenanceOwner.target,
            ProvenanceFailure.compilerTargetUnavailable,
            target?.path,
          ),
        ]),
      );
    }
    final invalid = _validateTarget(target, libraryTarget);
    if (invalid != null) {
      return DartProvenanceStep.value(DartUnresolvedTarget([invalid]));
    }

    // Compiler validation belongs to each operand. Only the same pending
    // physical read and SDK identity proof can serve multiple sources.
    final logical = target.path;
    final identity = actualUri.scheme == 'dart' ? actualUri : sourceUri;
    return DartProvenanceStep.guarded(
      () {
        final evidence = _targets.acquire(
          (context: context, logical: logical, identity: identity),
          expectedCanonical,
          (path) => _builtinOrigin(identity, path, context),
          cancelled,
        );
        return evidence.then((value) {
          final (:physical, :builtin) = value;
          final origin =
              identity.scheme == 'dart' || builtin.origin == DartOrigin.builtin
              ? DartProvenanceStep.value(builtin)
              : _packageOrigin(
                  actualUri,
                  physical,
                  context,
                  sourcePath,
                  builtin,
                  cancelled,
                );
          return origin.map(
            (result) => _resolution(result, identity, sourceUri, physical),
          );
        });
      },
      (error, stack) {
        if (error is _TargetFailure) return DartUnresolvedTarget([error.cause]);
        Error.throwWithStackTrace(error, stack);
      },
    );
  }

  DirectTarget _resolution(
    DartProvenance origin,
    Uri identity,
    Uri sourceUri,
    _PhysicalTarget physical,
  ) {
    final key = origin.dependencyKey;
    return switch (origin.origin) {
      DartOrigin.builtin when key != null => DirectNamedTarget(
        DirectNamedTargetKind.builtin,
        identity.toString(),
        key,
        entryFile: origin.entryFile,
        entryFileFailure: origin.entryFileFailure,
      ),
      DartOrigin.external when key != null => DirectNamedTarget(
        DirectNamedTargetKind.external,
        sourceUri.toString(),
        key,
        entryFile: origin.entryFile,
        entryFileFailure: origin.entryFileFailure,
      ),
      DartOrigin.local => _localResolution(physical),
      _ => DartUnresolvedTarget(origin.causes),
    };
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

  DartProvenance _builtinOrigin(
    Uri identity,
    String canonical,
    DriverBasedAnalysisContext context,
  ) {
    final sdk = _sdkOrigin(identity, canonical);
    if (!sdk.notApplicable) return sdk;
    final flutter =
        _flutterSdk?.builtin(
          identity,
          canonical,
          context,
          _flutterInputs,
          entryFileKeys: _entryFileKeys,
        ) ??
        const DartProvenance.notApplicable();
    if (flutter.origin == DartOrigin.builtin || identity.scheme != 'dart') {
      return flutter;
    }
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

  // Pub's contextual source/target join needs the preceding Flutter outcome to
  // distinguish non-applicability from unresolved provenance without rechecking it.
  // The Pub result and preceding Flutter refusal reduce together without repeating either proof.
  // The physical callbacks use this same selected context and stop
  // boundary; the final Flutter/Pub reduction belongs to their original join.
  // ignore: number-of-parameters, halstead-volume, source-lines-of-code
  DartProvenanceStep<DartProvenance> _packageOrigin(
    Uri actualUri,
    _PhysicalTarget physical,
    DriverBasedAnalysisContext context,
    String sourcePath,
    DartProvenance flutter,
    bool Function()? cancelled,
  ) {
    return DartPackages(
      context,
      _resources,
      _pubDecodes,
      entryFileKeys: _entryFileKeys,
      canonicalRoot: cancelled == null
          ? null
          : (path, owner, prefixes) => _canonicalRoot(context, (
              path: path,
              owner: owner,
              prefixes: prefixes,
            ), cancelled),
      manifestExists: cancelled == null
          ? null
          : (path, owner, prefixes) => _packageReads.manifestExists(context, (
              path: path,
              owner: owner,
              prefixes: prefixes,
            ), cancelled),
      readIfPresent: (path, owner, read) => _packageReads.readIfPresent(
        (context: context, path: path, owner: owner),
        read,
        cancelled,
      ),
      readText: (path, owner, read) => _packageReads.readText(
        (context: context, path: path, owner: owner),
        read,
        cancelled,
      ),
      candidateFolder: (folder, prefixes, position) => _packageReads.observe(
        context,
        (folder: folder, prefixes: prefixes, position: position),
        cancelled,
      ),
      cancelled: cancelled,
    ).classify(actualUri, physical.canonical, sourcePath).map((pub) {
      if (pub.origin == DartOrigin.external) {
        return pub;
      }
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
    });
  }

  // Validate canonical repository spelling before the URI projection, retaining
  // the separate lexical-format and physical-URI failure boundaries.
  DirectTarget _localResolution(_PhysicalTarget physical) {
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
      return DirectLocalTarget(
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

  // Qualified canonical requests use the same pending lifetime as existence.
  DartProvenanceStep<String> _canonicalRoot(
    DriverBasedAnalysisContext context,
    ({String path, ProvenanceOwner owner, PhysicalPathPrefixes? prefixes})
    request,
    bool Function() cancelled,
  ) {
    final (:path, :owner, :prefixes) = request;
    if (cancelled()) {
      throw const DartProvenanceCancelled();
    }
    String acquire() =>
        canonicalProvenanceFolder(path, owner, _resources, prefixes: prefixes);
    if (!_resources.allowsOverlappingAcquisition ||
        !isPlainAbsolutePosixPath(path)) {
      return DartProvenanceStep.value(acquire());
    }
    return _pendingRoots.acquire(
      (context: context, path: path, owner: owner),
      acquire,
      cancelled,
    );
  }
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

class _TargetReads {
  final DartResources _resources;
  final _pending = _PendingOperations<(String, Uri), _TargetEvidence>();

  _TargetReads(this._resources);

  DartProvenanceStep<_TargetEvidence> acquire(
    ({DriverBasedAnalysisContext context, String logical, Uri identity})
    request,
    String? expectedCanonical,
    DartProvenance Function(String) builtin,
    bool Function()? cancelled,
  ) {
    final (:context, :logical, :identity) = request;
    _TargetEvidence read() {
      final physical = _observeTarget(logical, expectedCanonical);
      return (physical: physical, builtin: builtin(physical.canonical));
    }

    if (cancelled == null ||
        expectedCanonical != null ||
        !_resources.allowsOverlappingAcquisition ||
        !isPlainAbsolutePosixPath(logical, allowPlus: true)) {
      return DartProvenanceStep.value(read());
    }
    return _pending.acquire(
      (
        context: context,
        path: (logical, identity),
        owner: ProvenanceOwner.target,
      ),
      read,
      cancelled,
    );
  }

  _PhysicalTarget _observeTarget(String logical, String? expectedCanonical) {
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
}

class _PackageReads {
  final _pendingManifests = _PendingOperations<(String, bool), bool>();
  final _pendingMetadata = _PendingOperations<(String, bool), String?>();
  final _pendingTexts = _PendingOperations<String, String>();
  final DartResources _resources;
  final _PendingOperations<String, DartResourceAdmission?> _pending;

  _PackageReads(this._resources, DartFolderReadSchedule schedule)
    : _pending = _PendingOperations(schedule: schedule);

  DartProvenanceStep<bool> manifestExists(
    DriverBasedAnalysisContext context,
    ({String path, ProvenanceOwner owner, PhysicalPathPrefixes? prefixes})
    request,
    bool Function() cancelled,
  ) {
    if (cancelled()) throw const DartProvenanceCancelled();
    final (:path, :owner, :prefixes) = request;
    bool acquire() =>
        provenanceManifestExists(path, owner, _resources, prefixes: prefixes);
    final presence = _resources.metadataProbePresence(path);
    if (presence == null) {
      return DartProvenanceStep.value(acquire());
    }
    return _pendingManifests.acquire(
      (context: context, path: (path, presence), owner: owner),
      acquire,
      cancelled,
    );
  }

  DartProvenanceStep<String?> readIfPresent(
    ({DriverBasedAnalysisContext context, String path, ProvenanceOwner owner})
    request,
    String? Function() read,
    bool Function()? cancelled,
  ) {
    if (cancelled?.call() ?? false) throw const DartProvenanceCancelled();
    if (cancelled == null) return DartProvenanceStep.value(read());
    final (:context, :path, :owner) = request;
    final presence = _resources.metadataProbePresence(path);
    if (presence == null) return DartProvenanceStep.value(read());
    return _pendingMetadata.acquire(
      (context: context, path: (path, presence), owner: owner),
      read,
      cancelled,
    );
  }

  // Config and MAIN requests have distinct owners. Only the pending native
  // read is shared; each classification decodes and validates its own input.
  DartProvenanceStep<String> readText(
    ({DriverBasedAnalysisContext context, String path, ProvenanceOwner owner})
    request,
    String Function() read,
    bool Function()? cancelled,
  ) {
    if (cancelled?.call() ?? false) throw const DartProvenanceCancelled();
    if (cancelled == null ||
        !_resources.allowsOverlappingAcquisition ||
        !isPlainAbsolutePosixPath(request.path, allowPlus: true)) {
      return DartProvenanceStep.value(read());
    }
    return _pendingTexts.acquire(request, read, cancelled);
  }

  DartProvenanceStep<DartResourceAdmission?> observe(
    DriverBasedAnalysisContext context,
    ({
      DartPackageFolderSpelling folder,
      PhysicalPathPrefixes? prefixes,
      int position,
    })
    request,
    bool Function()? cancelled,
  ) {
    final (:folder, :prefixes, :position) = request;
    final path = folder.libPath;
    if (cancelled?.call() ?? false) throw const DartProvenanceCancelled();
    DartResourceAdmission? read() =>
        _resources.observeFolder(path, prefixes: prefixes);
    // A literal '+' in a package version does not change the native route.
    // Only pending folder reads share it; every other lexical guard is unchanged.
    if (cancelled == null ||
        !_resources.allowsOverlappingAcquisition ||
        !folder.hasPlainLibPath) {
      return DartProvenanceStep.value(read());
    }
    return _pending.acquire(
      (context: context, path: path, owner: ProvenanceOwner.packageConfig),
      read,
      cancelled,
      position: position,
    );
  }
}

/// Each typed instance is a distinct operation namespace, never a result cache.
class _PendingOperations<K, T> {
  _PendingOperations({this.schedule});
  final Future<T> Function(T Function(), int)? schedule;
  final _contexts =
      Map<
        DriverBasedAnalysisContext,
        Map<(K, ProvenanceOwner), Future<T>>
      >.identity();

  DartProvenanceStep<T> acquire(
    ({DriverBasedAnalysisContext context, K path, ProvenanceOwner owner})
    request,
    T Function() acquire,
    bool Function() cancelled, {
    int position = 0,
  }) {
    final (:context, :path, :owner) = request;
    final entries = _contexts.putIfAbsent(context, () => {});
    final key = (path, owner);
    final existing = entries[key];
    if (existing != null) return DartProvenanceStep.pending(existing);
    // Membership precedes suspension and is removed before native entry/callback.
    T sealed() {
      if (entries.remove(key) == null) {
        throw StateError('Physical request was already sealed.');
      }
      if (entries.isEmpty) _contexts.remove(context);
      if (cancelled()) throw const DartProvenanceCancelled();
      return acquire();
    }

    final pending = schedule?.call(sealed, position) ?? Future<T>(sealed);
    entries[key] = pending;
    return DartProvenanceStep.pending(pending);
  }
}
