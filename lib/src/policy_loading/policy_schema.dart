import 'dependency_rule_admission.dart';
import '../core/plan/project_format.dart';
import '../core/plan/policy_definition.dart';
import '../core/plan/policy_path_pattern.g.dart';
import '../core/plan/repository_path.dart';

// Closed-schema admission preserves property, missing-field, type and version
// diagnostic precedence.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
PolicyDiagnostic? validatePolicySchema(
  Object? policy, {
  required ProjectFormat format,
  Map<String, StructuralPathTemplate>? templates,
}) {
  const required = ['version', 'projects', 'scope', 'exclude', 'nodes'];
  if (policy is! Map<Object?, Object?>) {
    return const PolicyDiagnostic(
      'POLICY_SCHEMA_INVALID',
      'error',
      'Expected a closed policy mapping.',
      '',
    );
  }
  for (final key in policy.keys) {
    if (!policyRootProperties.contains(key)) {
      return PolicyDiagnostic(
        'POLICY_SCHEMA_INVALID',
        'error',
        'Unknown policy property.',
        '/${_pointerKey(key as String)}',
      );
    }
  }
  for (final key in required) {
    if (!policy.containsKey(key) ||
        (key == 'version'
            ? policy[key] is! int
            : policy[key] is! List<Object?>)) {
      return PolicyDiagnostic(
        'POLICY_SCHEMA_INVALID',
        'error',
        'Missing or incorrectly typed $key.',
        '/$key',
      );
    }
  }
  if (policy['version'] != 3) {
    return const PolicyDiagnostic(
      'POLICY_VERSION_UNSUPPORTED',
      'error',
      'Only policy version 3 is supported.',
      '/version',
    );
  }
  if (policy['subsystems'] is! List<Object?>) {
    return const PolicyDiagnostic(
      'POLICY_SCHEMA_INVALID',
      'error',
      'Missing or incorrectly typed subsystems.',
      '/subsystems',
    );
  }
  final parsedTemplates = templates ?? <String, StructuralPathTemplate>{};
  final shapeError = _validateShape(
    policy,
    format,
    (value) => _admitTemplate(value, parsedTemplates),
  );
  if (shapeError != null) {
    return PolicyDiagnostic(
      'POLICY_SCHEMA_INVALID',
      'error',
      'Invalid policy value.',
      shapeError,
    );
  }
  return null;
}

bool _admitTemplate(
  Object? value,
  Map<String, StructuralPathTemplate> templates,
) {
  if (value is! String) return false;
  if (templates.containsKey(value)) return true;
  final template = StructuralPathTemplate.parse(value);
  if (template == null) return false;
  templates[value] = template;
  return true;
}

final _id = RegExp(r'^[A-Za-z][A-Za-z0-9_.-]*$');
bool _identifier(Object? value) => value is String && _id.hasMatch(value);
final _pathPattern = RegExp(policyPathPattern, unicode: true);
bool _schemaPath(Object? value) =>
    value is String && _pathPattern.hasMatch(value);

// Scope, exclusions, projects, nodes, subsystems and optional blocks form one
// ordered shape transaction preserving the first original diagnostic pointer.
// ignore: halstead-volume, cyclomatic-complexity
String? _validateShape(
  Map<Object?, Object?> policy,
  ProjectFormat format,
  bool Function(Object?) admitsTemplate,
) {
  if (policy.containsKey('intra_module_file_cycles') &&
      policy['intra_module_file_cycles'] is! bool) {
    return '/intra_module_file_cycles';
  }
  for (final key in ['scope', 'exclude']) {
    final error = _validateArray(policy[key], _schemaPath, '/$key');
    if (error != null) return error;
  }
  final projects = policy['projects'] as List<Object?>;
  for (var i = 0; i < projects.length; i++) {
    final error = _validateProject(projects[i], '/projects/$i', format);
    if (error != null) return error;
  }
  final nodes = policy['nodes'] as List<Object?>;
  for (var i = 0; i < nodes.length; i++) {
    final error = _validateNode(nodes[i], '/nodes/$i');
    if (error != null) return error;
  }
  final subsystems = policy['subsystems'] as List<Object?>;
  for (var i = 0; i < subsystems.length; i++) {
    final error = _validateSubsystem(subsystems[i], '/subsystems/$i');
    if (error != null) return error;
  }
  return _validateLayers(policy, '') ??
      _validateDirectoryBasenames(policy, '') ??
      _validateExternal(policy, format) ??
      _validateStructure(policy, format, admitsTemplate) ??
      _validateReachability(policy, format) ??
      (policy.containsKey('forbidden_dependencies')
          ? _directShapeError(
              policy['forbidden_dependencies'],
              _directShape,
              '/forbidden_dependencies',
              format,
            )
          : null) ??
      _validateExamples(policy, format);
}

const _directShape = policyDirectShape;

String? _directShapeError(
  Object? value,
  Map<String, Object?> shape,
  String pointer,
  ProjectFormat format,
) {
  if (shape['oneOf'] case final List<Object?> alternatives) {
    return _directAlternativeError(value, alternatives, pointer, format);
  }
  return switch (shape['type']) {
    'string' => _directString(value, shape, format) ? null : pointer,
    'array' => _directArrayError(value, shape, pointer, format),
    'object' => _directObjectError(value, shape, pointer, format),
    _ => throw StateError('Unsupported generated direct shape.'),
  };
}

