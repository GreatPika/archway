// Admission uses explicit imports for its independent rule stages.
// The examples stage remains visible as its own Plan library.
// ignore_for_file: number-of-imports

import 'dart:convert';

import '../core/plan/direct_dependency_rules.dart';

import '../core/plan/plan.dart';
import '../core/plan/reachability_rules.dart';
import 'dependency_rule_admission.dart';
import '../core/plan/project_format.dart';
import '../core/plan/policy_definition.dart';
import 'policy_forest.dart';
import 'policy_examples.dart';
import 'policy_schema.dart';
import 'policy_yaml.dart';
import '../core/plan/repository_path.dart';

// Publish only the validated plan and the ordered local contract references.
// Stage normalized values and ordered original references together before publishing the single immutable Plan.
// ignore: halstead-volume, source-lines-of-code
({Plan plan, List<({String value, String pointer})> localContracts})
admitPolicy(
  List<int> bytes, {
  required ProjectFormat format,
  bool evaluateExamples = false,
}) {
  // Shape checks parse every template field in order. Keep one parsed value
  // per original text for semantic admission, then release the lookup.
  final templates = <String, StructuralPathTemplate>{};
  final policy = _checkedPolicy(bytes, templates, format);
  final occupiedNodes = _occupiedNodes(policy);
  final originalOwnsNodes = _occupancySelection(policy, 'owns').toSet();
  final routes = _structuralRoutes(policy, templates);
  final projects = {
    for (final project in _policyProjects(policy['projects'] as List<Object?>))
      project.id: project,
  };
  final bindings = _packageBindings(policy, projects, format);
  final nodeDefinitions = policy['nodes'] as List<Object?>;
  final nodes = <PlanNode>[];
  final localContracts = <({String value, String pointer})>[];
  for (var i = 0; i < nodeDefinitions.length; i++) {
    final definition = nodeDefinitions[i] as Map<Object?, Object?>;
    final owns = _nodeOwnership(
      definition,
      i,
      preserveOriginal: originalOwnsNodes.contains(definition['id']),
    );
    final contracts = <String>{};
    final references =
        (definition['contracts'] ?? <Object?>[]) as List<Object?>;
    for (var j = 0; j < references.length; j++) {
      final pointer = '/nodes/$i/contracts/$j';
      final reference = _contractReference(references[j] as String, pointer);
      if (!contracts.add(reference.value) || reference.remote) continue;
      localContracts.add((value: reference.value, pointer: pointer));
    }
    nodes.add(_policyNode(definition, i, owns, contracts, routes));
  }
  final plan = _validatedPlan(
    format,
    policy,
    projects,
    nodes,
    bindings,
    occupiedNodes,
    routes,
    templates,
  );
  templates.clear();
  if (evaluateExamples && policy['examples'] != null) {
    final failures = evaluatePolicyExamples(
      plan,
      policy['examples'] as List<Object?>,
    );
    if (failures.isNotEmpty) {
      throw PolicyAdmissionError(failures.first, failures.sublist(1));
    }
  }
  return (plan: plan, localContracts: List.unmodifiable(localContracts));
}

Map<Object?, Object?> _checkedPolicy(
  List<int> bytes,
  Map<String, StructuralPathTemplate> templates,
  ProjectFormat format,
) {
  final Object? parsed;
  try {
    parsed = parsePolicyYaml(utf8.decode(bytes));
  } on Object catch (error, stack) {
    Error.throwWithStackTrace(
      PolicyAdmissionError(
        PolicyDiagnostic('POLICY_PARSE_ERROR', 'error', error.toString()),
      ),
      stack,
    );
  }
  final schemaError = validatePolicySchema(
    parsed,
    format: format,
    onTemplate: (text, template) => templates[text] = template,
  );
  if (schemaError != null) throw PolicyAdmissionError(schemaError);
  final policy = parsed as Map<Object?, Object?>;
  _validateUniqueIds(policy);
  _validateExternalReferences(policy);
  return policy;
}

// Both external roles validate against one module-ID set before any acquisition.
// Keep this reference transaction together to preserve original error precedence.
// ignore: halstead-volume, cyclomatic-complexity
void _validateExternalReferences(Map<Object?, Object?> policy) {
  final external = policy['external_dependencies'] as Map<Object?, Object?>?;
  final modules = external?['modules'] as Map<Object?, Object?>?;
  final ids = (policy['nodes'] as List<Object?>)
      .cast<Map<Object?, Object?>>()
      .map((node) => node['id'])
      .toSet();
  for (final id in modules?.keys ?? <Object?>[]) {
    if (ids.contains(id)) continue;
    final escaped = (id as String).replaceAll('~', '~0').replaceAll('/', '~1');
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'UNKNOWN_NODE_ID',
        'error',
        'Unknown external dependency module $id.',
        '/external_dependencies/modules/$escaped',
      ),
    );
  }
  final owners = external?['owners'] as Map<Object?, Object?>?;
  for (final entry in owners?.entries ?? <MapEntry<Object?, Object?>>[]) {
    if (ids.contains(entry.value)) continue;
    final escaped = (entry.key as String)
        .replaceAll('~', '~0')
        .replaceAll('/', '~1');
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'UNKNOWN_NODE_ID',
        'error',
        'Unknown external dependency owner ${entry.value}.',
        '/external_dependencies/owners/$escaped',
      ),
    );
  }
}

void _validateUniqueIds(Map<Object?, Object?> policy) {
  final architectureIds = <String>{};
  for (final kind in ['projects', 'nodes', 'subsystems']) {
    final ids = kind == 'projects' ? <String>{} : architectureIds;
    final values = (policy[kind] as List<Object?>)
        .cast<Map<Object?, Object?>>();
    for (var i = 0; i < values.length; i++) {
      if (!ids.add(values[i]['id'] as String)) {
        throw PolicyAdmissionError(
          PolicyDiagnostic(
            kind == 'nodes'
                ? 'DUPLICATE_NODE_ID'
                : kind == 'projects'
                ? 'DUPLICATE_PROJECT_ID'
                : 'DUPLICATE_ARCHITECTURE_ID',
            'error',
            'Duplicate ID ${values[i]['id']}.',
            '/$kind/$i/id',
          ),
        );
      }
    }
  }
}

List<PlanProject> _policyProjects(List<Object?> definitions) {
  final projects = <PlanProject>[];
  for (var i = 0; i < definitions.length; i++) {
    final definition = definitions[i] as Map<Object?, Object?>;
    projects.add(
      PlanProject(
        definition['id'] as String,
        definition['adapter'] as String,
        _policyPaths(
          definition['package_roots'] as List<Object?>,
          '/projects/$i/package_roots',
          directory: true,
        ),
        i,
      ),
    );
  }
  return projects..sort((a, b) => a.id.compareTo(b.id));
}

// Validate public file intent and normalize ownership before collecting references.
// Node construction normalizes exact public paths before existence probes.
({List<String> minimal, List<OriginalOwnsOccurrence> original}) _nodeOwnership(
  Map<Object?, Object?> definition,
  int index, {
  required bool preserveOriginal,
}) {
  _validatePublicFileIntent(definition, index);
  final original = <OriginalOwnsOccurrence>[];
  final normalized = <String>[];
  final values = definition['owns'] as List<Object?>;
  for (final (position, value) in values.indexed) {
    final pointer = '/nodes/$index/owns/$position';
    final path = _policyPath(value as String, pointer);
    normalized.add(path);
    if (preserveOriginal) original.add(OriginalOwnsOccurrence(path, pointer));
  }
  final sorted = _strings(normalized);
  // Root covers even valid '..foo/' paths which sort before './'. Otherwise a
  // kept directory subsumes one contiguous sorted run; exact files never do.
  if (sorted.contains('./')) return (minimal: ['./'], original: original);
  final minimal = <String>[];
  String? directory;
  for (final path in sorted) {
    if (directory != null && path.startsWith(directory)) continue;
    minimal.add(path);
    directory = path.endsWith('/') ? path : null;
  }
  return (minimal: minimal, original: original);
}

void _validatePublicFileIntent(Map<Object?, Object?> definition, int index) {
  if (definition['public'] == 'all') return;
  final publicEntries = definition['public'] as List<Object?>;
  for (var j = 0; j < publicEntries.length; j++) {
    final raw = (publicEntries[j] as String).replaceAll('\\', '/');
    if (raw.endsWith('/') || {'.', '..'}.contains(raw.split('/').last)) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'PUBLIC_PATH_NOT_FILE',
          'error',
          'Public entries must be exact files.',
          '/nodes/$index/public/$j',
        ),
      );
    }
  }
}

({String value, bool remote}) _contractReference(String raw, String pointer) {
  final uri = Uri.tryParse(raw);
  final remote =
      uri != null &&
      {'http', 'https'}.contains(uri.scheme) &&
      uri.host.isNotEmpty;
  return (value: remote ? raw : _policyPath(raw, pointer), remote: remote);
}

// Resolve optional routes during the existing node admission, avoiding a second scan.
// ignore: number-of-parameters
PlanNode _policyNode(
  Map<Object?, Object?> definition,
  int index,
  ({List<String> minimal, List<OriginalOwnsOccurrence> original}) owns,
  Set<String> contracts,
  Map<String, StructuralRoute> routes,
) => PlanNode(
  definition['id'] as String,
  definition['responsibility'] as String,
  owns.minimal,
  definition['public'] == 'all'
      ? null
      : _policyPaths(
          definition['public'] as List<Object?>,
          '/nodes/$index/public',
          file: true,
        ),
  _strings(
    (definition['allows'] as List<Object?>)
        .where((allowed) => allowed != definition['id'])
        .toList(),
  ),
  _strings(contracts.toList()),
  index,
  definition['parent'] as String?,
  _nodeRoutes(definition, index, routes),
  owns.original,
);

void _validateHierarchy(
  List<PlanNode> nodes,
  List<PlanSubsystem> subsystems,
  List<PlanLayer>? rootLayers,
  List<Object?> definitions,
) {
  final forestError = validateForest(nodes, subsystems);
  if (forestError != null) throw PolicyAdmissionError(forestError);
  final layerError = validateLayers(nodes, subsystems, rootLayers);
  if (layerError != null) throw PolicyAdmissionError(layerError);
  final grantError = validateLayerGrants(
    nodes,
    subsystems,
    rootLayers,
    (node) => _declaredAllows(node, definitions),
  );
  if (grantError != null) throw PolicyAdmissionError(grantError);
}

