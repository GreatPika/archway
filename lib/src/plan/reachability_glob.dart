/// Compile once per selector. Rolling rows bound matching to O(pattern length
/// × path length) without backtracking across recursive components.
class ReachabilityGlob {
  final List<List<int>> _components;

  ReachabilityGlob(String normalized)
    : _components = [
        for (final part in normalized.split('/')) part.runes.toList(),
      ];

  bool matches(String path) {
    final segments = [for (final part in path.split('/')) part.runes.toList()];
    var previous = List<bool>.filled(segments.length + 1, false)..[0] = true;
    for (final component in _components) {
      final next = List<bool>.filled(segments.length + 1, false);
      final recursive =
          component.length == 2 && component[0] == 42 && component[1] == 42;
      if (recursive) next[0] = previous[0];
      for (var index = 1; index <= segments.length; index++) {
        next[index] = recursive
            ? previous[index] || next[index - 1]
            : previous[index - 1] &&
                  _matchesComponent(component, segments[index - 1]);
      }
      previous = next;
    }
    return previous.last;
  }
}

bool _matchesComponent(List<int> pattern, List<int> text) {
  var previous = List<bool>.filled(text.length + 1, false)..[0] = true;
  for (final token in pattern) {
    final next = List<bool>.filled(text.length + 1, false);
    if (token == 42) next[0] = previous[0];
    for (var index = 1; index <= text.length; index++) {
      next[index] = token == 42
          ? previous[index] || next[index - 1]
          : previous[index - 1] && token == text[index - 1];
    }
    previous = next;
  }
  return previous.last;
}
