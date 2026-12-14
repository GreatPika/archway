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
// Weighted complexity 36 exceeds 35. Keep traversal with its captured adjacency
// and evidence lifetime. Splitting the cycle query would distribute one
// read-free graph responsibility.
// ignore: weighted-methods-per-class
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

  /// The diagnostic identifies the repeated file's departure, not its closure.
  /// Disjoint shortest halves attain the lower bound without enumerating paths.
  List<DartIncludeEdge>? shortestCycle(
    DartIncludeEdge start,
    DartIncludeEdge departure,
  ) {
    bool reachesDeparture(DartIncludeEdge edge) =>
        edge.target == departure.caller;
    final prefix = shortest(start, reachesDeparture);
    final cycle = shortest(departure, reachesDeparture);
    if (prefix == null || cycle == null) return null;
    final lowerBound = prefix.length + cycle.length;
    final combined = [...prefix, ...cycle];
    if (combined.every((edge) => edge.anchor != null) &&
        combined.map((edge) => edge.caller).toSet().length == lowerBound) {
      return combined;
    }
    for (var limit = lowerBound; limit <= _outgoing.length; limit++) {
      final path = _cycleWithin(start, departure, limit);
      if (path != null) return path;
    }
    return null;
  }

  /// Iterative deepening keeps native-order ties and linear working space.
  /// No file repeats before closure, so observed callers bound the route length.
  // Halstead volume 1033 exceeds 1000. Keep advancement and backtracking
  // together so path, active files and frames stay synchronized. Splitting
  // these transitions would obscure that invariant.
  // ignore: halstead-volume
  List<DartIncludeEdge>? _cycleWithin(
    DartIncludeEdge start,
    DartIncludeEdge departure,
    int limit,
  ) {
    final path = <DartIncludeEdge>[];
    final active = <String>{start.caller};
    final pending = <Iterator<DartIncludeEdge>>[
      [start].iterator,
    ];
    while (pending.isNotEmpty) {
      if (!pending.last.moveNext()) {
        pending.removeLast();
        if (path.isNotEmpty) active.remove(path.removeLast().target);
        continue;
      }
      final edge = pending.last.current;
      final target = edge.target;
      if (edge.anchor == null || target == null) continue;
      if (active.contains(target)) {
        // A nested warning's departure is below the root. Its first visit
        // forces that exact departure, so returning here proves the closure.
        if (target == departure.caller) return [...path, edge];
        continue;
      }
      if (path.length + 1 >= limit) continue;
      path.add(edge);
      active.add(target);
      pending.add(
        (target == departure.caller ? [departure] : outgoing(target)).iterator,
      );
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
