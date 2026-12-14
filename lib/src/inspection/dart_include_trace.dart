/// An actual include invocation, detached from analyzer sources and YAML nodes.
class DartIncludeEdge {
  final String caller;
  final String uri;
  final int ordinal;
  final String? target;
  final bool unresolved;
  final Object? failure;
  DartIncludeAnchor? anchor;

  DartIncludeEdge(
    this.caller,
    this.uri,
    this.ordinal,
    DartIncludeResolution result,
  ) : target = result.path,
      unresolved = result.unresolved,
      failure = result.failure;
}

typedef DartIncludeAnchor = ({int offset, int length, int line, int column});
typedef DartIncludeResolution = ({
  String? path,
  bool unresolved,
  Object? failure,
});

/// Entry-local facts only; graph queries never acquire or resolve resources.
class DartIncludeTrace {
  final edges = <DartIncludeEdge>[];
  final texts = <String, String>{};
  final readFailures = <String, Object>{};
  final _outgoing = <String, List<DartIncludeEdge>>{};

  void resolved(String caller, String uri, DartIncludeResolution result) {
    final outgoing = _outgoing.putIfAbsent(caller, () => []);
    final edge = DartIncludeEdge(caller, uri, outgoing.length, result);
    outgoing.add(edge);
    edges.add(edge);
  }

  void read(String path, String? text, Object? failure) {
    if (text != null) texts[path] = text;
    if (failure != null) readFailures[path] = failure;
  }

  Iterable<DartIncludeEdge> outgoing(String path) =>
      _outgoing[path] ?? const [];

  DartIncludeEdge? starting(String path, int offset, int length) {
    for (final edge in outgoing(path)) {
      if (edge.anchor case final anchor?) {
        if (anchor.offset == offset && anchor.length == length) return edge;
      }
    }
    return null;
  }

  /// Breadth first, preserving native edge order on equal-length alternatives.
  /// Each established file is expanded at most once for this original anchor.
  /// Prior active nodes remain terminal; a matching closing edge is still eligible.
  List<DartIncludeEdge>? shortest(
    DartIncludeEdge start,
    bool Function(DartIncludeEdge) matches, {
    Iterable<String> initiallyVisited = const [],
  }) {
    final pending = <DartIncludeEdge>[start];
    final previous = <DartIncludeEdge, DartIncludeEdge?>{start: null};
    final visited = <String>{start.caller, ...initiallyVisited};
    for (var index = 0; index < pending.length; index++) {
      final edge = pending[index];
      if (matches(edge)) {
        final path = <DartIncludeEdge>[];
        for (
          DartIncludeEdge? item = edge;
          item != null;
          item = previous[item]
        ) {
          path.add(item);
        }
        return path.reversed.toList();
      }
      final target = edge.target;
      if (target == null || !visited.add(target)) continue;
      for (final next in outgoing(target)) {
        previous[next] = edge;
        pending.add(next);
      }
    }
    return null;
  }

  void clear() {
    edges.clear();
    texts.clear();
    readFailures.clear();
    _outgoing.clear();
  }
}
