import 'policy_definition.dart';
import 'direct_dependency_rules.dart';
import 'reachability_rules.dart';
import 'project_format.dart';
import 'repository_path.dart';

typedef _Permission = ({PolicyDecision decision, bool priorityUnknown});

_Permission _permission(
  DirectMatchesByKind matches,
  ({PolicyDecision decision, bool fileUnknown}) Function() ordinary,
) {
  late final fallback = ordinary();
  _Permission decide(DirectMatches direct) {
    if (direct.rules.isNotEmpty) {
      return (
        decision: PolicyDecision(
          'denied',
          'not_allowed',
          direct.rules.first.pointer,
        ),
        priorityUnknown: false,
      );
    }
    final denied = fallback.decision.decision == 'denied';
    return (
      decision: direct.needsEntry && !denied
          ? const PolicyDecision('undetermined', 'external_target_unknown')
          : fallback.decision,
      priorityUnknown: denied && (direct.needsEntry || fallback.fileUnknown),
    );
  }

  final primary = decide(matches.primary);
  final types = matches.types;
  return types == null ? primary : _mergeKinds(primary, decide(types));
}

_Permission _mergeKinds(_Permission runtime, _Permission types) {
  final left = runtime.decision;
  final right = types.decision;
  if (left.decision != right.decision) {
    return (
      decision: const PolicyDecision('undetermined', 'use_kind_unknown'),
      priorityUnknown: false,
    );
  }
  final denied = left.decision == 'denied';
  final same = left.reason == right.reason;
  return (
    decision: PolicyDecision(
      left.decision,
      same
          ? left.reason
          : denied
          ? 'not_allowed'
          : 'use_kind_unknown',
      same && left.rulePointer == right.rulePointer ? left.rulePointer : null,
    ),
    priorityUnknown:
        denied && (!same || runtime.priorityUnknown || types.priorityUnknown),
  );
}

typedef PathPermission = ({
  Ownership from,
  Ownership to,
  bool priorityUnknown,
  PolicyDecision decision,
});

typedef NamedPermission = ({
  Ownership from,
  PolicyDecision decision,
  bool priorityUnknown,
});

// Public context, ownership and permission queries share one immutable model.
// Keep the conjunctive decision at this owner rather than split its authority.
// Queries reuse the same immutable declarations, hierarchy indexes and path
// predicate; splitting the response set would scatter that policy authority.
// Composed entry values stay with the one immutable policy owner.
// ignore: weighted-methods-per-class, number-of-methods, response-for-class, coupling-between-object-classes
class Plan {
  bool get usesV5 => _vocabulary.usesV5;
  int get projectCount => projects.length;
  final List<PlanProject> projects;
  final Map<String, PlanProject> projectsById;
  late final Map<String, List<PlanProject>> _projectsByExtension;
  late final Map<String, ProjectFormat> formatsByNamespace;
  late final Map<ProjectFormat, Set<String>> _entryKeysByFormat;
  int get nodeCount => nodes.length;
  final List<String> scope;
  final List<String> exclude;
  final Set<String> excludeDirectoryBasenames;
  final List<PlanNode> nodes;
  final PlanVocabulary _vocabulary;
  final bool intraModuleFileCycles;
  final List<ReachabilityRule> forbiddenReachability;
  final DirectDependencyRules forbiddenDependencies;

  /// Selected owner IDs with their original first occupancy selection pointer.
  Map<String, String> get occupiedNodes => structure.occupiedNodes;
  final StructuralConfiguration structure;
  final List<PlanSubsystem> subsystems;
  final List<PlanLayer>? rootLayers;
  List<Map<String, Object?>>? get rootLayersJson =>
      rootLayers?.map((layer) => layer.toJson()).toList();
  final PlanPathIndex _paths;
  final Map<String, PlanNode> _nodesById;
  final Map<String, PlanSubsystem> _subsystemsById;
  final Map<String, DependencyUseRules> _externalRules;

  /// Shared acquisition-only view for this immutable generation, prepared O(R).
  final Set<String> entryFileKeys;
  final Map<String, DependencyOwner> _externalOwners;
  final Map<String, DependencyPlacementRule> _declarationPlacements;
  final Map<String, Map<String, PackageDependencyBinding>> _packageBindings;
  final Map<String?, List<String>> childrenByParent;
  final Map<String, List<RequiredDependencySelection>> _requiredDeclarations;

