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
  final List<String> routes;
  PlanNode(
    this.id,
    this.responsibility,
    List<String> owns,
    List<String> public,
    List<String> allows,
    List<String> contracts,
    this.policyIndex, [
    this.parentId,
    List<String> routes = const [],
  ]) : routes = List.unmodifiable(routes),
       owns = List.unmodifiable(owns),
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

/// Independent exact target and literal roles in one qualified entry.
class DependencyEntryRules {
  final DependencyNameRules? targets;
  final DependencyNameRules? specifiers;
  bool get isActive => targets != null || specifiers != null;
  DependencyEntryRules({
    DependencyNameRules? targets,
    DependencyNameRules? specifiers,
  }) : targets = targets?.isActive == true ? targets : null,
       specifiers = specifiers?.isActive == true ? specifiers : null;
}

/// One immutable module-use capability; exact entry rules share the list algebra.
class DependencyUseRules {
  final DependencyNameRules names;
  final Map<String, DependencyEntryRules> entrypoints;
  bool get isActive => names.isActive || entrypoints.isNotEmpty;

  DependencyUseRules({
    required String pointer,
    List<String>? allow,
    List<String> deny = const [],
    Map<String, DependencyEntryRules> entrypoints = const {},
  }) : names = DependencyNameRules(pointer: pointer, allow: allow, deny: deny),
       entrypoints = Map.unmodifiable({
         for (final entry in entrypoints.entries)
           if (entry.value.isActive) entry.key: entry.value,
       });
}

/// Native declaration capabilities stay separate from module name-use rules.
class DependencyDeclarationRules {
  final DependencyNameRules names;
  final Map<String, String> required;
  final Map<String, DependencyPathConstraint> constraints;
  bool get isActive =>
      names.isActive || required.isNotEmpty || constraints.isNotEmpty;

  DependencyDeclarationRules({
    required String pointer,
    List<String>? allow,
    List<String> deny = const [],
    List<String> required = const [],
    Map<String, DependencyPathConstraint> constraints = const {},
  }) : constraints = Map.unmodifiable(constraints),
       names = DependencyNameRules(pointer: pointer, allow: allow, deny: deny),
       required = _namePointers(required, '$pointer/required');
}

/// References the primary immutable required maps of the same Plan generation.
/// Prepared once at construction; it duplicates no normalized names or pointers.
typedef RequiredDependencySelection = ({
  String root,
  String collection,
  Map<String, String> names,
});

/// One exact package assignment and its original policy mapping entry.
typedef DependencyOwner = ({String moduleId, String pointer});

/// Exact logical placement references; canonical manifest aliases do not merge them.
class DependencyPlacementRule {
  final String pointer;
  final Map<(String, String), String> bindings;
  DependencyPlacementRule(this.pointer, Map<(String, String), String> bindings)
    : bindings = Map.unmodifiable(bindings);
}

/// One normalized binding in the immutable Plan generation.
class PackageDependencyBinding {
  final String root;
  final String pointer;
  final Map<String, DependencyDeclarationRules> collections;
  final String? owner;
  final bool requiresRole;
  PackageDependencyBinding(
    this.root,
    this.pointer,
    Map<String, DependencyDeclarationRules> collections, {
    this.owner,
    this.requiresRole = false,
  }) : collections = Map.unmodifiable(collections);

  PackageDependencyBinding._withOwner(
    PackageDependencyBinding binding,
    this.owner,
    this.requiresRole,
  ) : root = binding.root,
      pointer = binding.pointer,
      collections = binding.collections;

  PackageDependencyBinding withOwner(
    String? owner, {
    required bool requiresRole,
  }) => PackageDependencyBinding._withOwner(this, owner, requiresRole);
}

/// Opt-in structural policy; references the same admitted binding objects.
class StructuralConfiguration {
  final Map<String, String> occupiedNodes;
  final Map<String, PackageDiscoveryProfile> discovery;
  final Map<String, StructuralRoute> routes;
  StructuralConfiguration({
    Map<String, String> occupiedNodes = const {},
    Map<String, PackageDiscoveryProfile> discovery = const {},
    Map<String, StructuralRoute> routes = const {},
  }) : occupiedNodes = Map.unmodifiable(occupiedNodes),
       discovery = Map.unmodifiable(discovery),
       routes = Map.unmodifiable(routes);
}

class PackageDiscoveryProfile {
  final String pointer;
  final PlanProject project;
  final List<PackageDependencyBinding> bindings;
  final List<String> scope;
  final List<String> exclude;
  final Map<String, String> sourceRoots;
  final PackageMembershipSelection? membership;
  final FiniteNameFormat? nameFormat;
  final Map<String, String> forbiddenNames;
  PackageDiscoveryProfile(
    this.pointer,
    this.project,
    Iterable<PackageDependencyBinding> bindings,
    List<String> scope,
    List<String> exclude,
    Map<String, String> sourceRoots, {
    this.membership,
    this.nameFormat,
    Map<String, String> forbiddenNames = const {},
  }) : bindings = List.unmodifiable(bindings),
       scope = List.unmodifiable(scope),
       exclude = List.unmodifiable(exclude),
       sourceRoots = Map.unmodifiable(sourceRoots),
       forbiddenNames = Map.unmodifiable(forbiddenNames);
}

