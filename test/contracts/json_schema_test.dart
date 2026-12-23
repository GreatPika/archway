import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../tool/validation/generate_policy_path_pattern.dart';
import '../../tool/validation/json_schema.dart';

// Malformed and valid literal schemas stay together at the same constructor/validation boundary.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  _selectorGenerationTests();
  test('direct rule projection refuses unsupported forms', () {
    final accepted = <String>[];
    final mutations = <String, void Function(Map<String, Object?>)>{
      'non-map rules': (root) => root['type'] = 'number',
      'open rules': (root) => root['additionalProperties'] = true,
      'missing items': (root) =>
          ((root['additionalProperties'] as Map<String, Object?>)['properties']
              as Map<String, Object?>)['from'] = {
            'type': 'array',
            'minItems': 1,
          },
      'non-string pattern': (root) =>
          (root['propertyNames'] as Map<String, Object?>)['pattern'] = 7,
      'wrong rule role': (root) =>
          root['additionalProperties'] = {'type': 'string', 'pattern': '^x'},
      'non-object alternative': (root) =>
          ((((root['additionalProperties']
                          as Map<String, Object?>)['properties']
                      as Map<String, Object?>)['from']
                  as Map<String, Object?>)['items']
              as Map<String, Object?>)['oneOf'] = [
            {'type': 'string'},
          ],
      'duplicate alternatives': (root) {
        final choice =
            (((root['additionalProperties']
                            as Map<String, Object?>)['properties']
                        as Map<String, Object?>)['from']
                    as Map<String, Object?>)['items']
                as Map<String, Object?>;
        final rows = choice['oneOf'] as List<Object?>;
        choice['oneOf'] = [rows.first, rows.first];
      },
      'overlapping alternatives': (root) {
        final choice =
            (((root['additionalProperties']
                            as Map<String, Object?>)['properties']
                        as Map<String, Object?>)['to']
                    as Map<String, Object?>)['items']
                as Map<String, Object?>;
        final rows = choice['oneOf'] as List<Object?>;
        (rows.last as Map<String, Object?>)['required'] = ['dependency'];
      },
    };
    for (final mutation in mutations.entries) {
      final schema = jsonObject(
        jsonDecode(File(policySchemaSource).readAsStringSync()),
      );
      final root =
          (schema['properties']
                  as Map<String, Object?>)['forbidden_dependencies']
              as Map<String, Object?>;
      mutation.value(root);
      try {
        renderPolicyPatterns(jsonEncode(schema));
        accepted.add(mutation.key);
      } on FormatException {
        /* Expected fail-closed generation. */
      }
    }
    for (final (name, definition) in <(String, Map<String, Object?>)>[
      ('directPackageSelector', {'type': 'string'}),
      ('useSelector', {'type': 'string'}),
      (
        'directPackageSelector',
        {
          'type': 'array',
          'items': {'type': 'string'},
        },
      ),
      ('directPackageSelector', {'type': 'string', 'pattern': '['}),
    ]) {
      final schema = jsonObject(
        jsonDecode(File(policySchemaSource).readAsStringSync()),
      );
      (schema[r'$defs'] as Map<String, Object?>)[name] = definition;
      try {
        renderPolicyPatterns(jsonEncode(schema));
        accepted.add('$name: $definition');
      } on FormatException {
        /* Expected rejection at the resolved selector role. */
      }
    }
    expect(
      accepted,
      isEmpty,
      reason: 'Every unsupported form must fail at generation.',
    );
  });
  test('committed policy patterns match their schema source', () {
    final expected = renderPolicyPatterns(
      File(policySchemaSource).readAsStringSync(),
    );
    for (final projection in expected.entries) {
      expect(
        File(projection.key).readAsBytesSync(),
        orderedEquals(utf8.encode(projection.value)),
        reason:
            'Stale policy projection. Run '
            'dart run tool/validation/generate_contracts.dart.',
      );
    }
  });

  test('policy projection follows added and removed root properties', () {
    final schema = jsonObject(
      jsonDecode(File(policySchemaSource).readAsStringSync()),
    );
    final properties = jsonObject(schema['properties']);
    properties.remove('examples');
    properties['future_property'] = {'type': 'boolean'};
    schema['properties'] = properties;
    final source = jsonEncode(schema);
    final rendered = renderPolicyPatterns(source);
    expect(renderPolicyPatterns(source), rendered);
    final text = rendered[policySchemaDerivative]!;
    expect(text, contains('"future_property"'));
    expect(text, isNot(contains('"examples"')));
  });

  test('policy projection follows the public use selector pattern', () {
    final schema = jsonObject(
      jsonDecode(File(policySchemaSource).readAsStringSync()),
    );
    final definitions = jsonObject(schema[r'$defs']);
    definitions['useSelector'] = {
      'type': 'string',
      'pattern': '^future:only\u0024',
    };
    schema[r'$defs'] = definitions;
    final source = jsonEncode(schema);
    final rendered = renderPolicyPatterns(source);
    expect(renderPolicyPatterns(source), rendered);
    expect(rendered[dartSelectorsDerivative]!, contains(r'"^future:only\$"'));
  });

  test('policy projection rejects unsupported root and selector shapes', () {
    for (final change in <void Function(Map<String, Object?>)>[
      (schema) => schema['patternProperties'] = <String, Object?>{},
      (schema) => schema['additionalProperties'] = true,
      (schema) => schema['allOf'] = [true],
      (schema) {
        final definitions = jsonObject(schema[r'$defs']);
        definitions['useSelector'] = {
          'type': 'string',
          'pattern': '^future:',
          'maxLength': 20,
        };
        schema[r'$defs'] = definitions;
      },
    ]) {
      final schema = jsonObject(
        jsonDecode(File(policySchemaSource).readAsStringSync()),
      );
      change(schema);
      expect(
        () => renderPolicyPatterns(jsonEncode(schema)),
        throwsFormatException,
      );
    }
  });

  test('fails closed on empty enums at root and nested schema positions', () {
    for (final schema in [
      {'enum': <Object?>[]},
      {
        'properties': {
          'value': {'enum': <Object?>[]},
        },
      },
      {
        'items': {
          'anyOf': [
            {'enum': <Object?>[]},
          ],
        },
      },
    ]) {
      expect(() => ContractSchema(schema), throwsA(isA<FormatException>()));
    }
  });

  test('does not mistake constant instance data for a nested schema', () {
    final schema = ContractSchema({
      'const': {'enum': <Object?>[]},
    });
    expect(schema.errors({'enum': <Object?>[]}), isEmpty);
    expect(
      schema.errors({
        'enum': [1],
      }),
      isNotEmpty,
    );
  });
  test('rejects unsupported remote references without fetching them', () {
    expect(
      () => ContractSchema({r'$ref': 'https://example.invalid/schema.json'}),
      throwsA(isA<FormatException>()),
    );
  });

  test('accepts boolean schemas', () {
    expect(ContractSchema(true).errors(null), isEmpty);
    expect(ContractSchema(false).errors(null), isNotEmpty);
  });

  final malformed = <String, Object?>{
    'unknown type': {'type': 'nonsense'},
    'string minimum': {'minimum': '3'},
    'negative minLength': {'minLength': -1},
    'fractional minItems': {'minItems': 1.5},
    'nonboolean uniqueItems': {'uniqueItems': 1},
    'empty allOf': {'allOf': <Object?>[]},
    'invalid regular expression': {'pattern': '['},
    'non-schema property': {
      'properties': {'x': 3},
    },
    'array items': {'items': <Object?>[]},
    'non-schema conditional': {'if': 3},
    'non-schema definition': {
      r'$defs': {'bad': 3},
    },
    'empty type': {'type': <Object?>[]},
    'repeated type': {
      'type': ['string', 'string'],
    },
    'nonstring required name': {
      'required': [2],
    },
    'nonstring reference': {r'$ref': 2},
    'non-schema additionalProperties': {'additionalProperties': 3},
    'non-schema contains': {'contains': 3},
    'negative maxItems': {'maxItems': -1},
    'nested property': {
      'properties': {
        'x': {
          'required': ['x', 'x'],
        },
      },
    },
    'nested definition': {
      r'$defs': {
        'x': {'type': <Object?>[]},
      },
    },
    'nested conditional': {
      'if': true,
      'then': {'minItems': -1},
    },
    'nested alternative': {
      'items': {
        'anyOf': [
          {
            'required': [2],
          },
        ],
      },
    },
    'null document': null,
  };
  for (final entry in malformed.entries) {
    test('rejects malformed schema: ${entry.key}', () {
      expect(() => ContractSchema(entry.value), throwsA(anything));
    });
  }

  for (final path in [
    'contracts/json/public-result.schema.json',
    'contracts/json/export-diagnostics.schema.json',
    'contracts/json/policy.schema.json',
  ]) {
    test('meta-validates the owned schema $path', () {
      expect(
        () => ContractSchema(
          jsonObject(jsonDecode(File(path).readAsStringSync())),
        ),
        returnsNormally,
      );
    });
  }
  test('rejects malformed schema definitions before validating instances', () {
    expect(
      () => ContractSchema({
        'required': ['x', 'x'],
      }),
      throwsA(isA<FormatException>()),
    );
  });
  test('validates an instance against a local Draft 2020-12 definition', () {
    final schema = ContractSchema({
      r'$schema': 'https://json-schema.org/draft/2020-12/schema',
      r'$defs': {
        'value': {'type': 'integer'},
      },
      r'$ref': r'#/$defs/value',
    });
    expect(schema.errors(3), isEmpty);
    expect(schema.errors('3'), isNotEmpty);
  });
}

