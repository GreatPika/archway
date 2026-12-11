import 'package:archway/src/inspection/dart_project_format.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:test/test.dart';

import '../../tool/validation/json_schema.dart';

import 'contract_json.dart';

void main() {
  final schema = ContractSchema(
    readContractJson(Directory('contracts/json'), 'policy.schema.json'),
  );
  final leafRoute = _leafRoute();

  _testDirectoryBasenames(schema);
  _testStructureCases(
    'both policy dialects validate the top-level structure shape',
    schema,
    _structureCases,
  );
  _testStructureCases(
    'both policy dialects validate forbidden paths',
    schema,
    () => [..._forbiddenPathCases(), ..._immediatePrefixCases()],
  );
  _testRequiredFiles(schema);
  _testStructureCases(
    'both policy dialects validate literal and template routes',
    schema,
    () => _routeCases(leafRoute),
  );
  _testStructureCases(
    'both policy dialects validate discovery workspaces',
    schema,
    _discoveryCases,
  );
  _testStructureCases(
    'both policy dialects validate discovery membership and placements',
    schema,
    () => _membershipCases(leafRoute),
  );
  _testStructureCases(
    'both policy dialects accept only the bounded optional occupancy shape',
    schema,
    _occupancyCases,
  );
}

void _testRequiredFiles(ContractSchema schema) {
  _testStructureCases(
    'both policy dialects validate required files',
    schema,
    _requiredFileCases,
  );
  _testUnicodeTemplateAffixes();
}

void _testUnicodeTemplateAffixes() {
  test('both policy dialects load templates with Unicode line separators', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-template-policy-',
    );
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}/architecture.yaml');
    for (final version in [1, 2]) {
      for (final separator in [r'\u2028', r'\u2029']) {
        await file.writeAsString('''
version: $version
projects: [{id: app, adapter: dart, package_roots: ['./']}]
scope: []
exclude: []
nodes: []
${version == 2 ? 'subsystems: []' : ''}
external_dependencies:
  packages: [{project: app, root: './'}]
structure:
  required_files:
    - project: app
      root: './'
      template: "lib/pre$separator{package.name}${separator}post.dart"
''');
        final loaded = await loadPlan(
          RepositorySelection(root.path),
          format: dartProjectFormat,
        );
        expect(
          loaded.status,
          'ok',
          reason:
              'Policy $version with $separator: ${loaded.diagnostics.map((diagnostic) => (diagnostic.code, diagnostic.rulePointer))}',
        );
      }
    }
  });
}

const _directoryBasenamesKey = 'exclude_directory_basenames';

void _testDirectoryBasenames(ContractSchema schema) {
  test(
    'directory basename exclusions admit only literal portable components',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-basename-policy-',
      );
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/architecture.yaml');
      for (final version in [1, 2]) {
        for (final profile in [false, true]) {
          final pointer = profile
              ? '/structure/discovery/workspace/$_directoryBasenamesKey'
              : '/$_directoryBasenamesKey';
          for (final (value, failure) in _directoryBasenameCases(pointer)) {
            final policy = _directoryBasenamePolicy(
              version,
              value,
              profile: profile,
            );
            expect(
              await _directoryBasenameResult(schema, file, policy),
              _expectedBasenameResult(failure),
              reason: 'Policy $policy',
            );
          }
        }
      }
    },
  );
}

Future<List<Object?>> _directoryBasenameResult(
  ContractSchema schema,
  File file,
  Map<String, Object?> policy,
) async {
  await file.writeAsString(jsonEncode(policy));
  final loaded = await loadPlan(
    RepositorySelection(file.parent.path),
    format: dartProjectFormat,
  );
  return [
    schema.errors(policy).isEmpty,
    loaded.status,
    for (final diagnostic in loaded.diagnostics)
      (diagnostic.code, diagnostic.rulePointer),
  ];
}

List<Object?> _expectedBasenameResult((String, String)? failure) => [
  failure?.$1 != 'POLICY_SCHEMA_INVALID',
  failure == null ? 'ok' : 'invalid_policy',
  ?failure,
];

List<(Object?, (String, String)?)> _directoryBasenameCases(String pointer) => [
  (<String>['.dart_tool', 'Cache', 'café', 'Cache'], null),
  (<String>[], null),
  (null, ('POLICY_SCHEMA_INVALID', pointer)),
  (['valid', 7], ('POLICY_SCHEMA_INVALID', '$pointer/1')),
  ([''], ('POLICY_SCHEMA_INVALID', '$pointer/0')),
  (['.'], ('POLICY_SCHEMA_INVALID', '$pointer/0')),
  (['..'], ('POLICY_SCHEMA_INVALID', '$pointer/0')),
  (['prefix/name'], ('POLICY_SCHEMA_INVALID', '$pointer/0')),
  ([r'prefix\name'], ('POLICY_SCHEMA_INVALID', '$pointer/0')),
  (['name/'], ('POLICY_SCHEMA_INVALID', '$pointer/0')),
  (['cafe\u0301'], ('POLICY_PATH_INVALID', '$pointer/0')),
  (['CON'], ('POLICY_PATH_INVALID', '$pointer/0')),
];