// Construct the private ownership view only after reference validation, then
// expose it to the loader only after overlap and public ownership validation.
// The full admission transaction binds references, forest and ownership to the
// same immutable Plan before publication, including its nonlocal rule index.
// Carry the already-admitted occupancy index rather than rebuild its selection
// or hide the distinct admission inputs in a parameter-only holder.
// ignore: halstead-volume, number-of-parameters, source-lines-of-code
Plan _validatedPlan(
  ProjectFormat format,
  Map<Object?, Object?> policy,
  Map<String, PlanProject> projects,
  List<PlanNode> nodes,
  Map<String, Map<String, PackageDependencyBinding>> bindings,
  Map<String, String> occupiedNodes,
  Map<String, StructuralRoute> routes,
  Map<String, StructuralPathTemplate> templates,
) {
  final definitions = policy['nodes'] as List<Object?>;
  _validateAllows(nodes, definitions);
  final subsystems = _policySubsystems(policy);
  final rootLayers = _policyLayers(policy);
  _validateHierarchy(nodes, subsystems, rootLayers, definitions);
  nodes.sort((a, b) => a.id.compareTo(b.id));
  final scope = _policyPaths(policy['scope'] as List<Object?>, '/scope');
  final exclude = _policyPaths(policy['exclude'] as List<Object?>, '/exclude');
  _resolveBindingRoles(bindings, nodes, scope, exclude, format);
  _validatePathReferences(bindings, projects);
  final placements = _declarationPlacements(policy, bindings, projects, format);
  final discovery = _discoveryProfiles(
    policy,
    projects,
    bindings,
    nodes,
    routes,
    templates,
  );
  final selectedBindings =
      <PackageDiscoveryProfile, Map<String, PackageDependencyBinding>>{};
  final structure = policy['structure'] as Map<Object?, Object?>?;
  final plan = Plan.validated(
    projects.values.toList(),
    scope,
    exclude,
    nodes,
    format: format,
    intraModuleFileCycles: policy['intra_module_file_cycles'] as bool? ?? false,
    forbiddenDependencies: _directDependencyRules(policy, nodes, subsystems),
    forbiddenReachability: _reachabilityRules(policy, nodes, subsystems),
    excludeDirectoryBasenames: _excludedDirectoryBasenames(policy, ''),
    structure: StructuralConfiguration(
      strictLibraries: structure?['strict_libraries'] == true,
      forbidSelfDependencies: structure?['forbid_self_dependencies'] == true,
      requiredDependencies: _requiredEdges(structure),
      dependencyRoots: _dependencyRoots(structure),
      occupiedNodes: occupiedNodes,
      occupiedOwns: _occupiedNodes(policy, 'owns').keys,
      routes: routes,
      discovery: discovery,
      requiredFiles: _requiredFiles(
        policy,
        projects,
        bindings,
        nodes,
        discovery,
        selectedBindings,
        templates,
      ),
      forbiddenPaths: _forbiddenPaths(
        policy,
        nodes,
        discovery,
        routes,
        selectedBindings,
      ),
    ),
    packageBindings: bindings,
    externalRules: _externalRules(policy),
    externalOwners: _externalOwners(policy),
    declarationPlacements: placements,
    rootLayers: rootLayers,
    subsystems: subsystems..sort((a, b) => a.id.compareTo(b.id)),
  );
  _validateOwnership(nodes, definitions);
  _validatePublic(plan, definitions);
  return plan;
}

// Staging values are unpublished. Resolve each role once, preserving the same
// frozen native rule maps, before constructing the single immutable Plan.
// Captured MAIN vocabulary participates in the same lexical, explicit and required manifest-role admission.
// ignore: number-of-parameters
void _resolveBindingRoles(
  Map<String, Map<String, PackageDependencyBinding>> projects,
  List<PlanNode> nodes,
  List<String> scope,
  List<String> exclude,
  ProjectFormat format,
) {
  final ids = {for (final node in nodes) node.id};
  late final paths = PlanPathIndex(scope, exclude, nodes);
  for (final bindings in projects.values) {
    for (final entry in bindings.entries) {
      final binding = entry.value;
      _validateRequiredDeclarations(binding);
      final prefix = binding.root == './' ? '' : binding.root;
      final lexical = paths
          .classify('$prefix${format.mainManifestBasename}')
          .ownerId;
      final role = _bindingRole(binding, ids, lexical);
      bindings[entry.key] = binding.withOwner(
        role,
        requiresRole: binding.collections.values.any(
          (rules) => rules.required.isNotEmpty,
        ),
      );
    }
  }
}

void _validateRequiredDeclarations(PackageDependencyBinding binding) {
  for (final rules in binding.collections.values) {
    final conflict = conflictingRequiredDeclaration(rules);
    if (conflict == null) continue;
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'REQUIRED_DEPENDENCY_CONFLICT',
        'error',
        'Required dependency is denied by its section rules.',
        conflict,
      ),
    );
  }
}

// Explicit, lexical and required/path role admission share one precedence table.
// ignore: cyclomatic-complexity
String? _bindingRole(
  PackageDependencyBinding binding,
  Set<String> ids,
  String? lexical,
) {
  final explicit = binding.owner;
  if (explicit != null && !ids.contains(explicit)) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'UNKNOWN_NODE_ID',
        'error',
        'Manifest owner must reference a configured module.',
        '${binding.pointer}/owner',
      ),
    );
  }
  if (explicit != null && lexical != null && explicit != lexical) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'MANIFEST_OWNER_CONFLICT',
        'error',
        'Manifest owner contradicts lexical ownership.',
        '${binding.pointer}/owner',
      ),
    );
  }
  final role = explicit ?? lexical;
  if (role == null) {
    for (final rules in binding.collections.values) {
      if (rules.required.isEmpty && rules.constraints.isEmpty) continue;
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'MANIFEST_OWNER_REQUIRED',
          'error',
          'Required declarations need a resolved manifest module.',
          rules.required.isNotEmpty
              ? rules.required.values.first
              : rules.constraints.values.first.pointer,
        ),
      );
    }
  }
  return role;
}

// Cross-binding path references are resolved before the single Plan publication.
// Walk each primary collection/slot/ref directly, preserving first source pointers
// without introducing a flattened duplicate registry.
// ignore: maximum-nesting-level, cyclomatic-complexity
void _validatePathReferences(
  Map<String, Map<String, PackageDependencyBinding>> projects,
  Map<String, PlanProject> configuredProjects,
) {
  for (final bindings in projects.values) {
    for (final binding in bindings.values) {
      for (final rules in binding.collections.values) {
        for (final constraint in rules.constraints.values) {
          for (final ref in constraint.roots.entries) {
            final (project, root) = ref.key;
            final target = projects[project]?[root];
            if (target == null || target.owner == null) {
              throw PolicyAdmissionError(
                PolicyDiagnostic(
                  target == null
                      ? 'UNKNOWN_PACKAGE_BINDING'
                      : 'MANIFEST_OWNER_REQUIRED',
                  'error',
                  'Path constraints require registered roots with resolved module roles.',
                  '${ref.value}${target == null
                      ? configuredProjects.containsKey(project)
                            ? '/root'
                            : '/project'
                      : ''}',
                ),
              );
            }
          }
        }
      }
    }
  }
}

// Explicit lexical bindings never probe a manifest or select a canonical alias.
// Reference, containment and duplicate admission retain one original-order
// transaction and publish only the primary normalized map after all checks.
// Resolve closed references and required compatibility before the same publication.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
Map<String, DependencyPlacementRule> _declarationPlacements(
  Map<Object?, Object?> policy,
  Map<String, Map<String, PackageDependencyBinding>> projects,
  Map<String, PlanProject> configuredProjects,
  ProjectFormat format,
) {
  final external = policy['external_dependencies'] as Map<Object?, Object?>?;
  final definitions = external?['declarations'] as Map<Object?, Object?>?;
  final result = <String, DependencyPlacementRule>{};

  for (final entry in definitions?.entries ?? <MapEntry<Object?, Object?>>[]) {
    final key = entry.key as String;
    final pointer =
        '/external_dependencies/declarations/${key.replaceAll('~', '~0').replaceAll('/', '~1')}';
    final references = <(String, String), String>{};
    for (final (index, value) in (entry.value as List<Object?>).indexed) {
      final reference = value as Map<Object?, Object?>;
      final project = reference['project'] as String;
      final root = _policyPath(
        reference['root'] as String,
        '$pointer/$index/root',
        directory: true,
      );
      final binding = projects[project]?[root];
      if (binding == null || binding.owner == null) {
        throw PolicyAdmissionError(
          PolicyDiagnostic(
            binding == null
                ? 'UNKNOWN_PACKAGE_BINDING'
                : 'MANIFEST_OWNER_REQUIRED',
            'error',
            'Placement references need a registered binding with a resolved manifest module.',
            '$pointer/$index${binding == null
                ? configuredProjects.containsKey(project)
                      ? '/root'
                      : '/project'
                : ''}',
          ),
        );
      }
      references.putIfAbsent((project, root), () => '$pointer/$index');
      projects[project]![root] = binding.withOwner(
        binding.owner,
        requiresRole: true,
      );
    }
    result[key] = DependencyPlacementRule(pointer, references);
  }
  for (final project in projects.entries) {
    for (final binding in project.value.values) {
      for (final rules in binding.collections.values) {
        for (final required in rules.required.entries) {
          final placement = result[format.packageKey(required.key)];
          if (placement == null ||
              placement.bindings.containsKey((project.key, binding.root))) {
            continue;
          }
          throw PolicyAdmissionError(
            PolicyDiagnostic(
              'REQUIRED_DEPENDENCY_CONFLICT',
              'error',
              'Required dependency is forbidden at its binding.',
              required.value,
            ),
          );
        }
      }
    }
  }
  return result;
}