void _selectorGenerationTests() {
  for (final (name, referenced, supported) in [
    ('supported unreferenced selector', false, true),
    ('unsupported referenced selector', true, false),
    ('unsupported unreferenced selector', false, false),
  ]) {
    test('generation validates $name before publication', () async {
      final root = _selectorGenerationFixture(
        referenced: referenced,
        supported: supported,
      );
      final before = _fileBytes(root);
      final result = await Process.run(Platform.resolvedExecutable, [
        '--packages=${File('.dart_tool/package_config.json').absolute.path}',
        File('tool/validation/generate_contracts.dart').absolute.path,
      ], workingDirectory: root.path);
      expect(result.exitCode, supported ? 0 : 1, reason: '${result.stderr}');
      _verifySelectorPublication(root, before, supported, result);
    });
  }
}

Directory _selectorGenerationFixture({
  required bool referenced,
  required bool supported,
}) {
  final root = Directory.systemTemp.createTempSync(
    'archway-selector-generation-',
  );
  addTearDown(() => root.deleteSync(recursive: true));
  for (final path in [
    'contracts/json/public-result.schema.json',
    'contracts/json/public-contract.md',
    'contracts/manifest.json',
    'lib/src/bootstrap/policy_version.g.dart',
    'lib/src/cli/response_version.g.dart',
    policySchemaDerivative,
    dartSelectorsDerivative,
  ]) {
    final target = File('${root.path}/$path');
    target.parent.createSync(recursive: true);
    File(path).copySync(target.path);
  }
  for (final path in [policySchemaDerivative, dartSelectorsDerivative]) {
    File('${root.path}/$path').writeAsStringSync('sentinel');
  }
  final schema = _selectorGenerationSchema(
    referenced: referenced,
    supported: supported,
  );
  File('${root.path}/$policySchemaSource')
      .writeAsStringSync(jsonEncode(schema));
  return root;
}

