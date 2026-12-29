import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

import 'support/json_values.dart';
import '../tool/validation/json_schema.dart';
import '../contracts/json/validate_contract.dart';
import '../contracts/json/entrypoint_oracle.dart' show verifyLinked;

// Policy-only queries share public JSON transport and a common policy shape.
// Each callback owns its disposable query root and supplies literal payload,
// grammar and diagnostic expectations for that command boundary.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  test('invalid policy precedes malformed dependency selectors after generic usage checks', () async {
    final root = await queryRoot();
    final file = File('${root.path}/architecture.yaml');
    final contents = await file.readAsString();
    final valid = ['allows', '--dependency', 'src/app/future.dart', 'dart:io'];
    final admitted = await invoke(root, valid);
    expect(admitted['status'], 'ok');
    final policy = jsonObject(jsonDecode(contents))..remove('nodes');
    await file.writeAsString(jsonEncode(policy));
    for (final extra in [
      ['--target-file', '../outside.dart'],
      ['--unknown-option'],
    ]) {
      final usage = await invoke(root, [...valid, ...extra]);
      expect(usage['status'], 'usage_error');
      expect(usage['exit_code'], 64);
    }
    final control = await invoke(root, valid);
    expect(control['status'], 'invalid_policy');
    expect(control['exit_code'], 2);
    final malformed = [
      'allows',
      '--dependency',
      'src/app/future.dart',
      'dart:',
    ];
    final result = await invoke(root, malformed);
    expect(result['status'], 'invalid_policy', reason: jsonEncode(result));
    expect(result['exit_code'], 2);
    final diagnostic = jsonObjects(result['diagnostics']).single;
    expect(diagnostic['code'], 'POLICY_SCHEMA_INVALID');
    expect(diagnostic['rule_pointer'], '/nodes');
    await file.writeAsString(contents);
    final selectorError = await invoke(root, malformed);
    expect(selectorError['status'], 'usage_error');
    expect(selectorError['exit_code'], 64);
  });
  test(
    'dependency grammar admits valid requests before policy acquisition',
    () async {
      final root = await queryRoot();
      final policy = File('${root.path}/architecture.yaml');
      final contents = await policy.readAsString();
      await policy.delete();
      final valid = [
        'allows',
        '--dependency',
        'src/app/future.dart',
        'dart:io',
      ];
      for (final args in <List<String>>[
        ['validate', '--dependency'],
        ['check', '--dependency'],
        ['init', '--dependency'],
        ['node', '--dependency'],
        ['subsystem', '--dependency'],
        ['owner', '--dependency', 'src/app/a.dart'],
        ['node', '--dependency', 'app'],
        ['subsystem', '--dependency', 'app'],
        ['export', '--dependency', '--format', 'mermaid'],
        ['allows', '--dependency'],
        ['allows', '--dependency', 'src/app/a.dart'],
        [...valid, '--paths'],
        ['allows', 'app', 'core', '--dependency'],
        [...valid, '--dependency'],
        [...valid, '--dependency=true'],
        ['allows', '--dependency', '../a.dart', 'dart:io'],
        ['allows', '--dependency', 'src/app/', 'dart:io'],
        [...valid, '--specifier='],
        [...valid, '--specifier', 'x', '--specifier=y'],
        [...valid, '--target-file', 'api.dart', '--target-file=other.dart'],
        [...valid, '--target-file', '../api.dart'],
        ['allows', 'app', 'core', '--specifier', 'x'],
        ['allows', 'app', 'core', '--target-file', 'api.dart'],
      ]) {
        final attempts = <String>[];
        final result = await tracedQuery(root, args, attempts);
        expect(result['status'], 'usage_error', reason: '$args');
        expect(result['exit_code'], 64);
        expect(attempts, isEmpty, reason: '$args');
      }
      for (final args in <List<String>>[
        ['allows', '--dependency', 'src/app/a.dart', 'dart:'],
        [...valid, '--specifier', 'dart:async'],
        [...valid, '--specifier=DART:%61sync'],
        [...valid, '--specifier=dart:async/../foo'],
        [...valid, '--specifier=dart://hostname/io'],
        [...valid, '--specifier=dart:'],
        [...valid, '--specifier=dart:io%2Fasync'],
        [...valid, '--specifier=package:io/io.dart'],
        for (final literal in [
          'dart:io',
          'package:path_utils/api.dart',
          'package:crypto/crypto.dart',
          'package:%63rypto/api.dart',
          'package:crypto/%2e%2e/path/api.dart',
          'package:/path/api.dart',
          'package:%FF/api.dart',
        ])
          [
            'allows',
            '--dependency',
            'src/app/a.dart',
            'package:path',
            '--specifier',
            literal,
          ],
      ]) {
        final attempts = <String>[];
        final missing = await tracedQuery(root, args, attempts);
        expect(missing['status'], 'error', reason: '$args');
        expect(missing['exit_code'], 2);
        expect(attempts, isNotEmpty);
        await policy.writeAsString(contents);
        final malformed = await invoke(root, args);
        expect(malformed['status'], 'usage_error', reason: '$args');
        expect(malformed['exit_code'], 64);
        await policy.delete();
      }
      for (final extra in <List<String>>[
        [],
        ['--specifier= literal value ', '--target-file=api.dart'],
        ['--specifier=dart:io'],
        ['--specifier=dart:io/io.dart'],
        ['--specifier=DART:%69o'],
        ['--specifier=file:///tmp/other.dart'],
        ['--specifier=../other.dart'],
      ]) {
        final attempts = <String>[];
        final missing = await tracedQuery(root, [...valid, ...extra], attempts);
        expect(missing['status'], 'error');
        expect(missing['exit_code'], 2);
        expect(attempts, isNotEmpty);
      }
      await policy.writeAsString(contents);
      final admitted = await invoke(root, valid);
      expect(admitted['status'], isNot('usage_error'));
      expect(admitted['policy_hash'], isNotNull);
    },
  );

  test(
    'named dependencies share file exceptions and policy precedence',
    () async {
      final root = await queryRoot();
      final file = File('${root.path}/architecture.yaml');
      final base = jsonObject(jsonDecode(await file.readAsString()));
      for (final key in ['dart:io', 'package:river']) {
        final prefix = '/external_dependencies/modules/app';
        final entry = '$prefix/entrypoints/$key';
        for (final (external, direct, source, facets, decision, reason, pointer)
            in <
              (
                Map<String, Object?>,
                bool,
                String,
                Map<String, String>,
                String,
                String,
                String?,
              )
            >[
              (
                {},
                false,
                'src/unowned/a.dart',
                {},
                'undetermined',
                'ownership_unknown',
                null,
              ),
              (
                {},
                true,
                'src/app/exception.dart',
                {},
                'allowed',
                'external_unrestricted',
                null,
              ),
              (
                {},
                true,
                'src/app/adjacent.dart',
                {},
                'denied',
                'not_allowed',
                '/forbidden_dependencies/named',
              ),
              (
                {
                  'owners': {key: 'core'},
                },
                false,
                'src/app/a.dart',
                {},
                'denied',
                'external_owned_by_other',
                '/external_dependencies/owners/$key',
              ),
              (
                {
                  'modules': {
                    'app': {
                      'deny': [key],
                    },
                  },
                },
                false,
                'src/app/a.dart',
                {},
                'denied',
                'external_denied',
                '$prefix/deny/0',
              ),
              (
                {
                  'modules': {
                    'app': {'allow': <String>[]},
                  },
                },
                false,
                'src/app/a.dart',
                {},
                'denied',
                'external_not_allowed',
                '$prefix/allow',
              ),
              (
                {
                  'modules': {
                    'app': {
                      'entrypoints': {
                        key: {
                          'targets': {
                            'allow': ['api.dart'],
                          },
                          'specifiers': {
                            'deny': ['blocked'],
                          },
                        },
                      },
                    },
                  },
                },
                false,
                'src/app/a.dart',
                {'target_file': 'private.dart', 'specifier': 'blocked'},
                'denied',
                'external_not_allowed',
                '$entry/targets/allow',
              ),
              (
                {
                  'modules': {
                    'app': {
                      'entrypoints': {
                        key: {
                          'specifiers': {
                            'allow': [' literal '],
                          },
                        },
                      },
                    },
                  },
                },
                false,
                'src/app/a.dart',
                {'specifier': ' literal '},
                'allowed',
                'external_unrestricted',
                null,
              ),
              for (final (allowed, requested) in [
                (' literal ', 'literal'),
                if (key == 'package:river')
                  ('package:river/api.dart', 'package:%72iver/api.dart'),
              ])
                (
                  {
                    'modules': {
                      'app': {
                        'entrypoints': {
                          key: {
                            'specifiers': {
                              'allow': [allowed],
                            },
                          },
                        },
                      },
                    },
                  },
                  false,
                  'src/app/a.dart',
                  {'specifier': requested},
                  'denied',
                  'external_not_allowed',
                  '$entry/specifiers/allow',
                ),
              (
                {
                  'modules': {
                    'app': {
                      'entrypoints': {
                        key: {
                          'targets': {
                            'allow': ['api.dart'],
                          },
                          'specifiers': {
                            'allow': ['public'],
                          },
                        },
                      },
                    },
                  },
                },
                false,
                'src/app/a.dart',
                {},
                'undetermined',
                'external_target_unknown',
                null,
              ),
              (
                {
                  'modules': {
                    'app': {
                      'entrypoints': {
                        key: {
                          'targets': {
                            'allow': ['api.dart'],
                          },
                          'specifiers': {
                            'allow': ['public'],
                          },
                        },
                      },
                    },
                  },
                },
                false,
                'src/app/a.dart',
                {'target_file': 'api.dart'},
                'undetermined',
                'external_specifier_unknown',
                null,
              ),
              (
                {
                  'modules': {
                    'app': {
                      'entrypoints': {
                        key: {
                          'targets': {
                            'allow': ['api.dart'],
                          },
                          'specifiers': {
                            'allow': ['public'],
                          },
                        },
                      },
                    },
                  },
                },
                false,
                'src/app/a.dart',
                {'target_file': 'api.dart', 'specifier': 'public'},
                'allowed',
                'external_unrestricted',
                null,
              ),
              (
                {
                  'modules': {
                    'app': {
                      'entrypoints': {
                        key: {
                          'targets': {
                            'allow': ['api.dart'],
                          },
                          'specifiers': {
                            'deny': ['blocked'],
                          },
                        },
                      },
                    },
                  },
                },
                false,
                'src/app/a.dart',
                {'specifier': 'blocked'},
                'denied',
                'external_denied',
                '$entry/specifiers/deny/0',
              ),
              (
                {
                  'modules': {
                    'app': {
                      'entrypoints': {
                        key: {
                          'targets': {
                            'allow': ['api.dart'],
                          },
                          'specifiers': {
                            'deny': ['blocked'],
                          },
                        },
                      },
                    },
                  },
                },
                false,
                'src/app/a.dart',
                {'target_file': 'api.dart', 'specifier': 'blocked'},
                'denied',
                'external_denied',
                '$entry/specifiers/deny/0',
              ),
              (
                {
                  'owners': {key: 'core'},
                },
                true,
                'src/app/adjacent.dart',
                {},
                'denied',
                'not_allowed',
                '/forbidden_dependencies/named',
              ),
              (
                {},
                true,
                'src/app/entry.dart',
                {},
                'undetermined',
                'external_target_unknown',
                null,
              ),
              (
                {},
                true,
                'src/app/entry.dart',
                {'target_file': 'hidden.dart'},
                'denied',
                'not_allowed',
                '/forbidden_dependencies/named',
              ),
              (
                {},
                true,
                'src/app/entry.dart',
                {'target_file': 'api.dart'},
                'allowed',
                'external_unrestricted',
                null,
              ),
              (
                {
                  'modules': {
                    'app': {
                      'deny': [key],
                    },
                  },
                },
                true,
                'src/app/entry.dart',
                {},
                'denied',
                'external_denied',
                '$prefix/deny/0',
              ),
              (
                {
                  'modules': {
                    'app': {
                      'deny': [key],
                    },
                  },
                },
                true,
                'src/app/entry.dart',
                {'target_file': 'api.dart'},
                'denied',
                'external_denied',
                '$prefix/deny/0',
              ),
            ]) {
          if (key.startsWith('dart:') &&
              (external.containsKey('owners') ||
                  source == 'src/app/entry.dart')) {
            continue;
          }
          final policy = {...base, 'external_dependencies': external};
          if (direct) {
            policy['forbidden_dependencies'] = {
              'named': {
                'from': [
                  {'module': 'app'},
                ],
                'to': [
                  {
                    'dependency': key,
                    if (source == 'src/app/entry.dart')
                      'target_file': 'hidden.dart',
                  },
                ],
                'except_from': [
                  {'path': 'src/app/exception.dart'},
                ],
              },
            };
          }
          policy['examples'] = [
            {
              'from': source,
              'to': {'dependency': key, ...facets},
              'expect': decision == 'undetermined' ? 'allowed' : decision,
            },
          ];
          await file.writeAsString(jsonEncode(policy));
          final validation = await invoke(root, ['validate']);
          expect(
            validation['status'],
            decision == 'undetermined' ? 'invalid_policy' : 'ok',
            reason: '$validation',
          );
          if (decision == 'undetermined') {
            expect(
              jsonObjects(validation['diagnostics']).single['code'],
              'POLICY_EXAMPLE_UNEVALUABLE',
            );
          }
          final attempts = <String>[];
          final result = await tracedQuery(root, [
            'allows',
            '--dependency',
            source,
            key,
            if (facets['specifier'] case final literal?) '--specifier=$literal',
            if (facets['target_file'] case final target?)
              '--target-file=$target',
          ], attempts);
          expect(result['status'], decision == 'allowed' ? 'ok' : 'negative');
          expect(result['exit_code'], decision == 'allowed' ? 0 : 1);
          final payload = jsonObject(result['payload']);
          expect(payload, containsPair('mode', 'dependency'));
          expect(payload, containsPair('policy_only', true));
          expect(payload, containsPair('decision_scope', 'file'));
          expect(
            jsonObject(payload['from']),
            containsPair('owner_id', source.contains('unowned') ? null : 'app'),
          );
          expect(jsonObject(payload['from']), containsPair('path', source));
          expect(payload['to'], {'dependency': key, ...facets});
          final schema = ContractSchema(
            jsonDecode(
              await File('contracts/json/public-result.schema.json')
                  .readAsString(),
            ),
          );
          expect(schema.errors(result), isEmpty);
          invariants(result);
          verifyLinked(result, policy);
          for (final corruption in <Map<String, Object?>>[
            {
              'policy_decision': 'denied',
              'reason': 'external_not_allowed',
              'rule_pointer': '/wrong',
              'priority_unknown': false,
            },
            {'rule_pointer': pointer == null ? '/wrong' : null},
            if (decision == 'denied' && reason != 'not_allowed')
              {'priority_unknown': payload['priority_unknown'] != true},
            {
              'from': {
                ...jsonObject(payload['from']),
                'owner_id': 'core',
                'ownership': 'owned',
              },
            },
          ]) {
            final changed = {
              ...result,
              'payload': {...payload, ...corruption},
            };
            expect(
              () => verifyLinked(changed, policy),
              throwsA(isA<FormatException>()),
            );
          }
          expect(payload['policy_decision'], decision);
          expect(payload['reason'], reason);
          expect(payload['rule_pointer'], pointer);
          expect(
            payload['priority_unknown'],
            (facets['specifier'] == 'blocked' ||
                    (source == 'src/app/entry.dart' && decision == 'denied')) &&
                !facets.containsKey('target_file'),
          );
          if (facets['specifier'] == 'blocked' &&
              !facets.containsKey('target_file')) {
            jsonObjects(policy['examples']).single['reason'] =
                'external_denied';
            await file.writeAsString(jsonEncode(policy));
            final pinned = await invoke(root, ['validate']);
            expect(pinned['status'], 'invalid_policy');
            expect(
              jsonObjects(pinned['diagnostics']).single['code'],
              'POLICY_EXAMPLE_UNEVALUABLE',
            );
          }
          expect(attempts.where((path) => path.contains('/src/')), isEmpty);
          expect(await Directory('${root.path}/src').exists(), false);
        }
      }
    },
  );

  test('root layers order modules without introducing a subsystem', () async {
    final root = await queryRoot();
    final file = File('${root.path}/architecture.yaml');
    final policy = jsonObject(jsonDecode(await file.readAsString()));
    final layers = [
      {
        'id': 'upper',
        'members': ['app'],
      },
      {
        'id': 'lower',
        'members': ['core'],
      },
    ];
    policy['layers'] = layers;
    await file.writeAsString(jsonEncode(policy));
    final result = await invoke(root, ['subsystem']);
    expect(result['payload'], {
      'mode': 'catalogue',
      'total': 0,
      'subsystems': <Object?>[],
      'root_layers': layers,
    });
    policy['layers'] = layers.reversed.toList();
    await file.writeAsString(jsonEncode(policy));
    final invalid = await invoke(root, ['validate']);
    final error = jsonObjects(invalid['diagnostics']).single;
    expect(error['code'], 'POLICY_ALLOW_DENIED_BY_LAYER');
    expect(error['rule_pointer'], '/nodes/0/allows/0');
    expect(error['message'], contains('/layers.'));
  });

  test(
    'owner emits full normalized ownership and negative unmatched transport',
    () async {
      final root = await queryRoot();
      final attempts = <String>[];
      Future<Map<String, Object?>> tracedOwner() =>
          tracedQuery(root, ['owner', r'./src\app\new.ts'], attempts);
      final owned = await tracedOwner();
      final originalAttempts = List<String>.of(attempts);
      final policyFile = File('${root.path}/architecture.yaml');
      final policy = jsonObject(jsonDecode(await policyFile.readAsString()));
      policy['projects'] = [
        {
          'id': 'p',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ];
      jsonObjects(policy['nodes'])[0]['routes'] = ['entry'];
      policy['external_dependencies'] = {
        'packages': [
          {'project': 'p', 'root': 'src/'},
        ],
      };
      policy['forbidden_reachability'] = {
        'app_core': {
          'from': [
            {'path': 'src/app/'},
          ],
          'to': [
            {'path': 'src/core/future.dart'},
          ],
        },
      };
      policy['structure'] = {
        'routes': {
          'entry': {'path': './', 'match': 'parent'},
        },
        'discovery': {
          'workspace': {
            'project': 'p',
            'bindings': ['src/'],
            'scope': ['./'],
            'exclude': <Object?>[],
            'source_roots': ['app/'],
            'membership': {
              'placements': [
                {
                  'root': 'src/',
                  'rows': [
                    {
                      'owner': 'app',
                      'route': 'entry',
                      'source_root': 'app/',
                      'special_path': 'new.ts',
                    },
                  ],
                },
              ],
            },
          },
        },
      };
      await policyFile.writeAsString(jsonEncode(policy));
      final future = File('${root.path}/src/app/new.ts');
      for (final kind in ['absent', 'file', 'directory']) {
        if (kind == 'file') {
          await future.parent.create(recursive: true);
          await future.writeAsString('current source');
        }
        if (kind == 'directory') {
          await future.delete();
          await Directory(future.path).create();
        }
        attempts.clear();
        final configured = await tracedOwner();
        expect(configured['payload'], owned['payload'], reason: kind);
        expect(configured['status'], 'ok', reason: kind);
        expect(attempts, originalAttempts, reason: kind);
        expect(
          attempts.where(
            (attempt) => attempt.replaceAll('\\', '/').contains('/src'),
          ),
          isEmpty,
          reason: kind,
        );
      }

      expect(owned['status'], 'ok');
      expect(owned['exit_code'], 0);
      expect(owned['payload'], {
        'path': 'src/app/new.ts',
        'ownership': 'owned',
        'owner_id': 'app',
      });
      expect(owned['policy_path'], 'architecture.yaml');
      expect(owned['policy_hash'], matches(r'^sha256:[0-9a-f]{64}$'));
      for (final entry in {
        'src/generated/a.ts': 'excluded',
        'outside/a.ts': 'outside_scope',
        'src/unknown.ts': 'unowned',
      }.entries) {
        final value = await invoke(root, ['owner', entry.key]);
        expect(value['status'], 'negative');
        expect(value['exit_code'], 1);
        expect(value['payload'], {
          'path': entry.key,
          'ownership': entry.value,
          'owner_id': null,
        });
      }
    },
  );
  test(
    'subsystem catalogue is complete policy-only context with strict admission',
    () async {
      for (final hierarchical in [false, true]) {
        final root = await queryRoot();
        final file = File('${root.path}/architecture.yaml');
        if (hierarchical) {
          final policy = jsonObject(jsonDecode(await file.readAsString()));

          policy['subsystems'] = [
            {'id': 'root', 'responsibility': 'Empty root-level subsystem'},
            {'id': 'outer', 'responsibility': 'Outer'},
            {
              'id': 'inner',
              'responsibility': 'Empty nested subsystem',
              'parent': 'outer',
            },
          ];
          await file.writeAsString(jsonEncode(policy));
        }
        final value = await invoke(root, [
          'subsystem',
          '--policy=architecture.yaml',
        ]);
        expect(value['schema_version'], 7);
        expect(value['command'], 'subsystem');
        expect(value['status'], 'ok');
        expect(value['exit_code'], 0);
        expect(value['resolved_root'], await root.resolveSymbolicLinks());
        expect(value['policy_path'], 'architecture.yaml');
        expect(
          value['policy_hash'],
          'sha256:${sha256.convert(await file.readAsBytes())}',
        );
        expect(value['payload'], {
          'mode': 'catalogue',
          'root_layers': null,
          'subsystems': !hierarchical
              ? <Object?>[]
              : [
                  {
                    'id': 'inner',
                    'responsibility': 'Empty nested subsystem',
                    'parent_id': 'outer',
                  },
                  {'id': 'outer', 'responsibility': 'Outer', 'parent_id': null},
                  {
                    'id': 'root',
                    'responsibility': 'Empty root-level subsystem',
                    'parent_id': null,
                  },
                ],
          'total': !hierarchical ? 0 : 3,
        });
        expect(jsonObject(value['tool_versions'])['projects'], isEmpty);
        expect(await Directory('${root.path}/src').exists(), isFalse);
        for (final args in [
          ['inner', 'extra'],
          ['--path', 'src/app/future.dart'],
          ['--limit=1'],
          ['--offset', '0'],
          ['--paths'],
          ['--unknown'],
          ['--out', 'output.mmd'],
          ['--dry-run'],
        ]) {
          final rejected = await invoke(root, [
            'subsystem',
            '--policy=missing.yaml',
            ...args,
          ]);
          expect(rejected['command'], 'subsystem');
          expect(rejected['status'], 'usage_error');
          expect(rejected['exit_code'], 64);
          expect(rejected['resolved_root'], isNull);
          expect(rejected['policy_hash'], isNull);
          expect(rejected['payload'], isNull);
        }
        expect(
          await root
              .list()
              .map((entry) => entry.uri.pathSegments.last)
              .toList(),
          ['architecture.yaml'],
        );
      }
    },
  );

  test('subsystem detail returns complete immediate policy context', () async {
    final root = await queryRoot();
    final file = File('${root.path}/architecture.yaml');
    final policy = jsonObject(jsonDecode(await file.readAsString()));

    policy['subsystems'] = [
      {'id': 'root', 'responsibility': 'Declared root'},
      {'id': 'z', 'responsibility': 'Outer'},
      {'id': 'a', 'responsibility': 'Parent', 'parent': 'z'},
      {
        'id': 'selected',
        'responsibility': 'Selected',
        'parent': 'a',
        'layers': [
          {
            'id': 'z-first',
            'members': ['empty', 'core'],
          },
          {
            'id': 'a-last',
            'members': ['app'],
          },
        ],
      },
      {'id': 'empty', 'responsibility': 'Empty', 'parent': 'selected'},
    ];
    for (final node in jsonObjects(policy['nodes'])) {
      node['parent'] = 'selected';
      node['allows'] = <String>[];
    }
    await file.writeAsString(jsonEncode(policy));
    final value = await invoke(root, [
      'subsystem',
      'selected',
      '--policy=architecture.yaml',
    ]);
    expect(value['status'], 'ok');
    expect(value['command'], 'subsystem');
    expect(value['schema_version'], 7);
    expect(value['exit_code'], 0);
    expect(value['resolved_root'], await root.resolveSymbolicLinks());
    expect(value['policy_path'], 'architecture.yaml');
    expect(
      value['policy_hash'],
      'sha256:${sha256.convert(await file.readAsBytes())}',
    );
    expect(value['payload'], {
      'mode': 'id',
      'subsystem': {
        'id': 'selected',
        'responsibility': 'Selected',
        'parent_id': 'a',
        'ancestor_ids': ['z', 'a'],
        'children': [
          {'id': 'app', 'kind': 'module', 'responsibility': 'App'},
          {'id': 'core', 'kind': 'module', 'responsibility': 'Core'},
          {'id': 'empty', 'kind': 'subsystem', 'responsibility': 'Empty'},
        ],
        'layers': [
          {
            'id': 'z-first',
            'members': ['core', 'empty'],
          },
          {
            'id': 'a-last',
            'members': ['app'],
          },
        ],
      },
    });
    for (final id in ['empty', 'root']) {
      final detail = jsonObject(
        jsonObject(
          (await invoke(root, ['subsystem', id]))['payload'],
        )['subsystem'],
      );
      expect(detail['children'], isEmpty);
      expect(detail['layers'], isNull);
      expect(
        detail['ancestor_ids'],
        id == 'root' ? <String>[] : ['z', 'a', 'selected'],
      );
    }
    for (final id in ['missing', 'app']) {
      final unknown = await invoke(root, ['subsystem', id]);
      expect(unknown['status'], 'error');
      expect(unknown['exit_code'], 2);
      expect(unknown['payload'], isNull);
      expect(
        jsonObjects(unknown['diagnostics']).last['code'],
        'UNKNOWN_SUBSYSTEM_ID',
      );
      expect(unknown['policy_hash'], value['policy_hash']);
    }
    expect(jsonObject(value['tool_versions'])['projects'], isEmpty);
    expect(await Directory('${root.path}/src').exists(), isFalse);
    final flatRoot = await queryRoot();
    final implicit = await invoke(flatRoot, ['subsystem', 'root']);
    expect(implicit['exit_code'], 2);
    expect(
      jsonObjects(implicit['diagnostics']).last['code'],
      'UNKNOWN_SUBSYSTEM_ID',
    );
  });

  test('node details identify direct neighbors by id and owned path', () async {
    for (final hierarchical in [false, true]) {
      final root = await queryRoot();
      if (hierarchical) {
        final file = File('${root.path}/architecture.yaml');
        final policy = jsonObject(jsonDecode(await file.readAsString()));

        policy['subsystems'] = [
          {'id': 'inner', 'responsibility': 'Inner', 'parent': 'outer'},
          {'id': 'outer', 'responsibility': 'Outer'},
        ];
        jsonObjects(policy['nodes'])[1]['parent'] = 'inner';
        await file.writeAsString(jsonEncode(policy));
      }
      final policyFile = File('${root.path}/architecture.yaml');
      final configured = jsonObject(
        jsonDecode(await policyFile.readAsString()),
      );
      configured['projects'] = [
        {
          'id': 'p',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ];
      jsonObjects(configured['nodes'])[1]['routes'] = ['one', 'two'];
      configured['external_dependencies'] = {
        'packages': [
          {'project': 'p', 'root': 'src/'},
        ],
      };
      configured['structure'] = {
        'occupancy': {
          'nodes': ['core'],
          'owns': ['core'],
        },
        'routes': {
          'one': {'path': 'one/', 'match': 'parent'},
          'two': {'path': 'two/', 'match': 'parent'},
        },
        'discovery': {
          'workspace': {
            'project': 'p',
            'bindings': ['src/'],
            'scope': ['./'],
            'exclude': <Object?>[],
            'source_roots': ['core/'],
            'membership': {
              'placements': [
                {
                  'root': 'src/',
                  'rows': [
                    {
                      'owner': 'core',
                      'route': 'one',
                      'source_root': 'core/',
                      'occupied': true,
                    },
                    {
                      'owner': 'core',
                      'route': 'two',
                      'source_root': 'core/',
                      'occupied': true,
                    },
                  ],
                },
              ],
            },
          },
        },
      };
      await policyFile.writeAsString(jsonEncode(configured));
      final source = File('${root.path}/src/core/one/current.dart');
      await source.parent.create(recursive: true);
      await source.writeAsString('class Current {}');
      final attempts = <String>[];
      final byId = await tracedQuery(root, ['node', 'core'], attempts);
      final beforeRemoval = List<String>.of(attempts);
      expect(byId['status'], 'ok');
      expect(byId['payload'], {
        'mode': 'id',
        'node': {
          'id': 'core',
          'responsibility': 'Core',
          'parent_id': hierarchical ? 'inner' : null,
          'ancestor_ids': hierarchical ? ['outer', 'inner'] : <String>[],
          'owns': ['src/core/'],
          'public': ['src/core/api'],
          'contracts': <Object?>[],
          'allows': <Object?>[],
          'allowed_dependents': [
            {'id': 'app', 'responsibility': 'App'},
          ],
        },
      });
      final byPath = await invoke(root, ['node', '--path=src/core/new']);
      expect(byPath['payload'], {
        'mode': 'path',
        'ownership': {
          'path': 'src/core/new',
          'ownership': 'owned',
          'owner_id': 'core',
        },
        'node': jsonObject(byId['payload'])['node'],
      });
      final unmatched = await invoke(root, ['node', '--path', 'src/unowned']);
      expect(unmatched['status'], 'negative');
      expect(unmatched['exit_code'], 1);
      expect(jsonObject(unmatched['payload'])['node'], isNull);
      final unknown = await invoke(root, ['node', 'missing']);
      expect(unknown['status'], 'error');
      expect(unknown['exit_code'], 2);
      expect(unknown['payload'], isNull);
      expect(jsonObjects(unknown['diagnostics'])[0]['code'], 'UNKNOWN_NODE_ID');
      expect(unknown['policy_hash'], isNotNull);
      await source.delete();
      attempts.clear();
      final removed = await tracedQuery(root, ['node', 'core'], attempts);
      expect(removed, byId);
      expect(attempts, beforeRemoval);
      expect(
        attempts.where(
          (attempt) => attempt.replaceAll('\\', '/').contains('/src'),
        ),
        isEmpty,
      );
      attempts.clear();
      final removedUnknown = await tracedQuery(root, [
        'node',
        'missing',
      ], attempts);
      expect(removedUnknown, unknown);
      expect(attempts, beforeRemoval);
    }
  });

  test('allows checks one planned edge against reachability rules', () async {
    final root = await queryRoot();
    final file = File('${root.path}/architecture.yaml');
    final policy = jsonObject(jsonDecode(await file.readAsString()));
    const target = 'src/core/api';
    policy['forbidden_reachability'] = {
      'boundary': {
        'from': [
          {'module': 'app'},
        ],
        'to': [
          {'module': 'core'},
        ],
        'except_from': [
          {'path': 'src/app/entry'},
        ],
        'ignore_edges': [
          {
            'from': 'src/app/bridge',
            'to': {'path': target},
          },
        ],
      },
    };
    await file.writeAsString(jsonEncode(policy));
    Future<Map<String, Object?>> query(String source) =>
        invoke(root, ['allows', '--paths', source, target]);

    final denied = await query('src/app/new');
    expect(denied['status'], 'negative');
    expect(
      denied['payload'],
      allOf(
        containsPair('policy_decision', 'denied'),
        containsPair('reason', 'not_allowed'),
        containsPair('rule_pointer', '/forbidden_reachability/boundary'),
      ),
    );
    for (final path in ['src/app/entry', 'src/app/bridge']) {
      expect((await query(path))['status'], 'ok', reason: path);
    }
    expect((await invoke(root, ['allows', 'app', 'core']))['status'], 'ok');
  });

  test(
    'allows distinguishes module permission from file access and uncertainty',
    () async {
      final root = await queryRoot();
      final file = File('${root.path}/architecture.yaml');
      final policy = jsonObject(jsonDecode(await file.readAsString()));
      policy['nodes'] = jsonObjects(policy['nodes']).reversed.toList();
      await file.writeAsString(jsonEncode(policy));
      final module = await invoke(root, ['allows', 'app', 'core']);
      expect(module['status'], 'ok');
      expect(module['payload'], {
        'mode': 'ids',
        'policy_only': true,
        'decision_scope': 'module',
        'from_id': 'app',
        'to_id': 'core',
        'policy_decision': 'allowed',
        'reason': 'declared_allow',
        'rule_pointer': null,
      });
      final denied = await invoke(root, ['allows', 'core', 'app']);
      expect(denied['exit_code'], 1);
      expect(jsonObject(denied['payload'])['reason'], 'not_allowed');
      expect(jsonObject(denied['payload'])['rule_pointer'], '/nodes/0/allows');
      final allowedFile = await invoke(root, [
        'allows',
        '--paths',
        'src/app/new',
        'src/core/api',
      ]);
      expect(allowedFile['status'], 'ok');
      expect(allowedFile['payload'], {
        'mode': 'paths',
        'priority_unknown': false,
        'policy_only': true,
        'decision_scope': 'file',
        'from': {
          'path': 'src/app/new',
          'ownership': 'owned',
          'owner_id': 'app',
        },
        'to': {
          'path': 'src/core/api',
          'ownership': 'owned',
          'owner_id': 'core',
        },
        'policy_decision': 'allowed',
        'reason': 'declared_allow',
        'rule_pointer': null,
      });
      final private = await invoke(root, [
        'allows',
        '--paths',
        'src/app/new',
        'src/core/private',
      ]);
      expect(private['exit_code'], 1);
      expect(jsonObject(private['payload'])['reason'], 'target_not_public');
      expect(jsonObject(private['payload'])['rule_pointer'], '/nodes/0/public');
      final undetermined = await invoke(root, [
        'allows',
        '--paths',
        'src/missing',
        'src/core/api',
      ]);
      expect(undetermined['status'], 'negative');
      expect(
        jsonObject(undetermined['payload']),
        containsPair('rule_pointer', null),
      );
      expect(
        jsonObject(undetermined['payload'])['policy_decision'],
        'undetermined',
      );
      expect(
        jsonObject(undetermined['payload'])['reason'],
        'ownership_unknown',
      );
      final policyFile = File('${root.path}/architecture.yaml');
      final layered = jsonObject(jsonDecode(await policyFile.readAsString()));
      layered.addAll({
        'version': 5,
        'subsystems': [
          {
            'id': 'scope',
            'responsibility': 'Scope',
            'layers': [
              {
                'id': 'first',
                'members': ['core'],
              },
              {
                'id': 'last',
                'members': ['app'],
              },
            ],
          },
        ],
      });
      for (final node in jsonObjects(layered['nodes'])) {
        node['parent'] = 'scope';
      }
      await policyFile.writeAsString(jsonEncode(layered));
      for (final args in [
        ['validate'],
        ['owner', 'src/app/new'],
        ['node'],
        ['subsystem'],
        ['allows', 'app', 'core'],
        ['allows', '--paths', 'src/app/new', 'src/core/api'],
      ]) {
        final value = await invoke(root, args);
        expect((value['status'], value['exit_code']), ('invalid_policy', 2));
        expect(value['payload'], isNull);
        expect(
          jsonObjects(value['diagnostics']).single,
          allOf(
            containsPair('code', 'POLICY_ALLOW_DENIED_BY_LAYER'),
            containsPair('rule_pointer', '/nodes/1/allows/0'),
            containsPair('message', contains('/subsystems/0/layers')),
          ),
        );
      }
      jsonObjects(layered['nodes'])
              .singleWhere((node) => node['id'] == 'app')['allows'] =
          <String>[];
      await policyFile.writeAsString(jsonEncode(layered));
      final unknown = await invoke(root, ['allows', 'missing', 'core']);
      expect(unknown['status'], 'error');
      expect(unknown['payload'], isNull);
      expect(jsonObjects(unknown['diagnostics'])[0]['code'], 'UNKNOWN_NODE_ID');
    },
  );

  test('query help lists commands and describes their operands', () async {
    final help = StringBuffer();
    expect(await CLI().run(['--help'], CliStreams(help, StringBuffer())), 0);
    expect(help.toString(), contains('Commands: init, validate, owner, node'));
    for (final entry in {
      'owner': 'PATH',
      'node': '--path PATH',
      'allows': '--paths FROM TO',
    }.entries) {
      final out = StringBuffer();
      expect(
        await CLI().run([entry.key, '--help'], CliStreams(out, StringBuffer())),
        0,
      );
      expect(out.toString(), contains(entry.value));
    }
  });

  test(
    'paths mode requires two following operands before any policy read',
    () async {
      final root = await queryRoot();
      await File('${root.path}/architecture.yaml').delete();
      final value = await invoke(root, [
        'allows',
        'src/app/a',
        'src/core/api',
        '--paths',
      ]);
      expect(value['status'], 'usage_error');
      expect(value['exit_code'], 64);
      expect(value['policy_hash'], isNull);
    },
  );
  test('query warnings retain original pointers and code-point diagnostic ordering', () async {
    final root = await queryRoot();
    final file = File('${root.path}/architecture.yaml');
    final policy = jsonObject(jsonDecode(await file.readAsString()));
    jsonObjects(policy['nodes'])[0]['contracts'] = ['docs/😀', 'docs/\ue000'];
    await file.writeAsString(jsonEncode(policy));
    final value = await invoke(root, ['owner', 'src/app/a']);
    expect(value['status'], 'ok');
    expect(jsonObjects(value['diagnostics']).map((d) => d['path']).toList(), [
      'docs/\ue000',
      'docs/😀',
    ]);
    expect(
      jsonObjects(value['diagnostics']).map((d) => d['rule_pointer']).toList(),
      ['/nodes/0/contracts/1', '/nodes/0/contracts/0'],
    );
    for (final d in jsonObjects(value['diagnostics'])) {
      expect(d['severity'], 'warning');
      expect(d['source_range'], isNull);
      expect(d['project_id'], isNull);
      expect(d['recovery_hints'], isEmpty);
    }
  });
}

Future<Directory> queryRoot() async {
  final root = await Directory.systemTemp.createTemp('archway-query-');
  addTearDown(() => root.delete(recursive: true));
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
      'scope': ['src/'],
      'exclude': ['src/generated/'],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['src/app/'],
          'public': <Object?>[],
          'allows': ['core'],
        },
        {
          'id': 'core',
          'responsibility': 'Core',
          'owns': ['src/core/'],
          'public': ['src/core/api'],
          'allows': <Object?>[],
        },
      ],
    }),
  );
  return root;
}