String? _directAlternativeError(
  Object? value,
  List<Object?> alternatives,
  String pointer,
  ProjectFormat format,
) {
  String? selectedError;
  final knownFields = <String>{};
  for (final alternative in alternatives) {
    final option = alternative as Map<String, Object?>;
    final fields = (option['properties'] as Map<String, Object?>).keys;
    knownFields.addAll(fields);
    final error = _directShapeError(value, option, pointer, format);
    if (error == null) return null;
    if (value is Map<Object?, Object?> &&
        fields.toSet().containsAll(value.keys)) {
      selectedError = error;
    }
  }
  if (value is Map<Object?, Object?>) {
    for (final field in value.keys) {
      if (!knownFields.contains(field)) {
        return '$pointer/${_pointerKey(field as String)}';
      }
    }
  }
  return selectedError ?? pointer;
}

String? _directArrayError(
  Object? value,
  Map<String, Object?> shape,
  String pointer,
  ProjectFormat format,
) {
  if (value is! List<Object?> ||
      value.length < (shape['minItems'] as int? ?? 0)) {
    return pointer;
  }
  for (final (index, item) in value.indexed) {
    final error = _directShapeError(
      item,
      shape['items'] as Map<String, Object?>,
      '$pointer/$index',
      format,
    );
    if (error != null) return error;
  }
  return null;
}

// One ordered closed-object transaction preserves original unknown, type and missing-field pointers.
// Splitting property iteration from required-field admission would obscure first-error precedence.
// ignore: halstead-volume, cyclomatic-complexity
String? _directObjectError(
  Object? value,
  Map<String, Object?> shape,
  String pointer,
  ProjectFormat format,
) {
  if (value is! Map<Object?, Object?>) return pointer;
  final properties = shape['properties'] as Map<String, Object?>? ?? const {};
  for (final entry in value.entries) {
    final location = '$pointer/${_pointerKey(entry.key as String)}';
    if (shape['propertyNames'] case final Map<String, Object?> names) {
      if (_directShapeError(entry.key, names, location, format) != null) {
        return location;
      }
    }
    final field = properties[entry.key] ?? shape['additionalProperties'];
    if (field == false) return location;
    final error = _directShapeError(
      entry.value,
      field as Map<String, Object?>,
      location,
      format,
    );
    if (error != null) return error;
  }
  for (final key in shape['required'] as List<Object?>? ?? const []) {
    if (!value.containsKey(key)) return '$pointer/$key';
  }
  return null;
}

bool _directString(
  Object? value,
  Map<String, Object?> shape,
  ProjectFormat format,
) {
  if (value is! String) return false;
  if (shape['selectorKind'] == 'use') return format.admitsUseSelector(value);
  if (shape['selectorKind'] == 'package') {
    return format.admitsPackageSelector(
      value,
      policyPattern: shape['pattern'] as String,
    );
  }
  final pattern = shape['pattern'];
  return pattern is! String || RegExp(pattern, unicode: true).hasMatch(value);
}

String? _validateDirectoryBasenames(
  Map<Object?, Object?> value,
  String pointer,
) {
  const key = 'exclude_directory_basenames';
  return value.containsKey(key)
      ? _validateArray(value[key], _schemaBasename, '$pointer/$key')
      : null;
}