  /// Internal construction seam for normalized, schema-checked policy values.
  /// Synchronous policy admission constructs and validates each production plan.
  /// The loader publishes the result. All collections are copied immutably.
  // Prepare primary immutable indexes and their one shared capture view together.
  // ignore: cyclomatic-complexity
  Plan.validated(
    PlanVocabulary vocabulary,
    List<String> scope,
    List<String> exclude,
    List<PlanNode> nodes, {
    this.intraModuleFileCycles = false,
    Iterable<ReachabilityRule> forbiddenReachability = const [],
    DirectDependencyRules? forbiddenDependencies,
    Iterable<String> excludeDirectoryBasenames = const [],
    Map<String, String> occupiedNodes = const {},
    StructuralConfiguration? structure,
    List<PlanSubsystem> subsystems = const [],
    List<PlanLayer>? rootLayers,
    Map<String, Map<String, PackageDependencyBinding>> packageBindings =
        const {},
    Map<String, DependencyUseRules> externalRules = const {},
    Map<String, DependencyOwner> externalOwners = const {},
    Map<String, DependencyPlacementRule> declarationPlacements = const {},
  }) : _vocabulary = vocabulary,
       forbiddenReachability = List.unmodifiable(forbiddenReachability),
       forbiddenDependencies =
           forbiddenDependencies ?? DirectDependencyRules(const []),
       structure =
           structure ?? StructuralConfiguration(occupiedNodes: occupiedNodes),
       projectsById = vocabulary.projects,
       projects = List.unmodifiable(vocabulary.projects.values),
       scope = List.unmodifiable(scope),
       exclude = List.unmodifiable(exclude),
       excludeDirectoryBasenames = Set.unmodifiable(excludeDirectoryBasenames),
       nodes = List.unmodifiable(nodes),
       subsystems = List.unmodifiable(subsystems),
       rootLayers = rootLayers == null ? null : List.unmodifiable(rootLayers),
       _packageBindings = Map.unmodifiable({
         for (final entry in packageBindings.entries)
           entry.key: Map<String, PackageDependencyBinding>.unmodifiable(
             entry.value,
           ),
       }),
       _requiredDeclarations = _requiredSelections(packageBindings),
       _externalRules = Map.unmodifiable({
         for (final entry in externalRules.entries)
           if (entry.value.isActive) entry.key: entry.value,
       }),
       entryFileKeys = Set.unmodifiable({
         ...?forbiddenDependencies?.entryFileKeys,
         for (final rules in externalRules.values)
           for (final entry in rules.entrypoints.entries)
             if (entry.value.targets case final targets?)
               if (targets.allow?.isNotEmpty == true || targets.deny.isNotEmpty)
                 entry.key,
       }),
       _externalOwners = Map.unmodifiable(externalOwners),
       _declarationPlacements = Map.unmodifiable(declarationPlacements),
       _paths = PlanPathIndex(scope, exclude, nodes),
       _nodesById = Map.unmodifiable({for (final n in nodes) n.id: n}),
       _subsystemsById = Map.unmodifiable({
         for (final s in subsystems) s.id: s,
       }),
       childrenByParent = _children(nodes, subsystems) {
    _projectsByExtension = _vocabulary.extensions;
    formatsByNamespace = _vocabulary.namespaces;
    _entryKeysByFormat = _vocabulary.entryKeys(entryFileKeys);
  }

  /// Exact, case-sensitive final-extension eligibility in declaration order.
  List<PlanProject> eligibleProjects(String path) =>
      _projectsByExtension[sourcePathExtension(path)] ?? const [];

  bool isSourcePath(String path) =>
      _projectsByExtension.containsKey(sourcePathExtension(path));

  bool sourceSuffixMayMatch(String suffix) => formatsByNamespace.values.any(
    (format) => format.sourceSuffixMayMatch(suffix),
  );

  Set<String> entryFileKeysFor(String project) =>
      _entryKeysByFormat[projectsById[project]?.format] ?? const {};

  /// Test declared ancestry using this generation's existing forest indexes.
  bool moduleInSubsystem(String module, String subsystem) => _ancestorIds(
    _nodesById[module]?.parentId,
    _subsystemsById,
  ).contains(subsystem);

  bool get hasNonlocalConstraints =>
      _externalRules.isNotEmpty || _externalOwners.isNotEmpty;