Map<String, Object?> _directoryBasenamePolicy(
  int version,
  Object? value, {
  required bool profile,
}) => {
  'version': version,
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': <String>[],
  'exclude': <String>[],
  if (!profile) _directoryBasenamesKey: value,
  'nodes': <Object?>[],
  if (version == 2) 'subsystems': <Object?>[],
  if (profile)
    'structure': {
      'discovery': {
        'workspace': {
          'project': 'app',
          'bindings': <String>[],
          'scope': ['./'],
          'exclude': <String>[],
          _directoryBasenamesKey: value,
          'source_roots': ['lib/'],
        },
      },
    },
};

void _testStructureCases(
  String description,
  ContractSchema schema,
  List<(Object?, bool)> Function() cases,
) {
  test(description, () {
    for (final version in [1, 2]) {
      for (final (structure, valid) in cases()) {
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
  });
}

Map<String, Object?> _leafRoute() => {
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

List<(Object?, bool)> _structureCases() => [
  (<String, Object?>{}, true),
  (null, false),
  ({'extra': true}, false),
];

// The selector table places valid filters next to the malformed filters they distinguish.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
List<(Object?, bool)> _forbiddenPathCases() => [
  for (final (paths, valid) in <(Object?, bool)>[
    (<Object?>[], true),
    for (final axis in ['root', 'package_name', 'route', 'placement'])
      for (final withProfile in [false, true])
        (
          [
            {
              if (withProfile) 'profile': 'workspace',
              'select': [
                {'kind': 'source', axis: axis == 'root' ? './' : 'entry'},
              ],
            },
          ],
          withProfile,
        ),
    for (final axis in ['route', 'placement'])
      for (final kind in ['main', 'source', null])
        (
          [
            {
              'profile': 'workspace',
              'select': [
                {'kind': ?kind, axis: 'entry'},
              ],
            },
          ],
          kind != 'main',
        ),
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
];

List<(Object?, bool)> _immediatePrefixCases() => [
  for (final (container, prefix, valid) in [
    (null, 'blocked', false),
    ('P/', '', false),
    ('P/', 'a/b', false),
    ('P/', r'a\b', false),
    ('P/', 'a/\n', false),
    ('P/', '.blocked opt*', true),
  ])
    (
      {
        'forbidden_paths': [
          {
            'select': [
              {
                'path': {'prefix': ?container, 'immediate_prefix': prefix},
              },
            ],
          },
        ],
      },
      valid,
    ),
];

// The required-file rows keep the accepted predicates and mutually exclusive fields visible together.
// ignore: source-lines-of-code, halstead-volume
List<(Object?, bool)> _requiredFileCases() => [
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
          'has_current_owned_source': {'profile': 'current', 'owner': 'other'},
        },
      },
      true,
    ),
    for (final separator in ['\u2028', '\u2029']) ...[
      (
        {'template': 'lib/pre$separator{package.name}${separator}post.dart'},
        true,
      ),
      ({'template': 'lib/pre${separator}post/../{package.name}.dart'}, false),
    ],
    (
      {'path': 'ENTRY', 'public': false, 'in_corpus': false, 'when': 'always'},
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
];

// Literal and template rows compare accepted route forms with incompatible fields and malformed templates.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
List<(Object?, bool)> _routeCases(Map<String, Object?> leafRoute) => [
  (
    {
      'routes': {'leaf': leafRoute},
    },
    true,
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
    for (final coordinate in ['package_name', 'package.name'])
      (
        {
          'template': './',
          'match': 'parent',
          'coordinates': {
            coordinate: {
              'format': {
                'first': ['a-z'],
                'rest': ['a-z'],
              },
              'forbidden': <String>[],
            },
          },
          'shapes': {
            'one': {
              'required': <String>[],
              'optional': [coordinate],
              'absent': <String>[],
            },
          },
        },
        coordinate != 'package.name',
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
];

List<(Object?, bool)> _discoveryCases() => [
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
];

// The rows expose the discovery context required to reach each declaration and placement membership check.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
List<(Object?, bool)> _membershipCases(Map<String, Object?> leafRoute) => [
  for (final singular in [null, false, true])
    for (final nonRole in [
      <String>[],
      ['./'],
    ])
      (
        {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['./'],
              'scope': ['./'],
              'exclude': <String>[],
              'source_roots': ['lib/'],
              'membership': {'singular': ?singular, 'non_role': nonRole},
            },
          },
        },
        nonRole.isEmpty || singular == true,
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
    ({'owner': 'app', 'route': 'leaf', 'special_path': 'x.dart'}, false),
    ({'owner': 'app', 'route': 'leaf', 'special_template': 'x.dart'}, false),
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
                    {'owner': 'app', 'route': 'entry', 'occupied': occupied},
                  ],
                },
              ],
            },
          },
        },
      },
      occupied is bool,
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
        {'owner': 'app', 'route': 'entry', 'special_path': 'facade.dart'},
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
];

// The occupancy table varies only the shape and node identifiers permitted in this section.
// ignore: source-lines-of-code
List<(Object?, bool)> _occupancyCases() => [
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
];
