/// Compile once per selector. In-place rows bound matching to O(pattern
/// length × path length) without backtracking across recursive components.
class ReachabilityGlob {
  final String _literalPrefix;
  final List<({String text, List<int>? wildcard})> _components;

  ReachabilityGlob(String normalized)
    : _literalPrefix = _prefix(normalized),
      _components = [
        for (final part in normalized.split('/'))
          (
            text: part,
            wildcard: part.contains('*') && part != '**'
                ? part.runes.toList()
                : null,
          ),
      ];

  static String _prefix(String pattern) {
    if (!pattern.contains('*')) return '';
    final parts = pattern.split('/').takeWhile((part) => !part.contains('*'));
    return parts.isEmpty ? '' : '${parts.join('/')}/';
  }

  // A trailing recursive component can also match zero segments.
  bool _matchesPrefix(String path) =>
      path.startsWith(_literalPrefix) ||
      (path.length + 1 == _literalPrefix.length &&
          _literalPrefix.startsWith(path));

  bool matches(String path) {
    if (!_matchesPrefix(path)) return false;
    final segments = path.split('/');
    final row = List<bool>.filled(segments.length + 1, false)..[0] = true;
    for (final component in _components) {
      if (component.text == '**') {
        // Zero segments uses the old cell; one or more uses the new left cell.
        _matchStar(row);
        continue;
      }
      final wildcard = component.wildcard;
      // Right-to-left preserves the previous row's predecessor.
      for (var index = segments.length; index > 0; index--) {
        row[index] =
            row[index - 1] &&
            (wildcard == null
                ? component.text == segments[index - 1]
                : _matchesComponent(wildcard, segments[index - 1]));
      }
      row[0] = false;
    }
    return row.last;
  }
}

bool _matchesComponent(List<int> pattern, String segment) {
  final text = segment.runes.toList();
  final row = List<bool>.filled(text.length + 1, false)..[0] = true;
  for (final token in pattern) {
    if (token == 42) {
      _matchStar(row);
    } else {
      for (var index = text.length; index > 0; index--) {
        row[index] = row[index - 1] && token == text[index - 1];
      }
      row[0] = false;
    }
  }
  return row.last;
}

// Both '*' within a segment and '**' across segments accept any suffix.
void _matchStar(List<bool> row) {
  for (var index = 1; index < row.length; index++) {
    row[index] = row[index] || row[index - 1];
  }
}