// Explicit lexical binding admission stays in one original-order transaction.
// ignore: source-lines-of-code, halstead-volume
Map<String, Map<String, PackageDependencyBinding>> _packageBindings(
  Map<Object?, Object?> policy,
  Map<String, PlanProject> projects,
  ProjectFormat format,
) {
  final external = policy['external_dependencies'] as Map<Object?, Object?>?;
  final definitions = external?['packages'] as List<Object?>? ?? const [];
  final result = <String, Map<String, PackageDependencyBinding>>{};
  for (var i = 0; i < definitions.length; i++) {
    final definition = definitions[i] as Map<Object?, Object?>;
    final pointer = '/external_dependencies/packages/$i';
    final id = definition['project'] as String;
    final project = projects[id];
    if (project == null || project.adapter != format.adapterId) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'UNKNOWN_PROJECT_ID',
          'error',
          'Expected a configured ${format.adapterLabel} project.',
          '$pointer/project',
        ),
      );
    }
    final String root;
    try {
      root = normalizeRepositoryPath(
        definition['root'] as String,
        directory: true,
      );
    } on FormatException catch (error, stack) {
      Error.throwWithStackTrace(
        PolicyAdmissionError(
          PolicyDiagnostic(
            'POLICY_PATH_INVALID',
            'error',
            error.message,
            '$pointer/root',
          ),
        ),
        stack,
      );
    }
    if (!project.packageRoots.any(
      (parent) => repositoryPathMatches(parent, root),
    )) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'PACKAGE_ROOT_OUTSIDE_PROJECT',
          'error',
          'Package root must be within its configured project.',
          '$pointer/root',
        ),
      );
    }
    final bindings = result.putIfAbsent(id, () => {});
    if (bindings.containsKey(root)) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'DUPLICATE_PACKAGE_BINDING',
          'error',
          'Duplicate normalized project/package binding.',
          '$pointer/root',
        ),
      );
    }
    bindings[root] = PackageDependencyBinding(
      root,
      pointer,
      decodeDeclarationRules(definition, pointer, format),
      owner: definition['owner'] as String?,
    );
  }
  return result;
}

Map<String, DependencyOwner> _externalOwners(Map<Object?, Object?> policy) {
  final external = policy['external_dependencies'] as Map<Object?, Object?>?;
  final owners = external?['owners'] as Map<Object?, Object?>?;
  return {
    for (final entry in owners?.entries ?? <MapEntry<Object?, Object?>>[])
      entry.key as String: (
        moduleId: entry.value as String,
        pointer: '/external_dependencies/owners/${entry.key}',
      ),
  };
}

Map<String, DependencyUseRules> _externalRules(Map<Object?, Object?> policy) {
  final external = policy['external_dependencies'] as Map<Object?, Object?>?;
  final modules = external?['modules'] as Map<Object?, Object?>?;
  return {
    for (final entry in modules?.entries ?? <MapEntry<Object?, Object?>>[])
      entry.key as String: _moduleRules(
        entry.key as String,
        entry.value as Map<Object?, Object?>,
      ),
  };
}

// Compose one primary immutable module generation, retaining both original roles
// without a second synchronized index or permission logic in the loader.
// ignore: halstead-volume
DependencyUseRules _moduleRules(String module, Map<Object?, Object?> rule) {
  final escaped = module.replaceAll('~', '~0').replaceAll('/', '~1');
  final pointer = '/external_dependencies/modules/$escaped';
  final entries = rule['entrypoints'] as Map<Object?, Object?>? ?? const {};
  return DependencyUseRules(
    allow: (rule['allow'] as List<Object?>?)?.cast<String>(),
    deny: (rule['deny'] as List<Object?>? ?? const []).cast<String>(),
    pointer: pointer,
    entrypoints: {
      for (final entry in entries.entries)
        entry.key as String: DependencyEntryRules(
          targets: _entryRole(
            entry.value as Map<Object?, Object?>,
            'targets',
            '$pointer/entrypoints/${entry.key}',
          ),
          specifiers: _entryRole(
            entry.value as Map<Object?, Object?>,
            'specifiers',
            '$pointer/entrypoints/${entry.key}',
          ),
        ),
    },
  );
}

DependencyNameRules? _entryRole(
  Map<Object?, Object?> entry,
  String role,
  String pointer,
) {
  final value = entry[role] as Map<Object?, Object?>?;
  if (value == null) return null;
  List<String> values(Object? list) => [
    for (final value in (list as List<Object?>? ?? const []).cast<String>())
      role == 'targets' ? normalizeRepositoryPath(value, file: true) : value,
  ];
  return DependencyNameRules(
    pointer: '$pointer/$role',
    allow: value.containsKey('allow') ? values(value['allow']) : null,
    deny: values(value['deny']),
  );
}

void _validateAllows(List<PlanNode> nodes, List<Object?> definitions) {
  final ids = nodes.map((node) => node.id).toSet();
  for (final node in nodes) {
    final declared = _declaredAllows(node, definitions);
    for (var j = 0; j < declared.length; j++) {
      if (!ids.contains(declared[j])) {
        throw PolicyAdmissionError(
          PolicyDiagnostic(
            'UNKNOWN_NODE_ID',
            'error',
            'Unknown permission target ${declared[j]}.',
            '/nodes/${node.policyIndex}/allows/$j',
          ),
        );
      }
    }
  }
}

List<String> _declaredAllows(PlanNode node, List<Object?> definitions) =>
    ((definitions[node.policyIndex] as Map<Object?, Object?>)['allows']
            as List<Object?>)
        .cast<String>();

void _validateOwnership(List<PlanNode> nodes, List<Object?> definitions) {
  // Original policy indexes are in [0, nodes.length); this absence value cannot
  // win a strictly-earlier probe. The index lives only through this validation.
  final claims = _OwnershipClaims(nodes.length);
  for (final node in nodes) {
    for (final path in node.owns) {
      claims.add(path, node.policyIndex, repositoryPathKind(path));
    }
  }
  for (final node in nodes) {
    final entries =
        (definitions[node.policyIndex] as Map<Object?, Object?>)['owns']
            as List<Object?>;
    for (var j = 0; j < entries.length; j++) {
      final candidate = normalizeRepositoryPath(entries[j] as String);
      if (claims.intersects(candidate, node.policyIndex)) {
        throw PolicyAdmissionError(
          PolicyDiagnostic(
            'OWNERSHIP_OVERLAP',
            'error',
            'Ownership overlaps another node.',
            '/nodes/${node.policyIndex}/owns/$j',
          ),
        );
      }
    }
  }
}

// Each edge borrows a range in an existing canonical claim. Only terminals and
// true divergences allocate nodes; repeated claims allocate no additional edge.
class _OwnershipEdge {
  final String claim;
  int start;
  final int end;
  int terminalMinimum;
  int subtreeMinimum;
  RepositoryPathKind? terminalKind;
  _OwnershipEdge? _firstChild;
  Map<int, _OwnershipEdge>? _otherChildren;

  _OwnershipEdge(this.claim, this.start, this.end, int absent)
    : terminalMinimum = absent,
      subtreeMinimum = absent;

  // Compare the borrowed UTF-16 range without copying or mutating either path.
  int matchLength(String candidate, int position) {
    var matched = 0;
    while (start + matched < end &&
        position + matched < candidate.length &&
        claim.codeUnitAt(start + matched) ==
            candidate.codeUnitAt(position + matched)) {
      matched++;
    }
    return matched;
  }

  _OwnershipEdge? child(int head) {
    final first = _firstChild;
    return first != null && first.claim.codeUnitAt(first.start) == head
        ? first
        : _otherChildren?[head];
  }

  void putChild(int head, _OwnershipEdge edge) {
    final first = _firstChild;
    if (first == null || first.claim.codeUnitAt(first.start) == head) {
      _firstChild = edge;
    } else {
      (_otherChildren ??= <int, _OwnershipEdge>{})[head] = edge;
    }
  }
}

// Ordinal summaries answer overlap without visiting descendants or module pairs.
// Root claims are separate: './' is universal, not a literal radix prefix.
class _OwnershipClaims {
  final int absent;
  final _OwnershipEdge root;
  int rootMinimum;

  _OwnershipClaims(this.absent)
    : root = _OwnershipEdge('', 0, 0, absent),
      rootMinimum = absent;

  // Shared edge comparison advances one monotone UTF-16 walk without copies.
  // Splitting and ordinal summary updates remain together in this mutation.
  // ignore: halstead-volume
  void add(String claim, int index, RepositoryPathKind kind) {
    root.subtreeMinimum = _earlier(root.subtreeMinimum, index);
    if (kind == RepositoryPathKind.root) {
      rootMinimum = _earlier(rootMinimum, index);
      return;
    }
    var node = root;
    var position = 0;
    while (position < claim.length) {
      final head = claim.codeUnitAt(position);
      final edge = node.child(head);
      if (edge == null) {
        node.putChild(head, _terminal(claim, position, index, kind));
        return;
      }
      final matched = edge.matchLength(claim, position);
      final cursor = edge.start + matched;
      position += matched;
      if (cursor != edge.end) {
        final split = _OwnershipEdge(edge.claim, edge.start, cursor, absent)
          ..subtreeMinimum = _earlier(edge.subtreeMinimum, index);
        node.putChild(head, split);
        edge.start = cursor;
        split.putChild(edge.claim.codeUnitAt(cursor), edge);
        if (position == claim.length) {
          split.terminalMinimum = index;
          split.terminalKind = kind;
        } else {
          split.putChild(
            claim.codeUnitAt(position),
            _terminal(claim, position, index, kind),
          );
        }
        return;
      }
      edge.subtreeMinimum = _earlier(edge.subtreeMinimum, index);
      node = edge;
    }
    node.terminalMinimum = _earlier(node.terminalMinimum, index);
    node.terminalKind = kind;
  }

  _OwnershipEdge _terminal(
    String claim,
    int start,
    int index,
    RepositoryPathKind kind,
  ) => _OwnershipEdge(claim, start, claim.length, absent)
    ..terminalMinimum = index
    ..subtreeMinimum = index
    ..terminalKind = kind;

