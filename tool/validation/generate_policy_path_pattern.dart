import 'dart:convert';

const policySchemaSource = 'contracts/json/policy.schema.json';
const policySchemaDerivative = 'lib/src/policy_loading/policy_schema.g.dart';
const dartSelectorsDerivative = 'lib/src/adapters/dart/policy_selectors.g.dart';

/// Renders both schema projections before either can be published.
// Validate and project this one schema before publishing any compiled output.
// Splitting the transaction would hide source coherence.
// ignore: source-lines-of-code, halstead-volume
Map<String, String> renderPolicyPatterns(String schemaSource) {
  final schema = jsonDecode(schemaSource);
  final properties = _rootProperties(schema);
  _validateSelectorShape(schema);
  final directShape = _directShape(schema);
  if (schema
      case {
        'properties': {
          'version': {'const': final int version},
          'projects': {'minItems': final int minimumProjects},
        },
        r'$defs': {
          'path': {'pattern': final String pathPattern},
          'namedExceptionUri': {'allOf': final List<Object?> uriRules},
          'useSelector': {'type': 'string', 'pattern': String()},
          'dartUseSelector': {'pattern': final String dartUsePattern},
          'dartPackageSelector': {'pattern': final String dartPackagePattern},
          'directPackageSelector': {'type': 'string', 'pattern': String()},
        },
      }
      when uriRules.isNotEmpty) {
    final uriPatterns = uriRules.map(
      (rule) => switch (rule) {
        {'pattern': final String pattern} => _patternLiteral(pattern),
        _ => throw const FormatException(
          'Expected a named exception URI pattern.',
        ),
      },
    );
    final common =
        '// Generated from $policySchemaSource. Do not edit.\n'
        'const policyVersion = $version;\n'
        'const policyMinimumProjects = $minimumProjects;\n\n'
        'const policyRootProperties = {\n'
        '${properties.map((name) => '  ${_dartLiteral(name)},\n').join()}'
        '};\n\n'
        'const policyDirectShape = ${_shapeLiteral(directShape)};\n\n'
        'const policyPathPattern =\n    ${_patternLiteral(pathPattern)};\n\n'
        'const namedExceptionUriPatterns = [\n'
        '${uriPatterns.map((pattern) => '  $pattern,\n').join()}'
        '];\n';
    final selectors =
        '// Generated from $policySchemaSource. Do not edit.\n'
        'const policyUseSelectorPattern =\n    ${_patternLiteral(dartUsePattern)};\n\n'
        'const policyPackageSelectorPattern =\n    ${_patternLiteral(dartPackagePattern)};\n';
    return {policySchemaDerivative: common, dartSelectorsDerivative: selectors};
  }
  throw const FormatException(
    'Missing policy path or named exception URI patterns.',
  );
}

Object _directShape(Object? input) {
  final schema = input as Map<String, Object?>;
  final shape = _projectDirectShape(
    (schema['properties'] as Map<String, Object?>)['forbidden_dependencies'],
    schema[r'$defs'] as Map<String, Object?>,
  ) as Map<String, Object?>;
  _validateDirectRulesShape(shape);
  return shape;
}

// Each admitted schema form is projected recursively by this closed dispatch.
// References and supported constraints are separately validated before publication.
// ignore: cyclomatic-complexity
Object _projectDirectShape(Object? value, Map<String, Object?> definitions) {
  if (value is! Map<String, Object?>) {
    throw const FormatException('Unsupported direct rule schema.');
  }
  if (value[r'$ref'] case final String reference) {
    if (value.length != 1) {
      throw const FormatException('Unsupported direct rule reference sibling.');
    }
    return _directReference(reference, definitions);
  }
  _validateDirectShape(value);
  return {
    for (final entry in value.entries)
      entry.key: switch (entry.key) {
        'properties' => {
          for (final field in (entry.value as Map<String, Object?>).entries)
            field.key: _projectDirectShape(field.value, definitions),
        },
        'oneOf' => [
          for (final alternative in entry.value as List<Object?>)
            _projectDirectShape(alternative, definitions),
        ],
        'propertyNames' ||
        'items' => _projectDirectShape(entry.value, definitions),
        'additionalProperties' when entry.value is Map => _projectDirectShape(
          entry.value,
          definitions,
        ),
        _ => entry.value,
      },
  };
}

