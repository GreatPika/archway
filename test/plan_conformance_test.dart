// Mixed format conformance uses both detached suppliers alongside the schema and policy seams.
// ignore_for_file: number-of-imports
import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/typescript/project_format.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/core/plan/reachability_glob.dart';
import 'package:archway/src/core/plan/repository_path.dart';
import 'package:archway/src/core/assessment/placement.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:test/test.dart';
import 'package:crypto/crypto.dart';

import '../tool/validation/json_schema.dart';
import 'plan/structure/placement_fixture.dart';

// Independent schema comparisons separate versioned forest and path shape from
// restricted YAML typing and normalized path semantics. Literal positive and
// competing-fault controls preserve original diagnostic pointers without coercion.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  for (final role in ['owner', 'constraint', 'targets']) {
    test('private scoped dependency $role pointer resolves the original leaf', () async {
      final root = await Directory.systemTemp.createTemp('archway-ts-pointer-');
      addTearDown(() => root.delete(recursive: true));
      const key = 'npm:@Scope/PKG';
      final policy = {
        ..._pathPolicy('owns', 'src/'),
        'projects': [
          {
            'id': 'ts',
            'adapter': 'typescript',
            'package_roots': ['./'],
            'tsconfig': 'tsconfig.json',
          },
        ],
        'external_dependencies': {
          if (role == 'owner') 'owners': {key: 'peer'},
          if (role == 'constraint')
            'packages': [
              {
                'project': 'ts',
                'root': './',
                'owner': 'app',
                'dependencies': {
                  'constraints': {
                    '@Scope/PKG': {
                      'source': 'path',
                      'roots': [
                        {'project': 'ts', 'root': './'},
                      ],
                      'entrypoint': 'src/entry.ts',
                    },
                  },
                },
              },
            ],
          if (role == 'targets')
            'modules': {
              'app': {
                'entrypoints': {
                  key: {
                    'targets': {
                      'allow': ['entry.ts'],
                    },
                  },
                },
              },
            },
        },
      };
      if (role == 'owner') {
        (policy['nodes'] as List<Object?>).add({
          'id': 'peer',
          'responsibility': 'Peer',
          'owns': ['peer/'],
          'allows': <String>[],
          'public': <String>[],
        });
      }
      await File('${root.path}/architecture.yaml')
          .writeAsString(jsonEncode(policy));
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([typescriptProjectFormat]),
      );
      expect(
        loaded.status,
        'ok',
        reason: '${loaded.diagnostics.map((d) => (d.code, d.rulePointer))}',
      );
      final plan = loaded.plan ?? fail('Expected an admitted Plan.');
      final pointer = role == 'constraint'
          ? plan
                .declarationConstraint('ts', './', 'dependencies', '@Scope/PKG')
                ?.pointer
          : plan
                .namedPermission('src/planned.ts', key, targetFile: 'hidden.ts')
                .decision
                .rulePointer;
      final expected = role == 'owner'
          ? '/external_dependencies/owners/npm:@Scope~1PKG'
          : role == 'constraint'
          ? '/external_dependencies/packages/0/dependencies/constraints/@Scope~1PKG'
          : '/external_dependencies/modules/app/entrypoints/npm:@Scope~1PKG/targets/allow';
      expect(pointer, expected);
      expect(
        _policyPointerValue(policy, expected),
        role == 'owner'
            ? 'peer'
            : role == 'constraint'
            ? {
                'source': 'path',
                'roots': [
                  {'project': 'ts', 'root': './'},
                ],
                'entrypoint': 'src/entry.ts',
              }
            : ['entry.ts'],
      );
    });
  }
  test('private catalog pointer escapes literal tilde before slash', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-catalog-pointer-',
    );
    addTearDown(() => root.delete(recursive: true));
    final format = ProjectFormat(
      adapterId: 'neutral',
      adapterLabel: 'Neutral',
      sourceExtensions: ['.src'],
      mainManifestBasename: 'manifest.yaml',
      declarationSections: {'dependencies': true},
      nativeNames: NativeNameAlphabet(
        starters: ['a', 'A'],
        continuations: ['a', 'A'],
      ),
      packageNamespace: 'pkg',
      additionalUseNamespaces: ['sys'],
      specifierComparison: SpecifierComparison.literal,
      useCatalogs: {
        'sys': UseCatalog({'literal': 'sys:a~/b'}),
      },
    );
    final policy = {
      ..._pathPolicy('owns', 'src/'),
      'projects': [
        {
          'id': 'alt',
          'adapter': 'neutral',
          'package_roots': ['./'],
        },
      ],
      'external_dependencies': {
        'modules': {
          'app': {
            'entrypoints': {
              'sys:a~/b': {
                'specifiers': {
                  'allow': ['literal'],
                },
              },
            },
          },
        },
      },
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
    final loaded = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([format]),
    );
    expect(loaded.status, 'ok');
    final plan = loaded.plan ?? fail('Expected an admitted Plan.');
    final pointer = plan
        .namedPermission('src/planned.src', 'sys:a~/b', specifier: 'other')
        .decision
        .rulePointer;
    const expected =
        '/external_dependencies/modules/app/entrypoints/sys:a~0~1b/specifiers/allow';
    expect(pointer, expected);
    expect(_policyPointerValue(policy, expected), ['literal']);
  });
  test('private use catalogs never demand physical entries', () async {
    final root = await Directory.systemTemp.createTemp('archway-ts-entries-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        ..._pathPolicy('owns', 'src/'),
        'projects': [
          {
            'id': 'dart',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
          {
            'id': 'ts',
            'adapter': 'typescript',
            'package_roots': ['./'],
            'tsconfig': 'tsconfig.json',
          },
        ],
        'external_dependencies': {
          'modules': {
            'app': {
              'entrypoints': {
                for (final key in [
                  'npm:pkg',
                  'node:fs/promises',
                  'ts_lib:es2022',
                  'dart:async',
                ])
                  key: {
                    'targets': {
                      'allow': ['entry.ts'],
                    },
                  },
              },
            },
          },
        },
      }),
    );
    final loaded = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat, typescriptProjectFormat]),
    );
    expect(loaded.status, 'ok');
    final plan = loaded.plan ?? fail('Expected an admitted Plan.');
    expect(plan.entryFileKeysFor('ts'), {'npm:pkg'});
    expect(plan.entryFileKeysFor('dart'), {'dart:async'});
    expect(
      plan
          .namedPermission('src/planned.ts', 'node:fs/promises')
          .decision
          .decision,
      'undetermined',
    );
    expect(
      plan.namedPermission('src/planned.ts', 'ts_lib:es2022').decision.decision,
      'undetermined',
    );
  });
  test(
    'private TypeScript package bindings retain native sections and pointers',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-ts-declarations-',
      );
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          ..._pathPolicy('owns', 'src/'),
          'projects': [
            {
              'id': 'ts',
              'adapter': 'typescript',
              'package_roots': ['./'],
              'tsconfig': 'tsconfig.json',
            },
          ],
          'external_dependencies': {
            'packages': [
              {
                'project': 'ts',
                'root': './',
                for (final section in [
                  'dependencies',
                  'dev_dependencies',
                  'peer_dependencies',
                  'optional_dependencies',
                  'overrides',
                ])
                  section: {
                    'allow': ['@0.scope/-pkg.name'],
                  },
              },
            ],
          },
        }),
      );
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([typescriptProjectFormat]),
      );
      expect(loaded.status, 'ok');
      for (final section in [
        'dependencies',
        'dev_dependencies',
        'peer_dependencies',
        'optional_dependencies',
        'overrides',
      ]) {
        final plan = loaded.plan ?? fail('Expected an admitted Plan.');
        final denied = plan.declarationPermission('ts', './', section, 'other');
        expect(denied.decision, 'denied');
        expect(
          denied.rulePointer,
          '/external_dependencies/packages/0/$section/allow',
        );
      }
    },
  );
  for (final (key, specifier) in [
    ('npm:0.head', 'mapped/alias'),
    ('npm:@0.scope/-pkg.name', 'mapped/alias'),
    ('node:fs/promises', 'fs/promises'),
    ('node:test', 'node:test'),
    ('ts_lib:es2022.array', 'ES2022.ARRAY'),
  ]) {
    test('private mixed Plan admits and queries full key $key', () async {
      final root = await Directory.systemTemp.createTemp('archway-ts-plan-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          ..._pathPolicy('owns', 'src/'),
          'projects': [
            {
              'id': 'dart',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
            {
              'id': 'ts',
              'adapter': 'typescript',
              'package_roots': ['./'],
              'tsconfig': 'tsconfig.json',
            },
          ],
          'external_dependencies': {
            'modules': {
              'app': {
                'allow': [key],
                'entrypoints': {
                  key: {
                    'specifiers': {
                      'allow': [specifier],
                    },
                  },
                },
              },
            },
          },
          'examples': [
            {
              'from': 'src/planned.ts',
              'to': {'dependency': key, 'specifier': specifier},
              'expect': 'allowed',
            },
          ],
        }),
      );
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat, typescriptProjectFormat]),
        evaluateExamples: true,
      );
      expect(
        loaded.status,
        'ok',
        reason:
            '${loaded.diagnostics.map((d) => (d.code, d.rulePointer, d.message))}',
      );
      final plan = loaded.plan ?? fail('Expected an admitted Plan.');
      expect(
        plan
            .namedPermission('src/planned.ts', key, specifier: specifier)
            .decision
            .decision,
        'allowed',
      );
      final literal = plan
          .namedPermission('src/planned.ts', key, specifier: '$specifier/other')
          .decision;
      expect(literal.decision, 'denied');
      expect(
        literal.rulePointer,
        '/external_dependencies/modules/app/entrypoints/${key.replaceAll('/', '~1')}/specifiers/allow',
      );
      expect(
        plan.namedPermission('src/planned.ts', 'npm:other').decision.decision,
        'denied',
      );
      expect(plan.isSourcePath('src/planned.d.mts'), isTrue);
      expect(plan.isSourcePath('src/planned.dart'), isTrue);
    });
  }
  test(
    'direct closed shapes distinguish exact-file semantics from schema shape',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-direct-shape-matrix-',
      );
      addTearDown(() => root.delete(recursive: true));
      final source = [
        {'path': 'src/'},
      ];
      final targets = [
        {'dependency': 'package:river', 'target_file': 'entry.dart'},
      ];
      final valid = <String, Object?>{'from': source, 'to': targets};
      for (final (rule, eligible, code, suffix)
          in <(Map<String, Object?>, bool, String?, String?)>[
            (valid, true, null, null),
            (
              {...valid, 'from': <Object?>[]},
              false,
              'POLICY_SCHEMA_INVALID',
              '/from',
            ),
            (
              {...valid, 'extra': true},
              false,
              'POLICY_SCHEMA_INVALID',
              '/extra',
            ),
            (
              {
                ...valid,
                'from': [
                  {'subsystem': 'app'},
                ],
              },
              true,
              'POLICY_SCHEMA_INVALID',
              '/from/0/subsystem',
            ),
            (
              {
                ...valid,
                'to': [
                  {'path': 'src/', 'extra': true},
                ],
              },
              false,
              'POLICY_SCHEMA_INVALID',
              '/to/0/extra',
            ),
            (
              {
                ...valid,
                'to': [
                  {'path': 'src/', 'a/b~c': true, 'later': true},
                ],
              },
              false,
              'POLICY_SCHEMA_INVALID',
              '/to/0/a~1b~0c',
            ),
            (
              {
                ...valid,
                'to': [42],
              },
              false,
              'POLICY_SCHEMA_INVALID',
              '/to/0',
            ),
            (
              {
                ...valid,
                'to': [
                  {'path': 'src/', 'module': 'app'},
                ],
              },
              false,
              'POLICY_SCHEMA_INVALID',
              '/to/0',
            ),
            (
              {
                ...valid,
                'to': [
                  {'subsystem': 'app'},
                ],
              },
              false,
              'POLICY_SCHEMA_INVALID',
              '/to/0/subsystem',
            ),
            (
              {
                ...valid,
                'except_from': [
                  {'path': 'src/bridge/'},
                ],
              },
              true,
              'POLICY_PATH_INVALID',
              '/except_from/0/path',
            ),
            (
              {
                ...valid,
                'to': [
                  {'dependency': 'package:river', 'target_file': 'entry/..'},
                ],
              },
              true,
              'POLICY_PATH_INVALID',
              '/to/0/target_file',
            ),
          ]) {
        final policy = {
          ..._pathPolicy('owns', 'src/'),
          'forbidden_dependencies': {'boundary': rule},
        };
        expect(_policyContract().errors(policy).isEmpty, eligible);
        await File('${root.path}/architecture.yaml')
            .writeAsString(_asPolicyYaml(policy));
        final result = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
        );
        expect(result.status, code == null ? 'ok' : 'invalid_policy');
        if (code != null) {
          expect(result.diagnostics.single.code, code);
          expect(
            result.diagnostics.single.rulePointer,
            '/forbidden_dependencies/boundary$suffix',
          );
        }
      }
    },
  );
  test('direct named admission retains a bound alternate vocabulary', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-direct-format-',
    );
    addTearDown(() => root.delete(recursive: true));
    for (final namespace in ['lib', 'package']) {
      final format = ProjectFormat(
        specifierComparison: SpecifierComparison.uriHead,
        adapterId: 'neutral',
        adapterLabel: 'Neutral',
        sourceExtensions: ['.src'],
        mainManifestBasename: 'manifest.yaml',
        declarationSections: {'dependencies': true},
        nativeNames: NativeNameAlphabet(
          allowsScopes: true,
          starters: ['a', 'A'],
          continuations: ['a', 'A', '0', '-'],
        ),
        packageNamespace: namespace,
        additionalUseNamespaces: ['sys'],
      );
      final selector = '$namespace:@a/a';
      expect(format.admitsUseSpecifier(selector, '$selector/file.src'), isTrue);
      expect(format.admitsUseSpecifier(selector, selector), isTrue);
      expect(
        format.admitsUseSpecifier(selector, '$namespace:@a/aa/file.src'),
        isFalse,
      );
      expect(
        format.admitsUseSpecifier(selector, '$namespace:@aa/a/file.src'),
        isFalse,
      );
      for (final (name, exact, accepted) in [
        ('a', false, true),
        ('a-a', false, true),
        ('-a', false, false),
        ('@a/a-a', true, true),
        ('@a/a', false, true),
        ('@/a', false, false),
        ('@a/', false, false),
        ('@a/a/a', false, false),
        ('a/a', false, false),
        ('@a/..', false, false),
        ('@a/b', false, false),
        ('b', false, false),
        ('a', true, true),
        ('b', true, false),
      ]) {
        await File('${root.path}/architecture.yaml').writeAsString(
          _asPolicyYaml({
            ..._pathPolicy('scope', './'),
            'projects': [
              {
                'id': 'app',
                'adapter': format.adapterId,
                'package_roots': ['./'],
              },
            ],
            'forbidden_dependencies': {
              'bound': {
                'from': [
                  {'path': 'src/'},
                ],
                'to': [
                  {
                    'dependency': '$namespace:$name',
                    if (exact) 'target_file': 'entry.src',
                  },
                ],
              },
            },
          }),
        );
        final result = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([format]),
        );
        expect(
          result.status,
          accepted ? 'ok' : 'invalid_policy',
          reason: '$namespace:$name exact=$exact',
        );
        if (!accepted) {
          expect(result.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
          expect(
            result.diagnostics.single.rulePointer,
            '/forbidden_dependencies/bound/to/0/dependency',
          );
        }
      }
    }
  });
  test('direct selectors use effective ownership ancestry and rule-local exceptions', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-direct-selectors-',
    );
    addTearDown(() => root.delete(recursive: true));
    final policy = <String, Object?>{
      'version': 5,
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': ['lib/', 'lib2/'],
      'exclude': ['lib/app/excluded/'],
      'subsystems': [
        {'id': 'outer', 'responsibility': 'Outer'},
        {'id': 'inner', 'parent': 'outer', 'responsibility': 'Inner'},
      ],
      'nodes': [
        {
          'id': 'app',
          'parent': 'inner',
          'responsibility': 'App',
          'owns': ['lib/app/'],
          'allows': ['core'],
          'public': <Object?>[],
        },
        {
          'id': 'core',
          'responsibility': 'Core',
          'owns': ['lib/core/'],
          'allows': <Object?>[],
          'public': ['lib/core/api.dart'],
        },
        {
          'id': 'outside',
          'responsibility': 'Outside',
          'owns': ['lib2/'],
          'allows': ['core'],
          'public': <Object?>[],
        },
      ],
      'forbidden_dependencies': {
        'first': {
          'from': [
            {'subsystem': 'outer'},
          ],
          'to': [
            {'module': 'core'},
          ],
          'except_from': [
            {'path': 'lib/app/./bridge.dart'},
          ],
        },
        'second': {
          'from': [
            {'path': 'lib/'},
          ],
          'to': [
            {'path': 'lib/core/api.dart'},
          ],
        },
      },
    };
    final file = File('${root.path}/architecture.yaml');
    await file.writeAsString(_asPolicyYaml(policy));
    final result = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(result.status, 'ok');
    final plan = result.plan;
    expect(plan, isNotNull);
    if (plan == null) return;
    for (final (source, decision, pointer) in <(String, String, String?)>[
      ('lib/app/client.dart', 'denied', '/forbidden_dependencies/first'),
      ('lib/app/bridge.dart', 'denied', '/forbidden_dependencies/second'),
      ('lib/app/bridge2.dart', 'denied', '/forbidden_dependencies/first'),
      ('lib2/client.dart', 'allowed', null),
      ('lib/app/excluded/client.dart', 'undetermined', null),
    ]) {
      final verdict = plan.pathPermission(source, 'lib/core/api.dart').decision;
      expect(
        [verdict.decision, verdict.rulePointer],
        [decision, pointer],
        reason: source,
      );
    }
    (policy['forbidden_dependencies'] as Map<String, Object?>).remove('second');
    await file.writeAsString(_asPolicyYaml(policy));
    final fallback = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(
      fallback.plan
          ?.pathPermission('lib/app/bridge.dart', 'lib/core/api.dart')
          .decision
          .reason,
      'declared_allow',
    );
    ((policy['nodes'] as List<Map<String, Object?>>).first)['allows'] =
        <Object?>[];
    await file.writeAsString(_asPolicyYaml(policy));
    final withoutGrant = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(
      withoutGrant.plan
          ?.pathPermission('lib/app/bridge.dart', 'lib/core/api.dart')
          .decision
          .rulePointer,
      '/nodes/0/allows',
    );
  });
  test('direct rules retain semantic and malformed field pointers', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-direct-errors-',
    );
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}/architecture.yaml');
    for (final (selector, code, suffix) in <(Object?, String, String)>[
      ({'path': 'src/*'}, 'POLICY_PATH_INVALID', '/from/0/path'),
      ({'module': 'missing'}, 'POLICY_SCHEMA_INVALID', '/from/0/module'),
      ({'path': 42}, 'POLICY_SCHEMA_INVALID', '/from/0/path'),
    ]) {
      await file.writeAsString(
        _asPolicyYaml({
          ..._pathPolicy('scope', './'),
          'forbidden_dependencies': {
            'boundary': {
              'from': [selector],
              'to': [
                {'dependency': 'dart:io'},
              ],
            },
          },
        }),
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'invalid_policy');
      expect(result.diagnostics.single.code, code);
      expect(
        result.diagnostics.single.rulePointer,
        '/forbidden_dependencies/boundary$suffix',
      );
    }
  });
  test(
    'direct local ban precedes same-owner permission for planned files',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-direct-local-',
      );
      addTearDown(() => root.delete(recursive: true));
      final policy = {
        ..._pathPolicy('owns', 'src/'),
        'forbidden_dependencies': {
          'boundary': {
            'from': [
              {'path': 'src/'},
            ],
            'to': [
              {'path': 'src/private/'},
            ],
            'except_from': [
              {'path': 'src/bridge.dart'},
            ],
          },
        },
      };
      await File('${root.path}/architecture.yaml')
          .writeAsString(_asPolicyYaml(policy));
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'ok');
      final plan = result.plan;
      expect(plan, isNotNull);
      if (plan == null) return;
      final denied = plan.pathPermission(
        'src/client.dart',
        'src/private/value.dart',
      );
      expect(
        (
          denied.decision.decision,
          denied.decision.reason,
          denied.decision.rulePointer,
        ),
        ('denied', 'not_allowed', '/forbidden_dependencies/boundary'),
      );
      expect(
        plan
            .pathPermission('src/bridge.dart', 'src/private/value.dart')
            .decision
            .decision,
        'allowed',
      );
      expect(
        plan
            .pathPermission('src/client.dart', 'src/private2/value.dart')
            .decision
            .decision,
        'allowed',
      );
      final unknown = plan
          .pathPermission('outside.dart', 'src/private/value.dart')
          .decision;
      expect(
        (unknown.decision, unknown.reason, unknown.rulePointer),
        ('undetermined', 'ownership_unknown', null),
      );
    },
  );
  test('direct dependency rule admits its closed selector shapes', () async {
    final root = await Directory.systemTemp.createTemp('archway-direct-shape-');
    addTearDown(() => root.delete(recursive: true));
    final policy = {
      ..._pathPolicy('scope', './'),
      'forbidden_dependencies': {
        'no_io': {
          'from': [
            {'path': 'src/'},
          ],
          'to': [
            {'dependency': 'dart:io'},
          ],
          'except_from': [
            {'path': 'src/bridge.dart'},
          ],
        },
      },
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(_asPolicyYaml(policy));
    final result = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(result.status, 'ok');
    expect(_policyContract().errors(policy), isEmpty);
  });
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'external dependency block and module lists have closed shapes',
    () => _expectExternalDependencyShapes(<(Object?, String?)>[
      (<String, Object?>{}, null),
      ({'modules': <String, Object?>{}}, null),
      (
        {
          'modules': {'client': <String, Object?>{}},
        },
        null,
      ),
      (
        {
          'modules': {
            'client': {'deny': <String>[]},
          },
        },
        null,
      ),
      (
        {
          'modules': {
            'client': {
              'deny': [
                'package:river',
                'package:_Z9',
                'dart:io',
                'dart:_Ordinary7',
              ],
            },
          },
        },
        null,
      ),
      for (final invalid in <Object?>[null, 'package:river', 3])
        (
          {
            'modules': {
              'client': {'allow': invalid},
            },
          },
          '/external_dependencies/modules/client/allow',
        ),
      (null, '/external_dependencies'),
      ({'extra': <String, Object?>{}}, '/external_dependencies/extra'),
      ({'modules': null}, '/external_dependencies/modules'),
      (
        {
          'modules': {'client': null},
        },
        '/external_dependencies/modules/client',
      ),
      (
        {
          'modules': {
            'client': {'deny': null},
          },
        },
        '/external_dependencies/modules/client/deny',
      ),
      (
        {
          'modules': {
            'client': {'deny': 'package:river'},
          },
        },
        '/external_dependencies/modules/client/deny',
      ),
      (
        {
          'modules': {
            'client': {'denny': <Object?>[]},
          },
        },
        '/external_dependencies/modules/client/denny',
      ),
      (
        {
          'modules': {
            'client': {'allow': <Object?>[]},
          },
        },
        null,
      ),
      (
        {
          'modules': {
            'client': {
              'required': ['package:river'],
            },
          },
        },
        '/external_dependencies/modules/client/required',
      ),
      for (final field in ['allow', 'deny'])
        for (final token in <Object?>[
          null,
          3,
          'river',
          'dart:',
          'dart:1bad',
          ' dart:io',
          'dart:io/io.dart',
          'dart:io?x',
          'dart:i%6f',
          'dart:io#x',
          'dart:*',
          'dart:io\n',
          'package:1bad',
          ' package:river',
          'package:river/',
          'package:river?x',
          'package:r%69ver',
          'package:river#x',
          'package:*',
          'package:river\n',
        ])
          (
            {
              'modules': {
                'client': {
                  field: [token],
                },
              },
            },
            '/external_dependencies/modules/client/$field/0',
          ),
    ]),
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'qualified entrypoints, targets and specifiers have closed shapes',
    () => _expectExternalDependencyShapes(<(Object?, String?)>[
      for (final entries in <Map<String, Object?>>[
        {},
        {'package:river': <String, Object?>{}},
        {
          'package:river': {'targets': <String, Object?>{}},
        },
        {
          'package:river': {
            'targets': {'allow': <String>[]},
          },
        },
        {
          'package:river': {
            'targets': {
              'deny': [r'a\..\api.dart', 'é.dart', 'e\u0301.dart', 'A%#.dart'],
            },
          },
        },
        for (final key in ['dart:io', 'dart:ui'])
          {
            key: {
              'targets': {
                'allow': ['lib/../lib/io/io.dart', 'ui/ui.dart'],
                'deny': <String>[],
              },
            },
          },
        {
          'dart:io': {'specifiers': <String, Object?>{}},
        },
        {
          'package:river': {
            'specifiers': {
              'allow': <String>[],
              'deny': [' ', r'..\a', 'e\u0301', 'a/../b', '%61', '~/#'],
            },
          },
        },
      ])
        (
          {
            'modules': {
              'client': {'entrypoints': entries},
            },
          },
          null,
        ),
      for (final (entries, suffix) in <(Object?, String)>[
        (null, ''),
        (<Object?>[], ''),
        ({'npm:@scope/river': <String, Object?>{}}, '/npm:@scope~1river'),
        (
          {'package:river/file.dart': <String, Object?>{}},
          '/package:river~1file.dart',
        ),
        ({'dart:io': null}, '/dart:io'),
        (
          {
            'package:river': {'targets': null},
          },
          '/package:river/targets',
        ),
        (
          {
            'package:river': {
              'targets': {'required': <String>[]},
            },
          },
          '/package:river/targets/required',
        ),
        for (final path in ['', '/api.dart', '*.dart'])
          (
            {
              'package:river': {
                'targets': {
                  'allow': [path],
                },
              },
            },
            '/package:river/targets/allow/0',
          ),

        (
          {
            'dart:io': {'targets': null},
          },
          '/dart:io/targets',
        ),
        (
          {
            'dart:io': {'specifiers': null},
          },
          '/dart:io/specifiers',
        ),
        (
          {
            'dart:io': {
              'specifiers': {'required': <String>[]},
            },
          },
          '/dart:io/specifiers/required',
        ),
        (
          {
            'dart:io': {
              'specifiers': {'deny': ''},
            },
          },
          '/dart:io/specifiers/deny',
        ),
        (
          {
            'dart:io': {
              'specifiers': {
                'allow': [''],
              },
            },
          },
          '/dart:io/specifiers/allow/0',
        ),
        (
          {
            'dart:io': {
              'specifiers': {
                'deny': [7],
              },
            },
          },
          '/dart:io/specifiers/deny/0',
        ),
      ])
        (
          {
            'modules': {
              'client': {'entrypoints': entries},
            },
          },
          '/external_dependencies/modules/client/entrypoints$suffix',
        ),
    ]),
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'package owner selectors and module IDs have closed shapes',
    () => _expectExternalDependencyShapes(<(Object?, String?)>[
      ({'owners': <String, Object?>{}}, null),
      (
        {
          'owners': {'package:river': 'client', 'package:_Z9': 'store'},
        },
        null,
      ),
      for (final invalid in <Object?>[null, [], 'client', 3])
        ({'owners': invalid}, '/external_dependencies/owners'),
      for (final owner in <Object?>[null, 3, [], {}, '', 'client/other'])
        (
          {
            'owners': {'package:river': owner},
          },
          '/external_dependencies/owners/package:river',
        ),
      for (final selector in [
        'dart:io',
        'river',
        'package:',
        'package:1bad',
        ' package:river',
        'package:river/',
        'package:river?x',
        'package:r%69ver',
        'package:river#x',
        'package:*',
        'package:river\n',
        'package:~bad/key',
      ])
        (
          {
            'owners': {selector: 'client'},
          },
          '/external_dependencies/owners/${selector.replaceAll('~', '~0').replaceAll('/', '~1')}',
        ),
    ]),
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'central declarations and root references have closed shapes',
    () => _expectExternalDependencyShapes(<(Object?, String?)>[
      ({'declarations': <String, Object?>{}}, null),
      (
        {
          'declarations': {'package:http': <Object?>[]},
        },
        null,
      ),
      (
        {
          'declarations': {
            'package:http': [
              {'project': 'fixture', 'root': './'},
            ],
          },
          'packages': [
            {'project': 'fixture', 'root': './', 'owner': 'client'},
          ],
        },
        null,
      ),
      for (final key in ['http', 'dart:io', 'npm:http', 'package:@scope/x'])
        (
          {
            'declarations': {key: <Object?>[]},
          },
          '/external_dependencies/declarations/${key.replaceAll('/', '~1')}',
        ),
      ({'declarations': null}, '/external_dependencies/declarations'),
      (
        {
          'declarations': {'package:http': <String, Object?>{}},
        },
        '/external_dependencies/declarations/package:http',
      ),
      for (final (reference, pointer) in <(Object?, String)>[
        (null, ''),
        ({'project': 'fixture'}, '/root'),
        ({'project': 7, 'root': './'}, '/project'),
        ({'project': 'fixture', 'root': '/outside'}, '/root'),
        ({'project': 'fixture', 'root': './', 'owner': 'client'}, '/owner'),
      ])
        (
          {
            'declarations': {
              'package:http': [reference],
            },
          },
          '/external_dependencies/declarations/package:http/0$pointer',
        ),
    ]),
  );
  // The fixture callback below asserts owning results; DCM does not follow assertions across this call.
  // ignore: missing-test-assertion
  test(
    'bare package sections and path constraints have closed shapes',
    () => _expectExternalDependencyShapes(<(Object?, String?)>[
      ({'packages': <Object?>[]}, null),
      (
        {
          'packages': [
            {
              'project': 'fixture',
              'root': 'nested/',
              'dependencies': {
                'allow': ['_Z9'],
                'deny': ['unused'],
              },
            },
          ],
        },
        null,
      ),
      for (final sections in [
        <String, Object?>{},
        {'dev_dependencies': <String, Object?>{}},
        {
          'owner': 'client',
          'dependencies': {
            'constraints': {
              'core': {
                'source': 'path',
                'roots': [
                  {'project': 'fixture', 'root': './'},
                ],
                'entrypoint': 'lib/store/api.dart',
              },
            },
          },
        },
        {'dependency_overrides': <String, Object?>{}, 'owner': 'client'},
        {
          'dependencies': {'required': <String>[]},
        },
        {
          'dev_dependencies': {'required': <String>[]},
        },
        for (final section in ['dependencies', 'dev_dependencies'])
          {
            'owner': 'client',
            section: {
              'required': ['_Z9', '_Z9'],
            },
          },
        {
          'dependency_overrides': {
            'allow': <String>[],
            'deny': ['_Z9', '_Z9'],
          },
        },
        {
          'dependencies': <String, Object?>{},
          'dev_dependencies': {'allow': <String>[]},
        },
      ])
        (
          {
            'packages': [
              {'project': 'fixture', 'root': './', ...sections},
            ],
          },
          null,
        ),
      for (final (fields, pointer) in <(Map<String, Object?>, String)>[
        for (final (constraint, suffix) in <(Map<String, Object?>, String)>[
          (
            {
              'source': 'npm',
              'roots': [
                {'project': 'fixture', 'root': './'},
              ],
              'entrypoint': 'lib/api.dart',
            },
            'core/source',
          ),
          (
            {
              'source': 'path',
              'roots': <Object?>[],
              'entrypoint': 'lib/api.dart',
            },
            'core/roots',
          ),
          (
            {
              'source': 'path',
              'roots': [
                {'project': 'fixture', 'root': './'},
              ],
              'entrypoint': null,
            },
            'core/entrypoint',
          ),
          (
            {
              'source': 'path',
              'roots': [
                {'project': 'fixture', 'root': './'},
              ],
              'entrypoint': 'lib/api.dart',
              'extra': null,
            },
            'core/extra',
          ),
        ])
          (
            {
              'dependency_overrides': {
                'constraints': {'core': constraint},
              },
            },
            'dependency_overrides/constraints/$suffix',
          ),
        (
          {
            'dependencies': {
              'constraints': {
                '@scope/core': {
                  'source': 'path',
                  'roots': [
                    {'project': 'fixture', 'root': './'},
                  ],
                  'entrypoint': 'lib/api.dart',
                },
              },
            },
          },
          'dependencies/constraints/@scope~1core',
        ),

        ({'dependency_overrides': null}, 'dependency_overrides'),
        (
          {
            'dependency_overrides': {
              'required': ['needed'],
            },
          },
          'dependency_overrides/required',
        ),
        (
          {
            'dependency_overrides': {'constraints': null},
          },
          'dependency_overrides/constraints',
        ),
        (
          {
            'dependency_overrides': {
              'deny': ['npm:river'],
            },
          },
          'dependency_overrides/deny/0',
        ),
        (
          {
            'dependency_overrides': {
              'deny': ['@scope/river'],
            },
          },
          'dependency_overrides/deny/0',
        ),
        (
          {
            'dependency_overrides': {
              'allow': ['bad-name'],
            },
          },
          'dependency_overrides/allow/0',
        ),
        for (final owner in <Object?>[null, 7, [], {}, '', 'bad/name'])
          ({'dependencies': <String, Object?>{}, 'owner': owner}, 'owner'),
        for (final section in ['dependencies', 'dev_dependencies'])
          for (final invalid in <Object?>[null, 'http', 7, {}])
            (
              {
                section: {'required': invalid},
              },
              '$section/required',
            ),
        (
          {
            'dependency_overrides': <String, Object?>{},
            'roles': <String, Object?>{},
          },
          'roles',
        ),

        ({'dev_dependencies': null}, 'dev_dependencies'),
        ({'dependencies': null}, 'dependencies'),
        ({'dev_dependencies': []}, 'dev_dependencies'),
        ({'dependencies': {}, 'other_dependencies': {}}, 'other_dependencies'),
        (
          {
            'dependencies': {},
            'dev_dependencies': {'allow': null},
          },
          'dev_dependencies/allow',
        ),
        (
          {
            'dev_dependencies': {
              'deny': ['bad-name'],
            },
          },
          'dev_dependencies/deny/0',
        ),
      ])
        (
          {
            'packages': [
              {'project': 'fixture', 'root': './', ...fields},
            ],
          },
          '/external_dependencies/packages/0/$pointer',
        ),
      for (final field in ['allow', 'deny', 'required'])
        for (final token in <Object?>[
          null,
          7,
          '',
          'package:river',
          'dart:io',
          '@scope/pkg',
          '1bad',
          'bad-name',
          'river/x',
          'river\n',
          'réseau',
        ])
          (
            {
              'packages': [
                {
                  'project': 'fixture',
                  'root': './',
                  'dependencies': {
                    field: [token],
                  },
                },
              ],
            },
            '/external_dependencies/packages/0/dependencies/$field/0',
          ),
    ]),
  );
  _pathShapeConformance();
  _pathOrderConformance();
  _pathBoundaryConformance();
  test(
    'forest shape admission agrees with the portable versioned contract',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-forest-shape-',
      );
      addTearDown(() => root.delete(recursive: true));
      final schema = ContractSchema(
        jsonDecode(
          await File('contracts/json/policy.schema.json').readAsString(),
        ) as Map<String, Object?>,
      );
      final group = {'id': 'group', 'responsibility': 'Group'};
      for (final (changes, pointer) in <(Map<String, Object?>, String?)>[
        ({}, null),
        (
          {
            'subsystems': [
              {
                ...group,
                'layers': [
                  {
                    'id': 'only',
                    'members': ['child'],
                  },
                ],
              },
              {'id': 'child', 'responsibility': 'Child', 'parent': 'group'},
            ],
          },
          null,
        ),
        ({'subsystems': <Object?>[]}, null),
        ({'version': 1}, '/version'),
        ({'subsystems': null}, '/subsystems'),
        (
          {
            'subsystems': [
              {...group, 'parent': null},
            ],
          },
          '/subsystems/0/parent',
        ),
        (
          {
            'subsystems': [
              {...group, 'parent': 1},
            ],
          },
          '/subsystems/0/parent',
        ),
        (
          {
            'subsystems': [
              {...group, 'responsibility': ''},
            ],
          },
          '/subsystems/0/responsibility',
        ),
        (
          {
            'subsystems': [
              {...group, 'id': '1bad'},
            ],
          },
          '/subsystems/0/id',
        ),
        for (final key in ['layers', 'owns', 'allows', 'public', 'contracts'])
          (
            {
              'subsystems': [
                {...group, key: <Object?>[]},
              ],
            },
            '/subsystems/0/$key',
          ),
      ]) {
        final policy = {
          'version': 5,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': <Object?>[],
          'subsystems': [group],
          ...changes,
        };
        await File('${root.path}/architecture.yaml')
            .writeAsString(jsonEncode(policy));
        final result = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
        );
        expect(schema.errors(policy).isEmpty, pointer == null);
        expect(result.status, pointer == null ? 'ok' : 'invalid_policy');
        if (pointer == null) {
          expect(result.plan?.nodeCount, 0);
          expect(result.diagnostics, isEmpty);
        } else {
          expect(result.plan, isNull);
          expect(
            result.diagnostics.single.code,
            pointer == '/version'
                ? 'POLICY_VERSION_UNSUPPORTED'
                : 'POLICY_SCHEMA_INVALID',
          );
          expect(result.diagnostics.single.rulePointer, pointer);
        }
      }
    },
  );
  test('restricted YAML rejects syntax constructs before shape validation', () async {
    final root = await Directory.systemTemp.createTemp('archway-yaml-');
    addTearDown(() => root.delete(recursive: true));
    const empty =
        'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n';
    for (final source in [
      '$empty---\n$empty',
      '${empty}version: 5\n',
      'version: 5\nsubsystems: []\nprojects: [{id: a, id: b}]\nscope: []\nexclude: []\nnodes: []\n',
      '${empty}1: ignored\n',
      '${empty}extra: {false: ignored}\n',
      'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: [{id: app, 42: wrong}]\n',
      '${empty}extra: {<<: ignored}\n',
      '${empty}extra: .nan\n',
      '${empty}extra: .inf\n',
      '${empty}extra: -.Inf\n',
      'version: 5\nsubsystems: []\nprojects: &empty []\nscope: *empty\nexclude: []\nnodes: []\n',
      '${empty}extra: &value plain\n',
      '${empty}extra: &value []\n',
      '${empty}extra: &value {}\n',
      '${empty}extra: *missing\n',
      '${empty}extra: !example hello\n',
      '%YAML 1.1\n---\n$empty',
      '%TAG !c! \n---\n$empty',
      '%TAG !! tag:yaml.org,2002:\n$empty',
      '%TAG !! tag:yaml.org,2002:\n%TAG !! tag:yaml.org,2002:\n---\n$empty',
      '%TAG !e! tag:example.test,2026:\n---\n$empty',
    ]) {
      await File('${root.path}/architecture.yaml').writeAsString(source);
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'invalid_policy', reason: source);
      expect(result.plan, isNull);
      expect(result.policyHash, isNotNull);
      expect(
        result.diagnostics.single.code,
        'POLICY_PARSE_ERROR',
        reason: source,
      );
    }
    await File('${root.path}/architecture.yaml').writeAsBytes([0xff, 0xfe]);
    final invalidUtf8 = await loadPlan(
      RepositorySelection(root.path),
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(invalidUtf8.diagnostics.single.code, 'POLICY_PARSE_ERROR');
  });
  test('closed policy shapes never coerce scalar types', () async {
    final root = await Directory.systemTemp.createTemp('archway-shape-');
    addTearDown(() => root.delete(recursive: true));
    final cases = <(Map<String, Object?>, String)>[
      ({'version': '2'}, '/version'),
      ({'version': 5.0, 'subsystems': <Object?>[]}, '/version'),
      ({'scope': 'src/'}, '/scope'),
      (
        {
          'exclude': [false],
        },
        '/exclude/0',
      ),
      ({'nodes': {}}, '/nodes'),
      ({'extra': true}, '/extra'),
      (
        {
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': <Object?>[],
              'allows': <Object?>[],
              'public': <Object?>[],
              'parent': 42,
            },
          ],
        },
        '/nodes/0/parent',
      ),

      (
        {
          'projects': [42],
        },
        '/projects/0',
      ),
      (
        {
          'projects': [
            {'id': 'a', 'adapter': 'rust'},
          ],
        },
        '/projects/0/adapter',
      ),
      (
        {
          'projects': [
            {
              'id': 'a',
              'adapter': 'dart',
              'package_roots': [1],
            },
          ],
        },
        '/projects/0/package_roots/0',
      ),
      (
        {
          'projects': [
            {'id': 'a', 'adapter': 'dart', 'package_roots': <Object?>[]},
          ],
        },
        '/projects/0/package_roots',
      ),
      (
        {
          'nodes': [
            {
              'id': 'a',
              'responsibility': 'A',
              'owns': <Object?>[],
              'allows': <Object?>[],
            },
          ],
        },
        '/nodes/0/public',
      ),
      (
        {
          'nodes': [
            {
              'id': 'a',
              'responsibility': false,
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
        },
        '/nodes/0/responsibility',
      ),
      (
        {
          'nodes': [
            {
              'id': 'a\n',
              'responsibility': 'A',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
        },
        '/nodes/0/id',
      ),
      (
        {
          'nodes': [
            {
              'id': 'a',
              'responsibility': 'A',
              'owns': <Object?>[],
              'public': <Object?>[],
              'allows': <Object?>[],
              'contracts': [1],
            },
          ],
        },
        '/nodes/0/contracts/0',
      ),
    ];
    for (final (changes, pointer) in cases) {
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 5,
          'subsystems': <Object?>[],
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': <Object?>[],
          ...changes,
        }),
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'invalid_policy', reason: changes.toString());
      expect(result.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
      expect(result.diagnostics.single.rulePointer, pointer);
    }
  });

  test(
    'portable lexical paths preserve exact-prefix case and NFC semantics',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-lexical-');
      addTearDown(() => root.delete(recursive: true));
      final file = File('${root.path}/architecture.yaml');
      final policy = <String, Object?>{
        'version': 5,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'all',
            'responsibility': 'Everything',
            'owns': ['./'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
      };
      await file.writeAsString(jsonEncode(policy));
      final plan =
          (await loadPlan(
            RepositorySelection(root.path),
            formats: ProjectFormats([dartProjectFormat]),
          )).plan ??
          fail('Expected a loaded Plan.');
      for (final entry in {
        r'src\a.ts': 'src/a.ts',
        './src//x/../a.ts': 'src/a.ts',
        'a/..': './',
        '.': './',
        './': './',
        'src/': 'src/',
        'src': 'src',
        'src/%2e%2e/a.ts': 'src/%2e%2e/a.ts',
        'src/e\u0301.ts': 'src/é.ts',
        'a/../b': 'b',
        r'a\b\': 'a/b/',
        'src/A.ts': 'src/A.ts',
        'src/COM0.dart': 'src/COM0.dart',
        'src/LPT10/main.dart': 'src/LPT10/main.dart',
        'src/CoM⁴.dart': 'src/CoM⁴.dart',
        'src/Data¹.dart': 'src/Data¹.dart',
        'src/ＣＯＭ².dart': 'src/ＣＯＭ².dart',
      }.entries) {
        expect(plan.owner(entry.key).path, entry.value);
        expect(plan.owner(entry.key).ownerId, 'all');
      }
      for (final invalid in [
        '',
        '../repo/a.ts',
        'a/../../b',
        '/src/a',
        r'C:\a',
        'C:a',
        r'\\server\share\x',
        r'\\?\C:\x',
        'src/CON.ts',
        'src/lpt1',
        'src/cOm¹.dart',
        r'src\LpT²\main.dart',
        'COM³',
        'src/a.ts:secret',
        'a/evil.',
        'a/b ',
        'a/\u0000b',
        'a/\u007fb',
        'a/*.ts',
        'https://a/b',
        'src/{a}.ts',
      ]) {
        expect(
          () => plan.owner(invalid),
          throwsFormatException,
          reason: invalid,
        );
      }
    },
  );

  test(
    'ordinary quoted and block scalars remain YAML strings without coercion',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-yaml-valid-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        '%YAML 1.2\n---\nversion: 5 # comment\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [src/]\nexclude: []\nnodes:\n'
        '  - id: yes\n    responsibility: |\n      Keep exact text.\n    owns: ["src/"]\n    public: [\'src/future\']\n    allows: []\n',
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'ok');
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('yes') ??
            fail('Expected a declared node.'))['responsibility'],
        'Keep exact text.\n',
      );
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('yes') ??
            fail('Expected a declared node.'))['public'],
        ['src/future'],
      );
      expect(await root.list().length, 1);
    },
  );
  test('policy parser rejects explicit YAML tags and directives', () async {
    final root = await Directory.systemTemp.createTemp('archway-core-tags-');
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}/architecture.yaml');
    final empty =
        'version: 5\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n'
        'subsystems: []\n';
    for (final source in [
      '!!map\n$empty',
      '!\n$empty',
      empty.replaceFirst(
        'projects: [{id: app, adapter: dart, package_roots: [./]}]',
        'projects: !!seq []',
      ),
      empty.replaceFirst(
        'projects: [{id: app, adapter: dart, package_roots: [./]}]',
        'projects: ! []',
      ),
      empty.replaceFirst(
        'projects: [{id: app, adapter: dart, package_roots: [./]}]',
        'projects: !!map {}',
      ),
      for (final tag in [
        '!',
        '!!int',
        '!!str',
        '!!bool',
        '!!null',
        '!example',
        '!<tag:yaml.org,2002:int>',
        '!<tag:example.test,2026:value>',
      ])
        empty.replaceFirst('version: 5', 'version: $tag 2'),
      for (final value in ['2', '"2"', "'2'", '|-\n  2', '>-\n  2'])
        empty.replaceFirst('version: 5', 'version: ! $value'),
      for (final value in [
        '1',
        '0',
        '-1',
        '01',
        '1.0',
        '1e3',
        '"1"',
        "'0'",
        '|-\n  1',
        '>-\n  0',
        '~',
        '""',
        '.nan',
      ])
        empty.replaceFirst('version: 5', 'version: !!float $value'),
      for (final directive in [
        '%TAG !! tag:yaml.org,2002:',
        '%TAG !core! tag:yaml.org,2002:',
        '%TAG ! tag:yaml.org,2002:',
        '%TAG !core! tag:yaml.org,2002:i',
        '%TAG !unused! tag:example.test,2026:',
      ])
        '$directive\n---\n$empty',
      '%TAG !core! tag:yaml.org,2002:\n---\n'
          '${empty.replaceFirst('version: 5', 'version: !core!int 2')}',
    ]) {
      await file.writeAsString(source);
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'invalid_policy', reason: source);
      expect(result.plan, isNull, reason: source);
      expect(
        result.policyHash,
        'sha256:${sha256.convert(utf8.encode(source))}',
      );
      expect(
        result.diagnostics.single.code,
        'POLICY_PARSE_ERROR',
        reason: source,
      );
    }
  });
  test('tag-looking quoted and block text and comments remain literal', () async {
    final root = await Directory.systemTemp.createTemp('archway-tag-text-');
    addTearDown(() => root.delete(recursive: true));
    for (final (scalar, expected) in [
      (
        '"!<tag:yaml.org,2002:str> stays literal"',
        '!<tag:yaml.org,2002:str> stays literal',
      ),
      ("'!!str stays literal'", '!!str stays literal'),
      (
        '|-\n      ! stays literal\n      %TAG !core! tag:yaml.org,2002:',
        '! stays literal\n%TAG !core! tag:yaml.org,2002:',
      ),
      ('>-\n      !example stays literal', '!example stays literal'),
    ]) {
      final source =
          '# !<tag:yaml.org,2002:int> malformed comment text\n'
          '%YAML 1.2\n---\nversion: 5\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes:\n'
          '  - id: app\n    responsibility: $scalar\n    owns: []\n    public: []\n    allows: []\n'
          'subsystems: []\n';
      await File('${root.path}/architecture.yaml').writeAsString(source);
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'ok', reason: source);
      expect(
        result.policyHash,
        'sha256:${sha256.convert(utf8.encode(source))}',
      );
      expect(
        ((result.plan ?? fail('Expected a loaded Plan.')).node('app') ??
            fail('Expected a declared node.'))['responsibility'],
        expected,
      );
    }
  });
  test('tag-free YAML rejects empty shorthand suffixes and invalid handles', () async {
    final root = await Directory.systemTemp.createTemp('archway-tag-grammar-');
    addTearDown(() => root.delete(recursive: true));
    for (final (handle, suffix, tag) in [
      ('!c!', 'int', '!c!'),
      ('!c.d!', '', '!c.d!int'),
      ('!c/d!', '', '!c/d!int'),
      ('!c_d!', '', '!c_d!int'),
    ]) {
      await File('${root.path}/architecture.yaml').writeAsString(
        '%TAG $handle tag:yaml.org,2002:$suffix\n---\nversion: $tag 1\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'invalid_policy', reason: tag);
      expect(result.diagnostics.single.code, 'POLICY_PARSE_ERROR');
    }
  });
  test('ordinary YAML scalar types are not coerced into policy versions', () async {
    final root = await Directory.systemTemp.createTemp('archway-yaml-numbers-');
    addTearDown(() => root.delete(recursive: true));
    for (final value in [
      '1.0',
      '0.0',
      '-1.0',
      '1e3',
      '"1"',
      "'0'",
      '|-\n  1',
      '>-\n  0',
      '~',
      '""',
      'true',
      'false',
    ]) {
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: $value\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
      );
      final result = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(result.status, 'invalid_policy', reason: value);
      expect(result.plan, isNull);
      expect(
        result.diagnostics.single.code,
        'POLICY_SCHEMA_INVALID',
        reason: value,
      );
      expect(result.diagnostics.single.rulePointer, '/version');
    }
  });
}

