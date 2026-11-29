import 'policy_definition.dart';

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
// ignore: cyclomatic-complexity, halstead-volume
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
) {
  final parents = {
    for (final n in nodes) n.id: n.parentId,
    for (final s in subsystems) s.id: s.parentId,
  };
  final counts = <String?, int>{};
  for (final parent in parents.values) {
    counts[parent] = (counts[parent] ?? 0) + 1;
  }
  for (final subsystem in subsystems) {
    final groups = subsystem.layers;
    if (groups == null) continue;
    final pointer = '/subsystems/${subsystem.policyIndex}/layers';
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
        if (parents[member] != subsystem.id) {
          return _layerError('LAYER_MEMBER_NOT_CHILD', location);
        }
        if (!seen.add(member)) {
          return _layerError('DUPLICATE_LAYER_MEMBER', location);
        }
      }
    }
    if (seen.length != (counts[subsystem.id] ?? 0)) {
      return _layerError('LAYER_MEMBERSHIP_INCOMPLETE', pointer);
    }
  }
  return null;
}

PolicyDiagnostic _layerError(String code, String pointer) =>
    PolicyDiagnostic(code, 'error', 'Invalid local layer partition.', pointer);