Object _directReference(String reference, Map<String, Object?> definitions) {
  return switch (reference) {
    '#/\$defs/path' => {'type': 'string'},
    '#/\$defs/useSelector' => _patternedDirectSelector(
      definitions['useSelector'],
      definitions,
      'use',
    ),
    '#/\$defs/directPackageSelector' => _patternedDirectSelector(
      definitions['directPackageSelector'],
      definitions,
      'package',
    ),
    _ => throw const FormatException('Unsupported direct rule reference.'),
  };
}

Map<String, Object?> _patternedDirectSelector(
  Object? definition,
  Map<String, Object?> definitions,
  String role,
) {
  _directForm(
    definition is Map<String, Object?> &&
        definition['type'] == 'string' &&
        definition['pattern'] is String,
  );
  _projectDirectShape(definition, definitions);
  return {'type': 'string', 'selectorKind': role};
}

void _validateDirectShape(Map<String, Object?> value) {
  if (value.containsKey('oneOf')) {
    _directForm(
      value.length == 1 &&
          value['oneOf'] is List<Object?> &&
          (value['oneOf'] as List<Object?>).isNotEmpty &&
          (value['oneOf'] as List<Object?>).every(
            (row) => row is Map<String, Object?>,
          ),
    );
    return;
  }
  switch (value['type']) {
    case 'string':
      _validateDirectStringShape(value);
    case 'array':
      _validateDirectArrayShape(value);
    case 'object':
      _validateDirectObjectShape(value);
    default:
      throw const FormatException('Unsupported direct rule type.');
  }
}

void _validateDirectStringShape(Map<String, Object?> value) {
  _directForm(value.keys.every(const {'type', 'pattern'}.contains));
  if (value.containsKey('pattern')) {
    _directForm(value['pattern'] is String);
    RegExp(value['pattern'] as String, unicode: true);
  }
}

void _validateDirectArrayShape(Map<String, Object?> value) {
  _directForm(
    value.keys.every(const {'type', 'items', 'minItems'}.contains) &&
        value['items'] is Map<String, Object?>,
  );
  if (value.containsKey('minItems')) {
    _directForm(value['minItems'] is int && (value['minItems'] as int) >= 0);
  }
}

void _validateDirectObjectShape(Map<String, Object?> value) {
  if (value['additionalProperties'] is Map<String, Object?>) {
    _directForm(
      value.keys.toSet().difference(const {
            'type',
            'propertyNames',
            'additionalProperties',
          }).isEmpty &&
          value['propertyNames'] is Map<String, Object?>,
    );
    return;
  }
  _directForm(
    value['additionalProperties'] == false &&
        value.keys.every(
          const {
            'type',
            'properties',
            'required',
            'additionalProperties',
          }.contains,
        ) &&
        value['properties'] is Map<String, Object?> &&
        value['required'] is List<Object?>,
  );
  final properties = value['properties'] as Map<String, Object?>;
  final required = value['required'] as List<Object?>;
  _directForm(
    required.every((key) => key is String && properties.containsKey(key)) &&
        required.toSet().length == required.length,
  );
}

void _validateDirectRulesShape(Map<String, Object?> shape) {
  _directForm(
    shape['type'] == 'object' &&
        shape['propertyNames'] is Map<String, Object?> &&
        shape['additionalProperties'] is Map<String, Object?>,
  );
  final names = shape['propertyNames'] as Map<String, Object?>;
  _directForm(names['type'] == 'string' && names['pattern'] is String);
  _validateDirectRuleRole(
    shape['additionalProperties'] as Map<String, Object?>,
  );
}

void _validateDirectRuleRole(Map<String, Object?> rule) {
  _directForm(
    rule['type'] == 'object' && rule['additionalProperties'] == false,
  );
  final fields = rule['properties'] as Map<String, Object?>? ?? const {};
  final required = rule['required'] as List<Object?>? ?? const [];
  _directForm(
    fields.keys.every(const {'from', 'to', 'except_from'}.contains) &&
        required.toSet().containsAll(const {'from', 'to'}) &&
        required.length == 2,
  );
  for (final field in fields.entries) {
    final rows = field.value as Map<String, Object?>;
    _directForm(
      rows['type'] == 'array' &&
          (field.key == 'except_from' || (rows['minItems'] as int? ?? 0) >= 1),
    );
    _validateDirectChoices(rows['items'] as Map<String, Object?>, field.key);
  }
}

