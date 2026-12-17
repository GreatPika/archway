import 'repository_path.dart';
import 'reachability_glob.dart';

typedef NamedDependencyEndpoint = ({String dependency, String uri});

/// One immutable admitted rule; selectors retain their admitted endpoint meaning.
class ReachabilityRule {
  final String id;
  final String pointer;
  final List<ReachabilitySelector> from;
  final List<ReachabilitySelector> to;
  final List<ReachabilitySelector> exceptFrom;
  final Map<(String, String), String> ignoredEdges;
  final Map<(String, NamedDependencyEndpoint), String> ignoredNamedEdges;

  /// Preserve the existing normalized literal-path construction seam.
  ReachabilityRule(
    String id,
    String pointer,
    Iterable<String> from,
    Iterable<String> to, [
    Map<(String, String), String> ignoredEdges = const {},
  ]) : this.compiled(
         id,
         pointer,
         from.map((path) => ReachabilitySelector('path', path)),
         to.map((path) => ReachabilitySelector('path', path)),
         ignoredEdges,
       );

  ReachabilityRule.compiled(
    this.id,
    this.pointer,
    Iterable<ReachabilitySelector> from,
    Iterable<ReachabilitySelector> to, [
    Map<(String, String), String> ignoredEdges = const {},
    Map<(String, NamedDependencyEndpoint), String> ignoredNamedEdges = const {},
    Iterable<ReachabilitySelector> exceptFrom = const [],
  ]) : from = List.unmodifiable(from),
       exceptFrom = List.unmodifiable(exceptFrom),
       to = List.unmodifiable(to),
       ignoredEdges = Map.unmodifiable(ignoredEdges),
       ignoredNamedEdges = Map.unmodifiable(ignoredNamedEdges);

  late final bool usesOwnership = [from, to, exceptFrom].any(
    (selectors) => selectors.any(
      (selector) => selector.kind == 'module' || selector.kind == 'subsystem',
    ),
  );

  bool get usesNamedTargets =>
      to.any((selector) => selector.kind == 'dependency') ||
      ignoredNamedEdges.isNotEmpty;

  bool matchesDependency(String key) => to.any(
    (selector) => selector.kind == 'dependency' && selector.value == key,
  );

  bool matchesSource(
    String path, {
    String? owner,
    bool Function(String, String)? inSubsystem,
  }) {
    for (final selector in from) {
      if (!selector.matches(path, owner, inSubsystem)) continue;
      for (final excluded in exceptFrom) {
        if (excluded.matches(path, owner, inSubsystem)) return false;
      }
      return true;
    }
    return false;
  }

  bool matchesTarget(
    String path, {
    String? owner,
    bool Function(String, String)? inSubsystem,
  }) => to.any((selector) => selector.matches(path, owner, inSubsystem));
}

/// A single closed selector compiled during immutable Plan admission.
class ReachabilitySelector {
  final String kind;
  final String value;

  final ReachabilityGlob? _glob;

  ReachabilitySelector(this.kind, this.value)
    : _glob = kind == 'path' && value.contains('*')
          ? ReachabilityGlob(value)
          : null;

  bool matches(
    String path,
    String? owner,
    bool Function(String, String)? inSubsystem,
  ) => switch (kind) {
    'module' => owner == value,
    'subsystem' => owner != null && (inSubsystem?.call(owner, value) ?? false),
    'dependency' => false,
    _ => _glob?.matches(path) ?? repositoryPathMatches(value, path),
  };
}