// Literal cases compare public schema admission with real loader pointers and resulting Plan behavior.
// ignore: halstead-volume
Future<void> _expectExternalDependencyShapes(
  List<(Object?, String?)> cases,
) async {
  final root = await Directory.systemTemp.createTemp('archway-package-shape-');
  addTearDown(() => root.delete(recursive: true));
  final file = File('${root.path}/architecture.yaml');
  final selection = RepositorySelection(root.path);
  final schema = _policyContract();
  for (final hierarchical in [false, true]) {
    final base = _externalDependencyPolicy(hierarchical: hierarchical);
    await file.writeAsString(jsonEncode(base));
    final absent = await loadPlan(
      selection,
      formats: ProjectFormats([dartProjectFormat]),
    );
    expect(absent.status, 'ok');
    final original = absent.plan ?? fail('Expected absent-key Plan.');
    for (final (block, pointer) in cases) {
      final policy = <String, Object?>{...base, 'external_dependencies': block};
      await file.writeAsString(jsonEncode(policy));
      final loaded = await loadPlan(
        selection,
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(
        schema.errors(policy).isEmpty,
        pointer == null || _typescriptSchemaCase(block),
        reason: '$block',
      );
      expect(
        loaded.status,
        pointer == null ? 'ok' : 'invalid_policy',
        reason: '$block',
      );
      if (pointer != null) {
        expect(loaded.plan, isNull);
        expect(loaded.diagnostics.single.rulePointer, pointer);
      } else {
        final plan = loaded.plan ?? fail('Expected valid optional-block Plan.');
        _expectSamePlanQueries(plan, original);
      }
    }
  }
}

Map<String, Object?> _externalDependencyPolicy({required bool hierarchical}) =>
    {
      'version': 5,
      'projects': [
        {
          'id': 'fixture',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': ['lib/'],
      'exclude': <Object?>[],
      'nodes': [
        {
          'id': 'client',
          'responsibility': 'Client',
          'owns': ['lib/client/'],
          'public': <Object?>[],
          'allows': ['store'],
          if (hierarchical) 'parent': 'feature',
        },
        {
          'id': 'store',
          'responsibility': 'Storage',
          'owns': ['lib/store/'],
          'public': ['lib/store/api.dart'],
          'allows': <Object?>[],
          if (hierarchical) 'parent': 'feature',
        },
      ],
      'subsystems': [
        if (hierarchical) {'id': 'feature', 'responsibility': 'Feature'},
      ],
    };

// Compare the published generation across existing public queries with independent original values.
// ignore: halstead-volume
void _expectSamePlanQueries(Plan plan, Plan original) {
  expect(plan.node('client'), original.node('client'));
  expect(plan.catalogue(), original.catalogue());
  expect(plan.subsystemCatalogue(), original.subsystemCatalogue());
  expect(plan.subsystem('feature'), original.subsystem('feature'));
  expect(
    plan.owner('lib/client/main.dart').toJson(),
    original.owner('lib/client/main.dart').toJson(),
  );
  expect(
    plan.declaredProjection().map((row) => row.id),
    original.declaredProjection().map((row) => row.id),
  );
  expect(
    plan.declaredProjection().map((row) => row.responsibility),
    original.declaredProjection().map((row) => row.responsibility),
  );
  expect(
    plan.declaredProjection().map((row) => row.allows),
    original.declaredProjection().map((row) => row.allows),
  );
  final declared = plan.allows('client', 'store');
  final originalDeclared = original.allows('client', 'store');
  expect(
    (declared.decision, declared.reason, declared.rulePointer),
    (
      originalDeclared.decision,
      originalDeclared.reason,
      originalDeclared.rulePointer,
    ),
  );
  final paths = plan.allowsPaths('lib/client/main.dart', 'lib/store/api.dart');
  final originalPaths = original.allowsPaths(
    'lib/client/main.dart',
    'lib/store/api.dart',
  );
  expect(
    (paths.decision, paths.reason, paths.rulePointer),
    (originalPaths.decision, originalPaths.reason, originalPaths.rulePointer),
  );
}

void _bracketGlobConformance() {
  test('literal brackets retain glob wildcard boundaries', () {
    final glob = ReachabilityGlob(normalizeRepositoryGlob('src/[id]/**/*.ts'));
    for (final path in ['src/[id]/main.ts', 'src/[id]/nested/main.ts']) {
      expect(glob.matches(path), isTrue, reason: path);
    }
    for (final path in [
      'src/id/main.ts',
      'src/i/main.ts',
      'src/d/main.ts',
      'src/[id]/main.dart',
      'src/[other]/main.ts',
    ]) {
      expect(glob.matches(path), isFalse, reason: path);
    }
  });
}

// Keep admission, prepared address and literal/nonmatch selection in one witness.
// ignore: halstead-volume
void _bracketPlacementConformance() {
  test('literal brackets retain placement selection boundaries', () async {
    final template = StructuralPathTemplate.parse('src/[id]/{area}/');
    expect(template?.render({'area': 'a_b'}, null), 'src/[id]/a_b');
    final fixture = await createPlacementFixture();
    fixture.route['template'] = 'src/[id]/{area}/{slot}/';
    final loaded = await fixture.admit(format: dartProjectFormat);
    expect(loaded.status, 'ok');
    final profile =
        loaded.plan?.structure.discovery['workspace'] ??
        (throw StateError('Missing admitted placement profile'));
    final group =
        profile.membership?.placements.single ??
        (throw StateError('Missing admitted placement group'));
    final row = group.rows.single;
    final query = FilePlacementQuery(group, [
      RenderedFilePlacement(
        profile,
        null,
        group,
        row,
        group.preparedAddresses[row] ??
            (throw StateError('Missing prepared placement address')),
      ),
    ], format: dartProjectFormat);
    for (final (path, matches) in [
      ('pkg/src/[id]/a_b/main.dart', true),
      ('pkg/src/id/a_b/main.dart', false),
      ('pkg/src/i/a_b/main.dart', false),
      ('pkg/src/[other]/a_b/main.dart', false),
      ('pkg/src/[id]/a_b/nested/main.dart', false),
    ]) {
      expect(
        query.possible(Ownership(path, 'owned', 'app'), 'src/'),
        matches ? [row] : isEmpty,
        reason: path,
      );
    }
  });
}

void _bracketCollisionConformance() {
  for (final spelling in ['[é]', '[e\u0301]']) {
    test('literal brackets retain normalized placement spelling $spelling', () {
      expect(
        StructuralPathTemplate.parse('$spelling{package.name}.dart')
            ?.render({}, 'app'),
        '[é]app.dart',
      );
    });
  }
  test('literal brackets retain normalized placement collisions', () async {
    final fixture = await createPlacementFixture();
    fixture.row['special_template'] = '[é]{package.name}.dart';
    fixture.rows.add({
      ...fixture.row,
      'special_template': '[e\u0301]{package.name}.dart',
    });
    final duplicate = await fixture.admit(format: dartProjectFormat);
    expect(duplicate.status, 'invalid_policy');
    expect(
      duplicate.diagnostics.map(
        (finding) => (finding.code, finding.rulePointer),
      ),
      [
        ('STRUCTURE_PLACEMENT_COLLISION', firstRowPointer),
        ('STRUCTURE_PLACEMENT_COLLISION', secondRowPointer),
      ],
    );
    fixture.rows.last['special_template'] = '[other]{package.name}.dart';
    expect((await fixture.admit(format: dartProjectFormat)).status, 'ok');
  });
}

// The full field × input matrix compares loader admission and the
// independent schema with original diagnostic pointers for each rejected input.
// Keep the explicit cross-product and literal edge cases as one parity oracle.
// ignore: source-lines-of-code, halstead-volume
void _pathShapeConformance() {
  _bracketGlobConformance();
  _bracketPlacementConformance();
  _bracketCollisionConformance();
  test('portable path shape agrees across policy fields', () async {
    final root = await Directory.systemTemp.createTemp('archway-path-shape-');
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}/architecture.yaml');
    final schema = _policyContract();
    for (final MapEntry(key: field, value: pointer) in _pathFields.entries) {
      for (final (value, accepted) in <(Object?, bool)>[
        ('a\u2028b', true),
        ('a\u2028', true),
        ('a\u2029b', true),
        ('a\u2029', true),
        ('a b', true),
        ('a\u001f', false),
        ('a\n', false),
        ('a\r', false),
        ('a\u0000', false),
        ('src/[id]/file.ts', true),
        ('a[', true),
        ('a]', true),
        for (final marker in '*?{}'.split('')) ('a$marker', false),
        ('/a', false),
        ('a:b', false),
        ('', false),
        (1, false),
      ]) {
        final policy = _pathPolicy(field, value);
        await file.writeAsString(_asPolicyYaml(policy));
        final loaded = await loadPlan(
          RepositorySelection(root.path),
          formats: ProjectFormats([dartProjectFormat]),
        );
        final reason = '$pointer: ${jsonEncode(value)}';
        expect(
          loaded.status,
          accepted ? 'ok' : 'invalid_policy',
          reason: reason,
        );
        if (!accepted) {
          expect(loaded.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
          expect(loaded.diagnostics.single.rulePointer, pointer);
        }
        expect(schema.errors(policy).isEmpty, accepted, reason: reason);
      }
    }
  });
}

const _pathFields = {
  'scope': '/scope/0',
  'exclude': '/exclude/0',
  'package_roots': '/projects/0/package_roots/0',
  'owns': '/nodes/0/owns/0',
  'public': '/nodes/0/public/0',
};

ContractSchema _policyContract() => ContractSchema(
  jsonDecode(File('contracts/json/policy.schema.json').readAsStringSync()),
);

String _asPolicyYaml(Map<String, Object?> policy) =>
    jsonEncode(policy)
        .replaceAll('\u2028', r'\u2028')
        .replaceAll('\u2029', r'\u2029');

Map<String, Object?> _pathPolicy(String field, Object? value) => {
  'version': 5,
  'scope': field == 'scope' ? [value] : ['./'],
  'exclude': field == 'exclude' ? [value] : <Object?>[],
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': [field == 'package_roots' ? value : './'],
    },
  ],
  'nodes': [
    if (field == 'owns' || field == 'public')
      {
        'id': 'app',
        'responsibility': 'App',
        'owns': field == 'owns' ? [value] : ['./'],
        'public': field == 'public' ? [value] : <Object?>[],
        'allows': <Object?>[],
      },
  ],
  'subsystems': <Object?>[],
};

// These competing scope, owns and public defects test the first original pointer.
// Literal competing policies keep the ordering oracle independent.
// Competing literal scope, ownership and public defects preserve the first original policy pointer.
// ignore: halstead-volume, source-lines-of-code
void _pathOrderConformance() {
  test('competing path defects retain the first original pointer', () async {
    final root = await Directory.systemTemp.createTemp('archway-path-order-');
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}/architecture.yaml');
    final schema = _policyContract();
    final baseline = _pathPolicy('public', 'src/api.dart');
    final node = (baseline['nodes'] as List<Map<String, Object?>>).single;
    for (final (policy, pointer) in [
      (baseline, null),
      (
        {
          ...baseline,
          'scope': ['/first', 'second*'],
        },
        '/scope/0',
      ),
      (
        {
          ...baseline,
          'nodes': [
            {
              ...node,
              'owns': ['/first'],
              'public': ['second*'],
            },
          ],
        },
        '/nodes/0/owns/0',
      ),
    ]) {
      await file.writeAsString(_asPolicyYaml(policy));
      expect(schema.errors(policy).isEmpty, pointer == null);
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(loaded.status, pointer == null ? 'ok' : 'invalid_policy');
      if (pointer != null) {
        expect(loaded.diagnostics.single.code, 'POLICY_SCHEMA_INVALID');
        expect(loaded.diagnostics.single.rulePointer, pointer);
      }
    }
  });
}

