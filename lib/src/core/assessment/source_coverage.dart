import '../plan/repository_path.dart';
import 'input_observation.dart';
import 'project_evidence.dart' show CanonicalCorpus, PackageSearchEvidence;

/// Publish only the original portable structural file, directory or root scope.
String? structuralDiagnosticPath(String? path) {
  if (path == null) return null;
  try {
    return normalizeRepositoryPath(path) == path ? path : null;
  } on FormatException {
    return null;
  }
}

/// Detached explanation of the predicate that could not be established.
final class StructuralProofFailure {
  final String message;
  final String recoveryHint;
  const StructuralProofFailure(this.message, this.recoveryHint);
}

/// The same detached cause supplies text and recovery without another decision.
extension StructuralProofExplanation on StructuralProofFailure? {
  String explain(String context) => switch (this) {
    final failure? => '$context ${failure.message}',
    null => context,
  };

  List<String> get recoveryHints => switch (this) {
    final failure? => [failure.recoveryHint],
    null => const [],
  };
}

// An observed inventory/route can qualify every descendant of its native path.
// Scope and owns retain exact/prefix semantics in their own admission checks.
bool sourceDomainsOverlap(String left, String right) {
  String prefix(String path) => path.endsWith('/') ? path : '$path/';
  return left == './' ||
      right == './' ||
      left == right ||
      prefix(left).startsWith(prefix(right)) ||
      prefix(right).startsWith(prefix(left));
}

// Completion must cover the original domain without an intersecting gap.
bool sourceDomainComplete(
  String domain,
  SourcePathIndex completed,
  SourcePathIndex gaps,
) => completed.covers(domain) && !gaps.hasPhysicalOverlap(domain);

// A route depends on its own endpoint and admitted prefixes, not on unrelated
// descendant content. The sole ledger remains the authority for affected routes.
bool structuralDependencyConflicted(String path, List<String> conflicts) {
  final endpoint = path == './' ? path : path.replaceFirst(RegExp(r'/$'), '');
  return conflicts.any(
    (conflict) =>
        conflict == endpoint ||
        repositoryPathMatches(
          conflict == './' || conflict.endsWith('/') ? conflict : '$conflict/',
          endpoint,
        ),
  );
}

/// Index of original paths for lexical selection and native coverage queries.
final class SourcePathIndex {
  final _root = _SourcePathNode();

  SourcePathIndex([Iterable<String> paths = const []]) {
    for (final path in paths) {
      var node = _root;
      for (final segment in _segments(path)) {
        node = node.children.putIfAbsent(segment, _SourcePathNode.new);
      }
      (repositoryPathKind(path) == RepositoryPathKind.exact
              ? node.files
              : node.directories)
          .add(path);
    }
  }

  bool covers(String path, {bool includeEndpoint = true}) {
    var node = _root;
    for (final segment in _segments(path)) {
      if (node.directories.isNotEmpty) return true;
      final child = node.children[segment];
      if (child == null) return false;
      node = child;
    }
    if (!includeEndpoint) return false;
    return repositoryPathKind(path) == RepositoryPathKind.exact
        ? node.files.isNotEmpty
        : node.directories.isNotEmpty;
  }

  /// Whether an indexed path and [path] have equal or nested physical stems.
  /// An exact endpoint can represent an unfinished directory route.
  bool hasPhysicalOverlap(String path) {
    var node = _root;
    for (final segment in _segments(path)) {
      if (node.hasEndpoint) return true;
      final child = node.children[segment];
      if (child == null) return false;
      node = child;
    }
    return node.hasEndpoint || node.children.isNotEmpty;
  }

  /// Returns portions of a source domain selected by these paths. A direct
  /// directory domain includes only recognized immediate source endpoints.
  Iterable<String> intersections(
    String domain, {
    bool Function(String)? directSource,
  }) sync* {
    for (final path in _overlapping(domain, directSource: directSource)) {
      yield repositoryPathMatches(path, domain) ? domain : path;
    }
  }