  // Shared edge comparison leaves summaries untouched. This query retains
  // earlier-index admission and distinct exact versus directory endpoints.
  // ignore: cyclomatic-complexity
  bool intersects(String candidate, int index) {
    if (rootMinimum < index) return true;
    final kind = repositoryPathKind(candidate);
    if (kind == RepositoryPathKind.root) return root.subtreeMinimum < index;
    var node = root;
    var position = 0;
    while (position < candidate.length) {
      final edge = node.child(candidate.codeUnitAt(position));
      if (edge == null) return false;
      final matched = edge.matchLength(candidate, position);
      final cursor = edge.start + matched;
      position += matched;
      if (position == candidate.length) {
        return kind == RepositoryPathKind.directory
            ? edge.subtreeMinimum < index
            : cursor == edge.end && edge.terminalMinimum < index;
      }
      if (cursor != edge.end) return false;
      if (edge.terminalKind == RepositoryPathKind.directory &&
          edge.terminalMinimum < index) {
        return true;
      }
      node = edge;
    }
    return false;
  }
}

int _earlier(int left, int right) => left < right ? left : right;

Map<String, String> _dependencyRoots(Map<Object?, Object?>? structure) {
  final roots =
      structure?['dependency_roots'] as Map<Object?, Object?>? ?? const {};
  return {
    for (final entry in roots.entries)
      entry.key as String: _policyPath(
        entry.value as String,
        '/structure/dependency_roots/${entry.key}',
        file: true,
      ),
  };
}

List<RequiredEdge> _requiredEdges(Map<Object?, Object?>? structure) {
  final rows =
      structure?['required_dependencies'] as List<Object?>? ?? const [];
  return [
    for (final (i, row) in rows.cast<Map<Object?, Object?>>().indexed)
      (
        from: _policyPath(
          row['from'] as String,
          '/structure/required_dependencies/$i/from',
          file: true,
        ),
        to: _policyPath(
          row['to'] as String,
          '/structure/required_dependencies/$i/to',
          file: true,
        ),
      ),
  ];
}

void _validatePublic(Plan plan, List<Object?> definitions) {
  for (final node in plan.nodes) {
    if (node.public == 'all') continue;
    final entries =
        (definitions[node.policyIndex] as Map<Object?, Object?>)['public']
            as List<Object?>;
    for (var j = 0; j < entries.length; j++) {
      final owner = plan.owner(entries[j] as String);
      final code = owner.ownership == 'excluded'
          ? 'PUBLIC_PATH_EXCLUDED'
          : owner.ownership == 'outside_scope'
          ? 'PUBLIC_PATH_OUTSIDE_SCOPE'
          : owner.ownerId != node.id
          ? 'PUBLIC_PATH_NOT_OWNED'
          : null;
      if (code != null) {
        throw PolicyAdmissionError(
          PolicyDiagnostic(
            code,
            'error',
            'Public file must be owned by this node within scope and outside exclusions.',
            '/nodes/${node.policyIndex}/public/$j',
          ),
        );
      }
    }
  }
}

class PolicyAdmissionError implements Exception {
  final PolicyDiagnostic diagnostic;
  final List<PolicyDiagnostic> related;
  const PolicyAdmissionError(this.diagnostic, [this.related = const []]);
}

List<String> _policyPaths(
  List<Object?> values,
  String pointer, {
  bool file = false,
  bool directory = false,
}) => {
  for (var i = 0; i < values.length; i++)
    _policyPath(
      values[i] as String,
      '$pointer/$i',
      file: file,
      directory: directory,
    ),
}.toList()..sort(comparePlanText);

Iterable<String> _excludedDirectoryBasenames(
  Map<Object?, Object?> definition,
  String pointer,
) sync* {
  const key = 'exclude_directory_basenames';
  final names = definition[key] as List<Object?>? ?? const [];
  for (final (index, value) in names.indexed) {
    final name = value as String;
    final location = '$pointer/$key/$index';
    if (_policyPath(name, location, file: true) != name) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'POLICY_PATH_INVALID',
          'error',
          'Expected a directory basename in its exact portable spelling.',
          location,
        ),
      );
    }
    yield name;
  }
}

String _policyPath(
  String raw,
  String pointer, {
  bool file = false,
  bool directory = false,
}) {
  try {
    return normalizeRepositoryPath(raw, file: file, directory: directory);
  } on FormatException catch (error, stack) {
    Error.throwWithStackTrace(
      PolicyAdmissionError(
        PolicyDiagnostic(
          'POLICY_PATH_INVALID',
          'error',
          error.message,
          pointer,
        ),
      ),
      stack,
    );
  }
}

List<String> _strings(List<Object?> values) =>
    (values.cast<String>().toSet().toList()..sort(comparePlanText));

List<PlanSubsystem> _policySubsystems(Map<Object?, Object?> policy) => [
  for (final (i, value) in (policy['subsystems'] as List<Object?>).indexed)
    PlanSubsystem(
      (value as Map<Object?, Object?>)['id'] as String,
      value['responsibility'] as String,
      value['parent'] as String?,
      i,
      _policyLayers(value),
    ),
];

List<PlanLayer>? _policyLayers(Map<Object?, Object?> container) =>
    (container['layers'] as List<Object?>?)?.map((raw) {
      final group = raw as Map<Object?, Object?>;
      return PlanLayer(
        group['id'] as String,
        (group['members'] as List<Object?>).cast<String>(),
      );
    }).toList();

List<Object?> _occupancySelection(Map<Object?, Object?> policy, String field) {
  final structure = policy['structure'] as Map<Object?, Object?>?;
  final occupancy = structure?['occupancy'] as Map<Object?, Object?>?;
  return occupancy?[field] as List<Object?>? ?? const [];
}

Map<String, String> _occupiedNodes(
  Map<Object?, Object?> policy, [
  String field = 'nodes',
]) {
  final selection = _occupancySelection(policy, field);
  if (selection.isEmpty) return const {};
  final ids = (policy['nodes'] as List<Object?>)
      .cast<Map<Object?, Object?>>()
      .map((node) => node['id'])
      .toSet();
  final result = <String, String>{};
  for (final (index, value) in selection.indexed) {
    final id = value as String;
    final pointer = '/structure/occupancy/$field/$index';
    if (!ids.contains(id)) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'UNKNOWN_NODE_ID',
          'error',
          'Unknown occupancy node $id.',
          pointer,
        ),
      );
    }
    result.putIfAbsent(id, () => pointer);
  }
  return result;
}

// Resolve finite references after native binding roles have their final values.
// The resulting profiles retain those primary objects, never a second registry.
// Original pointer precedence and final binding references form one admission.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, number-of-parameters
Map<String, PackageDiscoveryProfile> _discoveryProfiles(
  Map<Object?, Object?> policy,
  Map<String, PlanProject> projects,
  Map<String, Map<String, PackageDependencyBinding>> bindings,
  List<PlanNode> nodes,
  Map<String, StructuralRoute> routes,
  Map<String, StructuralPathTemplate> templates,
) {
  final structure = policy['structure'] as Map<Object?, Object?>?;
  final definitions = structure?['discovery'] as Map<Object?, Object?>?;
  final profiles = <String, PackageDiscoveryProfile>{};
  // Derive owner admission once, only when a selected obligation needs it.
  Map<String, PlanNode>? owners;
  PlanNode? owner(String id) =>
      (owners ??= {for (final node in nodes) node.id: node})[id];
  for (final entry in definitions?.entries ?? <MapEntry<Object?, Object?>>[]) {
    final id = entry.key as String;
    final pointer = '/structure/discovery/$id';
    final definition = entry.value as Map<Object?, Object?>;
    final project = projects[definition['project']];
    if (project == null) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'UNKNOWN_PROJECT_ID',
          'error',
          'Unknown discovery project.',
          '$pointer/project',
        ),
      );
    }
    final selected = <String, PackageDependencyBinding>{};
    for (final (index, raw)
        in (definition['bindings'] as List<Object?>).indexed) {
      final location = '$pointer/bindings/$index';
      final root = _policyPath(raw as String, location, directory: true);
      final binding = bindings[project.id]?[root];
      if (binding == null) {
        throw PolicyAdmissionError(
          PolicyDiagnostic(
            'UNKNOWN_PACKAGE_BINDING',
            'error',
            'Unknown discovery binding.',
            location,
          ),
        );
      }
      selected.putIfAbsent(root, () => binding);
    }
    final scope = _policyPaths(
      definition['scope'] as List<Object?>,
      '$pointer/scope',
    );
    for (final (index, raw) in (definition['scope'] as List<Object?>).indexed) {
      if (repositoryPathKind(
            _policyPath(raw as String, '$pointer/scope/$index'),
          ) ==
          RepositoryPathKind.exact) {
        throw PolicyAdmissionError(
          PolicyDiagnostic(
            'POLICY_PATH_INVALID',
            'error',
            'Discovery scope must select directory prefixes.',
            '$pointer/scope/$index',
          ),
        );
      }
    }
    final roots = <String, String>{};
    for (final (index, raw)
        in (definition['source_roots'] as List<Object?>).indexed) {
      final location = '$pointer/source_roots/$index';
      roots.putIfAbsent(
        _policyPath(raw as String, location, directory: true),
        () => location,
      );
    }
    final forbidden = <String, String>{};
    for (final (index, name)
        in (definition['forbidden_names'] as List<Object?>? ?? const [])
            .indexed) {
      forbidden.putIfAbsent(
        name as String,
        () => '$pointer/forbidden_names/$index',
      );
    }
    profiles[id] = PackageDiscoveryProfile(
      pointer,
      project,
      selected.values,
      scope,
      _policyPaths(definition['exclude'] as List<Object?>, '$pointer/exclude'),
      roots,
      excludeDirectoryBasenames: _excludedDirectoryBasenames(
        definition,
        pointer,
      ),
      membership: _membershipSelection(
        definition['membership'] as Map<Object?, Object?>?,
        '$pointer/membership',
        selected,
        roots,
        owner,
        routes,
        templates,
      ),
      nameFormat: _nameFormat(
        definition['name_format'] as Map<Object?, Object?>?,
      ),
      forbiddenNames: forbidden,
    );
  }
  _validatePlacementCollisions(profiles.values);
  _validateOwnerLeaves(profiles.values);
  return profiles;
}