// Independent schema positives distinguish YAML number typing and normalized
// path semantics from coarse parsed shape admission in the same matrix.
// ignore: halstead-volume
void _pathBoundaryConformance() {
  test('parsed shape does not replace YAML typing or path semantics', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-path-boundary-',
    );
    addTearDown(() => root.delete(recursive: true));
    final file = File('${root.path}/architecture.yaml');
    final schema = _policyContract();
    final baseline = _pathPolicy('scope', './');
    for (final (policy, code, pointer) in [
      (baseline, null, null),
      ({...baseline, 'version': 5.0}, 'POLICY_SCHEMA_INVALID', '/version'),
      (_pathPolicy('public', 'src/api.dart'), null, null),
      (
        _pathPolicy('public', 'src/a/..'),
        'PUBLIC_PATH_NOT_FILE',
        '/nodes/0/public/0',
      ),
      (_pathPolicy('package_roots', 'src/'), null, null),
      (
        _pathPolicy('package_roots', 'a/../../'),
        'POLICY_PATH_INVALID',
        '/projects/0/package_roots/0',
      ),
    ]) {
      final source = _asPolicyYaml(policy);
      expect(schema.errors(jsonDecode(source)), isEmpty);
      await file.writeAsString(source);
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      expect(loaded.status, code == null ? 'ok' : 'invalid_policy');
      if (code != null) {
        expect(loaded.diagnostics.single.code, code);
        expect(loaded.diagnostics.single.rulePointer, pointer);
      }
    }
  });
}

