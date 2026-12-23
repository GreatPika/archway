import '../../observations/physical_paths.dart';
import '../../core/assessment/project_evidence.dart';
import '../../inspection/origin_proof.dart';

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

/// Native successful facets carried by Inspection's per-attempt proof outcome.
class DartProvenance extends OriginProof<DartOrigin, ProvenanceCause> {
  final String? dependencyKey;
  final String? entryFile;
  final DirectEntryFileFailure? entryFileFailure;

  const DartProvenance.proven(
    super.value, [
    this.dependencyKey,
    this.entryFile,
    this.entryFileFailure,
  ]) : super.proven();

  const DartProvenance.notApplicable([super.causes])
    : dependencyKey = null,
      entryFile = null,
      entryFileFailure = null,
      super.notApplicable();

  DartProvenance.unresolved(Iterable<ProvenanceCause> causes)
    : dependencyKey = null,
      entryFile = null,
      entryFileFailure = null,
      super.unresolved(causes, (cause) => cause.sortKey);

  DartOrigin? get origin => value;
}

/// Native causes survive resolution only until independent diagnostic publication.
/// Successful targets use Assessment's original values directly.
final class DartUnresolvedTarget extends DirectUnresolvedTarget {
  final List<ProvenanceCause> causes;

  DartUnresolvedTarget(Iterable<ProvenanceCause> causes)
    : causes = normalizeOriginCauses(causes, (cause) => cause.sortKey);
}

/// Project a verified canonical endpoint once, only for an actively demanded facet.
({String? file, DirectEntryFileFailure? failure})? demandedEntryFile(
  Set<String> requestedKeys,
  String key,
  String namespace,
  String target,
) {
  if (!requestedKeys.contains(key)) return null;
  return projectEntryFile(repositoryRelativePath(namespace, target));
}