FiniteNameFormat? _nameFormat(Map<Object?, Object?>? definition) {
  if (definition == null) return null;
  NameCharacterSet characters(Map<Object?, Object?> value, String key) =>
      NameCharacterSet((value[key] as List<Object?>).cast<String>());
  final segments = definition['segments'] as Map<Object?, Object?>?;
  return FiniteNameFormat(
    characters(definition, 'first'),
    characters(definition, 'rest'),
    segments: segments == null
        ? null
        : (
            separator: segments['separator'] as String,
            first: characters(segments, 'first'),
            rest: characters(segments, 'rest'),
          ),
  );
}

// Admission resolves every reference before any acquisition or Plan publication.
// These inputs are distinct existing authorities, not a second profile registry.
// ignore: number-of-parameters, halstead-volume, source-lines-of-code
PackageMembershipSelection? _membershipSelection(
  Map<Object?, Object?>? definition,
  String pointer,
  Map<String, PackageDependencyBinding> bindings,
  Map<String, String> roots,
  PlanNode? Function(String) owner,
  Map<String, StructuralRoute> routes,
  Map<String, StructuralPathTemplate> templates,
) {
  if (definition == null) return null;
  final nonRole = <PackageDependencyBinding>{};
  for (final (index, raw)
      in (definition['non_role'] as List<Object?>? ?? const []).indexed) {
    nonRole.add(_membershipBinding(raw, '$pointer/non_role/$index', bindings));
  }
  final singular = definition['singular'] as bool? ?? false;
  if (nonRole.isNotEmpty && !singular) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'POLICY_SCHEMA_INVALID',
        'error',
        'non_role requires singular attribution.',
        '$pointer/non_role',
      ),
    );
  }
  final selectedRoots = _membershipRoots(definition, pointer, roots);
  return PackageMembershipSelection(
    pointer,
    scope: definition.containsKey('scope')
        ? _policyPaths(definition['scope'] as List<Object?>, '$pointer/scope')
        : null,
    exclude: _policyPaths(
      definition['exclude'] as List<Object?>? ?? const [],
      '$pointer/exclude',
    ),
    sourceRoots: selectedRoots,
    containsOwners: _containsOwners(
      definition,
      pointer,
      bindings,
      (id) => owner(id) != null,
    ),
    declarationPresence: _declarationPresence(
      definition,
      pointer,
      bindings,
      (id) => owner(id) != null,
    ),
    placements: _filePlacementGroups(
      definition,
      pointer,
      bindings,
      selectedRoots,
      owner,
      routes,
      templates,
    ),
    singular: singular,
    nonRole: nonRole,
  );
}

PackageDependencyBinding _membershipBinding(
  Object? raw,
  String location,
  Map<String, PackageDependencyBinding> bindings,
) {
  final root = _policyPath(raw as String, location, directory: true);
  final selected = bindings[root];
  if (selected == null) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'UNKNOWN_PACKAGE_BINDING',
        'error',
        'Membership requires a selected binding.',
        location,
      ),
    );
  }
  return selected;
}

Set<String> _membershipRoots(
  Map<Object?, Object?> definition,
  String pointer,
  Map<String, String> roots,
) {
  final selectedRoots = <String>{};
  for (final (index, raw)
      in (definition['source_roots'] as List<Object?>? ?? roots.keys.toList())
          .indexed) {
    final location = '$pointer/source_roots/$index';
    final root = _policyPath(raw as String, location, directory: true);
    if (!roots.containsKey(root)) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'POLICY_PATH_INVALID',
          'error',
          'Membership source root is not configured by this profile.',
          location,
        ),
      );
    }
    selectedRoots.add(root);
  }
  return selectedRoots;
}

List<ContainsOwnerObligation> _containsOwners(
  Map<Object?, Object?> definition,
  String pointer,
  Map<String, PackageDependencyBinding> bindings,
  bool Function(String) hasOwner,
) {
  final contains = <ContainsOwnerObligation>[];
  for (final (index, raw)
      in (definition['contains_owners'] as List<Object?>? ?? const [])
          .indexed) {
    final location = '$pointer/contains_owners/$index';
    final value = raw as Map<Object?, Object?>;
    final selected = _membershipBinding(
      value['root'],
      '$location/root',
      bindings,
    );
    final owner = value['owner'] as String;
    if (!hasOwner(owner)) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'UNKNOWN_NODE_ID',
          'error',
          'Unknown membership owner.',
          '$location/owner',
        ),
      );
    }
    contains.add(ContainsOwnerObligation(selected, owner, location));
  }
  return contains;
}

List<DeclarationPresenceObligation> _declarationPresence(
  Map<Object?, Object?> definition,
  String pointer,
  Map<String, PackageDependencyBinding> bindings,
  bool Function(String) hasOwner,
) {
  final selected = <DeclarationPresenceObligation>[];
  for (final (index, raw)
      in (definition['declaration_presence'] as List<Object?>? ?? const [])
          .indexed) {
    final location = '$pointer/declaration_presence/$index';
    final value = raw as Map<Object?, Object?>;
    final binding = _membershipBinding(
      value['root'],
      '$location/root',
      bindings,
    );
    final owner = value['owner'] as String;
    if (!hasOwner(owner)) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'UNKNOWN_NODE_ID',
          'error',
          'Unknown membership owner.',
          '$location/owner',
        ),
      );
    }
    final names = <String, String>{};
    for (final (i, name) in (value['main_required'] as List<Object?>).indexed) {
      names.putIfAbsent(name as String, () => '$location/main_required/$i');
    }
    selected.add(DeclarationPresenceObligation(binding, owner, names));
  }
  return selected;
}

Map<String, StructuralRoute> _structuralRoutes(
  Map<Object?, Object?> policy,
  Map<String, StructuralPathTemplate> templates,
) {
  final structure = policy['structure'] as Map<Object?, Object?>?;
  final definitions = structure?['routes'] as Map<Object?, Object?>?;
  return {
    for (final entry in definitions?.entries ?? <MapEntry<Object?, Object?>>[])
      entry.key as String: _structuralRoute(
        entry.value as Map<Object?, Object?>,
        '/structure/routes/${entry.key}',
        templates,
      ),
  };
}

Never _invalidRoute(String pointer, String message) =>
    throw PolicyAdmissionError(
      PolicyDiagnostic('POLICY_SCHEMA_INVALID', 'error', message, pointer),
    );

StructuralRoute _structuralRoute(
  Map<Object?, Object?> row,
  String pointer,
  Map<String, StructuralPathTemplate> templates,
) {
  if (!row.containsKey('template')) {
    return StructuralRoute(
      pointer,
      _policyPath(row['path'] as String, '$pointer/path', directory: true),
      row['match'] as String,
    );
  }
  final template = templates[row['template']]!;
  final coordinates = _routeCoordinates(row, pointer);
  for (final token in template.tokens) {
    if (token != 'package.name' && !coordinates.containsKey(token)) {
      _invalidRoute('$pointer/template', 'Unknown template coordinate.');
    }
  }
  final leaf = _routeLeaf(row, pointer, template, coordinates);
  final shapes = _routeShapes(row, pointer, coordinates.keys.toSet());
  final tuples = _routeTuples(row, pointer, coordinates, shapes);
  return StructuralRoute(
    pointer,
    './',
    row['match'] as String,
    template: template,
    leaf: leaf,
    coordinates: coordinates,
    shapes: shapes,
    allowedTuples: tuples,
  );
}

String? _routeLeaf(
  Map<Object?, Object?> row,
  String pointer,
  StructuralPathTemplate template,
  Map<String, RouteCoordinate> coordinates,
) {
  final leaf = row['leaf'] as String?;
  if (leaf != null &&
      (!coordinates.containsKey(leaf) || !template.tokens.contains(leaf))) {
    _invalidRoute('$pointer/leaf', 'Leaf must be a rendered route coordinate.');
  }
  return leaf;
}

Map<String, RouteCoordinate> _routeCoordinates(
  Map<Object?, Object?> row,
  String pointer,
) {
  final coordinates = <String, RouteCoordinate>{};
  for (final entry in (row['coordinates'] as Map<Object?, Object?>).entries) {
    final fields = entry.value as Map<Object?, Object?>;
    coordinates[entry.key as String] = RouteCoordinate(
      _nameFormat(fields['format'] as Map<Object?, Object?>) ??
          _invalidRoute(
            '$pointer/coordinates/${entry.key}/format',
            'Missing coordinate format.',
          ),
      (fields['forbidden'] as List<Object?>).cast<String>(),
      (fields['values'] as List<Object?>?)?.cast<String>(),
    );
  }
  return coordinates;
}

// One transaction validates each complete partition before publishing the shape.
// ignore: halstead-volume
Map<String, RouteShape> _routeShapes(
  Map<Object?, Object?> row,
  String pointer,
  Set<String> coordinates,
) {
  final shapes = <String, RouteShape>{};
  for (final entry in (row['shapes'] as Map<Object?, Object?>).entries) {
    final fields = entry.value as Map<Object?, Object?>;
    final seen = <String>{};
    for (final key in ['required', 'optional', 'absent']) {
      for (final (index, raw) in (fields[key] as List<Object?>).indexed) {
        if (!coordinates.contains(raw) || !seen.add(raw as String)) {
          _invalidRoute(
            '$pointer/shapes/${entry.key}/$key/$index',
            'Shape must partition the declared coordinates.',
          );
        }
      }
    }
    if (seen.length != coordinates.length) {
      _invalidRoute(
        '$pointer/shapes/${entry.key}',
        'Shape must partition the declared coordinates.',
      );
    }
    shapes[entry.key as String] = RouteShape(
      (fields['required'] as List<Object?>).cast<String>(),
      (fields['optional'] as List<Object?>).cast<String>(),
      (fields['absent'] as List<Object?>).cast<String>(),
    );
  }
  if (shapes.isEmpty) {
    _invalidRoute('$pointer/shapes', 'A template needs a finite shape.');
  }
  return shapes;
}