  /// Declared attribution only; actual package provenance belongs to Inspection.
  String? declaredDependencyOwner(String key) => _externalOwners[key]?.moduleId;

  /// Compatible single-decision projection of the same complete use verdict.
  PolicyDecision nonlocalUse(
    String module,
    String dependencyKey, {
    String? specifier,
    String? targetFile,
  }) => nonlocalUseVerdicts(
    module,
    dependencyKey,
    specifier: specifier,
    targetFile: targetFile,
  ).decision;

  /// Decide a hypothetical named use from policy evidence alone.
  NamedPermission namedPermission(
    String from,
    String dependencyKey, {
    String? specifier,
    String? targetFile,
  }) {
    final source = owner(from);
    final module = source.ownerId;
    if (module == null) {
      return (
        from: source,
        decision: const PolicyDecision('undetermined', 'ownership_unknown'),
        priorityUnknown: false,
      );
    }
    final file = targetFile == null
        ? null
        : normalizeRepositoryPath(targetFile, file: true);
    final direct = _namedMatches(
      source.path,
      (key: dependencyKey, entry: file),
      source,
      _possibleKind(source.path),
    );
    final result = _permission(
      direct,
      () => nonlocalUseVerdicts(
        module,
        dependencyKey,
        example: true,
        specifier: specifier,
        targetFile: file,
      ),
    );
    return (
      from: source,
      decision: result.decision,
      priorityUnknown: result.priorityUnknown,
    );
  }

  // Extension admission guarantees one format per known extension.
  // Null requests both runtime and type-only projections.
  bool? _possibleKind(String source) {
    if (!usesV5) return false;
    final format = eligibleProjects(source).firstOrNull?.format;
    final supportsTypes =
        format?.supportsTypeOnly ??
        formatsByNamespace.values.any((f) => f.supportsTypeOnly);
    return supportsTypes ? null : false;
  }

  /// Decide supplied nonlocal uses; actual origin proof belongs to Inspection.
  /// A genuine target uncertainty remains independent of a known literal denial.
  // Preserve a single ordered decision with independent target uncertainty.
  // The additive example mode keeps existing actual-use callers on this same seam.
  // Splitting facets or precedence into a second evaluator would risk divergence.
  // ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code, number-of-parameters
  ({PolicyDecision decision, bool fileUnknown}) nonlocalUseVerdicts(
    String module,
    String dependencyKey, {
    String? specifier,
    String? targetFile,
    bool example = false,
  }) {
    final owner = _externalOwners[dependencyKey];
    if (owner != null && owner.moduleId != module) {
      return (
        decision: PolicyDecision(
          'denied',
          'external_owned_by_other',
          owner.pointer,
        ),
        fileUnknown: false,
      );
    }
    final rules = _externalRules[module];
    final principal = _namePermission(rules?.names, dependencyKey);
    if (principal.decision == 'denied') {
      return (decision: principal, fileUnknown: false);
    }
    final entry = rules?.entrypoints[dependencyKey];
    final target = entry?.targets;
    final fileUnknown =
        target != null && targetFile == null && target.allow?.isEmpty != true;
    final targetDecision = fileUnknown
        ? const PolicyDecision('undetermined', 'external_target_unknown')
        : _namePermission(target, targetFile ?? '');
    if (example &&
        targetDecision.decision == 'allowed' &&
        entry?.specifiers != null &&
        specifier == null) {
      return (
        decision: const PolicyDecision(
          'undetermined',
          'external_specifier_unknown',
        ),
        fileUnknown: false,
      );
    }
    if (targetDecision.decision == 'denied' || specifier == null) {
      return (decision: targetDecision, fileUnknown: fileUnknown);
    }
    final literalDecision = _namePermission(entry?.specifiers, specifier);
    return (
      decision: literalDecision.decision == 'denied'
          ? literalDecision
          : targetDecision,
      fileUnknown: fileUnknown,
    );
  }