bool _schemaBasename(Object? value) =>
    value is String &&
    _schemaPath(value) &&
    value != '.' &&
    value != '..' &&
    !value.contains('/') &&
    !value.contains(r'\');

// Admit the closed external block atomically, retaining module-before-owner
// shape precedence and the existing selector grammar at each original entry.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
String? _validateExternal(Map<Object?, Object?> policy, ProjectFormat format) {
  if (!policy.containsKey('external_dependencies')) return null;
  final value = policy['external_dependencies'];
  const pointer = '/external_dependencies';
  final error = _validateFields(value, [], [
    'modules',
    'owners',
    'packages',
    'declarations',
  ], pointer);
  if (error != null) return error;
  final block = value as Map<Object?, Object?>;
  if (block.containsKey('modules')) {
    final modules = block['modules'];
    if (modules is! Map<Object?, Object?>) return '$pointer/modules';
    for (final entry in modules.entries) {
      final location = '$pointer/modules/${_pointerKey(entry.key as String)}';
      final ruleError = validateDependencyRules(entry.value, location, format);
      if (ruleError != null) return ruleError;
    }
  }
  if (block.containsKey('owners')) {
    final owners = block['owners'];
    if (owners is! Map<Object?, Object?>) return '$pointer/owners';
    for (final entry in owners.entries) {
      final key = entry.key as String;
      if (!format.admitsPackageSelector(key) || !_identifier(entry.value)) {
        return '$pointer/owners/${_pointerKey(key)}';
      }
    }
  }
  if (block.containsKey('packages')) {
    final packages = block['packages'];
    if (packages is! List<Object?>) return '$pointer/packages';
    for (var i = 0; i < packages.length; i++) {
      final error = _validatePackageBinding(
        packages[i],
        '$pointer/packages/$i',
        format,
      );
      if (error != null) return error;
    }
  }
  return _validatePlacements(block, pointer, format);
}

// Closed selector/reference shape retains original field precedence as one unit.
// ignore: halstead-volume
String? _validatePlacements(
  Map<Object?, Object?> block,
  String pointer,
  ProjectFormat format,
) {
  if (!block.containsKey('declarations')) return null;
  final declarations = block['declarations'];
  final prefix = '$pointer/declarations';
  if (declarations is! Map<Object?, Object?>) return prefix;
  for (final entry in declarations.entries) {
    final key = entry.key as String;
    final location = '$prefix/${_pointerKey(key)}';
    if (!format.admitsPackageSelector(key)) {
      return location;
    }
    final references = entry.value;
    if (references is! List<Object?>) return location;
    for (final (index, reference) in references.indexed) {
      final refPointer = '$location/$index';
      final error = _validateFields(
        reference,
        ['project', 'root'],
        [],
        refPointer,
      );
      if (error != null) return error;
      final binding = reference as Map<Object?, Object?>;
      if (!_identifier(binding['project'])) return '$refPointer/project';
      if (!_schemaPath(binding['root'])) return '$refPointer/root';
    }
  }
  return null;
}

// Native collection capabilities and original field precedence are one transaction.
String? _validatePackageBinding(
  Object? value,
  String pointer,
  ProjectFormat format,
) {
  final error = _validateFields(
    value,
    ['project', 'root'],
    [...format.declarationSections.keys, 'owner'],
    pointer,
  );
  if (error != null) return error;
  final binding = value as Map<Object?, Object?>;
  if (!_identifier(binding['project'])) return '$pointer/project';
  if (!_schemaPath(binding['root'])) return '$pointer/root';
  if (binding.containsKey('owner') && !_identifier(binding['owner'])) {
    return '$pointer/owner';
  }
  for (final section in format.declarationSections.keys) {
    if (!binding.containsKey(section)) continue;
    final error = validateDependencyRules(
      binding[section],
      '$pointer/$section',
      format,
      bare: true,
      requiredNames: format.declarationSections[section]!,
    );
    if (error != null) return error;
  }
  return null;
}

String? _validateFields(
  Object? value,
  List<String> required,
  List<String> optional,
  String pointer,
) {
  if (value is! Map<Object?, Object?>) return pointer;
  for (final key in value.keys) {
    if (key is! String) return pointer;
    if (![...required, ...optional].contains(key)) {
      return '$pointer/${_pointerKey(key)}';
    }
  }
  for (final key in required) {
    if (!value.containsKey(key)) return '$pointer/$key';
  }
  return null;
}

String? _validateArray(
  Object? value,
  bool Function(Object?) valid,
  String pointer, {
  bool nonempty = false,
}) {
  if (value is! List<Object?> || (nonempty && value.isEmpty)) return pointer;
  for (var i = 0; i < value.length; i++) {
    if (!valid(value[i])) return '$pointer/$i';
  }
  return null;
}

String? _validateProject(Object? value, String pointer, ProjectFormat format) {
  if (value is! Map<Object?, Object?>) return pointer;
  if (value['adapter'] != format.adapterId) return '$pointer/adapter';
  final error = _validateFields(
    value,
    ['id', 'adapter', 'package_roots'],
    [],
    pointer,
  );
  if (error != null) return error;
  if (!_identifier(value['id'])) return '$pointer/id';
  return _validateArray(
    value['package_roots'],
    _schemaPath,
    '$pointer/package_roots',
    nonempty: true,
  );
}

String? _validateNode(Object? value, String pointer) {
  final error = _validateFields(
    value,
    ['id', 'responsibility', 'owns', 'allows', 'public'],
    ['contracts', 'routes', 'parent'],
    pointer,
  );
  if (error != null) return error;
  final node = value as Map<Object?, Object?>;
  final entityError = _validateEntity(node, pointer);
  if (entityError != null) return entityError;
  for (final (key, validate) in const [
    ('owns', _schemaPath),
    ('public', _schemaPath),
    ('allows', _identifier),
    ('contracts', _nonemptyString),
    ('routes', _identifier),
  ]) {
    if (!node.containsKey(key) || (key == 'public' && node[key] == 'all')) {
      continue;
    }
    final error = _validateArray(node[key], validate, '$pointer/$key');
    if (error != null) return error;
  }
  return null;
}

bool _nonemptyString(Object? value) => value is String && value.isNotEmpty;

String _pointerKey(String key) =>
    key.replaceAll('~', '~0').replaceAll('/', '~1');

// Closed subsystem and nested-group shape errors retain one original traversal.
// ignore: halstead-volume
String? _validateSubsystem(Object? value, String pointer) {
  final error = _validateFields(
    value,
    ['id', 'responsibility'],
    ['parent', 'layers'],
    pointer,
  );
  if (error != null) return error;
  final subsystem = value as Map<Object?, Object?>;
  final entityError = _validateEntity(subsystem, pointer);
  if (entityError != null) return entityError;
  return _validateLayers(subsystem, pointer);
}

String? _validateLayers(Map<Object?, Object?> container, String pointer) {
  if (!container.containsKey('layers')) return null;
  final layers = container['layers'];
  if (layers is! List<Object?> || layers.isEmpty) return '$pointer/layers';
  for (var i = 0; i < layers.length; i++) {
    final location = '$pointer/layers/$i';
    final error = _validateFields(layers[i], ['id', 'members'], [], location);
    if (error != null) return error;
    final group = layers[i] as Map<Object?, Object?>;
    if (!_identifier(group['id'])) return '$location/id';
    final membersError = _validateArray(
      group['members'],
      _identifier,
      '$location/members',
      nonempty: true,
    );
    if (membersError != null) return membersError;
  }
  return null;
}

String? _validateEntity(Map<Object?, Object?> entity, String pointer) {
  if (!_identifier(entity['id'])) return '$pointer/id';
  if (!_nonemptyString(entity['responsibility'])) {
    return '$pointer/responsibility';
  }
  return _validateParent(entity, pointer);
}

String? _validateParent(Map<Object?, Object?> entity, String pointer) =>
    entity.containsKey('parent') && !_identifier(entity['parent'])
    ? '$pointer/parent'
    : null;

String? _validateStructure(
  Map<Object?, Object?> policy,
  ProjectFormat format,
  bool Function(Object?) admitsTemplate,
) {
  if (!policy.containsKey('structure')) return null;
  final structure = policy['structure'];
  const pointer = '/structure';
  final error = _validateFields(structure, [], [
    'strict_libraries',
    'forbid_self_dependencies',
    'required_dependencies',
    'dependency_roots',
    'occupancy',
    'discovery',
    'routes',
    'required_files',
    'forbidden_paths',
  ], pointer);
  if (error != null) return error;
  final block = structure as Map<Object?, Object?>;
  final routeError = _validateRoutes(block, admitsTemplate);
  if (routeError != null) return routeError;
  final discoveryError = _validateDiscovery(block, format, admitsTemplate);
  if (discoveryError != null) return discoveryError;
  return _validateGraphStructure(block, format) ??
      _validateOccupancy(block) ??
      _validateRequiredFiles(block, admitsTemplate) ??
      _validateForbiddenPaths(block);
}

String? _validateGraphStructure(
  Map<Object?, Object?> block,
  ProjectFormat format,
) {
  for (final flag in const ['strict_libraries', 'forbid_self_dependencies']) {
    if (block.containsKey(flag) && block[flag] is! bool) {
      return '/structure/$flag';
    }
  }
  return _validateRequiredEdges(block) ??
      _validateDependencyRoots(block, format);
}

String? _validateRequiredEdges(Map<Object?, Object?> block) {
  if (!block.containsKey('required_dependencies')) return null;
  const at = '/structure/required_dependencies';
  final rows = block['required_dependencies'];
  if (rows is! List<Object?>) return at;
  for (final (i, row) in rows.indexed) {
    final error = _validateFields(row, ['from', 'to'], [], '$at/$i');
    if (error != null) return error;
    for (final key in const ['from', 'to']) {
      if (!_schemaPath((row as Map<Object?, Object?>)[key])) {
        return '$at/$i/$key';
      }
    }
  }
  return null;
}

String? _validateDependencyRoots(
  Map<Object?, Object?> block,
  ProjectFormat format,
) {
  if (!block.containsKey('dependency_roots')) return null;
  const at = '/structure/dependency_roots';
  final roots = block['dependency_roots'];
  if (roots is! Map<Object?, Object?>) return at;
  for (final entry in roots.entries) {
    if (!format.admitsUseSelector(entry.key) || !_schemaPath(entry.value)) {
      return '$at/${_pointerKey(entry.key?.toString() ?? 'null')}';
    }
  }
  return null;
}

String? _validateOccupancy(Map<Object?, Object?> block) {
  const pointer = '/structure';
  if (!block.containsKey('occupancy')) return null;
  final occupancy = block['occupancy'];
  final nested = _validateFields(occupancy, [], [
    'nodes',
    'owns',
  ], '$pointer/occupancy');
  if (nested != null) return nested;
  final selection = occupancy as Map<Object?, Object?>;
  for (final field in ['nodes', 'owns']) {
    if (!selection.containsKey(field)) continue;
    final error = _validateArray(
      selection[field],
      _identifier,
      '$pointer/occupancy/$field',
    );
    if (error != null) return error;
  }
  return null;
}

// Each profile is a finite closed selection with no inferred native roots.
String? _validateDiscovery(
  Map<Object?, Object?> structure,
  ProjectFormat format,
  bool Function(Object?) admitsTemplate,
) {
  if (!structure.containsKey('discovery')) return null;
  final value = structure['discovery'];
  const prefix = '/structure/discovery';
  if (value is! Map<Object?, Object?>) return prefix;
  for (final entry in value.entries) {
    final pointer = '$prefix/${_pointerKey(entry.key as String)}';
    if (!_identifier(entry.key)) return pointer;
    final error = _validateDiscoveryProfile(
      entry.value,
      pointer,
      format,
      admitsTemplate,
    );
    if (error != null) return error;
  }
  return null;
}

// Keep profile field order and first shape failure in one closed transaction.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity
String? _validateDiscoveryProfile(
  Object? value,
  String pointer,
  ProjectFormat format,
  bool Function(Object?) admitsTemplate,
) {
  final error = _validateFields(
    value,
    ['project', 'bindings', 'scope', 'exclude', 'source_roots'],
    [
      'name_format',
      'forbidden_names',
      'membership',
      'exclude_directory_basenames',
    ],
    pointer,
  );
  if (error != null) return error;
  final profile = value as Map<Object?, Object?>;
  if (!_identifier(profile['project'])) return '$pointer/project';
  for (final key in ['bindings', 'scope', 'exclude', 'source_roots']) {
    final error = _validateArray(
      profile[key],
      _schemaPath,
      '$pointer/$key',
      nonempty: key == 'source_roots',
    );
    if (error != null) return error;
  }
  if (profile.containsKey('membership')) {
    final error = _validateMembership(
      profile['membership'],
      '$pointer/membership',
      format,
      admitsTemplate,
    );
    if (error != null) return error;
  }
  if (profile.containsKey('forbidden_names')) {
    final error = _validateArray(
      profile['forbidden_names'],
      _nonemptyString,
      '$pointer/forbidden_names',
    );
    if (error != null) return error;
  }
  if (profile.containsKey('name_format')) {
    final error = _validateNameFormat(
      profile['name_format'],
      '$pointer/name_format',
    );
    if (error != null) return error;
  }
  return _validateDirectoryBasenames(profile, pointer);
}

// Closed fields, finite character sets and optional segment scalar checks share
// one recursive grammar transaction and original-pointer error precedence.
// ignore: cyclomatic-complexity
String? _validateNameFormat(
  Object? value,
  String pointer, {
  bool segment = false,
}) {
  final error = _validateFields(
    value,
    ['first', 'rest', if (segment) 'separator'],
    [if (!segment) 'segments'],
    pointer,
  );
  if (error != null) return error;
  final format = value as Map<Object?, Object?>;
  for (final key in ['first', 'rest']) {
    final error = _validateArray(
      format[key],
      NameCharacterSet.isToken,
      '$pointer/$key',
      nonempty: true,
    );
    if (error != null) return error;
  }
  if (segment) {
    final separator = format['separator'];
    if (separator is! String ||
        separator.runes.length != 1 ||
        !NameCharacterSet.isScalar(separator.runes.single)) {
      return '$pointer/separator';
    }
  } else if (format.containsKey('segments')) {
    return _validateNameFormat(
      format['segments'],
      '$pointer/segments',
      segment: true,
    );
  }
  return null;
}

// One closed membership form preserves path and nested-field error precedence.
// ignore: halstead-volume
String? _validateMembership(
  Object? value,
  String pointer,
  ProjectFormat format,
  bool Function(Object?) admitsTemplate,
) {
  final error = _validateFields(value, const [], [
    'scope',
    'exclude',
    'source_roots',
    'contains_owners',
    'declaration_presence',
    'placements',
    'singular',
    'non_role',
  ], pointer);
  if (error != null) return error;
  final membership = value as Map<Object?, Object?>;
  for (final key in ['scope', 'exclude', 'source_roots', 'non_role']) {
    if (!membership.containsKey(key)) continue;
    final error = _validateArray(membership[key], _schemaPath, '$pointer/$key');
    if (error != null) return error;
  }
  if (membership.containsKey('singular') && membership['singular'] is! bool) {
    return '$pointer/singular';
  }
  for (final (key, validate) in [
    (
      'declaration_presence',
      (Object? rows, String at) =>
          _validateDeclarationPresence(rows, at, format),
    ),
    (
      'placements',
      (Object? rows, String at) =>
          _validateFilePlacements(rows, at, admitsTemplate),
    ),
    ('contains_owners', _validateContainsOwners),
  ]) {
    if (!membership.containsKey(key)) continue;
    final error = validate(membership[key], '$pointer/$key');
    if (error != null) return error;
  }
  return null;
}

String? _validateContainsOwners(Object? owners, String pointer) {
  if (owners is! List<Object?>) return pointer;
  for (final (index, owner) in owners.indexed) {
    final location = '$pointer/$index';
    final error = _validateFields(owner, ['root', 'owner'], const [], location);
    if (error != null) return error;
    final fields = owner as Map<Object?, Object?>;
    if (!_schemaPath(fields['root'])) return '$location/root';
    if (!_identifier(fields['owner'])) return '$location/owner';
  }
  return null;
}

String? _validateDeclarationPresence(
  Object? value,
  String pointer,
  ProjectFormat format,
) {
  if (value is! List<Object?>) return pointer;
  for (final (index, raw) in value.indexed) {
    final location = '$pointer/$index';
    final error = _validateFields(
      raw,
      ['root', 'owner', 'main_required'],
      const [],
      location,
    );
    if (error != null) return error;
    final fields = raw as Map<Object?, Object?>;
    if (!_schemaPath(fields['root'])) return '$location/root';
    if (!_identifier(fields['owner'])) return '$location/owner';
    final namesError = _validateArray(
      fields['main_required'],
      format.nativeNames.admits,
      '$location/main_required',
    );
    if (namesError != null) return namesError;
  }
  return null;
}

String? _validateRoutes(
  Map<Object?, Object?> structure,
  bool Function(Object?) admitsTemplate,
) {
  if (!structure.containsKey('routes')) return null;
  final routes = structure['routes'];
  if (routes is! Map<Object?, Object?>) return '/structure/routes';
  for (final entry in routes.entries) {
    final pointer = '/structure/routes/${_pointerKey(entry.key as String)}';
    if (!_identifier(entry.key)) return pointer;
    final error = _validateFields(
      entry.value,
      ['match'],
      ['path', 'template', 'coordinates', 'shapes', 'allowed_tuples', 'leaf'],
      pointer,
    );
    if (error != null) return error;
    final row = entry.value as Map<Object?, Object?>;
    final routeError = _validateRouteForm(row, pointer, admitsTemplate);
    if (routeError != null) return routeError;
    if (!['parent', 'subtree'].contains(row['match'])) return '$pointer/match';
  }
  return null;
}

String? _validateFilePlacements(
  Object? value,
  String pointer,
  bool Function(Object?) admitsTemplate,
) {
  if (value is! List<Object?>) return pointer;
  for (final (index, raw) in value.indexed) {
    final location = '$pointer/$index';
    final error = _validateFields(
      raw,
      ['root', 'rows'],
      ['leaf_exceptions'],
      location,
    );
    if (error != null) return error;
    final group = raw as Map<Object?, Object?>;
    if (!_schemaPath(group['root'])) return '$location/root';
    for (final field in ['rows', 'leaf_exceptions']) {
      if (!group.containsKey(field)) continue;
      final rows = group[field];
      if (rows is! List<Object?>) return '$location/$field';
      for (final (position, rawRow) in rows.indexed) {
        final at = '$location/$field/$position';
        final error = _validateFilePlacementRow(
          rawRow,
          at,
          admitsTemplate,
          leafException: field == 'leaf_exceptions',
        );
        if (error != null) return error;
      }
    }
  }
  return null;
}

String? _validateFilePlacementRow(
  Object? value,
  String at,
  bool Function(Object?) admitsTemplate, {
  bool leafException = false,
}) {
  final error = _validateFields(
    value,
    ['owner', 'route'],
    [
      'source_root',
      'shape',
      'coordinates',
      if (!leafException) ...['special_path', 'special_template', 'occupied'],
    ],
    at,
  );
  if (error != null) return error;
  final row = value as Map<Object?, Object?>;
  for (final key in ['owner', 'route']) {
    if (!_identifier(row[key])) return '$at/$key';
  }
  for (final key in ['source_root', 'special_path']) {
    if (row.containsKey(key) && !_schemaPath(row[key])) return '$at/$key';
  }
  if (row.containsKey('occupied') && row['occupied'] is! bool) {
    return '$at/occupied';
  }
  return _validatePlacementTemplateFields(row, at, admitsTemplate);
}

// All optional row fields retain their original-pointer validation precedence.
// ignore: cyclomatic-complexity
String? _validatePlacementTemplateFields(
  Map<Object?, Object?> row,
  String at,
  bool Function(Object?) admitsTemplate,
) {
  if (row.containsKey('special_template')) {
    if (row.containsKey('special_path') ||
        !admitsTemplate(row['special_template'])) {
      return '$at/special_template';
    }
  }
  if (row.containsKey('shape') && !_identifier(row['shape'])) {
    return '$at/shape';
  }
  if (row.containsKey('coordinates')) {
    final values = row['coordinates'];
    if (values is! Map<Object?, Object?>) return '$at/coordinates';
    for (final entry in values.entries) {
      if (!_identifier(entry.key) || entry.value is! String) {
        return '$at/coordinates/${_pointerKey(entry.key as String)}';
      }
    }
  }
  return null;
}

// Preserve exclusive literal/template admission and missing-field precedence.
// ignore: halstead-volume, cyclomatic-complexity
String? _validateRouteForm(
  Map<Object?, Object?> row,
  String pointer,
  bool Function(Object?) admitsTemplate,
) {
  if (!row.containsKey('template')) {
    if (!_schemaPath(row['path'])) return '$pointer/path';
    for (final key in ['coordinates', 'shapes', 'allowed_tuples', 'leaf']) {
      if (row.containsKey(key)) return '$pointer/$key';
    }
    return null;
  }
  if (row.containsKey('path')) return '$pointer/path';
  if (!admitsTemplate(row['template'])) {
    return '$pointer/template';
  }
  for (final key in ['coordinates', 'shapes']) {
    if (row[key] is! Map<Object?, Object?>) return '$pointer/$key';
  }
  if (row.containsKey('leaf') && !_identifier(row['leaf'])) {
    return '$pointer/leaf';
  }
  final coordinateError = _validateRouteCoordinates(
    row['coordinates'] as Map<Object?, Object?>,
    pointer,
  );
  if (coordinateError != null) return coordinateError;
  final shapeError = _validateRouteShapes(
    row['shapes'] as Map<Object?, Object?>,
    pointer,
  );
  if (shapeError != null) return shapeError;
  return row.containsKey('allowed_tuples')
      ? _validateRouteTuples(row['allowed_tuples'], pointer)
      : null;
}

String? _validateRouteCoordinates(
  Map<Object?, Object?> coordinates,
  String pointer,
) {
  for (final entry in coordinates.entries) {
    final at = '$pointer/coordinates/${_pointerKey(entry.key as String)}';
    if (!_identifier(entry.key) || entry.key == 'package.name') return at;
    final error = _validateFields(
      entry.value,
      ['format', 'forbidden'],
      ['values'],
      at,
    );
    if (error != null) return error;
    final fields = entry.value as Map<Object?, Object?>;
    final formatError = _validateNameFormat(fields['format'], '$at/format');
    if (formatError != null) return formatError;
    for (final key in ['forbidden', 'values']) {
      if (key == 'values' && !fields.containsKey(key)) continue;
      final error = _validateArray(
        fields[key],
        (value) => value is String,
        '$at/$key',
      );
      if (error != null) return error;
    }
  }
  return null;
}

String? _validateRouteShapes(Map<Object?, Object?> shapes, String pointer) {
  for (final entry in shapes.entries) {
    final at = '$pointer/shapes/${_pointerKey(entry.key as String)}';
    if (!_identifier(entry.key)) return at;
    final error = _validateFields(
      entry.value,
      ['required', 'optional', 'absent'],
      [],
      at,
    );
    if (error != null) return error;
    for (final key in ['required', 'optional', 'absent']) {
      final error = _validateArray(
        (entry.value as Map<Object?, Object?>)[key],
        _identifier,
        '$at/$key',
      );
      if (error != null) return error;
    }
  }
  return null;
}

String? _validateRouteTuples(Object? tuples, String pointer) {
  if (tuples is! List<Object?>) return '$pointer/allowed_tuples';
  for (final (index, tuple) in tuples.indexed) {
    if (tuple is! Map<Object?, Object?>) {
      return '$pointer/allowed_tuples/$index';
    }
    for (final entry in tuple.entries) {
      if (!_identifier(entry.key) || entry.value is! String) {
        return '$pointer/allowed_tuples/$index/${_pointerKey(entry.key as String)}';
      }
    }
  }
  return null;
}

// List progression preserves each original exact-row pointer.
String? _validateRequiredFiles(
  Map<Object?, Object?> structure,
  bool Function(Object?) admitsTemplate,
) {
  if (!structure.containsKey('required_files')) return null;
  const pointer = '/structure/required_files';
  final rows = structure['required_files'];
  if (rows is! List<Object?>) return pointer;
  for (final (index, value) in rows.indexed) {
    final error = _validateRequiredFile(
      value,
      '$pointer/$index',
      admitsTemplate,
    );
    if (error != null) return error;
  }
  return null;
}

// The closed exact row shares finite template grammar with placements.
// ignore: cyclomatic-complexity, halstead-volume
String? _validateRequiredFile(
  Object? value,
  String at,
  bool Function(Object?) admitsTemplate,
) {
  final error = _validateFields(
    value,
    ['project', 'root'],
    ['path', 'template', 'kind', 'owner', 'in_corpus', 'public', 'when'],
    at,
  );
  if (error != null) return error;
  final row = value as Map<Object?, Object?>;
  if (!_identifier(row['project'])) return '$at/project';
  if (!_schemaPath(row['root'])) return '$at/root';
  if (row.containsKey('path') == row.containsKey('template')) return at;
  if (row.containsKey('path') && !_schemaPath(row['path'])) return '$at/path';
  if (row.containsKey('template') && !admitsTemplate(row['template'])) {
    return '$at/template';
  }
  if (row.containsKey('kind') && row['kind'] != 'file') return '$at/kind';
  if (row.containsKey('owner') && !_identifier(row['owner'])) {
    return '$at/owner';
  }
  for (final field in ['in_corpus', 'public']) {
    if (row.containsKey(field) && row[field] is! bool) return '$at/$field';
  }
  if (row['public'] == true && !row.containsKey('owner')) return '$at/owner';
  return !row.containsKey('when') || row['when'] == 'always'
      ? null
      : _validateRequiredWhen(row['when'], '$at/when');
}

String? _validateRequiredWhen(Object? when, String at) {
  final error = _validateFields(when, ['has_current_owned_source'], [], at);
  if (error != null) return error;
  final condition = (when as Map<Object?, Object?>)['has_current_owned_source'];
  final pointer = '$at/has_current_owned_source';
  final fields = _validateFields(condition, ['profile', 'owner'], [], pointer);
  if (fields != null) return fields;
  for (final field in ['profile', 'owner']) {
    if (!_identifier((condition as Map<Object?, Object?>)[field])) {
      return '$pointer/$field';
    }
  }
  return null;
}

// Closed finite selector grammar; semantic references belong to Plan admission.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
String? _validateForbiddenPaths(Map<Object?, Object?> block) {
  if (!block.containsKey('forbidden_paths')) return null;
  final rows = block['forbidden_paths'];
  const at = '/structure/forbidden_paths';
  if (rows is! List<Object?>) return at;
  for (final (i, raw) in rows.indexed) {
    final pointer = '$at/$i';
    final error = _validateFields(
      raw,
      ['select'],
      ['profile', 'comparison', 'exempt'],
      pointer,
    );
    if (error != null) return error;
    final row = raw as Map<Object?, Object?>;
    if (row.containsKey('profile') && !_identifier(row['profile'])) {
      return '$pointer/profile';
    }
    if (row.containsKey('comparison') &&
        !['exact', 'unicode_lowercase'].contains(row['comparison'])) {
      return '$pointer/comparison';
    }
    if (row.containsKey('exempt')) {
      final error = _validateArray(
        row['exempt'],
        _nonemptyString,
        '$pointer/exempt',
      );
      if (error != null) return error;
    }
    final branches = row['select'];
    if (branches is! List<Object?> || branches.isEmpty) {
      return '$pointer/select';
    }
    for (final (j, value) in branches.indexed) {
      final location = '$pointer/select/$j';
      final error = _validateFields(value, [], [
        'kind',
        'owner',
        'root',
        'package_name',
        'route',
        'placement',
        'path',
      ], location);
      if (error != null) return error;
      final branch = value as Map<Object?, Object?>;
      if (branch.isEmpty) return location;
      if (branch.containsKey('kind') &&
          !['source', 'main'].contains(branch['kind'])) {
        return '$location/kind';
      }
      for (final key in ['owner', 'route']) {
        if (branch.containsKey(key) && !_identifier(branch[key])) {
          return '$location/$key';
        }
      }
      for (final key in ['root', 'package_name', 'placement']) {
        if (branch.containsKey(key) && !_nonemptyString(branch[key])) {
          return '$location/$key';
        }
      }
      if (!branch.containsKey('path')) continue;
      final pathError = _validateForbiddenPathSelector(
        branch['path'],
        '$location/path',
      );
      if (pathError != null) return pathError;
    }
  }
  return null;
}

// Closed selector conjunction preserves the first original field failure across all supplied axes.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code
String? _validateForbiddenPathSelector(Object? path, String pointer) {
  final nested = _validateFields(path, [], [
    'exact',
    'prefix',
    'immediate_tokens',
    'immediate_prefix',
    'filename_prefix',
    'basename_contains',
    'suffix',
  ], pointer);
  if (nested != null) return nested;
  final fields = path as Map<Object?, Object?>;
  if (fields.isEmpty) return pointer;
  for (final key in [
    'exact',
    'prefix',
    'filename_prefix',
    'basename_contains',
    'suffix',
  ]) {
    if (fields.containsKey(key) && !_nonemptyString(fields[key])) {
      return '$pointer/$key';
    }
  }
  if (fields.containsKey('immediate_tokens')) {
    if (!fields.containsKey('prefix')) return '$pointer/prefix';
    final error = _validateArray(
      fields['immediate_tokens'],
      (v) =>
          _nonemptyString(v) &&
          !(v as String).contains('/') &&
          !['.', '..'].contains(v),
      '$pointer/immediate_tokens',
      nonempty: true,
    );
    if (error != null) return error;
  }
  if (fields.containsKey('immediate_prefix')) {
    if (!fields.containsKey('prefix')) return '$pointer/prefix';
    final prefix = fields['immediate_prefix'];
    if (prefix is! String ||
        prefix.isEmpty ||
        prefix.contains('/') ||
        prefix.contains(r'\')) {
      return '$pointer/immediate_prefix';
    }
  }
  return null;
}

// One closed nested shape transaction preserves the original invalid property
// or selector pointer; splitting the walk obscures that diagnostic precedence.
// Keep the closed rule, selector and exception shapes in one admission pass
// so malformed input reports its original property before semantic loading.
// Typed one-field alternatives remain in the same closed original-pointer walk.
// Local and named endpoint branches preserve the same original-field precedence.
// ignore: halstead-volume, cyclomatic-complexity, source-lines-of-code, maintainability-index, maximum-nesting-level
String? _validateReachability(
  Map<Object?, Object?> policy,
  ProjectFormat format,
) {
  const at = '/forbidden_reachability';
  if (!policy.containsKey('forbidden_reachability')) return null;
  final rules = policy['forbidden_reachability'];
  if (rules is! Map<Object?, Object?>) return at;
  for (final entry in rules.entries) {
    final pointer = '$at/${_pointerKey(entry.key?.toString() ?? 'null')}';
    if (!_identifier(entry.key)) return pointer;
    final error = _validateFields(
      entry.value,
      ['from', 'to'],
      ['except_from', 'ignore_edges'],
      pointer,
    );
    if (error != null) return error;
    final rule = entry.value as Map<Object?, Object?>;
    for (final role in [
      'from',
      'to',
      if (rule.containsKey('except_from')) 'except_from',
    ]) {
      final selectors = rule[role];
      final location = '$pointer/$role';
      if (selectors is! List<Object?> || selectors.isEmpty) return location;
      for (final (index, selector) in selectors.indexed) {
        final path = '$location/$index';
        final fields = _validateFields(selector, [], [
          'path',
          'module',
          'subsystem',
          if (role == 'to') 'dependency',
        ], path);
        if (fields != null) return fields;
        final selection = selector as Map<Object?, Object?>;
        if (selection.isEmpty) return path;
        if (selection.length != 1) {
          return '$path/${selection.keys.skip(1).first}';
        }
        final kind = selection.keys.single as String;
        if (kind == 'path'
            ? !_reachabilityPath(selection[kind])
            : kind == 'dependency'
            ? !format.admitsUseSelector(selection[kind])
            : !_identifier(selection[kind])) {
          return '$path/$kind';
        }
      }
    }
    if (rule.containsKey('ignore_edges')) {
      final edges = rule['ignore_edges'];
      if (edges is! List<Object?>) return '$pointer/ignore_edges';
      for (final (index, edge) in edges.indexed) {
        final location = '$pointer/ignore_edges/$index';
        final fields = _validateFields(edge, ['from', 'to'], [], location);
        if (fields != null) return fields;
        final pair = edge as Map<Object?, Object?>;
        if (!_schemaPath(pair['from'])) return '$location/from';
        final endpoint = pair['to'];
        final named =
            endpoint is Map<Object?, Object?> && !endpoint.containsKey('path');
        final endpointError = _validateFields(
          endpoint,
          named ? ['dependency', 'uri'] : ['path'],
          [],
          '$location/to',
        );
        if (endpointError != null) return endpointError;
        final targetFields = endpoint as Map<Object?, Object?>;
        if (named) {
          if (!format.admitsUseSelector(targetFields['dependency'])) {
            return '$location/to/dependency';
          }
          if (!_fullUri(targetFields['uri'])) return '$location/to/uri';
        } else if (!_schemaPath(targetFields['path'])) {
          return '$location/to/path';
        }
      }
    }
  }
  return null;
}

// Shape admission only; Plan normalizes and validates compiled glob grammar once.
bool _reachabilityPath(Object? value) =>
    value is String && _schemaPath(value.replaceAll('*', 'x'));

// Uri parsing can percent-escape raw delimiters instead of rejecting them.
// Validate those original delimiters without rewriting the exact identity.
final _namedExceptionUriPatterns = [
  for (final pattern in namedExceptionUriPatterns)
    RegExp(pattern, unicode: true),
];

bool _fullUri(Object? value) =>
    value is String &&
    _namedExceptionUriPatterns.every((pattern) => pattern.hasMatch(value)) &&
    (Uri.tryParse(value)?.hasScheme ?? false);

String? _validateExamples(Map<Object?, Object?> policy, ProjectFormat format) {
  if (!policy.containsKey('examples')) return null;
  final rows = policy['examples'];
  if (rows is! List<Object?>) return '/examples';
  for (var i = 0; i < rows.length; i++) {
    final error = _validateExample(rows[i], '/examples/$i', format);
    if (error != null) return error;
  }
  return null;
}

String? _validateExample(Object? value, String pointer, ProjectFormat format) {
  final error = _validateFields(
    value,
    ['from', 'to', 'expect'],
    ['reason'],
    pointer,
  );
  if (error != null) return error;
  final row = value as Map<Object?, Object?>;
  if (!_exampleFile(row['from'])) return '$pointer/from';
  final targetError = _validateExampleTarget(row['to'], '$pointer/to', format);
  if (targetError != null) return targetError;
  if (!['allowed', 'denied'].contains(row['expect'])) {
    return '$pointer/expect';
  }
  if (row.containsKey('reason') &&
      (row['expect'] != 'denied' || !_nonemptyString(row['reason']))) {
    return '$pointer/reason';
  }
  return null;
}

// Keep exclusive target fields and their bound key/literal/file validation in
// one admission transaction so each rejection retains its original field pointer.
// ignore: cyclomatic-complexity
String? _validateExampleTarget(
  Object? value,
  String pointer,
  ProjectFormat format,
) {
  final named =
      value is Map<Object?, Object?> && value.containsKey('dependency');
  final error = _validateFields(
    value,
    [named ? 'dependency' : 'path'],
    named ? ['specifier', 'target_file'] : [],
    pointer,
  );
  if (error != null) return error;
  final target = value as Map<Object?, Object?>;
  if (!named) return _exampleFile(target['path']) ? null : '$pointer/path';
  final key = target['dependency'];
  if (key is! String || !format.admitsUseSelector(key)) {
    return '$pointer/dependency';
  }
  if (target.containsKey('specifier') &&
      !format.admitsUseSpecifier(key, target['specifier'])) {
    return '$pointer/specifier';
  }
  if (target.containsKey('target_file') &&
      !_exampleFile(target['target_file'])) {
    return '$pointer/target_file';
  }
  return null;
}

bool _exampleFile(Object? value) {
  if (!_schemaPath(value)) return false;
  try {
    normalizeRepositoryPath(value as String, file: true);
    return true;
  } on FormatException {
    return false;
  }
}
