import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../tool/validation/generate_policy_path_pattern.dart';
import '../../tool/validation/json_schema.dart';

// Malformed and valid literal schemas stay together at the same constructor/validation boundary.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  test(
    'both policy dialects accept only the bounded optional occupancy shape',
    () {
      final schema = ContractSchema(
        jsonObject(
          jsonDecode(
            File('contracts/json/policy.schema.json').readAsStringSync(),
          ),
        ),
      );
      final leafRoute = <String, Object?>{
        'template': '{division}/{piece}/',
        'match': 'parent',
        'leaf': 'piece',
        'coordinates': {
          for (final id in ['division', 'piece'])
            id: {
              'format': {
                'first': ['a-z'],
                'rest': ['a-z'],
              },
              'forbidden': <String>[],
            },
        },
        'shapes': {
          'one': {
            'required': ['division'],
            'optional': ['piece'],
            'absent': <String>[],
          },
        },
      };
      for (final version in [1, 2]) {
        for (final (structure, valid) in <(Object?, bool)>[
          (<String, Object?>{}, true),
          (
            {
              'routes': {'leaf': leafRoute},
            },
            true,
          ),
          for (final (paths, valid) in <(Object?, bool)>[
            (<Object?>[], true),
            (
              [
                {
                  'select': [
                    {
                      'path': {'prefix': 'retired/'},
                    },
                  ],
                },
              ],
              true,
            ),
            (
              [
                {
                  'profile': 'workspace',
                  'comparison': 'unicode_lowercase',
                  'select': [
                    {
                      'kind': 'source',
                      'owner': 'app',
                      'root': './',
                      'package_name': 'actual',
                      'route': 'area',
                      'placement': '/original/row',
                      'path': {
                        'prefix': 'P/',
                        'immediate_tokens': ['blocked'],
                        'filename_prefix': 'blocked_',
                        'basename_contains': 'blocked',
                        'suffix': '.dart',
                      },
                    },
                  ],
                  'exempt': ['P/blocked/exact.dart'],
                },
              ],
              true,
            ),
            (null, false),
            (
              [
                {'select': <Object?>[]},
              ],
              false,
            ),
            (
              [
                {
                  'select': [<String, Object?>{}],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {'kind': 'directory'},
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {'path': <String, Object?>{}},
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {
                      'path': {'regex': '.*'},
                    },
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {
                      'path': {
                        'immediate_tokens': ['blocked'],
                      },
                    },
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {
                      'path': {
                        'prefix': 'P/',
                        'immediate_tokens': ['a/b'],
                      },
                    },
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {
                      'path': {'suffix': ''},
                    },
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'comparison': 'ascii',
                  'select': [
                    {'kind': 'main'},
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {'occupied': true},
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {'required': true},
                  ],
                },
              ],
              false,
            ),
            (
              [
                {
                  'select': [
                    {'kind': 'main'},
                  ],
                  'exempt': ['retired/'],
                },
              ],
              false,
            ),
          ])
            ({'forbidden_paths': paths}, valid),
          for (final (required, valid) in <(Object?, bool)>[
            ({'path': 'LICENSE'}, true),
            (
              {
                'template': 'lib/{package.name}.dart',
                'kind': 'file',
                'owner': 'app',
                'in_corpus': true,
                'public': true,
                'when': {
                  'has_current_owned_source': {
                    'profile': 'current',
                    'owner': 'other',
                  },
                },
              },
              true,
            ),
            (
              {
                'path': 'ENTRY',
                'public': false,
                'in_corpus': false,
                'when': 'always',
              },
              true,
            ),
            ({'path': 'ENTRY', 'template': '{package.name}'}, false),
            ({'path': 'ENTRY', 'kind': 'directory'}, false),
            ({'path': 'ENTRY', 'public': true}, false),
            ({'template': '{coordinate}'}, false),
            (
              {
                'path': 'ENTRY',
                'when': {
                  'has_current_owned_source': {'profile': 'current'},
                },
              },
              false,
            ),
            ({'path': 'ENTRY', 'extra': true}, false),
          ])
            (
              {
                'required_files': [
                  {
                    'project': 'app',
                    'root': './',
                    ...(required as Map<String, Object?>),
                  },
                ],
              },
              valid,
            ),
          for (final (exception, valid) in <(Object?, bool)>[
            (
              {
                'owner': 'app',
                'route': 'leaf',
                'shape': 'one',
                'coordinates': {'division': 'a', 'piece': 'b'},
              },
              true,
            ),
            (
              {
                'owner': 'app',
                'route': 'leaf',
                'source_root': 'src/',
                'shape': 'one',
                'coordinates': {'division': 'a', 'piece': 'b'},
              },
              true,
            ),
            (
              {'owner': 'app', 'route': 'leaf', 'special_path': 'x.dart'},
              false,
            ),
            (
              {'owner': 'app', 'route': 'leaf', 'special_template': 'x.dart'},
              false,
            ),
            ({'owner': 'app', 'route': 'leaf', 'template': '{piece}/'}, false),
            ({'owner': 'app', 'route': 'leaf', 'occupied': true}, false),
            (
              {
                'owner': 'app',
                'route': 'leaf',
                'coordinates': {'piece': null},
              },
              false,
            ),
            ({'owner': 'app'}, false),
          ])
            (
              {
                'routes': {'leaf': leafRoute},
                'discovery': {
                  'workspace': {
                    'project': 'app',
                    'bindings': ['./'],
                    'scope': ['./'],
                    'exclude': <String>[],
                    'source_roots': ['src/'],
                    'membership': {
                      'placements': [
                        {
                          'root': './',
                          'rows': <Object?>[],
                          'leaf_exceptions': [exception],
                        },
                      ],
                    },
                  },
                },
              },
              valid,
            ),
          for (final occupied in <Object?>[true, false, null, 'true'])
            (
              {
                'routes': {
                  'entry': {'path': './', 'match': 'parent'},
                },
                'discovery': {
                  'workspace': {
                    'project': 'app',
                    'bindings': ['./'],
                    'scope': ['./'],
                    'exclude': <String>[],
                    'source_roots': ['src/'],
                    'membership': {
                      'placements': [
                        {
                          'root': './',
                          'rows': [
                            {
                              'owner': 'app',
                              'route': 'entry',
                              'occupied': occupied,
                            },
                          ],
                        },
                      ],
                    },
                  },
                },
              },
              occupied is bool,
            ),
          for (final leaf in <Object?>[null, 1, 'bad/id'])
            (
              {
                'routes': {
                  'leaf': {...leafRoute, 'leaf': leaf},
                },
              },
              false,
            ),
          (
            {
              'routes': {
                'literal': {'path': './', 'match': 'parent', 'leaf': 'piece'},
              },
            },
            false,
          ),

          ({'discovery': <String, Object?>{}}, true),
          (
            {
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': ['./'],
                  'scope': ['./'],
                  'exclude': <Object?>[],
                  'source_roots': ['lib/'],
                },
              },
            },
            true,
          ),
          (
            {
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': ['./'],
                  'scope': ['./'],
                  'exclude': <Object?>[],
                  'source_roots': <Object?>[],
                },
              },
            },
            false,
          ),
          for (final (presence, admitted) in <(Object?, bool)>[
            (
              [
                {
                  'root': './',
                  'owner': 'app',
                  'main_required': ['http'],
                },
              ],
              true,
            ),
            (<Object?>[], true),
            (
              [
                {
                  'root': './',
                  'owner': 'app',
                  'main_required': ['bad-name'],
                },
              ],
              false,
            ),
            (
              [
                {
                  'root': './',
                  'owner': 'app',
                  'main_required': ['http'],
                  'required': <Object?>[],
                },
              ],
              false,
            ),
            (
              [
                {'root': './', 'owner': 'app'},
              ],
              false,
            ),
            (
              {
                'root': './',
                'owner': 'app',
                'main_required': ['http'],
              },
              false,
            ),
          ])
            (
              {
                'discovery': {
                  'workspace': {
                    'project': 'app',
                    'bindings': ['./'],
                    'scope': ['./'],
                    'exclude': <Object?>[],
                    'source_roots': ['lib/'],
                    'membership': {'declaration_presence': presence},
                  },
                },
              },
              admitted,
            ),
          for (final (rows, admitted) in <(Object?, bool)>[
            (
              [
                {'owner': 'app', 'route': 'entry'},
              ],
              true,
            ),
            (
              [
                {'owner': 'app', 'route': 'entry', 'source_root': 'source/'},
              ],
              true,
            ),
            (
              [
                {
                  'owner': 'app',
                  'route': 'entry',
                  'special_path': 'facade.dart',
                },
              ],
              true,
            ),
            (
              [
                {
                  'owner': 'app',
                  'route': 'entry',
                  'source_root': 'source/',
                  'special_path': 'facade.dart',
                },
              ],
              true,
            ),
            (
              [
                {
                  'owner': 'app',
                  'route': 'entry',
                  'special_template': '{package.name}.dart',
                },
              ],
              true,
            ),
            (
              [
                {
                  'owner': 'app',
                  'route': 'entry',
                  'special_template': '{package.name}.dart',
                  'special_path': 'fixed.dart',
                },
              ],
              false,
            ),
            (
              [
                {
                  'owner': 'app',
                  'route': 'entry',
                  'shape': 'one',
                  'coordinates': {'area': 'YES'},
                },
              ],
              true,
            ),
            (<Object?>[], true),
            (
              [
                {'owner': 'app', 'route': 'entry', 'unexpected': true},
              ],
              false,
            ),
            (
              [
                {'owner': 'app'},
              ],
              false,
            ),
            (
              [
                {'owner': 'app', 'route': 'entry', 'special_path': 1},
              ],
              false,
            ),
          ])
            (
              {
                'routes': {
                  'entry': {'path': './', 'match': 'parent'},
                },
                'discovery': {
                  'workspace': {
                    'project': 'app',
                    'bindings': ['./'],
                    'scope': ['./'],
                    'exclude': <Object?>[],
                    'source_roots': ['source/'],
                    'membership': {
                      'placements': [
                        {'root': './', 'rows': rows},
                      ],
                    },
                  },
                },
              },
              admitted,
            ),
          (
            {
              'routes': {
                'entry': {'path': './', 'match': 'prefix'},
              },
            },
            false,
          ),
          (
            {
              'routes': {
                'entry': {'path': './', 'match': 'parent', 'unknown': true},
              },
            },
            false,
          ),
          for (final (route, admitted) in <(Map<String, Object?>, bool)>[
            (
              {
                'template': 'src/{area}/{package.name}/',
                'match': 'parent',
                'coordinates': {
                  'area': {
                    'format': {
                      'first': ['A-Z'],
                      'rest': ['A-Z'],
                    },
                    'forbidden': ['NO'],
                    'values': ['YES'],
                  },
                },
                'shapes': {
                  'one': {
                    'required': ['area'],
                    'optional': <Object?>[],
                    'absent': <Object?>[],
                  },
                },
                'allowed_tuples': [
                  {'area': 'YES'},
                ],
              },
              true,
            ),
            (
              {
                'template': './',
                'match': 'subtree',
                'coordinates': <String, Object?>{},
                'shapes': {
                  'entry': {
                    'required': <Object?>[],
                    'optional': <Object?>[],
                    'absent': <Object?>[],
                  },
                },
              },
              true,
            ),
            (
              {
                'path': './',
                'template': './',
                'match': 'parent',
                'coordinates': <String, Object?>{},
                'shapes': <String, Object?>{},
              },
              false,
            ),
            (
              {
                'template': '{area}',
                'match': 'parent',
                'coordinates': <String, Object?>{},
              },
              false,
            ),
            for (final (text, admitted) in [('{area}', true), ('{area', false)])
              (
                {
                  'template': text,
                  'match': 'parent',
                  'coordinates': {
                    'area': {
                      'format': {
                        'first': ['a-z'],
                        'rest': ['a-z'],
                      },
                      'forbidden': <String>[],
                    },
                  },
                  'shapes': {
                    'one': {
                      'required': ['area'],
                      'optional': <String>[],
                      'absent': <String>[],
                    },
                  },
                },
                admitted,
              ),
          ])
            (
              {
                'routes': {'entry': route},
              },
              admitted,
            ),
          for (final (text, admitted) in [
            ('.', true),
            ('./', true),
            ('src/', true),
            ('', false),
            ('src//x/', false),
            ('src//', false),
          ])
            (
              {
                'routes': {
                  'entry': {
                    'template': text,
                    'match': 'parent',
                    'coordinates': <String, Object?>{},
                    'shapes': {
                      'one': {
                        'required': <String>[],
                        'optional': <String>[],
                        'absent': <String>[],
                      },
                    },
                  },
                },
              },
              admitted,
            ),
          ({'occupancy': <String, Object?>{}}, true),
          (
            {
              'occupancy': {'nodes': <Object?>[]},
            },
            true,
          ),
          (
            {
              'occupancy': {
                'nodes': ['app', 'app'],
                'owns': ['app', 'app'],
              },
            },
            true,
          ),
          for (final value in <Object?>[
            'app',
            [7],
            ['bad/id'],
            null,
          ])
            (
              {
                'occupancy': {'owns': value},
              },
              false,
            ),
          (null, false),
          ({'extra': true}, false),
          (
            {
              'occupancy': {'other': <Object?>[]},
            },
            false,
          ),
          (
            {
              'occupancy': {'nodes': 'app'},
            },
            false,
          ),
          (
            {
              'occupancy': {
                'nodes': [7],
              },
            },
            false,
          ),
          (
            {
              'occupancy': {
                'nodes': ['bad/id'],
              },
            },
            false,
          ),
        ]) {
          final policy = {
            'version': version,
            'projects': <Object?>[],
            'scope': <Object?>[],
            'exclude': <Object?>[],
            'nodes': [
              {
                'id': 'app',
                'responsibility': 'App',
                'owns': <Object?>[],
                'allows': <Object?>[],
                'public': <Object?>[],
                'routes': ['entry'],
              },
            ],
            if (version == 2) 'subsystems': <Object?>[],
            'structure': structure,
          };
          expect(
            schema.errors(policy),
            valid ? isEmpty : isNotEmpty,
            reason: '$version: $structure',
          );
        }
      }
    },
  );
  test('committed policy path derivative matches its schema source', () {
    final expected = renderPolicyPathPattern(
      File(policySchemaSource).readAsStringSync(),
    );
    expect(
      File(policyPathDerivative).readAsBytesSync(),
      orderedEquals(expected),
      reason:
          'Stale policy path derivative. Run '
          'dart run tool/validation/generate_policy_path_pattern.dart.',
    );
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
