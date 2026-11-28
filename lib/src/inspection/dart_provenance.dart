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
}

enum ProvenanceFailure {
  missingTarget,
  invalidTarget,
  missingLock,
  versionConflict,
  mappingConflict,
  readFailure,
  parseFailure,
  pathFailure,
}

class ProvenanceCause {
  final ProvenanceOwner owner;
  final ProvenanceFailure failure;

  /// The real filesystem input, never a URL or text extracted from metadata.
  final String? inputPath;

  const ProvenanceCause(this.owner, this.failure, [this.inputPath]);

  String get sortKey =>
      '${owner.index.toString().padLeft(2, '0')}|'
      '${failure.index.toString().padLeft(2, '0')}|${inputPath ?? ''}';
}

class DartProvenance {
  final DartOrigin? origin;
  final bool notApplicable;
  final List<ProvenanceCause> causes;

  const DartProvenance._(this.origin, this.notApplicable, this.causes);

  const DartProvenance.proven(DartOrigin origin)
    : this._(origin, false, const []);

  const DartProvenance.notApplicable() : this._(null, true, const []);

  DartProvenance.unresolved(Iterable<ProvenanceCause> causes)
    : this._(null, false, _sortedCauses(causes));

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