Map<String, Object?> _selectorGenerationSchema({
  required bool referenced,
  required bool supported,
}) {
  final schema = jsonObject(
    jsonDecode(File(policySchemaSource).readAsStringSync()),
  );
  if (!referenced) {
    final rules = jsonObject(
      jsonObject(schema['properties'])['forbidden_dependencies'],
    );
    final fields = jsonObject(
      jsonObject(rules['additionalProperties'])['properties'],
    );
    final choice = jsonObject(jsonObject(fields['to'])['items']);
    (choice['oneOf'] as List<Object?>).removeWhere(
      (row) =>
          jsonObject(jsonObject(row)['properties']).containsKey('target_file'),
    );
  }
  if (!supported) {
    jsonObject(
      jsonObject(schema[r'$defs'])['directPackageSelector'],
    )['maxLength'] = 7;
  }
  return schema;
}

void _verifySelectorPublication(
  Directory root,
  Map<String, List<int>> before,
  bool supported,
  ProcessResult result,
) {
  final after = _fileBytes(root);
  if (supported) {
    expect(after, isNot(equals(before)));
    for (final path in [policySchemaDerivative, dartSelectorsDerivative]) {
      expect(File('${root.path}/$path').readAsStringSync(), isNot('sentinel'));
    }
  } else {
    expect(result.stderr, contains('Unsupported'));
    expect(
      after,
      before,
      reason: 'Rejected input must leave every byte intact.',
    );
  }
}

Map<String, List<int>> _fileBytes(Directory root) => {
  for (final file in root.listSync(recursive: true).whereType<File>())
    file.path: file.readAsBytesSync(),
};