/// Literal membership demand, retaining original binding and obligation identity.
class PackageMembershipSelection {
  final String pointer;
  final List<String>? scope;
  final List<String> exclude;
  final Set<String> sourceRoots;
  final List<ContainsOwnerObligation> containsOwners;
  final List<DeclarationPresenceObligation> declarationPresence;
  final List<FilePlacementGroup> placements;
  final bool singular;
  final Set<PackageDependencyBinding> nonRole;
  PackageMembershipSelection(
    this.pointer, {
    required Iterable<String> sourceRoots,
    List<String>? scope,
    List<String> exclude = const [],
    List<ContainsOwnerObligation> containsOwners = const [],
    List<DeclarationPresenceObligation> declarationPresence = const [],
    List<FilePlacementGroup> placements = const [],
    this.singular = false,
    Set<PackageDependencyBinding> nonRole = const {},
  }) : scope = scope == null ? null : List.unmodifiable(scope),
       exclude = List.unmodifiable(exclude),
       sourceRoots = Set.unmodifiable(sourceRoots),
       containsOwners = List.unmodifiable(containsOwners),
       declarationPresence = List.unmodifiable(declarationPresence),
       nonRole = Set.unmodifiable(nonRole),
       placements = List.unmodifiable(placements);
}

/// Conditional MAIN presence and occurrence attribution retain original names.
class DeclarationPresenceObligation {
  final PackageDependencyBinding binding;
  final String owner;
  final Map<String, String> mainRequired;
  DeclarationPresenceObligation(
    this.binding,
    this.owner,
    Map<String, String> mainRequired,
  ) : mainRequired = Map.unmodifiable(mainRequired);
}

class ContainsOwnerObligation {
  final PackageDependencyBinding binding;
  final String owner;
  final String pointer;
  const ContainsOwnerObligation(this.binding, this.owner, this.pointer);
}

/// Literal scalar tokens or ascending scalar ranges; no regular expressions.
class NameCharacterSet {
  final List<(int, int)> _ranges;
  NameCharacterSet(Iterable<String> tokens)
    : _ranges = List.unmodifiable(
        tokens.map((token) {
          final scalars = token.runes.toList();
          return (scalars.first, scalars.last);
        }),
      );

  static bool isScalar(int scalar) => scalar < 0xd800 || scalar > 0xdfff;

  static bool isToken(Object? token) {
    if (token is! String) return false;
    final scalars = token.runes.toList();
    return scalars.every(isScalar) &&
        (scalars.length == 1 ||
            (scalars.length == 3 &&
                scalars[1] == 0x2d &&
                scalars.first <= scalars.last));
  }

  bool contains(int scalar) =>
      _ranges.any((range) => scalar >= range.$1 && scalar <= range.$2);
}

/// A finite name grammar, independent of any concrete language or vocabulary.
class FiniteNameFormat {
  final NameCharacterSet first;
  final NameCharacterSet rest;
  final ({String separator, NameCharacterSet first, NameCharacterSet rest})?
  segments;
  const FiniteNameFormat(this.first, this.rest, {this.segments});

  bool accepts(String name) {
    final split = segments;
    if (split == null) return _acceptsSegment(name, first, rest);
    final parts = name.split(split.separator);
    return _acceptsSegment(parts.first, first, rest) &&
        parts
            .skip(1)
            .every((part) => _acceptsSegment(part, split.first, split.rest));
  }

  bool _acceptsSegment(
    String part,
    NameCharacterSet first,
    NameCharacterSet rest,
  ) {
    final scalars = part.runes;
    return scalars.isNotEmpty &&
        first.contains(scalars.first) &&
        scalars.skip(1).every(rest.contains);
  }
}

/// Acquisition-only projection; contains no permission evaluator or rule index.
typedef PackageDependencySelection = ({
  String root,
  Map<String, String> sections,
  Map<String, Map<String, DependencyPathConstraint>> constraints,
});

/// Immutable native path requirement; root references retain their first pointer.
class DependencyPathConstraint {
  final String pointer;
  final Map<(String, String), String> roots;
  final String entrypoint;
  DependencyPathConstraint(
    this.pointer,
    Map<(String, String), String> roots,
    this.entrypoint,
  ) : roots = Map.unmodifiable(roots);
}

/// Literal route catalogue; all paths use Plan's portable normalizer.
class StructuralRoute {
  final String pointer;
  final String path;
  final String match;
  const StructuralRoute(this.pointer, this.path, this.match);
}

/// Original binding and row provenance; neither selection grants ownership.
class FilePlacementGroup {
  final String pointer;
  final PackageDependencyBinding binding;
  final List<FilePlacementRule> rows;
  FilePlacementGroup(this.pointer, this.binding, List<FilePlacementRule> rows)
    : rows = List.unmodifiable(rows);
}

class FilePlacementRule {
  final String pointer;
  final PlanNode owner;
  final StructuralRoute route;
  final String? sourceRoot;
  final String? specialPath;
  const FilePlacementRule(
    this.pointer,
    this.owner,
    this.route,
    this.sourceRoot,
    this.specialPath,
  );
}
