import 'repository_path.dart';
import 'project_format.dart';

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

  Map<String, Object?> toJson() => {
    'id': id,
    'members': [...members]..sort(),
  };
}

/// A normalized source declaration, preserved before ownership minimization.
class OriginalOwnsOccurrence {
  final String path;
  final String pointer;
  const OriginalOwnsOccurrence(this.path, this.pointer);
}

class PlanNode {
  final String id;
  final String responsibility;
  final String? parentId;
  final List<String> owns;
  // Null denotes all owned files. An empty list exposes no files.
  final List<String>? _publicFiles;
  Object get public => _publicFiles ?? 'all';

  bool exposesOwnedFile(String path) {
    final files = _publicFiles;
    if (files == null) return true;
    for (final file in files) {
      if (file == path) return true;
    }
    return false;
  }

  final List<String> allows;
  final List<String> contracts;
  final int policyIndex;
  final List<String> routes;
  final List<OriginalOwnsOccurrence> originalOwns;
  PlanNode(
    this.id,
    this.responsibility,
    List<String> owns,
    List<String>? public,
    List<String> allows,
    List<String> contracts,
    this.policyIndex, [
    this.parentId,
    List<String> routes = const [],
    List<OriginalOwnsOccurrence> originalOwns = const [],
  ]) : routes = List.unmodifiable(routes),
       originalOwns = List.unmodifiable(originalOwns),
       owns = List.unmodifiable(owns),
       _publicFiles = public == null ? null : List.unmodifiable(public),
       allows = List.unmodifiable(allows),
       contracts = List.unmodifiable(contracts);
}

class PlanProject {
  final String id;
  final ProjectFormat format;
  String get adapter => format.adapterId;
  final List<String> packageRoots;
  final int policyIndex;
  final String? configFile;
  PlanProject(
    this.id,
    this.format,
    List<String> packageRoots,
    this.policyIndex, {
    this.configFile,
  }) : packageRoots = List.unmodifiable(packageRoots);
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
typedef RequiredEdge = ({String from, String to});

class StructuralConfiguration {
  final Map<String, String> inspectionOptions;
  final bool forbidSelfDependencies;
  final List<RequiredEdge> requiredDependencies;
  final Map<String, String> dependencyRoots;
  bool get needsDependencyGraph =>
      requiredDependencies.isNotEmpty || dependencyRoots.isNotEmpty;

  final Map<String, String> occupiedNodes;
  final Set<String> occupiedOwns;
  final Map<String, PackageDiscoveryProfile> discovery;
  final Map<String, StructuralRoute> routes;
  final List<RequiredFileObligation> requiredFiles;
  final List<ForbiddenPathRule> forbiddenPaths;

  /// One demand for source completion and terminal observation qualification.
  // All referenced collections/rules are frozen for this Plan generation.
  // Calculate once so source visits do not rescan every required-file row.
  late final bool needsSourceEvidence =
      occupiedNodes.isNotEmpty ||
      occupiedOwns.isNotEmpty ||
      discovery.isNotEmpty ||
      requiredFiles.any((rule) => rule.inCorpus) ||
      forbiddenPaths.any(
        (rule) => rule.select.any((branch) => branch.kind != 'main'),
      );

  StructuralConfiguration({
    Map<String, String> inspectionOptions = const {},
    this.forbidSelfDependencies = false,
    List<RequiredEdge> requiredDependencies = const [],
    Map<String, String> dependencyRoots = const {},
    Map<String, String> occupiedNodes = const {},
    Iterable<String> occupiedOwns = const [],
    Map<String, PackageDiscoveryProfile> discovery = const {},
    Map<String, StructuralRoute> routes = const {},
    List<RequiredFileObligation> requiredFiles = const [],
    List<ForbiddenPathRule> forbiddenPaths = const [],
  }) : inspectionOptions = Map.unmodifiable(inspectionOptions),
       requiredDependencies = List.unmodifiable(requiredDependencies),
       dependencyRoots = Map.unmodifiable(dependencyRoots),
       forbiddenPaths = List.unmodifiable(forbiddenPaths),
       requiredFiles = List.unmodifiable(requiredFiles),
       occupiedNodes = Map.unmodifiable(occupiedNodes),
       occupiedOwns = Set.unmodifiable(occupiedOwns),
       discovery = Map.unmodifiable(discovery),
       routes = Map.unmodifiable(routes);
}

class PackageDiscoveryProfile {
  final String pointer;
  final PlanProject project;
  final List<PackageDependencyBinding> bindings;
  final List<String> scope;
  final List<String> exclude;
  final Set<String> excludeDirectoryBasenames;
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
    Iterable<String> excludeDirectoryBasenames = const [],
    this.membership,
    this.nameFormat,
    Map<String, String> forbiddenNames = const {},
  }) : bindings = List.unmodifiable(bindings),
       scope = List.unmodifiable(scope),
       exclude = List.unmodifiable(exclude),
       excludeDirectoryBasenames = Set.unmodifiable(excludeDirectoryBasenames),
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

