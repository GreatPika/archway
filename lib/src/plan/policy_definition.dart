/// The canonical selected root and its lexical root-relative policy path.
class RepositorySelection {
  final String root;
  final String policyPath;
  const RepositorySelection(this.root, [this.policyPath = 'architecture.yaml']);
}

class PolicyDiagnostic {
  final String code;
  final String severity;
  final String message;
  final String? rulePointer;
  final String? path;
  const PolicyDiagnostic(
    this.code,
    this.severity,
    this.message, [
    this.rulePointer,
    this.path,
  ]);
}

class Ownership {
  final String path;
  final String ownership;
  final String? ownerId;
  const Ownership(this.path, this.ownership, this.ownerId);
  Map<String, Object?> toJson() => {
    'path': path,
    'ownership': ownership,
    'owner_id': ownerId,
  };
}

class PlanSubsystem {
  final String id;
  final String responsibility;
  final String? parentId;
  final int policyIndex;
  final List<PlanLayer>? layers;
  PlanSubsystem(
    this.id,
    this.responsibility,
    this.parentId,
    this.policyIndex, [
    List<PlanLayer>? layers,
  ]) : layers = layers == null ? null : List.unmodifiable(layers);
}

class PlanLayer {
  final String id;
  final List<String> members;
  PlanLayer(this.id, List<String> members)
    : members = List.unmodifiable(members);
}

class PlanNode {
  final String id;
  final String responsibility;
  final String? parentId;
  final List<String> owns;
  final List<String> public;
  final List<String> allows;
  final List<String> contracts;
  final int policyIndex;
  PlanNode(
    this.id,
    this.responsibility,
    List<String> owns,
    List<String> public,
    List<String> allows,
    List<String> contracts,
    this.policyIndex, [
    this.parentId,
  ]) : owns = List.unmodifiable(owns),
       public = List.unmodifiable(public),
       allows = List.unmodifiable(allows),
       contracts = List.unmodifiable(contracts);
}

class PlanProject {
  final String id;
  final String adapter;
  final List<String> packageRoots;
  final int policyIndex;
  PlanProject(
    this.id,
    this.adapter,
    List<String> packageRoots,
    this.policyIndex,
  ) : packageRoots = List.unmodifiable(packageRoots);
}

class PolicyDecision {
  final String decision;
  final String reason;
  final String? rulePointer;
  const PolicyDecision(this.decision, this.reason, [this.rulePointer]);
}

/// Frozen exact-name configuration; policy decisions belong exclusively to Plan.
/// Null allow is unrestricted; original positions survive duplicate normalization.
class DependencyNameRules {
  final Map<String, String>? allow;
  final Map<String, String> deny;
  final String allowPointer;

  bool get isActive => allow != null || deny.isNotEmpty;

  DependencyNameRules({
    required String pointer,
    List<String>? allow,
    List<String> deny = const [],
  }) : allow = allow == null ? null : _namePointers(allow, '$pointer/allow'),
       deny = _namePointers(deny, '$pointer/deny'),
       allowPointer = '$pointer/allow';
}

Map<String, String> _namePointers(List<String> names, String pointer) {
  final index = <String, String>{};
  for (final (position, name) in names.indexed) {
    index.putIfAbsent(name, () => '$pointer/$position');
  }
  return Map.unmodifiable(index);
}

/// One exact package assignment and its original policy mapping entry.
typedef DependencyOwner = ({String moduleId, String pointer});

/// Shared lexical token admission; proved origin keys are not filtered by it.
final _dependencyName = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');
bool isDependencyName(Object? value) =>
    value is String && _dependencyName.hasMatch(value);

/// One normalized binding in the immutable Plan generation.
class PackageDependencyBinding {
  final String root;
  final String pointer;
  final DependencyNameRules? dependencies;
  final DependencyNameRules? devDependencies;
  PackageDependencyBinding(
    this.root,
    this.pointer,
    this.dependencies, [
    this.devDependencies,
  ]);

  DependencyNameRules? sectionRules(String section) => switch (section) {
    'dependencies' => dependencies,
    'dev_dependencies' => devDependencies,
    _ => null,
  };
}

/// Acquisition-only projection; contains no permission evaluator or rule index.
typedef PackageDependencySelection = ({
  String root,
  Map<String, String> sections,
});
