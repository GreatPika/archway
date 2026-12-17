import 'package:archway/src/core/plan/dependency_cycles.dart';
import 'package:test/test.dart';

// One authored topology and its independent expected paths keep the depth,
// disjointness and adjacency-order contract visible in the same focused case.
// ignore: source-lines-of-code, halstead-volume
void main() {
  test(
    'deep disjoint cycles have canonical closed witnesses in either order',
    () {
      // a must choose b over the earlier-listed e, excluding the tail.
      // b can return through lexically earlier aa, but that route is longer.
      // c and d give e equally short predecessors; c must win the tie.
      final graph = <String, List<String>>{
        'a': ['e', 'b', 'tail'],
        'b': ['d', 'c', 'aa'],
        'aa': ['ab'],
        'ab': ['ac'],
        'ac': ['a'],
        'c': ['e'],
        'd': ['e'],
        'e': ['a'],
        'tail': [],
        'x': ['z'],
        'z': ['y'],
        'y': ['x'],
        for (var i = 0; i < 12000; i++)
          'n${i.toString().padLeft(5, '0')}': [
            if (i < 11999)
              'n${(i + 1).toString().padLeft(5, '0')}'
            else
              'n00000',
          ],
      };
      final expected = [
        ['a', 'b', 'c', 'e', 'a'],
        [
          for (var i = 0; i < 12000; i++) 'n${i.toString().padLeft(5, '0')}',
          'n00000',
        ],
        ['x', 'z', 'y', 'x'],
      ];
      expect(
        findDependencyCycles(
          graph.keys,
          (id) => (graph[id] ?? (throw StateError('Unknown test vertex.'))),
        ),
        expected,
      );
      expect(
        findDependencyCycles(
          graph.keys.toList().reversed,
          (id) => (graph[id] ?? (throw StateError('Unknown test vertex.')))
              .reversed,
        ),
        expected,
      );
    },
  );
}