/// Bounded portable components; only whole coordinates and native-name atoms.
class StructuralPathTemplate {
  final List<({String prefix, String? token, String suffix})> components;
  // Compile immutable affixes once per template, avoiding normalization per row.
  // Every entry is derived from the same native-name component and dies with Plan.
  final Map<(String, String), (String, String)> nameComparisons;
  StructuralPathTemplate._(
    Iterable<({String prefix, String? token, String suffix})> components,
  ) : components = List.unmodifiable(components),
      nameComparisons = Map.unmodifiable({
        for (final component in components)
          if (component.token == 'package.name')
            (component.prefix, component.suffix): (
              repositoryComponentComparison(component.prefix),
              repositoryComponentComparison(component.suffix),
            ),
      });

  // Keep canonical-component admission and its single failure transaction together.
  // ignore: cyclomatic-complexity
  static StructuralPathTemplate? parse(String text) {
    final parts = <({String prefix, String? token, String suffix})>[];
    try {
      if (text.isEmpty || text.startsWith('/') || text.contains('\\')) {
        return null;
      }
      final segments = text.split('/');
      if (segments.last.isEmpty) segments.removeLast();
      if (segments.any((part) => part.isEmpty)) return null;
      for (final part in segments) {
        if (part == '.') continue;
        if (part == '..') return null;
        final component = _component(part);
        if (component == null) return null;
        parts.add(component);
      }
    } on FormatException {
      return null;
    }
    return StructuralPathTemplate._(parts);
  }

  // The two component alternatives share the bounded native-name affix guard.
  // ignore: cyclomatic-complexity
  static ({String prefix, String? token, String suffix})? _component(
    String part,
  ) {
    final atom = RegExp(
      r'^(.*?)\{([a-zA-Z_][a-zA-Z_0-9.-]*)\}(.*?)$',
      dotAll: true,
    ).firstMatch(part);
    if (atom == null) {
      if (part.contains('{') || part.contains('}')) return null;
      return (
        prefix: normalizeRepositoryPath(part, file: true),
        token: null,
        suffix: '',
      );
    }
    final token = atom[2] ?? '';
    final prefix = atom[1] ?? '';
    final suffix = atom[3] ?? '';
    if ((token != 'package.name' && (prefix.isNotEmpty || suffix.isNotEmpty)) ||
        '$prefix$suffix'.contains(RegExp(r'[{}]'))) {
      return null;
    }
    return (
      prefix: normalizeRepositoryPathAffix(prefix, beforeToken: true),
      token: token,
      suffix: normalizeRepositoryPathAffix(suffix, beforeToken: false),
    );
  }

  Iterable<String> get tokens =>
      components.map((part) => part.token).whereType<String>();
  bool get needsName => nameComparisons.isNotEmpty;
  String? render(Map<String, String> coordinates, String? name) {
    if (needsName && name == null) return null;
    return components
        .map((part) {
          final token = part.token;
          if (token == null) return part.prefix;
          final value = token == 'package.name' ? name : coordinates[token];
          return value == null ? null : '${part.prefix}$value${part.suffix}';
        })
        .whereType<String>()
        .join('/');
  }
}

class RouteCoordinate {
  final FiniteNameFormat format;
  final Set<String> forbidden;
  final Set<String>? values;
  RouteCoordinate(
    this.format,
    Iterable<String> forbidden,
    Iterable<String>? values,
  ) : forbidden = Set.unmodifiable(forbidden),
      values = values == null ? null : Set.unmodifiable(values);
  bool accepts(String value) {
    try {
      if (normalizeRepositoryPath(value, file: true) != value ||
          value.contains('/')) {
        return false;
      }
    } on FormatException {
      return false;
    }
    return format.accepts(value) &&
        !forbidden.contains(value) &&
        (values?.contains(value) ?? true);
  }
}