List<Map<String, String>>? _routeTuples(
  Map<Object?, Object?> row,
  String pointer,
  Map<String, RouteCoordinate> coordinates,
  Map<String, RouteShape> shapes,
) {
  final tuples = (row['allowed_tuples'] as List<Object?>?)
      ?.map((raw) => (raw as Map<Object?, Object?>).cast<String, String>())
      .toList();
  if (tuples != null) {
    for (final (index, tuple) in tuples.indexed) {
      _validateCoordinateValues(
        coordinates,
        tuple,
        '$pointer/allowed_tuples/$index',
      );
      if (!shapes.values.any((shape) => _fitsShape(shape, tuple))) {
        _invalidRoute(
          '$pointer/allowed_tuples/$index',
          'Tuple must fit an admitted shape.',
        );
      }
    }
  }
  return tuples;
}

void _validateCoordinateValues(
  Map<String, RouteCoordinate> coordinates,
  Map<String, String> values,
  String pointer,
) {
  for (final entry in values.entries) {
    if (coordinates[entry.key]?.accepts(entry.value) != true) {
      _invalidRoute(
        '$pointer/${entry.key}',
        'Unknown coordinate or invalid coordinate value.',
      );
    }
  }
}

bool _fitsShape(RouteShape shape, Map<String, String> values) =>
    shape.required.every(values.containsKey) &&
    values.keys.every(
      (key) => shape.required.contains(key) || shape.optional.contains(key),
    );

// Shape, format and tuple constraints qualify the same original assignment.
// ignore: halstead-volume
Map<String, String> _placementCoordinates(
  Map<Object?, Object?> row,
  StructuralRoute route,
  String pointer,
) {
  if (route.template == null) {
    for (final key in ['shape', 'coordinates']) {
      if (row.containsKey(key)) {
        _invalidRoute(
          '$pointer/$key',
          'Literal routes do not accept coordinates.',
        );
      }
    }
    return const {};
  }
  final shape = route.shapes[row['shape']];
  if (shape == null) _invalidRoute('$pointer/shape', 'Unknown route shape.');
  final raw = row['coordinates'];
  if (raw is! Map<Object?, Object?>) {
    _invalidRoute(
      '$pointer/coordinates',
      'Template placements require coordinate values.',
    );
  }
  final values = raw.cast<String, String>();
  _validateCoordinateValues(route.coordinates, values, '$pointer/coordinates');
  _validatePlacementShape(shape, values, pointer);
  final tuples = route.allowedTuples;
  if (tuples != null &&
      !tuples.any(
        (tuple) =>
            tuple.length == values.length &&
            tuple.entries.every((entry) => values[entry.key] == entry.value),
      )) {
    _invalidRoute('$pointer/coordinates', 'Coordinate tuple is not admitted.');
  }
  return values;
}

void _validatePlacementShape(
  RouteShape shape,
  Map<String, String> values,
  String pointer,
) {
  for (final key in shape.required) {
    if (!values.containsKey(key)) {
      _invalidRoute(
        '$pointer/coordinates/$key',
        'Missing required coordinate.',
      );
    }
  }
  for (final key in values.keys) {
    if (shape.absent.contains(key)) {
      _invalidRoute(
        '$pointer/coordinates/$key',
        'Forbidden coordinate in selected shape.',
      );
    }
  }
}

List<String> _nodeRoutes(
  Map<Object?, Object?> definition,
  int index,
  Map<String, StructuralRoute> routes,
) {
  final selected = (definition['routes'] as List<Object?>? ?? const [])
      .cast<String>();
  for (final (position, id) in selected.indexed) {
    if (!routes.containsKey(id)) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'UNKNOWN_ROUTE_ID',
          'error',
          'Unknown declared route.',
          '/nodes/$index/routes/$position',
        ),
      );
    }
  }
  return selected;
}

// Distinct selected authorities remain explicit; one group resolves one original
// binding before its rows and never constructs a parallel binding registry.
// Keep shared row/exception admission beside that binding and the original
// source/node/route catalogues, without a parameter mirror or callback framework.
// ignore: number-of-parameters, source-lines-of-code, halstead-volume
List<FilePlacementGroup> _filePlacementGroups(
  Map<Object?, Object?> definition,
  String pointer,
  Map<String, PackageDependencyBinding> bindings,
  Set<String> roots,
  PlanNode? Function(String) owner,
  Map<String, StructuralRoute> routes,
  Map<String, StructuralPathTemplate> templates,
) {
  final groups = <FilePlacementGroup>[];
  final selected = <PackageDependencyBinding>{};
  for (final (index, raw)
      in (definition['placements'] as List<Object?>? ?? const []).indexed) {
    final at = '$pointer/placements/$index';
    final group = raw as Map<Object?, Object?>;
    final binding = _membershipBinding(group['root'], '$at/root', bindings);
    if (!selected.add(binding)) {
      throw PolicyAdmissionError(
        PolicyDiagnostic(
          'POLICY_SCHEMA_INVALID',
          'error',
          'One placement group is allowed per selected binding.',
          '$at/root',
        ),
      );
    }
    List<FilePlacementRule> assignments(String field) {
      final result = <FilePlacementRule>[];
      for (final (position, rawRow)
          in (group[field] as List<Object?>? ?? const []).indexed) {
        final assignment = _filePlacementRow(
          rawRow as Map<Object?, Object?>,
          '$at/$field/$position',
          roots,
          owner,
          routes,
          templates,
        );
        if (field == 'leaf_exceptions' &&
            (assignment.route.leaf == null ||
                assignment.coordinates[assignment.route.leaf] == null)) {
          _invalidRoute(
            assignment.pointer,
            'A leaf exception requires a participating route and concrete leaf.',
          );
        }
        result.add(assignment);
      }
      return result;
    }

    groups.add(
      FilePlacementGroup(
        at,
        binding,
        assignments('rows'),
        leafExceptions: assignments('leaf_exceptions'),
      ),
    );
  }
  return groups;
}

// Row admission joins node metadata, route catalogue and selected source bounds.
// These independent references must not be copied into a parameter-only mirror.
// Node, route and selected source bounds are admitted together before publishing a placement row.
// ignore: cyclomatic-complexity, halstead-volume, number-of-parameters, source-lines-of-code
FilePlacementRule _filePlacementRow(
  Map<Object?, Object?> row,
  String location,
  Set<String> roots,
  PlanNode? Function(String) owner,
  Map<String, StructuralRoute> routes,
  Map<String, StructuralPathTemplate> templates,
) {
  final node = owner(row['owner'] as String);
  if (node == null) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'UNKNOWN_NODE_ID',
        'error',
        'Unknown placement owner.',
        '$location/owner',
      ),
    );
  }
  final id = row['route'] as String;
  final route = routes[id];
  if (route == null || !node.routes.contains(id)) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'UNKNOWN_ROUTE_ID',
        'error',
        'Placement requires an owner-declared route.',
        '$location/route',
      ),
    );
  }
  final source = row['source_root'] == null
      ? null
      : _policyPath(
          row['source_root'] as String,
          '$location/source_root',
          directory: true,
        );
  if (source != null && !roots.contains(source)) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'POLICY_PATH_INVALID',
        'error',
        'Placement source root must belong to the selected membership domain.',
        '$location/source_root',
      ),
    );
  }
  final special = row['special_path'] == null
      ? null
      : _policyPath(
          row['special_path'] as String,
          '$location/special_path',
          file: true,
        );
  final values = _placementCoordinates(row, route, location);
  final specialTemplate = row['special_template'] == null
      ? null
      : templates[row['special_template']]!;
  final specialTemplatePath = _specialTemplatePath(
    specialTemplate,
    route,
    values,
    location,
  );
  return FilePlacementRule(
    location,
    node,
    route,
    source,
    special ?? specialTemplatePath,
    shape: row['shape'] as String?,
    coordinates: values,
    specialTemplate: specialTemplate,
    occupied: row['occupied'] as bool? ?? false,
  );
}

void _validatePlacementCollisions(Iterable<PackageDiscoveryProfile> profiles) {
  final assignments = <(PackageDependencyBinding, String), FilePlacementRule>{};
  final addresses =
      <(PackageDependencyBinding, String, bool, String), FilePlacementRule>{};
  final conflicts = <FilePlacementRule>{};
  for (final profile in profiles) {
    for (final group
        in profile.membership?.placements ?? <FilePlacementGroup>[]) {
      for (final row in group.rows) {
        final key = _placementAssignmentKey(row);
        _collectPlacementClaim(
          assignments,
          (group.binding, key),
          row,
          conflicts,
        );
        final address = _staticPlacementAddress(
          row,
          group.preparedAddresses[row]!,
          group.binding.root,
        );
        final addressKey = (group.binding, row.owner.id, row.special, address);
        _collectPlacementClaim(addresses, addressKey, row, conflicts);
      }
    }
  }
  if (conflicts.isNotEmpty) _placementCollision(conflicts);
}

void _collectPlacementClaim<Key>(
  Map<Key, FilePlacementRule> claims,
  Key key,
  FilePlacementRule row,
  Set<FilePlacementRule> conflicts,
) {
  final first = claims.putIfAbsent(key, () => row);
  if (identical(first, row)) return;
  conflicts
    ..add(first)
    ..add(row);
}

String _staticPlacementAddress(
  FilePlacementRule row,
  PlacementAddressResult rendering,
  String bindingRoot,
) {
  if (rendering.status == PlacementAddressStatus.invalid) {
    _invalidRoute(
      row.specialTemplate == null
          ? '${row.route.pointer}/${row.route.template == null ? 'path' : 'template'}'
          : '${row.pointer}/special_template',
      rendering.reason ?? 'Invalid portable placement address.',
    );
  }
  return rendering.value ?? row.symbolicAddress(bindingRoot);
}

Never _placementCollision(Set<FilePlacementRule> rows) =>
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'STRUCTURE_PLACEMENT_COLLISION',
        'error',
        'Placements claim the same assignment or effective address.',
        rows.first.pointer,
      ),
      [
        for (final row in rows.skip(1))
          PolicyDiagnostic(
            'STRUCTURE_PLACEMENT_COLLISION',
            'error',
            'Conflicting placement declaration.',
            row.pointer,
          ),
      ],
    );

String? _specialTemplatePath(
  StructuralPathTemplate? specialTemplate,
  StructuralRoute route,
  Map<String, String> values,
  String location,
) {
  if (specialTemplate == null) return null;
  for (final token in specialTemplate.tokens) {
    if (token != 'package.name' && !route.coordinates.containsKey(token)) {
      _invalidRoute(
        '$location/special_template',
        'Unknown special-file coordinate.',
      );
    }
  }
  if (!specialTemplate.needsName) {
    return _policyPath(
      specialTemplate.render(values, null) ?? '',
      '$location/special_template',
      file: true,
    );
  }
  return null;
}