  // A single acquisition projection joins the native section capabilities of
  // these primary immutable bindings without a second normalized rule mirror.
  // ignore: cyclomatic-complexity
  List<PackageDependencySelection> selectedDependencies(String project) {
    final selected = <PackageDependencySelection>[];
    for (final binding
        in _packageBindings[project]?.values ?? <PackageDependencyBinding>[]) {
      final sections = <String, String>{
        if (_declarationPlacements.isNotEmpty)
          for (final section
              in projectsById[project]!.format.declarationSections.keys)
            section: '${binding.pointer}/$section',
      };
      for (final entry in binding.collections.entries) {
        if (entry.value.isActive) {
          sections[entry.key] = '${binding.pointer}/${entry.key}';
        }
      }
      if (sections.isNotEmpty) {
        selected.add((
          root: binding.root,
          sections: Map.unmodifiable(sections),
          constraints: Map.unmodifiable({
            for (final entry in binding.collections.entries)
              if (entry.value.constraints.isNotEmpty)
                entry.key: entry.value.constraints,
          }),
        ));
      }
    }
    return List.unmodifiable(selected);
  }

  PolicyDecision declarationPermission(
    String project,
    String root,
    String section,
    String name,
  ) {
    final binding = _packageBindings[project]?[root];
    if (binding == null) {
      return const PolicyDecision('undetermined', 'package_binding_unknown');
    }
    final placement =
        _declarationPlacements[projectsById[project]!.format.packageKey(name)];
    if (placement != null && !placement.bindings.containsKey((project, root))) {
      return PolicyDecision(
        'denied',
        'declaration_wrong_root',
        placement.pointer,
      );
    }
    final rules = binding.collections[section];
    if (rules == null && _declarationPlacements.isEmpty) {
      return const PolicyDecision('undetermined', 'package_binding_unknown');
    }
    return _namePermission(rules?.names, name);
  }

  Iterable<PackageDependencyBinding> manifestBindings(String project) =>
      _packageBindings[project]?.values ?? const <PackageDependencyBinding>[];

  List<RequiredDependencySelection> requiredDependencies(String project) =>
      _requiredDeclarations[project] ?? const [];

  // Exact binding identity and independent presence/completeness travel together.
  // ignore: number-of-parameters
  PolicyDecision requiredDeclarationPermission(
    String project,
    String root,
    String section,
    String name, {
    required bool present,
    required bool namesComplete,
  }) {
    final pointer =
        _packageBindings[project]?[root]?.collections[section]?.required[name];
    return requiredPresence(
      pointer,
      present: present,
      namesComplete: namesComplete,
    );
  }

  /// Shared required decision over one original obligation and acquired facets.
  PolicyDecision requiredPresence(
    String? pointer, {
    required bool present,
    required bool namesComplete,
  }) {
    if (pointer == null || present) {
      return const PolicyDecision('allowed', 'required_satisfied');
    }
    if (!namesComplete) {
      return const PolicyDecision(
        'undetermined',
        'declaration_names_incomplete',
      );
    }
    return PolicyDecision('denied', 'required_missing', pointer);
  }

  bool containsNode(String id) => _nodesById.containsKey(id);

  Ownership owner(String raw) => _classifyPath(normalizeRepositoryPath(raw));

  Ownership _classifyPath(String path) => _paths.classify(path);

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

  Map<String, Object?> subsystemCatalogue() {
    final sorted = [...subsystems]..sort((a, b) => a.id.compareTo(b.id));
    final rows = sorted
        .map(
          (s) => {
            'id': s.id,
            'responsibility': s.responsibility,
            'parent_id': s.parentId,
          },
        )
        .toList();
    return {
      'mode': 'catalogue',
      'subsystems': rows,
      'total': rows.length,
      'root_layers': rootLayersJson,
    };
  }