class RouteShape {
  final Set<String> required;
  final Set<String> optional;
  final Set<String> absent;
  RouteShape(
    Iterable<String> required,
    Iterable<String> optional,
    Iterable<String> absent,
  ) : required = Set.unmodifiable(required),
      optional = Set.unmodifiable(optional),
      absent = Set.unmodifiable(absent);
}

/// One catalogue for literal and template routes; no acquisition templates.
class StructuralRoute {
  final String pointer;
  final String path;
  final String match;
  final StructuralPathTemplate? template;
  final String? leaf;
  final Map<String, RouteCoordinate> coordinates;
  final Map<String, RouteShape> shapes;
  final List<Map<String, String>>? allowedTuples;
  StructuralRoute(
    this.pointer,
    this.path,
    this.match, {
    this.template,
    this.leaf,
    Map<String, RouteCoordinate> coordinates = const {},
    Map<String, RouteShape> shapes = const {},
    List<Map<String, String>>? allowedTuples,
  }) : coordinates = Map.unmodifiable(coordinates),
       shapes = Map.unmodifiable(shapes),
       allowedTuples = allowedTuples == null
           ? null
           : List.unmodifiable(
               allowedTuples.map(
                 (tuple) => Map<String, String>.unmodifiable(tuple),
               ),
             );
}

/// Original binding and row provenance; neither selection grants ownership.
class FilePlacementGroup {
  final String pointer;
  final PackageDependencyBinding binding;
  final List<FilePlacementRule> rows;
  final List<FilePlacementRule> leafExceptions;

  /// Logical policy addresses only; contains no native identity or source facts.
  final Map<FilePlacementRule, PlacementAddressResult> preparedAddresses;
  FilePlacementGroup(
    this.pointer,
    this.binding,
    List<FilePlacementRule> rows, {
    List<FilePlacementRule> leafExceptions = const [],
  }) : rows = List.unmodifiable(rows),
       leafExceptions = List.unmodifiable(leafExceptions),
       preparedAddresses = Map.unmodifiable({
         for (final row in rows) row: row.renderAddress(binding.root, null),
       });
}

enum PlacementAddressStatus { resolved, pendingName, invalid }

/// One total finite rendering result, shared by static and acquired-name users.
class PlacementAddressResult {
  final PlacementAddressStatus status;
  final String? value;
  final String? reason;
  const PlacementAddressResult.resolved(String address)
    : status = PlacementAddressStatus.resolved,
      value = address,
      reason = null;
  const PlacementAddressResult.pendingName()
    : status = PlacementAddressStatus.pendingName,
      value = null,
      reason = 'package.name unavailable';
  const PlacementAddressResult.invalid(String message)
    : status = PlacementAddressStatus.invalid,
      value = null,
      reason = message;
}

/// Immutable assignment reference; only group.rows declares actual placements.
/// group.leafExceptions uses the same admitted core without special-file fields.
class FilePlacementRule {
  final String pointer;
  final PlanNode owner;
  final StructuralRoute route;
  final String? sourceRoot;

  /// Checked exact suffix, including a name-independent special template.
  final String? specialPath;
  final String? shape;
  final Map<String, String> coordinates;
  final StructuralPathTemplate? specialTemplate;
  final bool occupied;
  bool get special => specialPath != null || specialTemplate != null;
  FilePlacementRule(
    this.pointer,
    this.owner,
    this.route,
    this.sourceRoot,
    this.specialPath, {
    this.shape,
    Map<String, String> coordinates = const {},
    this.specialTemplate,
    this.occupied = false,
  }) : coordinates = Map.unmodifiable(coordinates);

  /// Logical identity for both symbolic and resolved placement addresses.
  (PackageDependencyBinding, String, bool, String) addressCollisionKey(
    PackageDependencyBinding binding,
    String address,
  ) => (binding, owner.id, special, address);

  PlacementAddressResult renderAddress(String bindingRoot, String? name) =>
      renderStructuralAddress(
        bindingRoot,
        _relativeAddress(name),
        file: special,
      );

  /// Key for comparing admitted name-dependent rows before observing a name.
  String symbolicAddress(String bindingRoot) {
    // Braces cannot appear in admitted literals or coordinate values.
    final path = '$bindingRoot${_relativeAddress('{package.name}')}';
    return path
        .split('/')
        .where((part) => part.isNotEmpty && part != '.')
        .join('/');
  }

