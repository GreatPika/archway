import 'repository_path.dart';
import 'reachability_glob.dart';

/// One immutable admitted rule; selectors retain their admitted endpoint meaning.
class ReachabilityRule {
  final String id;
  final String pointer;
  final List<ReachabilitySelector> from;
  final List<ReachabilitySelector> to;
  final Map<(String, String), String> ignoredEdges;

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
  ]) : from = List.unmodifiable(from),
       to = List.unmodifiable(to),
       ignoredEdges = Map.unmodifiable(ignoredEdges),
       usesOwnership =
           from.any((selector) => selector.kind != 'path') ||
           to.any((selector) => selector.kind != 'path');

  final bool usesOwnership;

  bool matchesSource(
    String path, {
    String? owner,
    bool Function(String, String)? inSubsystem,
  }) => from.any((selector) => selector.matches(path, owner, inSubsystem));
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
    _ => _glob?.matches(path) ?? repositoryPathMatches(value, path),
  };
}
