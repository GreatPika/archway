import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../tool/validation/json_schema.dart';

// Malformed and valid literal schemas stay together at the same constructor/validation boundary.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  test('dependency branches distinguish TypeScript single choices from Dart branches', () {
    final source = jsonObject(
      jsonDecode(
        File('contracts/json/public-result.schema.json').readAsStringSync(),
      ),
    );
    final schema = ContractSchema({
      r'$defs': source[r'$defs'],
      r'$ref': '#/\$defs/dependency',
    });
    final dependency = <String, Object?>{
      'source': 'src/main.ts',
      'target': 'src/value.ts',
      'source_module_id': 'app',
      'target_module_id': 'core',
      'kind': 'import',
      'branch': null,
    };
    for (final suffix in ['ts', 'tsx', 'mts', 'cts']) {
      expect(
        schema.errors({...dependency, 'source': 'src/main.$suffix'}),
        isEmpty,
      );
    }
    expect(
      schema.errors({...dependency, 'source': 'src/main.dart'}),
      isNotEmpty,
    );
    expect(
      schema.errors({...dependency, 'source': 'src/main.dart', 'branch': 0}),
      isEmpty,
    );
    expect(schema.errors({...dependency, 'branch': -1}), isNotEmpty);
    expect(
      schema.errors({...dependency, 'source': 'src/main.dart', 'kind': 'part'}),
      isEmpty,
    );
    expect(
      schema.errors({
        ...dependency,
        'source': 'src/main.dart',
        'kind': 'part',
        'branch': 0,
      }),
      isNotEmpty,
    );
  });

  test(
    'init result admits both public templates and rejects other suppliers',
    () {
      final schema = ContractSchema(
        jsonDecode(
          File('contracts/json/public-result.schema.json').readAsStringSync(),
        ),
      );
      final frame = jsonObject(
        jsonDecode(
          File('contracts/json/fixtures/init-created.json').readAsStringSync(),
        ),
      );
      final payload = jsonObject(frame['payload']);
      for (final template in ['dart', 'typescript']) {
        payload['template'] = template;
        expect(schema.errors(frame), isEmpty, reason: template);
      }
      payload['template'] = 'go';
      expect(schema.errors(frame), isNotEmpty);
    },
  );

  test(
    'result coverage discriminates TypeScript and Dart context descriptors',
    () {
      final source = jsonObject(
        jsonDecode(
          File('contracts/json/public-result.schema.json').readAsStringSync(),
        ),
      );
      final schema = ContractSchema({
        r'$defs': source[r'$defs'],
        r'$ref': '#/\$defs/project_coverage',
      });
      final row = <String, Object?>{
        'project_id': 'web',
        'adapter': 'typescript',
        'status': 'complete',
        'files': 1,
        'analyzed_files': 1,
        'contexts': [
          {
            'context_id': 'web-context',
            'descriptor': {
              'config': 'tsconfig.json',
              'references': ['packages/core/tsconfig.json'],
              'options_digest': 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
              'compiler_version': '7.1.2',
            },
          },
        ],
      };
      expect(schema.errors(row), isEmpty);
      expect(schema.errors({...row, 'adapter': 'dart'}), isNotEmpty);
      expect(schema.errors({...row, 'adapter': 'go'}), isNotEmpty);
    },
  );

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