  /// Returns original lexical paths. A directory includes an exact path at
  /// its own stem only when that endpoint is also a candidate.
  Iterable<String> overlapping(
    String domain, {
    bool includeEndpoint = false,
    bool physical = false,
  }) => _overlapping(
    domain,
    includeEndpoint: includeEndpoint,
    physical: physical,
  );

  Iterable<String> _overlapping(
    String path, {
    bool physical = false,
    bool Function(String)? directSource,
    bool includeEndpoint = false,
  }) sync* {
    var node = _root;
    for (final segment in _segments(path)) {
      yield* physical ? node.paths : node.directories;
      final child = node.children[segment];
      if (child == null) return;
      node = child;
    }
    if (repositoryPathKind(path) == RepositoryPathKind.exact) {
      // A proved directory affects descendants at this stem.
      yield* node.files;
      return;
    }
    yield* physical || includeEndpoint ? node.paths : node.directories;
    for (final child in node.children.values) {
      yield* directSource != null
          ? child.files.where(directSource)
          : child.descendants();
    }
  }
}

final class _SourcePathNode {
  final children = <String, _SourcePathNode>{};
  final directories = <String>[];
  final files = <String>[];

  bool get hasEndpoint => directories.isNotEmpty || files.isNotEmpty;

  Iterable<String> get paths sync* {
    yield* directories;
    yield* files;
  }

  Iterable<String> descendants() sync* {
    yield* paths;
    for (final child in children.values) {
      yield* child.descendants();
    }
  }
}

Iterable<String> _segments(String path) =>
    path == './' ? const [] : path.split('/').where((part) => part.isNotEmpty);

/// A prune depends on its original no-follow directory route and the parent
/// inventory. Conflicts within the pruned contents leave that proof usable.
Iterable<String> qualifiedDirectoryPrunes(
  Iterable<String> pruned,
  Iterable<String> conflicts,
) {
  if (pruned.isEmpty || conflicts.isEmpty) return pruned;
  final affected = SourcePathIndex(
    conflicts.map((path) => path.endsWith('/') ? path : '$path/'),
  );
  return pruned.where((path) => !affected.covers(path));
}

Iterable<String> discoveryPrunes(
  PackageSearchEvidence? search,
  Iterable<String> conflicts,
) => qualifiedDirectoryPrunes(search?.prunedDirectories ?? const [], conflicts);

/// A qualified directory prune closes its descendants and also establishes
/// that the endpoint itself is a directory, so no regular file occupies it.
Iterable<String> directoryPruneCoverage(Iterable<String> directories) sync* {
  final suffix = RegExp(r'/$');
  for (final directory in directories) {
    yield directory;
    yield directory.replaceFirst(suffix, '');
  }
}

Iterable<String> sourceExclusions(
  CanonicalCorpus corpus,
  Iterable<String> literalExclusions,
  Iterable<String> conflicts,
) => literalExclusions.followedBy(
  qualifiedDirectoryPrunes(corpus.prunedSourceDirectories, conflicts),
);

/// Native completion and gaps qualify a selected source domain. Policy
/// exclusions are logical path masks and retain their exact/directory shape.
final class SourceCoverage {
  final SourcePathIndex _completed;
  final SourcePathIndex _policyExclusions;
  final SourcePathIndex _physicalGaps;
  final Map<String, InputRefusal> _refusals;
  final Set<String> _conflicts;

  SourceCoverage({
    required Iterable<String> completed,
    required Iterable<String> policyExclusions,
    required Iterable<String> physicalGaps,
    Map<String, InputRefusal> refusals = const {},
    Iterable<String> conflicts = const [],
  }) : _completed = SourcePathIndex(completed),
       _policyExclusions = SourcePathIndex(policyExclusions),
       _physicalGaps = SourcePathIndex(physicalGaps),
       _refusals = refusals.isEmpty ? const {} : Map.unmodifiable(refusals),
       _conflicts = conflicts.toSet();

