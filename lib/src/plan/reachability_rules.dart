import 'repository_path.dart';

/// One immutable admitted rule; selectors are canonical exact or prefix paths.
class ReachabilityRule {
  final String id;
  final String pointer;
  final List<String> from;
  final List<String> to;
  final Map<(String, String), String> ignoredEdges;

  ReachabilityRule(
    this.id,
    this.pointer,
    Iterable<String> from,
    Iterable<String> to, [
    Map<(String, String), String> ignoredEdges = const {},
  ]) : from = List.unmodifiable(from),
       to = List.unmodifiable(to),
       ignoredEdges = Map.unmodifiable(ignoredEdges);

  bool matchesSource(String path) =>
      from.any((selector) => repositoryPathMatches(selector, path));
  bool matchesTarget(String path) =>
      to.any((selector) => repositoryPathMatches(selector, path));
}
