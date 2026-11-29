import 'policy_definition.dart';
import 'repository_path.dart';

class Plan {
  int get projectCount => projects.length;
  final List<PlanProject> projects;
  int get nodeCount => nodes.length;
  final List<String> scope;
  final List<String> exclude;
  final List<PlanNode> nodes;
  final int policyVersion;
  final List<PlanSubsystem> subsystems;
  final Map<String, PlanNode> _nodesById;
  final Map<String, PlanSubsystem> _subsystemsById;
  final Map<String?, List<String>> childrenByParent;

  /// Internal construction seam for normalized, schema-checked policy values.
  /// The loader alone constructs production plans; it completes cross-node
  /// validation before exposing the plan. All collections are copied immutably.
  Plan.validated(
    List<PlanProject> projects,
    List<String> scope,
    List<String> exclude,
    List<PlanNode> nodes, {
    this.policyVersion = 1,
    List<PlanSubsystem> subsystems = const [],
  }) : projects = List.unmodifiable(projects),
       scope = List.unmodifiable(scope),
       exclude = List.unmodifiable(exclude),
       nodes = List.unmodifiable(nodes),
       subsystems = List.unmodifiable(subsystems),
       _nodesById = Map.unmodifiable({for (final n in nodes) n.id: n}),
       _subsystemsById = Map.unmodifiable({
         for (final s in subsystems) s.id: s,
       }),
       childrenByParent = _children(nodes, subsystems);

  bool containsNode(String id) => _nodesById.containsKey(id);

  Ownership owner(String raw) {
    final path = normalizeRepositoryPath(raw);
    if (exclude.any((p) => repositoryPathMatches(p, path))) {
      return Ownership(path, 'excluded', null);
    }
    if (!scope.any((p) => repositoryPathMatches(p, path))) {
      return Ownership(path, 'outside_scope', null);
    }
    for (final node in nodes) {
      if (node.owns.any((p) => repositoryPathMatches(p, path))) {
        return Ownership(path, 'owned', node.id);
      }
    }
    return Ownership(path, 'unowned', null);
  }

  Map<String, Object?>? node(String id) {
    final value = _nodesById[id];
    if (value == null) return null;
    Map<String, Object?> neighbor(PlanNode n) => {
      'id': n.id,
      'responsibility': n.responsibility,
    };
    return {
      'id': value.id,
      'responsibility': value.responsibility,
      'parent_id': value.parentId,
      'ancestor_ids': _ancestorIds(value.parentId, _subsystemsById),
      'owns': value.owns,
      'public': value.public,
      'contracts': value.contracts,
      'allows': nodes
          .where((n) => value.allows.contains(n.id))
          .map(neighbor)
          .toList(),
      'allowed_dependents': nodes
          .where((n) => n.allows.contains(id))
          .map(neighbor)
          .toList(),
    };
  }

  Map<String, Object?> catalogue({int offset = 0, int? limit}) {
    if (offset < 0 || (limit != null && limit < 1)) {
      throw ArgumentError('Invalid catalogue pagination.');
    }
    final start = offset > nodes.length ? nodes.length : offset;
    final remaining = nodes.length - start;
    final count = limit == null || limit > remaining ? remaining : limit;
    final selected = nodes
        .getRange(start, start + count)
        .map(
          (n) => {
            'id': n.id,
            'responsibility': n.responsibility,
            'owns_count': n.owns.length,
          },
        )
        .toList();
    return {
      'mode': 'catalogue',
      'nodes': selected,
      'total': nodes.length,
      'omitted': nodes.length - selected.length,
      'offset': offset,
      'limit': limit,
    };
  }

  List<({String id, String responsibility, List<String> allows})>
  declaredProjection() => List.unmodifiable(
    nodes.map(
      (n) => (id: n.id, responsibility: n.responsibility, allows: n.allows),
    ),
  );

  PolicyDecision allows(String from, String to) {
    final source = _nodesById[from];
    final target = _nodesById[to];
    if (source == null || target == null) {
      throw ArgumentError('Unknown node ID.');
    }
    if (from == to) return const PolicyDecision('allowed', 'same_owner');
    return source.allows.contains(to)
        ? const PolicyDecision('allowed', 'declared_allow')
        : PolicyDecision(
            'denied',
            'not_allowed',
            '/nodes/${source.policyIndex}/allows',
          );
  }

  PolicyDecision allowsPaths(String from, String to) {
    final source = owner(normalizeRepositoryPath(from, file: true));
    final target = owner(normalizeRepositoryPath(to, file: true));
    final sourceId = source.ownerId;
    final targetId = target.ownerId;
    if (sourceId == null || targetId == null) {
      return const PolicyDecision('undetermined', 'ownership_unknown');
    }
    final module = allows(sourceId, targetId);
    if (module.reason != 'declared_allow') return module;
    final targetNode = _nodesById[targetId]!;
    return targetNode.public.contains(target.path)
        ? module
        : PolicyDecision(
            'denied',
            'target_not_public',
            '/nodes/${targetNode.policyIndex}/public',
          );
  }
}

// Sparse child views derive once from the same immutable declarations.
Map<String?, List<String>> _children(
  List<PlanNode> nodes,
  List<PlanSubsystem> subsystems,
) {
  final children = <String?, List<String>>{};
  for (final (id, parent) in [
    for (final n in nodes) (n.id, n.parentId),
    for (final s in subsystems) (s.id, s.parentId),
  ]) {
    (children[parent] ??= []).add(id);
  }
  return Map.unmodifiable(
    children.map(
      (key, value) => MapEntry(key, List<String>.unmodifiable(value..sort())),
    ),
  );
}

List<String> _ancestorIds(String? parentId, Map<String, PlanSubsystem> byId) {
  final ancestors = <String>[];
  for (var id = parentId; id != null; id = byId[id]!.parentId) {
    ancestors.add(id);
  }
  return List.unmodifiable(ancestors.reversed);
}
