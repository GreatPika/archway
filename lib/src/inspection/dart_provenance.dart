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

  const DartExternalTarget(this.identity) : super._();
}

final class DartBuiltinTarget extends DartTargetResolution {
  final String identity;

  const DartBuiltinTarget(this.identity) : super._();
}

final class DartUnresolvedTarget extends DartTargetResolution {
  final List<ProvenanceCause> causes;

  DartUnresolvedTarget(Iterable<ProvenanceCause> causes)
    : causes = DartProvenance._sortedCauses(causes),
      super._();
}