  String? _relativeAddress(String? name) {
    final directoryTemplate = route.template;
    final fileTemplate = specialTemplate;
    final directory = directoryTemplate == null
        ? route.path
        : directoryTemplate.render(coordinates, name);
    final exact = specialPath ?? fileTemplate?.render(coordinates, name);
    if (directory == null || (specialTemplate != null && exact == null)) {
      return null;
    }
    return '${sourceRoot ?? ''}$directory/${exact ?? ''}';
  }
}

/// An original exact assertion references the registered binding and condition.
/// Preparing a logical address neither acquires a file nor creates membership.
class RequiredFileObligation {
  final String pointer;
  final PlanProject project;
  final PackageDependencyBinding binding;
  final String? path;
  final StructuralPathTemplate? template;
  final String kind;
  final PlanNode? owner;
  final bool inCorpus;
  final bool public;
  final ({PackageDiscoveryProfile profile, String owner})? condition;
  final PlacementAddressResult preparedAddress;
  RequiredFileObligation(
    this.pointer,
    this.project,
    this.binding, {
    this.path,
    this.template,
    this.kind = 'file',
    this.owner,
    this.inCorpus = false,
    this.public = false,
    this.condition,
    PlacementAddressResult? preparedAddress,
  }) : preparedAddress =
           preparedAddress ??
           renderStructuralAddress(
             binding.root,
             template == null ? path : template.render(const {}, null),
             file: true,
           );

  PlacementAddressResult renderAddress(String name) => renderStructuralAddress(
    binding.root,
    template == null ? path : template?.render(const {}, name),
    file: true,
  );
}

/// Shared total normalization of finite placement and standalone exact addresses.
PlacementAddressResult renderStructuralAddress(
  String bindingRoot,
  String? relative, {
  required bool file,
}) {
  if (relative == null) return const PlacementAddressResult.pendingName();
  try {
    return PlacementAddressResult.resolved(
      normalizeRepositoryPath(
        '$bindingRoot$relative',
        directory: !file,
        file: file,
      ),
    );
  } on FormatException catch (error) {
    return PlacementAddressResult.invalid(error.message);
  }
}

/// Finite current-path assertion; original references retain native semantics.
class ForbiddenPathRule {
  final String pointer;
  final PackageDiscoveryProfile? profile;
  final List<ForbiddenPathSelection> select;
  final bool lowercase;
  final Set<String> exempt;
  ForbiddenPathRule(
    this.pointer,
    this.profile,
    List<ForbiddenPathSelection> select, {
    this.lowercase = false,
    Iterable<String> exempt = const [],
  }) : select = List.unmodifiable(select),
       exempt = Set.unmodifiable(exempt);
}

class ForbiddenPathSelection {
  final String? kind;
  final PlanNode? owner;
  final PackageDependencyBinding? root;
  final String? packageName;
  final StructuralRoute? route;
  final FilePlacementRule? placement;
  final ForbiddenPathPredicate? path;

  bool get selectsMain =>
      kind != 'source' && route == null && placement == null;

  const ForbiddenPathSelection({
    this.kind,
    this.owner,
    this.root,
    this.packageName,
    this.route,
    this.placement,
    this.path,
  });
}

/// Comparison views are compiled once at Plan admission, only for lexical paths.
class ForbiddenPathPredicate {
  final String? exact;
  final String? prefix;
  final int prefixDepth;
  final Set<String> immediateTokens;
  final String? immediatePrefix;
  final String? filenamePrefix;
  final String? basenameContains;
  final String? suffix;
  ForbiddenPathPredicate({
    this.exact,
    this.prefix,
    Iterable<String> immediateTokens = const [],
    this.immediatePrefix,
    this.filenamePrefix,
    this.basenameContains,
    this.suffix,
  }) : prefixDepth = prefix == null || prefix == './'
           ? 0
           : prefix.split('/').length - 1,
       immediateTokens = Set.unmodifiable(immediateTokens);

  bool get selectsImmediateDirectory =>
      immediateTokens.isNotEmpty || immediatePrefix != null;

  bool get canMatchImmediateDirectory =>
      immediatePrefix == null ||
      immediateTokens.isEmpty ||
      immediateTokens.any(matchesImmediateDirectory);

  bool matchesImmediateDirectory(String name) {
    final prefix = immediatePrefix;
    return (prefix == null || name.startsWith(prefix)) &&
        (immediateTokens.isEmpty || immediateTokens.contains(name));
  }
}