  factory SourceCoverage.forCorpus(
    CanonicalCorpus corpus,
    Iterable<String> literalExclusions,
    Iterable<String> conflicts,
  ) {
    final prunedDirectories = qualifiedDirectoryPrunes(
      corpus.prunedSourceDirectories,
      conflicts,
    );
    // A pruned directory proves its exact endpoint cannot hold a source file.
    final exactEndpoints = directoryPruneCoverage(prunedDirectories)
        .where((path) => repositoryPathKind(path) == RepositoryPathKind.exact);
    return SourceCoverage(
      completed: corpus.completedScopes.followedBy(exactEndpoints),
      policyExclusions: literalExclusions.followedBy(prunedDirectories),
      physicalGaps: corpus.sourceGaps.followedBy(conflicts),
      refusals: corpus.sourceRefusals,
      conflicts: conflicts,
    );
  }

  bool complete(
    String domain, {
    required bool Function(String) isSourcePath,
    SourcePathIndex? excluded,
    bool direct = false,
  }) =>
      failure(
        domain,
        isSourcePath: isSourcePath,
        excluded: excluded,
        direct: direct,
      ) ==
      null;

  // Keep typed policy exclusions and conservative physical gaps in one domain
  // proof so the first failed cause remains authoritative.
  // ignore: cyclomatic-complexity
  StructuralProofFailure? failure(
    String domain, {
    required bool Function(String) isSourcePath,
    SourcePathIndex? excluded,
    bool direct = false,
  }) {
    if (excluded?.covers(domain) == true) return null;
    final completed = _completed.covers(domain);
    if (completed) {
      for (final path in _policyExclusions._overlapping(
        domain,
        directSource: direct ? isSourcePath : null,
      )) {
        if (repositoryPathKind(path) == RepositoryPathKind.exact &&
            !isSourcePath(path)) {
          continue;
        }
        if (excluded?.covers(path) == true) continue;
        return StructuralProofFailure(
          'Policy exclusion $path leaves source inventory for $domain unobserved.',
          'Include this source domain or explicitly align the structural membership exclusion, then rerun check.',
        );
      }
    }
    return _gapFailure(domain, excluded, direct, isSourcePath) ??
        (completed
            ? null
            : StructuralProofFailure(
                'Source inventory for $domain is unfinished.',
                'Include and finish observing the selected source domain $domain, then rerun check.',
              ));
  }

  StructuralProofFailure? _gapFailure(
    String domain,
    SourcePathIndex? excluded,
    bool direct,
    bool Function(String) isSourcePath,
  ) {
    for (final gap in _physicalGaps._overlapping(
      domain,
      physical: true,
      directSource: direct ? isSourcePath : null,
    )) {
      if (_excludedGap(gap, domain, excluded, direct)) continue;
      final refusal = _refusals[gap];
      final path = structuralDiagnosticPath(gap);
      final location = path == null ? '' : ' at $path';
      return StructuralProofFailure(
        _conflicts.contains(gap)
            ? 'Conflicting observations$location leave source inventory for $domain unproved.'
            : 'Source inventory for $domain is unfinished$location.${refusal == null ? '' : ' ${refusal.message}'}',
        refusal?.recoveryHint ??
            'Restore complete stable source inventory for $domain, then rerun check.',
      );
    }
    return null;
  }

  // An untyped failed endpoint may hide both a file and descendants. An
  // exact mask alone cannot close the descendant part of that failed route.
  static bool _excludedGap(
    String gap,
    String domain,
    SourcePathIndex? excluded,
    bool direct,
  ) =>
      excluded != null &&
      repositoryPathMatches(domain, gap) &&
      excluded.covers(gap) &&
      (direct ||
          repositoryPathKind(gap) != RepositoryPathKind.exact ||
          excluded.covers('$gap/'));
}
