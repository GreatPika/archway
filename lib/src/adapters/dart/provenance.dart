import '../../core/plan/repository_path.dart';
import '../../observations/physical_paths.dart';
import '../../core/assessment/project_evidence.dart';

/// A single reference's factual origin result. Producers do not assemble
/// public diagnostics or make architecture-policy decisions.
enum DartOrigin { local, external, builtin }

enum ProvenanceOwner {
  target,
  packageConfig,
  targetManifest,
  sourceManifest,
  sourceOverrides,
  workspaceManifest,
  lock,
  gitMetadata,
  flutterManifest,
  flutterEmbedder,
  sdk,
  origin,
}

enum ProvenanceFailure {
  compilerTargetUnavailable,
  wrongInputKind,
  unexpectedFailure,
  invalidEncoding,
  absentInput,
  missingTarget,
  invalidTarget,
  missingLock,
  versionConflict,
  mappingConflict,
  readFailure,
  parseFailure,
  pathFailure,
}

// Shared identities for the two actual directory operations used in recovery.
const provenanceFolderExistsOperation = 'Folder.exists';
const provenanceCanonicalFolderOperation =
    'DartResources.canonicalPath(directory)';

/// Classify only the kind detached from an existing completed native observation.
ProvenanceFailure nativeKindFailure(String? observedKind) =>
    switch (observedKind) {
      'absent' => ProvenanceFailure.absentInput,
      null => ProvenanceFailure.pathFailure,
      _ => ProvenanceFailure.wrongInputKind,
    };

class ProvenanceCause {
  final ProvenanceOwner owner;
  final ProvenanceFailure failure;

  /// The real filesystem input, never a URL or text extracted from metadata.
  final String? inputPath;

  final String? operation;
  final String? detail;

  const ProvenanceCause(
    this.owner,
    this.failure, [
    this.inputPath,
    this.operation,
    this.detail,
  ]);

  String get sortKey =>
      '${owner.index.toString().padLeft(2, '0')}|'
      '${failure.index.toString().padLeft(2, '0')}|${inputPath ?? ''}|${operation ?? ''}|${detail ?? ''}';
}

class DartProvenance {
  final DartOrigin? origin;
  final bool notApplicable;
  final String? dependencyKey;
  final String? entryFile;
  final DirectEntryFileFailure? entryFileFailure;
  final List<ProvenanceCause> causes;

  const DartProvenance._(
    this.origin,
    this.notApplicable,
    this.causes,
    this.dependencyKey,
    this.entryFile,
    this.entryFileFailure,
  );

  const DartProvenance.proven(
    DartOrigin origin, [
    String? dependencyKey,
    String? entryFile,
    DirectEntryFileFailure? entryFileFailure,
  ]) : this._(
         origin,
         false,
         const [],
         dependencyKey,
         entryFile,
         entryFileFailure,
       );

  const DartProvenance.notApplicable([List<ProvenanceCause> causes = const []])
    : this._(null, true, causes, null, null, null);

  DartProvenance.unresolved(Iterable<ProvenanceCause> causes)
    : this._(null, false, _sortedCauses(causes), null, null, null);

  static List<ProvenanceCause> _sortedCauses(Iterable<ProvenanceCause> causes) {
    final unique = <String, ProvenanceCause>{};
    for (final cause in causes) {
      unique.putIfAbsent(cause.sortKey, () => cause);
    }
    return List.unmodifiable(
      (unique.keys.toList()..sort()).map((key) => unique[key]!),
    );
  }
}

/// An attempted final target. Absence of an attempt belongs only to part
/// membership, not to this closed set of provenance results.
sealed class DartTargetResolution {
  const DartTargetResolution._();
}

final class DartLocalTarget extends DartTargetResolution {
  final String canonicalFileUri;
  final String? path;
  final String? viaPath;

  const DartLocalTarget({
    required this.canonicalFileUri,
    this.path,
    this.viaPath,
  }) : super._();
}

final class DartExternalTarget extends DartTargetResolution {
  final String identity;
  final String dependencyKey;

  final String? entryFile;
  final DirectEntryFileFailure? entryFileFailure;
  const DartExternalTarget(
    this.identity,
    this.dependencyKey, {
    this.entryFile,
    this.entryFileFailure,
  }) : super._();
}

final class DartBuiltinTarget extends DartTargetResolution {
  final String identity;
  final String dependencyKey;

  final String? entryFile;
  final DirectEntryFileFailure? entryFileFailure;
  const DartBuiltinTarget(
    this.identity,
    this.dependencyKey, {
    this.entryFile,
    this.entryFileFailure,
  }) : super._();
}

final class DartUnresolvedTarget extends DartTargetResolution {
  final List<ProvenanceCause> causes;

  DartUnresolvedTarget(Iterable<ProvenanceCause> causes)
    : causes = DartProvenance._sortedCauses(causes),
      super._();
}

/// Project a verified canonical endpoint once, only for an actively demanded facet.
({String? file, DirectEntryFileFailure? failure})? demandedEntryFile(
  Set<String> requestedKeys,
  String key,
  String namespace,
  String target,
) {
  if (!requestedKeys.contains(key)) return null;
  final relative = repositoryRelativePath(namespace, target);
  if (relative == null) {
    return (file: null, failure: DirectEntryFileFailure.outsideNamespace);
  }
  try {
    if (normalizeRepositoryPath(relative, file: true) == relative) {
      return (file: relative, failure: null);
    }
  } on FormatException {
    // The canonical physical name need not be a portable policy operand.
  }
  return (file: null, failure: DirectEntryFileFailure.nonportablePath);
}