Future<Map<String, Object?>> invoke(Directory root, List<String> args) async {
  final out = StringBuffer();
  final err = StringBuffer();
  final exit = await CLI().run([
    '--root',
    root.path,
    ...args,
  ], CliStreams(out, err));
  final exporting = args.firstOrNull == 'export';
  final response = exporting ? err.toString() : out.toString();
  expect(exporting ? out.toString() : err.toString(), '');
  expect(response.split('\n'), hasLength(2));
  final value = jsonObject(jsonDecode(response));
  expect(value['exit_code'], exit);
  return value;
}

Future<Map<String, Object?>> tracedQuery(
  Directory root,
  List<String> args,
  List<String> attempts,
) {
  final native = _QueryNativeIO();
  return IOOverrides.runZoned(
    () => invoke(root, args),
    createFile: (path) {
      attempts.add('file:$path');
      return native.createFile(path);
    },
    stat: (path) {
      attempts.add('stat:$path');
      return native.stat(path);
    },
    statSync: (path) {
      attempts.add('statSync:$path');
      return native.statSync(path);
    },
    createDirectory: (path) {
      attempts.add('directory:$path');
      return native.createDirectory(path);
    },
    createLink: (path) {
      attempts.add('link:$path');
      return native.createLink(path);
    },
    fseGetType: (path, followLinks) {
      attempts.add('type:$path:$followLinks');
      return native.fseGetType(path, followLinks);
    },
    fseGetTypeSync: (path, followLinks) {
      attempts.add('typeSync:$path:$followLinks');
      return native.fseGetTypeSync(path, followLinks);
    },
  );
}

final class _QueryNativeIO extends IOOverrides {}