String _placementAssignmentKey(FilePlacementRule row) {
  return jsonEncode([
    row.owner.id,
    row.route.pointer,
    row.sourceRoot,
    row.shape,
    for (final id in row.route.coordinates.keys)
      if (row.coordinates.containsKey(id)) [id, row.coordinates[id]],
    row.specialPath,
    row.specialTemplate?.components
        .map((part) => [part.prefix, part.token, part.suffix])
        .toList(),
  ]);
}

// Keys use original binding/route authorities and canonical coordinate values.
// Shape/profile labels do not distinguish otherwise identical declarations.
String _nonLeafAssignment(FilePlacementRule row) => jsonEncode([
  row.sourceRoot,
  row.route.pointer,
  for (final id in row.route.coordinates.keys)
    if (id != row.route.leaf) [id, row.coordinates[id]],
]);

class _OwnerLeafClaim {
  final String? leaf;
  final List<FilePlacementRule> rows = [];
  bool consistent = true;
  _OwnerLeafClaim(this.leaf);
  void add(FilePlacementRule row) {
    consistent = consistent && leaf == row.coordinates[row.route.leaf];
    rows.add(row);
  }
}

// All mutable indexes are construction-only and expire before Plan publication.
class _OwnerLeafGroup {
  final Map<String, _OwnerLeafClaim> owners = {};
  final Map<(String, String), List<FilePlacementRule>> exceptions = {};

  void addRow(FilePlacementRule row) {
    owners
        .putIfAbsent(
          row.owner.id,
          () => _OwnerLeafClaim(row.coordinates[row.route.leaf]),
        )
        .add(row);
  }

  void addException(FilePlacementRule exception) {
    exceptions
        .putIfAbsent((
          exception.owner.id,
          exception.coordinates[exception.route.leaf] ?? '',
        ), () => [])
        .add(exception);
  }

  Iterable<PolicyDiagnostic> validate() sync* {
    final conflicts = owners.values
        .where((claim) => !claim.consistent)
        .toList();
    if (conflicts.isNotEmpty) {
      yield* _leafDiagnostics(
        conflicts,
        'STRUCTURE_OWNER_LEAF_CONFLICT',
        'One owner must declare one consistent leaf per placement group.',
      );
    } else if (owners.length == 1) {
      yield* _singular();
    } else if (owners.length > 1) {
      yield* _shared();
    }
    for (final assignments in exceptions.values) {
      for (final exception in assignments) {
        yield PolicyDiagnostic(
          'STRUCTURE_LEAF_EXCEPTION_UNUSED',
          'error',
          'Leaf exception is not used by a consistent singular-owner group.',
          exception.pointer,
        );
      }
    }
  }

  Iterable<PolicyDiagnostic> _singular() sync* {
    final claim = owners.values.single;
    final leaf = claim.leaf;
    if (leaf == null || exceptions.remove((owners.keys.single, leaf)) != null) {
      return;
    }
    yield* _leafDiagnostics(
      [claim],
      'STRUCTURE_OWNER_LEAF_INVALID',
      'A singular owner requires no leaf or an exact leaf exception.',
    );
  }

  Iterable<PolicyDiagnostic> _shared() sync* {
    final leaves = <String?, List<_OwnerLeafClaim>>{};
    for (final claim in owners.values) {
      leaves.putIfAbsent(claim.leaf, () => []).add(claim);
    }
    for (final leaf in leaves.entries) {
      if (leaf.key != null && leaf.value.length == 1) continue;
      yield* _leafDiagnostics(
        leaf.value,
        'STRUCTURE_OWNER_LEAF_INVALID',
        'Shared owners require distinct nonempty leaves.',
      );
    }
  }
}

Iterable<PolicyDiagnostic> _leafDiagnostics(
  Iterable<_OwnerLeafClaim> claims,
  String code,
  String message,
) sync* {
  for (final claim in claims) {
    for (final row in claim.rows) {
      yield PolicyDiagnostic(code, 'error', message, row.pointer);
    }
  }
}

void _validateOwnerLeaves(Iterable<PackageDiscoveryProfile> profiles) {
  final groups = <(PackageDependencyBinding, String), _OwnerLeafGroup>{};
  for (final profile in profiles) {
    for (final group
        in profile.membership?.placements ?? <FilePlacementGroup>[]) {
      _OwnerLeafGroup selected(FilePlacementRule row) => groups.putIfAbsent((
        group.binding,
        _nonLeafAssignment(row),
      ), _OwnerLeafGroup.new);
      for (final row in group.rows) {
        if (row.route.leaf != null) selected(row).addRow(row);
      }
      for (final exception in group.leafExceptions) {
        selected(exception).addException(exception);
      }
    }
  }
  final diagnostics = [for (final group in groups.values) ...group.validate()];
  if (diagnostics.isNotEmpty) {
    throw PolicyAdmissionError(diagnostics.first, diagnostics.skip(1).toList());
  }
}

// Each used profile indexes its original binding refs once during admission.
Map<String, PackageDependencyBinding> _bindingIndex(
  Map<PackageDiscoveryProfile, Map<String, PackageDependencyBinding>>
  selectedBindings,
  PackageDiscoveryProfile profile,
) => selectedBindings.putIfAbsent(
  profile,
  () => {for (final binding in profile.bindings) binding.root: binding},
);

// Resolve original project/binding/owner refs before any native acquisition.
// Admission resolves all original refs and prepares exact addresses atomically.
// ignore: number-of-parameters, halstead-volume, cyclomatic-complexity, source-lines-of-code, maintainability-index
List<RequiredFileObligation> _requiredFiles(
  Map<Object?, Object?> policy,
  Map<String, PlanProject> projects,
  Map<String, Map<String, PackageDependencyBinding>> bindings,
  List<PlanNode> nodes,
  Map<String, PackageDiscoveryProfile> profiles,
  Map<PackageDiscoveryProfile, Map<String, PackageDependencyBinding>>
  selectedBindings,
  Map<String, StructuralPathTemplate> templates,
) {
  final structure = policy['structure'] as Map<Object?, Object?>?;
  final rows = structure?['required_files'] as List<Object?>? ?? const [];
  if (rows.isEmpty) return const [];
  final result = <RequiredFileObligation>[];
  // Admission-local sharing ends here; original rows retain only immutable refs.
  final addresses =
      <
        (PackageDependencyBinding, String?, StructuralPathTemplate?),
        PlacementAddressResult
      >{};
  final owners = {for (final node in nodes) node.id: node};
  PlanNode owner(Object? id, String at) =>
      owners[id] ??
      (throw PolicyAdmissionError(
        PolicyDiagnostic(
          'UNKNOWN_NODE_ID',
          'error',
          'Unknown required-file owner.',
          at,
        ),
      ));
  for (final (index, value) in rows.indexed) {
    final row = value as Map<Object?, Object?>;
    final at = '/structure/required_files/$index';
    final project =
        projects[row['project']] ??
        (throw PolicyAdmissionError(
          PolicyDiagnostic(
            'UNKNOWN_PROJECT_ID',
            'error',
            'Unknown required-file project.',
            '$at/project',
          ),
        ));
    final binding = _membershipBinding(
      row['root'],
      '$at/root',
      bindings[project.id] ?? const {},
    );
    final path = row['path'] == null
        ? null
        : _policyPath(row['path'] as String, '$at/path', file: true);
    final template = row['template'] == null
        ? null
        : templates[row['template']]!;
    if (template?.tokens.any((token) => token != 'package.name') ?? false) {
      _invalidRoute(
        '$at/template',
        'Exact required-file templates support only package.name.',
      );
    }
    ({PackageDiscoveryProfile profile, String owner})? condition;
    if (row['when'] is Map<Object?, Object?>) {
      final when =
          (row['when'] as Map<Object?, Object?>)['has_current_owned_source']
              as Map<Object?, Object?>;
      final conditionAt = '$at/when/has_current_owned_source';
      final profile = profiles[when['profile']];
      if (profile == null ||
          profile.membership == null ||
          profile.project != project ||
          _bindingIndex(selectedBindings, profile)[binding.root] != binding) {
        _invalidRoute(
          '$conditionAt/profile',
          'Condition requires membership of this original project and binding.',
        );
      }
      condition = (
        profile: profile,
        owner: owner(when['owner'], '$conditionAt/owner').id,
      );
    }
    final rule = RequiredFileObligation(
      at,
      project,
      binding,
      path: path,
      template: template,
      kind: row['kind'] as String? ?? 'file',
      owner: row['owner'] == null ? null : owner(row['owner'], '$at/owner'),
      inCorpus: row['in_corpus'] == true,
      public: row['public'] == true,
      condition: condition,
      preparedAddress: addresses.putIfAbsent(
        (binding, path, template),
        () => template?.needsName == true
            ? const PlacementAddressResult.pendingName()
            : renderStructuralAddress(
                binding.root,
                template == null ? path : template.render(const {}, null),
                file: true,
              ),
      ),
    );
    if (rule.preparedAddress.status == PlacementAddressStatus.invalid) {
      _invalidRoute(
        '$at/${path == null ? 'template' : 'path'}',
        rule.preparedAddress.reason ?? 'Invalid exact address.',
      );
    }
    result.add(rule);
  }
  return result;
}

