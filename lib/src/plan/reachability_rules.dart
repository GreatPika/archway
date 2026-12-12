import 'repository_path.dart';

/// One immutable admitted rule; selectors are canonical exact or prefix paths.
class ReachabilityRule {
  final String id;
  final String pointer;
  final List<String> from;
  final List<String> to;

  ReachabilityRule(
    this.id,
    this.pointer,
    Iterable<String> from,
    Iterable<String> to,
  ) : from = List.unmodifiable(from),
      to = List.unmodifiable(to);

  bool matchesSource(String path) =>
      from.any((selector) => repositoryPathMatches(selector, path));
  bool matchesTarget(String path) =>
      to.any((selector) => repositoryPathMatches(selector, path));
}