Object? _policyPointerValue(Map<String, Object?> policy, String pointer) {
  Object? value = policy;
  for (final part in pointer.split('/').skip(1)) {
    final key = part.replaceAll('~1', '/').replaceAll('~0', '~');
    value = switch (value) {
      Map<String, Object?> map => map[key],
      List<Object?> list => list[int.parse(key)],
      _ => null,
    };
  }
  return value;
}

// Policy 5's union admits these TypeScript spellings. The same cases must still
// fail the Dart-only runtime admission above at their original pointers.
bool _typescriptSchemaCase(Object? block) => switch (block) {
  {
    'modules': {
      'client': {'entrypoints': {'npm:@scope/river': Map<Object?, Object?>()}},
    },
  } =>
    true,
  {'declarations': {'npm:http': List<Object?>()}} => true,
  {
    'packages': [
      {
        'dependencies': {
          'constraints': {'@scope/core': Map<Object?, Object?>()},
        },
      },
    ],
  } =>
    true,
  {'packages': [final Map<Object?, Object?> binding]} => binding.values.any(
    (section) =>
        section is Map<Object?, Object?> &&
        section.values.any(
          (value) =>
              value is List<Object?> &&
              value.length == 1 &&
              const {
                '@scope/pkg',
                '@scope/river',
                '1bad',
                'bad-name',
              }.contains(value.single),
        ),
  ),
  _ => false,
};
