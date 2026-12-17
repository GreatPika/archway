import '../core/plan/policy_definition.dart';

// Every parent reference is admitted before any cycle is selected.
PolicyDiagnostic? validateForest(
  List<PlanNode> nodes,
  List<PlanSubsystem> subsystems,
) {
  final modules = {for (final node in nodes) node.id};
  final byId = {for (final subsystem in subsystems) subsystem.id: subsystem};
  for (final (parent, pointer) in [
    for (final n in nodes) (n.parentId, '/nodes/${n.policyIndex}/parent'),
    for (final s in subsystems)
      (s.parentId, '/subsystems/${s.policyIndex}/parent'),
  ]) {
    if (parent != null && !byId.containsKey(parent)) {
      return PolicyDiagnostic(
        modules.contains(parent)
            ? 'PARENT_NOT_SUBSYSTEM'
            : 'UNKNOWN_SUBSYSTEM_ID',
        'error',
        'Parent must name a subsystem.',
        pointer,
      );
    }
  }
  final firstCycle = _firstCyclicIndex(subsystems, byId);
  return firstCycle == null
      ? null
      : PolicyDiagnostic(
          'SUBSYSTEM_PARENT_CYCLE',
          'error',
          'Subsystem parents contain a cycle.',
          '/subsystems/$firstCycle/parent',
        );
}

// Each walk retires its path once; selecting across all cycles costs O(N).
// The loop tracks a path's positions and the global original cyclic index.
int? _firstCyclicIndex(
  List<PlanSubsystem> subsystems,
  Map<String, PlanSubsystem> byId,
) {
  final retired = <String>{};
  int? firstCycle;
  for (final subsystem in subsystems) {
    final path = <String>[];
    final positions = <String, int>{};
    String? id = subsystem.id;
    while (id != null && !retired.contains(id) && !positions.containsKey(id)) {
      positions[id] = path.length;
      path.add(id);
      id = byId[id]!.parentId;
    }
    if (id != null && positions.containsKey(id)) {
      for (var i = positions[id]!; i < path.length; i++) {
        final index = byId[path[i]]!.policyIndex;
        if (firstCycle == null || index < firstCycle) firstCycle = index;
      }
    }
    retired.addAll(path);
  }
  return firstCycle;
}

// Original declaration order owns diagnostics; parent lookup and child counts
// keep complete local-partition admission linear in entities and membership.
// Keep member errors before completeness in the same ordered admission pass.
// ignore: halstead-volume, cyclomatic-complexity
PolicyDiagnostic? validateLayers(
  List<PlanNode> nodes,
  List<PlanSubsystem> subsystems,
  List<PlanLayer>? rootLayers,
) {
  final parents = {
    for (final n in nodes) n.id: n.parentId,
    for (final s in subsystems) s.id: s.parentId,
  };
  final counts = <String?, int>{};
  for (final parent in parents.values) {
    counts[parent] = (counts[parent] ?? 0) + 1;
  }
  for (final (parent, pointer, groups) in [
    for (final s in subsystems)
      (s.id, '/subsystems/${s.policyIndex}/layers', s.layers),
    (null, '/layers', rootLayers),
  ]) {
    if (groups == null) continue;
    final ids = <String>{}, seen = <String>{};
    for (var i = 0; i < groups.length; i++) {
      final group = groups[i];
      if (!ids.add(group.id)) {
        return _layerError('DUPLICATE_LAYER_ID', '$pointer/$i/id');
      }
      for (var j = 0; j < group.members.length; j++) {
        final member = group.members[j];
        final location = '$pointer/$i/members/$j';
        if (!parents.containsKey(member)) {
          return _layerError('UNKNOWN_ARCHITECTURE_ID', location);
        }
        if (parents[member] != parent) {
          return _layerError('LAYER_MEMBER_NOT_CHILD', location);
        }
        if (!seen.add(member)) {
          return _layerError('DUPLICATE_LAYER_MEMBER', location);
        }
      }
    }
    if (seen.length != (counts[parent] ?? 0)) {
      return _layerError('LAYER_MEMBERSHIP_INCOMPLETE', pointer);
    }
  }
  return null;
}

PolicyDiagnostic _layerError(String code, String pointer) =>
    PolicyDiagnostic(code, 'error', 'Invalid local layer partition.', pointer);

// Validate grants only after their endpoints, forest and partitions are known.
// Original lists determine error order and the exact declaration pointer.
PolicyDiagnostic? validateLayerGrants(
  List<PlanNode> nodes,
  List<PlanSubsystem> subsystems,
  List<PlanLayer>? rootLayers,
  List<String> Function(PlanNode) declaredAllows,
) {
  final ranks = _layerRanks(subsystems, rootLayers);
  if (ranks.isEmpty) return null;
  final modules = {for (final node in nodes) node.id: node};
  final byId = {for (final subsystem in subsystems) subsystem.id: subsystem};
  for (final source in nodes) {
    Map<String?, String>? sourceBranches;
    for (final (index, id) in declaredAllows(source).indexed) {
      if (id == source.id) continue;
      final boundary = _denyingLayer(
        sourceBranches ??= _ancestorBranches(source, byId),
        modules[id]!,
        byId,
        ranks,
      );
      if (boundary == null) continue;
      return PolicyDiagnostic(
        'POLICY_ALLOW_DENIED_BY_LAYER',
        'error',
        'Declared dependency ${source.id} → $id is forbidden by '
            '$boundary.',
        '/nodes/${source.policyIndex}/allows/$index',
      );
    }
  }
  return null;
}

Map<String, int> _layerRanks(
  List<PlanSubsystem> subsystems,
  List<PlanLayer>? rootLayers,
) => {
  for (final layers in [rootLayers, for (final s in subsystems) s.layers])
    if (layers != null)
      for (final (rank, group) in layers.indexed)
        for (final member in group.members) member: rank,
};

// A null parent identifies the policy root without inventing a subsystem ID.
Iterable<(String?, String)> _branches(
  PlanNode node,
  Map<String, PlanSubsystem> subsystems,
) sync* {
  var branch = node.id;
  for (
    var parent = node.parentId;
    parent != null;
    parent = subsystems[parent]!.parentId
  ) {
    yield (parent, branch);
    branch = parent;
  }
  yield (null, branch);
}

Map<String?, String> _ancestorBranches(
  PlanNode source,
  Map<String, PlanSubsystem> subsystems,
) => {
  for (final (parent, branch) in _branches(source, subsystems)) parent: branch,
};

String? _denyingLayer(
  Map<String?, String> sourceBranches,
  PlanNode target,
  Map<String, PlanSubsystem> subsystems,
  Map<String, int> ranks,
) {
  for (final (parent, branch) in _branches(target, subsystems)) {
    final sourceBranch = sourceBranches[parent];
    if (sourceBranch == null) continue;
    final rank = ranks[sourceBranch];
    if (rank == null || rank <= ranks[branch]!) return null;
    return parent == null
        ? '/layers'
        : '/subsystems/${subsystems[parent]!.policyIndex}/layers';
  }
  return null;
}
