import '../plan/repository_path.dart';
import '../plan/project_format.dart';
import 'project_evidence.dart' show CanonicalCorpus, PackageSearchEvidence;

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
    ProjectFormat? directFormat,
  }) sync* {
    for (final path in _overlapping(domain, directFormat: directFormat)) {
      yield repositoryPathMatches(path, domain) ? domain : path;
    }
  }

  /// Returns original lexical paths. A directory includes an exact path at
  /// its own stem only when that endpoint is also a candidate.
  Iterable<String> overlapping(String domain, {bool includeEndpoint = false}) =>
      _overlapping(domain, includeEndpoint: includeEndpoint);

  Iterable<String> _overlapping(
    String path, {
    bool physical = false,
    ProjectFormat? directFormat,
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
      yield* directFormat != null
          ? child.files.where(directFormat.isSourcePath)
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
  final ProjectFormat format;
  final SourcePathIndex _completed;
  final SourcePathIndex _policyExclusions;
  final SourcePathIndex _physicalGaps;

  SourceCoverage({
    required this.format,
    required Iterable<String> completed,
    required Iterable<String> policyExclusions,
    required Iterable<String> physicalGaps,
  }) : _completed = SourcePathIndex(completed),
       _policyExclusions = SourcePathIndex(policyExclusions),
       _physicalGaps = SourcePathIndex(physicalGaps);

  factory SourceCoverage.forCorpus(
    CanonicalCorpus corpus,
    Iterable<String> literalExclusions,
    Iterable<String> conflicts,
    ProjectFormat format,
  ) {
    final prunedDirectories = qualifiedDirectoryPrunes(
      corpus.prunedSourceDirectories,
      conflicts,
    );
    // A pruned directory proves its exact endpoint cannot hold a source file.
    final exactEndpoints = directoryPruneCoverage(prunedDirectories)
        .where((path) => repositoryPathKind(path) == RepositoryPathKind.exact);
    return SourceCoverage(
      format: format,
      completed: corpus.completedScopes.followedBy(exactEndpoints),
      policyExclusions: literalExclusions.followedBy(prunedDirectories),
      physicalGaps: corpus.sourceGaps.followedBy(conflicts),
    );
  }

  bool complete(
    String domain, {
    SourcePathIndex? excluded,
    bool direct = false,
  }) =>
      excluded?.covers(domain) == true ||
      _completed.covers(domain) &&
          !_policyExclusions
              ._overlapping(domain, directFormat: direct ? format : null)
              .any((path) => excluded?.covers(path) != true) &&
          !_physicalGaps
              ._overlapping(
                domain,
                physical: true,
                directFormat: direct ? format : null,
              )
              .any((gap) => !_excludedGap(gap, domain, excluded, direct));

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