void _validateDirectChoices(Map<String, Object?> shape, String role) {
  final alternatives = shape['oneOf'] as List<Object?>? ?? [shape];
  final identities = <String>{};
  for (final value in alternatives) {
    final identity = _validateDirectSelectorRole(
      value as Map<String, Object?>,
      role,
    );
    _directForm(identities.add(identity));
  }
}

// Exact keys, requiredness and scalar roles jointly prove one decoder-compatible selector.
// Keep that role admission together before comparing alternative identities.
// ignore: halstead-volume
String _validateDirectSelectorRole(Map<String, Object?> selector, String role) {
  _directForm(
    selector['type'] == 'object' && selector['additionalProperties'] == false,
  );
  final fields = selector['properties'] as Map<String, Object?>? ?? const {};
  final keys = fields.keys.toList()..sort();
  final identity = keys.join(',');
  final allowed = switch (role) {
    'from' => const {'module', 'subsystem', 'path'},
    'to' => const {'module', 'path', 'dependency', 'dependency,target_file'},
    _ => const {'path'},
  };
  _directForm(
    allowed.contains(identity) &&
        (selector['required'] as List<Object?>? ?? const []).length ==
            keys.length,
  );
  for (final field in fields.entries) {
    final definition = field.value as Map<String, Object?>;
    _directForm(definition['type'] == 'string');
    final expectedRole = field.key == 'dependency'
        ? (keys.length == 2 ? 'package' : 'use')
        : null;
    _directForm(definition['selectorKind'] == expectedRole);
  }
  return identity;
}

void _directForm(bool supported) {
  if (!supported) {
    throw const FormatException('Unsupported bounded direct rule schema.');
  }
}

String _shapeLiteral(Object? value) => switch (value) {
  Map<Object?, Object?>() =>
    '{${value.entries.map((entry) => '${_dartLiteral(entry.key as String)}: ${_shapeLiteral(entry.value)}').join(', ')}}',
  List<Object?>() => '[${value.map(_shapeLiteral).join(', ')}]',
  String() => _dartLiteral(value),
  _ => jsonEncode(value),
};

List<String> _rootProperties(Object? schema) {
  if (schema
      case {
        'type': 'object',
        'additionalProperties': false,
        'properties': final Map<String, Object?> properties,
      }
      when schema.keys.every(
        const {
          r'$schema',
          r'$id',
          r'$defs',
          r'$comment',
          'title',
          'description',
          'type',
          'properties',
          'required',
          'additionalProperties',
        }.contains,
      )) {
    return properties.keys.toList()..sort();
  }
  throw const FormatException('Expected closed policy root properties.');
}

void _validateSelectorShape(Object? schema) {
  if (schema case {r'$defs': final Map<String, Object?> definitions}) {
    for (final name in const [
      'useSelector',
      'directPackageSelector',
      'dartUseSelector',
      'dartPackageSelector',
      'npmPackageSelector',
    ]) {
      final selector = definitions[name];
      if (selector is! Map<String, Object?> ||
          selector['type'] != 'string' ||
          selector['pattern'] is! String ||
          !selector.keys.every(
            const {
              'type',
              'pattern',
              r'$comment',
              'title',
              'description',
            }.contains,
          )) {
        throw const FormatException('Unsupported public selector shape.');
      }
      RegExp(selector['pattern'] as String, unicode: true);
    }
    return;
  }
  throw const FormatException('Unsupported public selector shape.');
}

String _patternLiteral(String pattern) {
  // Match the pinned JSON Schema validator's ECMAScript Unicode mode.
  RegExp(pattern, unicode: true);
  return _dartLiteral(pattern);
}

String _dartLiteral(String value) {
  // A JSON double-quoted literal needs Dart interpolation escaping too.
  return jsonEncode(value)
      .replaceAll(r'$', r'\$')
      .replaceAll('\u2028', r'\u2028')
      .replaceAll('\u2029', r'\u2029');
}