  Map<String, Object?>? subsystem(String id) {
    final value = _subsystemsById[id];
    if (value == null) return null;
    return {
      'id': value.id,
      'responsibility': value.responsibility,
      'parent_id': value.parentId,
      'ancestor_ids': _ancestorIds(value.parentId, _subsystemsById),
      'children': [
        for (final childId in childrenByParent[id] ?? <String>[])
          {
            'id': childId,
            'kind': _nodesById.containsKey(childId) ? 'module' : 'subsystem',
            'responsibility':
                _nodesById[childId]?.responsibility ??
                _subsystemsById[childId]!.responsibility,
          },
      ],
      'layers': value.layers?.map((layer) => layer.toJson()).toList(),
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
    if (!source.allows.contains(to)) {
      return PolicyDecision(
        'denied',
        'not_allowed',
        '/nodes/${source.policyIndex}/allows',
      );
    }
    return const PolicyDecision('allowed', 'declared_allow');
  }

  PolicyDecision allowsPaths(String from, String to) =>
      pathPermission(from, to).decision;

  PathPermission pathPermission(String from, String to) {
    final source = _classifyPath(normalizeRepositoryPath(from, file: true));
    final target = _classifyPath(normalizeRepositoryPath(to, file: true));
    if (source.ownerId == null || target.ownerId == null) {
      return (
        from: source,
        to: target,
        decision: _filePermission(source.ownerId, target),
        priorityUnknown: false,
      );
    }
    final result = _localPermission(source, target, planned: true);
    return (
      from: source,
      to: target,
      decision: result.decision,
      priorityUnknown: result.priorityUnknown,
    );
  }

  _Permission _localPermission(
    Ownership source,
    Ownership target, {
    required bool planned,
  }) {
    final matches = _localMatches(source.path, target.path, (
      source: source,
      target: target,
    ), _possibleKind(source.path));
    return _permission(
      matches,
      () => (
        decision:
            (planned ? _plannedEdgeDenial(source, target) : null) ??
            _filePermission(source.ownerId, target),
        fileUnknown: false,
      ),
    );
  }

  // A planned edge alone can prove a violation. Inspection instead qualifies
  // actual directives and selects one shortest witness per rule over the graph.
  PolicyDecision? _plannedEdgeDenial(Ownership source, Ownership target) {
    for (final rule in forbiddenReachability) {
      if (rule.ignoredEdges.containsKey((source.path, target.path))) continue;
      if (rule.matchesSource(
            source.path,
            owner: source.ownerId,
            inSubsystem: moduleInSubsystem,
          ) &&
          rule.matchesTarget(
            target.path,
            owner: target.ownerId,
            inSubsystem: moduleInSubsystem,
          )) {
        return PolicyDecision('denied', 'not_allowed', rule.pointer);
      }
    }
    return null;
  }

  /// Evidence can name non-file paths. Skip the source for an unowned target,
  /// and admit the original file spellings only after finding both owners.
  ({Ownership? source, Ownership target, PolicyDecision? decision})
  localPathPermission(
    String from,
    String to, {
    bool includeDirect = true,
    ({Ownership? source, Ownership? target}) assigned = (
      source: null,
      target: null,
    ),
  }) {
    final assignedTarget = _paths._assignedFile(to, assigned.target);
    final target = assignedTarget ?? owner(to);
    if (target.ownerId == null) {
      return (source: null, target: target, decision: null);
    }
    final assignedSource = _paths._assignedFile(from, assigned.source);
    final source = assignedSource ?? owner(from);
    if (source.ownerId == null) {
      return (source: source, target: target, decision: null);
    }
    if (assignedSource == null) normalizeRepositoryPath(from, file: true);
    if (assignedTarget == null) normalizeRepositoryPath(to, file: true);
    return (
      source: source,
      target: target,
      decision: includeDirect
          ? _localPermission(source, target, planned: false).decision
          : _filePermission(source.ownerId, target),
    );
  }

  DirectMatches directLocalMatches(
    String source,
    String target, {
    required bool typeOnly,
    ({Ownership? source, Ownership? target}) assigned = (
      source: null,
      target: null,
    ),
  }) => _localMatches(source, target, assigned, typeOnly).primary;

  DirectMatchesByKind _localMatches(
    String source,
    String target,
    ({Ownership? source, Ownership? target}) assigned,
    bool? typeOnly,
  ) => forbiddenDependencies.local(
    (path: source, typeOnly: typeOnly),
    target,
    (path) =>
        (path == source
                ? assigned.source ?? owner(path)
                : assigned.target ?? owner(path))
            .ownerId,
    moduleInSubsystem,
  );

  DirectMatches directNamedMatches(
    String source,
    ({String key, String? entry}) target, {
    required bool typeOnly,
    Ownership? sourceOwnership,
  }) => _namedMatches(source, target, sourceOwnership, typeOnly).primary;

  DirectMatchesByKind _namedMatches(
    String source,
    ({String key, String? entry}) target,
    Ownership? sourceOwnership,
    bool? typeOnly,
  ) => forbiddenDependencies.named(
    (path: source, typeOnly: typeOnly),
    target,
    (path) => (sourceOwnership ?? owner(path)).ownerId,
    moduleInSubsystem,
  );

  /// A resolved manifest role is an owner ID, never fabricated file ownership.
  ({Ownership target, PolicyDecision? decision}) declarationEntryPermission(
    String sourceOwner,
    Ownership target,
  ) {
    return (
      target: target,
      decision: target.ownerId == null
          ? null
          : _filePermission(sourceOwner, target),
    );
  }

  DependencyPathConstraint? declarationConstraint(
    String project,
    String root,
    String section,
    String name,
  ) =>
      _packageBindings[project]?[root]?.collections[section]?.constraints[name];

  PackageDependencyBinding? manifestBinding(String project, String root) =>
      _packageBindings[project]?[root];

  PolicyDecision _filePermission(String? sourceId, Ownership target) {
    final targetId = target.ownerId;
    if (sourceId == null || targetId == null) {
      return const PolicyDecision('undetermined', 'ownership_unknown');
    }
    final module = allows(sourceId, targetId);
    if (module.reason != 'declared_allow') return module;
    final targetNode = _nodesById[targetId]!;
    return targetNode.exposesOwnedFile(target.path)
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

// The same exact-name algebra serves each configuration role owned by Plan.
PolicyDecision _namePermission(DependencyNameRules? rules, String key) {
  final denied = rules?.deny[key];
  if (denied != null) {
    return PolicyDecision('denied', 'external_denied', denied);
  }
  final allow = rules?.allow;
  if (rules != null && allow != null && !allow.containsKey(key)) {
    return PolicyDecision('denied', 'external_not_allowed', rules.allowPointer);
  }
  return const PolicyDecision('allowed', 'external_unrestricted');
}

// O(R) construction retains only references into the primary rule generation.
Map<String, List<RequiredDependencySelection>> _requiredSelections(
  Map<String, Map<String, PackageDependencyBinding>> bindings,
) => Map.unmodifiable({
  for (final project in bindings.entries)
    project.key: List<RequiredDependencySelection>.unmodifiable([
      for (final binding in project.value.values)
        for (final collection in binding.collections.entries)
          if (collection.value.required.isNotEmpty)
            (
              root: binding.root,
              collection: collection.key,
              names: collection.value.required,
            ),
    ]),
});

/// Compiled lexical policy for one immutable generation. Admission also
/// queries it before overlap validation, so the first node must still win.
final class PlanPathIndex {
  final _PathBranch _root = _PathBranch();
  final Object _generation = Object();

  // Normalization has already admitted this exact spelling. A canonical
  // non-directory cannot end in a raw dot segment or represent the root.
  // Keep aliases, missing rows and other generations on the ordinary path.
  Ownership? _assignedFile(String raw, Ownership? row) =>
      row is _IndexedOwnership &&
          identical(row.generation, _generation) &&
          row.path == raw &&
          repositoryPathKind(raw) == RepositoryPathKind.exact
      ? row
      : null;

  PlanPathIndex(
    List<String> scope,
    List<String> exclude,
    List<PlanNode> nodes,
  ) {
    for (final path in scope) {
      _root.claim(path).inScope = true;
    }
    for (final path in exclude) {
      _root.claim(path).excluded = true;
    }
    for (final (ordinal, node) in nodes.indexed) {
      for (final path in node.owns) {
        _root.claim(path).owner ??= (ordinal: ordinal, id: node.id);
      }
    }
  }

  /// Only normalized paths reach this predicate. A trailing slash includes
  /// the directory itself, whereas the same name without it is an exact file.
  Ownership classify(String path) {
    final parts = path.split('/');
    final match = _PathSelection()..include(_root.selection);
    var branch = _root;
    for (var i = 0; i < parts.length - 1; i++) {
      final child = branch.directories[parts[i]];
      if (child == null) return match.result(path, _generation);
      match.include(child.selection);
      branch = child;
    }
    final file = branch.files[parts.last];
    if (file != null) match.include(file);
    return match.result(path, _generation);
  }
}

class _PathBranch {
  final selection = _PathSelection();
  final directories = <String, _PathBranch>{};
  final files = <String, _PathSelection>{};

  // Only the index constructor adds claims. No mutable buckets escape.
  _PathSelection claim(String pattern) {
    final kind = repositoryPathKind(pattern);
    if (kind == RepositoryPathKind.root) return selection;
    final parts = pattern.split('/');
    var branch = this;
    for (var i = 0; i < parts.length - 1; i++) {
      branch = branch.directories.putIfAbsent(parts[i], _PathBranch.new);
    }
    return kind == RepositoryPathKind.directory
        ? branch.selection
        : branch.files.putIfAbsent(parts.last, _PathSelection.new);
  }
}

class _PathSelection {
  bool excluded = false;
  bool inScope = false;
  ({int ordinal, String id})? owner;

  void include(_PathSelection claim) {
    excluded |= claim.excluded;
    inScope |= claim.inScope;
    final current = owner;
    final candidate = claim.owner;
    if (candidate != null &&
        (current == null || candidate.ordinal < current.ordinal)) {
      owner = candidate;
    }
  }

  Ownership result(String path, Object generation) {
    if (excluded) return _IndexedOwnership(generation, path, 'excluded', null);
    if (!inScope) {
      return _IndexedOwnership(generation, path, 'outside_scope', null);
    }
    final id = owner?.id;
    return _IndexedOwnership(
      generation,
      path,
      id == null ? 'unowned' : 'owned',
      id,
    );
  }
}

// A detached row proves the issuing generation without retaining the index.
final class _IndexedOwnership extends Ownership {
  final Object generation;
  _IndexedOwnership(
    this.generation,
    super.path,
    super.ownership,
    super.ownerId,
  );
}

/// Admission uses the same Plan-owned name permission as declaration queries.
String? conflictingRequiredDeclaration(DependencyDeclarationRules rules) {
  for (final entry in rules.required.entries) {
    if (_namePermission(rules.names, entry.key).decision == 'denied') {
      return entry.value;
    }
  }
  return null;
}

/// Active project vocabulary prepared once during admission and retained by Plan.
final class PlanVocabulary {
  final bool usesV5;
  final Map<String, PlanProject> projects;
  final Map<String, List<PlanProject>> extensions;
  final Map<String, ProjectFormat> namespaces;

  // Exact extension and namespace claims share one ordered conflict transaction.
  // building them together preserves the same later-project attribution.
  // ignore: halstead-volume
  factory PlanVocabulary(
    Map<String, PlanProject> projects, {
    bool usesV5 = false,
  }) {
    final extensions = <String, List<PlanProject>>{};
    final namespaces = <String, ProjectFormat>{};
    final seen = <ProjectFormat>{};
    for (final project in projects.values) {
      final format = project.format;
      for (final extension in format.sourceExtensions) {
        final existing = extensions[extension];
        if (existing != null && existing.first.format != format) {
          throw ProjectVocabularyConflict(project);
        }
        extensions.putIfAbsent(extension, () => []).add(project);
      }
      if (!seen.add(format)) continue;
      for (final namespace in format.useNamespaces) {
        if (namespaces.containsKey(namespace)) {
          throw ProjectVocabularyConflict(project);
        }
        namespaces[namespace] = format;
      }
    }
    return PlanVocabulary._(
      Map.unmodifiable(projects),
      Map.unmodifiable({
        for (final entry in extensions.entries)
          entry.key: List<PlanProject>.unmodifiable(entry.value),
      }),
      Map.unmodifiable(namespaces),
      usesV5,
    );
  }

  PlanVocabulary._(
    this.projects,
    this.extensions,
    this.namespaces,
    this.usesV5,
  );

  ProjectFormat? formatFor(Object? selector) =>
      selector is String ? namespaces[selector.split(':').first] : null;
  bool admitsUseSelector(Object? selector) =>
      formatFor(selector)?.admitsUseSelector(selector) ?? false;
  bool admitsPackageSelector(Object? selector) =>
      formatFor(selector)?.admitsPackageSelector(selector) ?? false;
  bool admitsUseSpecifier(String selector, Object? value) =>
      formatFor(selector)?.admitsUseSpecifier(selector, value) ?? false;

  Map<ProjectFormat, Set<String>> entryKeys(Set<String> keys) {
    final entries = <ProjectFormat, Set<String>>{};
    for (final key in keys) {
      final format = formatFor(key);
      if (format != null) entries.putIfAbsent(format, () => {}).add(key);
    }
    return Map.unmodifiable({
      for (final entry in entries.entries)
        entry.key: Set<String>.unmodifiable(entry.value),
    });
  }
}

/// A later project conflicts with another active format's exact claims.
final class ProjectVocabularyConflict implements Exception {
  final PlanProject project;
  const ProjectVocabularyConflict(this.project);
}
