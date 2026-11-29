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
