import 'repository_path.dart';

/// One simple closed directed witness per cyclic component, in text order.
///
/// [vertices] and [outgoing] describe a stable graph for this synchronous call.
/// Adjacency is borrowed; traversal and witness search use vertex-linear scratch.
List<List<String>> findDependencyCycles(
  Iterable<String> vertices,
  Iterable<String> Function(String) outgoing,
) {
  final cycles = <List<String>>[];
  for (final component in _components(vertices, outgoing)) {
    if (component.length > 1 ||
        outgoing(component.single).contains(component.single)) {
      cycles.add(_witness(component, outgoing));
    }
  }
  return cycles..sort((a, b) => comparePlanText(a.first, b.first));
}

// Iterative low-link DFS keeps one live adjacency iterator per active vertex.
// Splitting the stack transition would obscure the parent/child low-link invariant.
// ignore: source-lines-of-code, cyclomatic-complexity, halstead-volume
Iterable<Set<String>> _components(
  Iterable<String> vertices,
  Iterable<String> Function(String) outgoing,
) sync* {
  final visited = <String, _Visit>{};
  final stack = <_Visit>[];
  final frames = <_CycleFrame>[];
  void enter(String id) {
    final visit = _Visit(id, visited.length);
    visited[id] = visit;
    stack.add(visit);
    frames.add(_CycleFrame(visit, outgoing(id).iterator));
  }

  for (final id in vertices) {
    if (visited.containsKey(id)) continue;
    enter(id);
    while (frames.isNotEmpty) {
      final frame = frames.last;
      final visit = frame.visit;
      if (frame.targets.moveNext()) {
        final target = frame.targets.current;
        final known = visited[target];
        if (known == null) {
          enter(target);
        } else if (known.active && known.index < visit.low) {
          visit.low = known.index;
        }
        continue;
      }
      frames.removeLast();
      if (visit.low == visit.index) {
        final component = <String>{};
        _Visit current;
        do {
          current = stack.removeLast();
          current.active = false;
          component.add(current.id);
        } while (current != visit);
        yield component;
      }
      if (frames.isNotEmpty && visit.low < frames.last.visit.low) {
        frames.last.visit.low = visit.low;
      }
    }
  }
}

List<String> _witness(
  Set<String> component,
  Iterable<String> Function(String) outgoing,
) {
  final start = component.reduce(_least);
  final successor = outgoing(start).where(component.contains).reduce(_least);
  if (successor == start) return [start, start];
  final predecessors = _returnPredecessors(component, successor, outgoing);
  final reversed = <String>[start];
  var current = start;
  while (current != successor) {
    current =
        predecessors[current] ?? (throw StateError('Disconnected component.'));
    reversed.add(current);
  }
  return [start, ...reversed.reversed];
}

// A forward BFS chooses the least predecessor at the preceding distance,
// independent of adjacency order. No reverse edges or sorted neighbors are kept.
Map<String, String> _returnPredecessors(
  Set<String> component,
  String successor,
  Iterable<String> Function(String) outgoing,
) {
  final distance = <String, int>{successor: 0};
  final predecessors = <String, String>{};
  final queue = <String>[successor];
  for (var i = 0; i < queue.length; i++) {
    final source = queue[i];
    final nextDistance =
        (distance[source] ?? (throw StateError('Missing distance.'))) + 1;
    for (final target in outgoing(source)) {
      if (!component.contains(target)) continue;
      final knownDistance = distance[target];
      if (knownDistance == null) {
        distance[target] = nextDistance;
        predecessors[target] = source;
        queue.add(target);
      } else if (knownDistance == nextDistance) {
        predecessors[target] = _least(predecessors[target] ?? source, source);
      }
    }
  }
  return predecessors;
}

String _least(String a, String b) => comparePlanText(a, b) <= 0 ? a : b;

class _Visit {
  final String id;
  final int index;
  int low;
  bool active = true;

  _Visit(this.id, this.index) : low = index;
}

class _CycleFrame {
  final _Visit visit;
  final Iterator<String> targets;

  _CycleFrame(this.visit, this.targets);
}