// Resolve original references once; the lazy binding indexes expire at publication.
// ignore: number-of-parameters, source-lines-of-code, cyclomatic-complexity, halstead-volume, maintainability-index
List<ForbiddenPathRule> _forbiddenPaths(
  Map<Object?, Object?> policy,
  List<PlanNode> nodes,
  Map<String, PackageDiscoveryProfile> profiles,
  Map<String, StructuralRoute> routes,
  Map<PackageDiscoveryProfile, Map<String, PackageDependencyBinding>>
  selectedBindings,
) {
  final structure = policy['structure'] as Map<Object?, Object?>?;
  final rows = structure?['forbidden_paths'] as List<Object?>? ?? const [];
  if (rows.isEmpty) return const [];
  final owners = {for (final node in nodes) node.id: node};
  final placements =
      <PackageDiscoveryProfile, Map<String, FilePlacementRule>>{};
  final result = <ForbiddenPathRule>[];
  for (final (i, raw) in rows.indexed) {
    final row = raw as Map<Object?, Object?>;
    final pointer = '/structure/forbidden_paths/$i';
    final profile = profiles[row['profile']];
    if (row.containsKey('profile') && profile == null) {
      _invalidRoute('$pointer/profile', 'Unknown discovery profile.');
    }
    final lower = row['comparison'] == 'unicode_lowercase';
    String view(String text) => lower ? text.toLowerCase() : text;
    final branches = <ForbiddenPathSelection>[];
    for (final (j, value) in (row['select'] as List<Object?>).indexed) {
      final branch = value as Map<Object?, Object?>;
      final at = '$pointer/select/$j';
      final kind = branch['kind'] as String?;
      if (profile != null && kind != 'main' && profile.membership == null) {
        _invalidRoute(
          '$pointer/profile',
          'Source profile requires membership.',
        );
      }
      PlanNode? owner;
      if (branch.containsKey('owner')) {
        owner = owners[branch['owner']];
        if (owner == null) _invalidRoute('$at/owner', 'Unknown owner.');
      }
      PackageDependencyBinding? root;
      if (branch.containsKey('root')) {
        if (profile == null) {
          _invalidRoute('$at/root', 'Root requires an explicit profile.');
        }
        final index = _bindingIndex(selectedBindings, profile);
        root = _membershipBinding(branch['root'], '$at/root', index);
      }
      StructuralRoute? route;
      FilePlacementRule? placement;
      for (final key in ['package_name', 'route', 'placement']) {
        if (branch.containsKey(key) && profile == null) {
          _invalidRoute('$at/$key', 'Selector requires an explicit profile.');
        }
      }
      if (branch.containsKey('route')) {
        route = routes[branch['route']];
        if (route == null) _invalidRoute('$at/route', 'Unknown route.');
      }
      if (branch.containsKey('placement')) {
        final selectedProfile =
            profile ??
            _invalidRoute('$at/placement', 'Placement requires a profile.');
        final index = placements.putIfAbsent(
          selectedProfile,
          () => {
            for (final group
                in selectedProfile.membership?.placements ??
                    <FilePlacementGroup>[])
              for (final rule in group.rows) rule.pointer: rule,
          },
        );
        placement = index[branch['placement']];
        if (placement == null) {
          _invalidRoute('$at/placement', 'Unknown original placement row.');
        }
      }
      if ((route != null || placement != null) &&
          (kind == 'main' || profile?.membership == null)) {
        _invalidRoute(
          '$at/${route != null ? 'route' : 'placement'}',
          'Placement facts require source membership.',
        );
      }
      final path = branch['path'] as Map<Object?, Object?>?;
      String? lexical(String key) {
        final raw = path?[key];
        return raw is String ? view(raw) : null;
      }

      branches.add(
        ForbiddenPathSelection(
          kind: kind,
          owner: owner,
          root: root,
          packageName: branch['package_name'] as String?,
          route: route,
          placement: placement,
          path: path == null
              ? null
              : ForbiddenPathPredicate(
                  exact: path['exact'] == null
                      ? null
                      : view(
                          _policyPath(
                            path['exact'] as String,
                            '$at/path/exact',
                            file: true,
                          ),
                        ),
                  prefix: path['prefix'] == null
                      ? null
                      : view(
                          _policyPath(
                            path['prefix'] as String,
                            '$at/path/prefix',
                            directory: true,
                          ),
                        ),
                  immediateTokens:
                      (path['immediate_tokens'] as List<Object?>? ?? const [])
                          .cast<String>()
                          .map(view),
                  immediatePrefix: lexical('immediate_prefix'),
                  filenamePrefix: lexical('filename_prefix'),
                  basenameContains: lexical('basename_contains'),
                  suffix: lexical('suffix'),
                ),
        ),
      );
    }
    result.add(
      ForbiddenPathRule(
        pointer,
        profile,
        branches,
        lowercase: lower,
        exempt: [
          for (final (j, path)
              in (row['exempt'] as List<Object?>? ?? const []).indexed)
            view(_policyPath(path as String, '$pointer/exempt/$j', file: true)),
        ],
      ),
    );
  }
  return result;
}

// Normalize selectors and exact exceptions together before immutable rule
// publication, retaining original nested pointers and first duplicate ordinals.
// Preserve ordered selectors and original exception pointers in one rule admission.
// Local and named masks are alternatives within that atomic immutable publication.
// ignore: halstead-volume, source-lines-of-code, cyclomatic-complexity
Iterable<ReachabilityRule> _reachabilityRules(
  Map<Object?, Object?> policy,
  List<PlanNode> nodes,
  List<PlanSubsystem> subsystems,
) sync* {
  final rules =
      policy['forbidden_reachability'] as Map<Object?, Object?>? ?? const {};
  if (rules.isEmpty) return;
  late final modules = {for (final node in nodes) node.id};
  late final groups = {for (final subsystem in subsystems) subsystem.id};
  bool declared(String kind, String id) =>
      (kind == 'module' ? modules : groups).contains(id);
  for (final entry in rules.entries) {
    final id = entry.key as String;
    final pointer = '/forbidden_reachability/$id';
    final rule = entry.value as Map<Object?, Object?>;
    List<ReachabilitySelector> selectors(String role) => [
      for (final (index, value) in (rule[role] as List<Object?>).indexed)
        _reachabilitySelector(
          value as Map<Object?, Object?>,
          '$pointer/$role/$index',
          declared,
        ),
    ];
    final ignoredEdges = <(String, String), String>{};
    final ignoredNamedEdges = <(String, NamedDependencyEndpoint), String>{};
    final exceptions = rule['ignore_edges'] as List<Object?>? ?? const [];
    for (final (index, value) in exceptions.indexed) {
      final edge = value as Map<Object?, Object?>;
      final location = '$pointer/ignore_edges/$index';
      final source = _policyPath(
        edge['from'] as String,
        '$location/from',
        file: true,
      );
      final endpoint = edge['to'] as Map<Object?, Object?>;
      if (endpoint.containsKey('dependency')) {
        ignoredNamedEdges.putIfAbsent((
          source,
          (
            dependency: endpoint['dependency'] as String,
            uri: endpoint['uri'] as String,
          ),
        ), () => location);
        continue;
      }
      final target = _policyPath(
        endpoint['path'] as String,
        '$location/to/path',
        file: true,
      );
      ignoredEdges.putIfAbsent((source, target), () => location);
    }
    yield ReachabilityRule.compiled(
      id,
      pointer,
      selectors('from'),
      selectors('to'),
      ignoredEdges,
      ignoredNamedEdges,
      rule.containsKey('except_from') ? selectors('except_from') : const [],
    );
  }
}

ReachabilitySelector _reachabilitySelector(
  Map<Object?, Object?> selector,
  String pointer,
  bool Function(String, String) declared,
) {
  final kind = selector.keys.single as String;
  final value = selector[kind] as String;
  if (kind == 'path') {
    try {
      return ReachabilitySelector(
        kind,
        value.contains('*')
            ? normalizeRepositoryGlob(value)
            : _policyPath(value, '$pointer/path'),
      );
    } on FormatException catch (error, stack) {
      Error.throwWithStackTrace(
        PolicyAdmissionError(
          PolicyDiagnostic(
            'POLICY_PATH_INVALID',
            'error',
            error.message,
            '$pointer/path',
          ),
        ),
        stack,
      );
    }
  }
  if (kind != 'dependency' && !declared(kind, value)) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'POLICY_SCHEMA_INVALID',
        'error',
        'Expected a declared $kind.',
        '$pointer/$kind',
      ),
    );
  }
  return ReachabilitySelector(kind, value);
}

DirectDependencyRules _directDependencyRules(
  Map<Object?, Object?> policy,
  List<PlanNode> nodes,
  List<PlanSubsystem> subsystems,
) {
  final definitions =
      policy['forbidden_dependencies'] as Map<Object?, Object?>? ?? const {};
  if (definitions.isEmpty) return DirectDependencyRules(const []);
  final declared = (
    modules: {for (final node in nodes) node.id},
    groups: {for (final subsystem in subsystems) subsystem.id},
  );
  return DirectDependencyRules([
    for (final entry in definitions.entries)
      _directRule(
        entry.key as String,
        entry.value as Map<Object?, Object?>,
        declared,
      ),
  ]);
}

DirectDependencyRule _directRule(
  String id,
  Map<Object?, Object?> row,
  ({Set<String> modules, Set<String> groups}) declared,
) {
  final pointer = '/forbidden_dependencies/$id';
  List<DirectSelector> selectors(String role) => [
    for (final (index, value) in (row[role] as List<Object?>).indexed)
      _directSelector(
        value as Map<Object?, Object?>,
        '$pointer/$role/$index',
        declared,
      ),
  ];
  return DirectDependencyRule(id, pointer, selectors('from'), selectors('to'), [
    for (final (index, value)
        in (row['except_from'] as List<Object?>? ?? const []).indexed)
      _policyPath(
        (value as Map<Object?, Object?>)['path'] as String,
        '$pointer/except_from/$index/path',
        file: true,
      ),
  ]);
}

DirectSelector _directSelector(
  Map<Object?, Object?> row,
  String pointer,
  ({Set<String> modules, Set<String> groups}) declared,
) {
  final kind = row.keys.firstWhere((key) => key != 'target_file') as String;
  final raw = row[kind] as String;
  final value = kind == 'path' ? _policyPath(raw, '$pointer/path') : raw;
  if ((kind == 'module' && !declared.modules.contains(value)) ||
      (kind == 'subsystem' && !declared.groups.contains(value))) {
    throw PolicyAdmissionError(
      PolicyDiagnostic(
        'POLICY_SCHEMA_INVALID',
        'error',
        'Unknown $kind selector.',
        '$pointer/$kind',
      ),
    );
  }
  return (
    kind: kind,
    value: value,
    entry: row['target_file'] == null
        ? null
        : _policyPath(
            row['target_file'] as String,
            '$pointer/target_file',
            file: true,
          ),
  );
}
