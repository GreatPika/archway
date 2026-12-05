import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/dart_fixture.dart' show dartFixture;
import '../support/json_values.dart';

// Keep the forbidden-path predicates with the policy mutations and MAIN
// acquisition controls that distinguish observed paths from absent paths.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  _testPrunedPathCoverage();

  test(
    'invalid immediate directory prefixes reject at the policy field',
    () async {
      final (root, policyFile, policy) = await _boundedPathFixture();
      for (final (container, prefix, field) in [
        (null, 'blocked', 'prefix'),
        ('src/', '', 'immediate_prefix'),
        ('src/', 'a/b', 'immediate_prefix'),
        ('src/', r'a\b', 'immediate_prefix'),
      ]) {
        (policy['structure'] as Map)['forbidden_paths'] = [
          {
            'select': [
              {
                'path': {'prefix': ?container, 'immediate_prefix': prefix},
              },
            ],
          },
        ];
        await policyFile.writeAsString(jsonEncode(policy));
        final report = await Inspection().check(RepositorySelection(root.path));
        expect(report.diagnostics.single['code'], 'POLICY_SCHEMA_INVALID');
        expect(
          report.diagnostics.single['rule_pointer'],
          '/structure/forbidden_paths/0/select/0/path/$field',
        );
      }
    },
  );

  test(
    'forbidden paths match the first directory name by literal prefix',
    () async {
      final root = await _retiredPathFixture();
      for (final path in [
        'retired/selected/deep/source.dart',
        'retired/selected.dart',
        'retired/replacement/selected/deep/source.dart',
      ]) {
        await File(p.join(root.path, path)).create(recursive: true);
      }
      await File(p.join(root.path, 'retired/pubspec.yaml'))
          .writeAsString('name: direct_main\n');
      await File(p.join(root.path, 'retired/replacement/selected/pubspec.yaml'))
          .writeAsString('name: deeper_main\n');
      final structure = jsonObject(_retiredPathPolicy['structure']);
      final rules = [
        ('source', 'exact', 'retired/', 'sel', <String>[]),
        ('source', 'exact', 'retired/', 'SEL', <String>[]),
        ('source', 'unicode_lowercase', 'RETIRED/', 'SEL', ['SELECTED']),
        ('source', 'exact', 'retired/', 'sel', ['replacement']),
        ('main', 'exact', 'retired/', 'sel', <String>[]),
        ('main', 'exact', './', 'retir', ['retired']),
        ('main', 'unicode_lowercase', 'RETIRED/', 'SEL', ['SELECTED']),
        ('main', 'exact', 'retired/', 'SEL', <String>[]),
        ('main', 'exact', 'retired/', 'pub', <String>[]),
      ];
      await File(p.join(root.path, 'architecture.yaml')).writeAsString(
        jsonEncode({
          ..._retiredPathPolicy,
          'structure': {
            ...structure,
            'forbidden_paths': [
              for (final (kind, comparison, container, prefix, tokens) in rules)
                {
                  'comparison': comparison,
                  'select': [
                    {
                      'kind': kind,
                      'path': {
                        'prefix': container,
                        'immediate_prefix': prefix,
                        if (tokens.isNotEmpty) 'immediate_tokens': tokens,
                      },
                    },
                  ],
                },
            ],
          },
        }),
      );
      final report = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          (
            '/structure/forbidden_paths/0',
            'retired/selected/deep/source.dart',
            null,
            null,
          ),
          (
            '/structure/forbidden_paths/2',
            'retired/selected/deep/source.dart',
            null,
            null,
          ),
          (
            '/structure/forbidden_paths/4',
            'retired/selected/pubspec.yaml',
            'app',
            null,
          ),
          (
            '/structure/forbidden_paths/5',
            'retired/selected/pubspec.yaml',
            'app',
            null,
          ),
          (
            '/structure/forbidden_paths/5',
            'retired/discovered/pubspec.yaml',
            'app',
            null,
          ),
          ('/structure/forbidden_paths/5', 'retired/pubspec.yaml', 'app', null),
          (
            '/structure/forbidden_paths/5',
            'retired/replacement/selected/pubspec.yaml',
            'app',
            null,
          ),
          (
            '/structure/forbidden_paths/6',
            'retired/selected/pubspec.yaml',
            'app',
            null,
          ),
        },
      );
    },
  );

  test(
    'unread directories affect only compatible immediate directory selectors',
    () async {
      final (root, policyFile, policy) = await _boundedPathFixture();
      for (final (path, target) in [
        ('pkg/blocked-child', '../outside'),
        ('pkg/other/blocked-deep', '../../outside'),
        ('open', 'outside'),
      ]) {
        await Link(p.join(root.path, path)).create(target, recursive: true);
      }
      policy['scope'] = ['bad/', 'pkg/', 'open/'];
      policy['projects'] = _retiredPathPolicy['projects'];
      final structure = policy['structure'] as Map;
      structure['discovery'] = {
        'workspace': {
          'project': 'app',
          'bindings': <String>[],
          'scope': ['pkg/', 'open/'],
          'exclude': [
            'open/blocked-excluded/',
            'open/123/',
            'open/12+/',
            'open/12a/',
          ],
          'source_roots': ['lib/'],
        },
      };
      final selectors = [
        ('source', null, 'pkg/', 'blocked', <String>[]),
        ('source', null, 'open/', 'blocked', <String>[]),
        ('source', null, 'open/', 'blocked', ['other']),
        ('main', null, 'pkg/', 'blocked', <String>[]),
        ('main', null, 'open/', 'blocked', <String>[]),
        ('main', null, 'open/', 'blocked', ['blocked-excluded', 'other']),
        ('main', 'unicode_lowercase', 'OPEN/', '12', ['123', '12+', 'OTHER']),
        ('main', 'unicode_lowercase', 'OPEN/', '12', ['123', '124']),
        ('main', 'unicode_lowercase', 'OPEN/', '12', ['123', '12A']),
      ];
      structure['forbidden_paths'] = [
        for (final (kind, comparison, container, prefix, tokens) in selectors)
          {
            'comparison': ?comparison,
            'select': [
              {
                'kind': kind,
                'path': {
                  'prefix': container,
                  'immediate_prefix': prefix,
                  if (tokens.isNotEmpty) 'immediate_tokens': tokens,
                },
              },
            ],
          },
      ];
      await policyFile.writeAsString(jsonEncode(policy));
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['unknowns'])
            .where(
              (row) =>
                  row['code'] == 'STRUCTURE_UNAVAILABLE' &&
                  (row['rule_pointer'] as String).startsWith(
                    '/structure/forbidden_paths/',
                  ),
            )
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          ('/structure/forbidden_paths/0', 'pkg/blocked-child/', null, null),
          ('/structure/forbidden_paths/1', 'open/', null, null),
          ('/structure/forbidden_paths/3', 'pkg/blocked-child/', 'app', null),
          ('/structure/forbidden_paths/4', 'open/', 'app', null),
          ('/structure/forbidden_paths/7', 'open/', 'app', null),
          ('/structure/forbidden_paths/8', 'open/', 'app', null),
        },
      );
    },
  );

  test('configured forbidden paths assess finite predicates before compiler admission', () async {
    for (final (token, suffix, comparison) in [
      ('blocked', '.dart', 'exact'),
      ('sealed', '.g.dart', 'unicode_lowercase'),
    ]) {
      final temporary = await Directory.systemTemp.createTemp('archway-paths-');
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final planted = [
        'P/$token/plain$suffix',
        'P/denied/plain$suffix',
        'P/${token}_plain$suffix',
        'P/other/name_$token$suffix',
        'P/other/$token/plain$suffix',
        'P/$token/exempt$suffix',
        'P/$token/exempt_extra$suffix',
        'P/$token/plain.txt',
        if (suffix == '.g.dart') 'P/denied/not_generated.dart',
        'foreign/$token/plain$suffix',
      ];
      for (final path in planted) {
        await File('${root.path}/$path').create(recursive: true);
      }
      await Directory('${root.path}/outside').create();
      await Link('${root.path}/P/$token/hidden').create('../../outside');
      final folded = comparison == 'unicode_lowercase';
      final configuredToken = folded ? token.toUpperCase() : token;
      final configuredSuffix = folded ? suffix.toUpperCase() : suffix;
      final container = folded ? 'p/' : 'P/';
      final rows = [
        {
          'select': [
            {
              'kind': 'source',
              'owner': 'a',
              'path': {
                'prefix': container,
                'immediate_tokens': [configuredToken, 'denied'],
                'suffix': configuredSuffix,
              },
            },
          ],
          'exempt': [
            folded
                ? 'P/$token/exempt$suffix'.toUpperCase()
                : 'P/$token/exempt$suffix',
            'P/$token/never-used$suffix',
          ],
        },
        {
          'select': [
            {
              'path': {
                'prefix': container,
                'filename_prefix': '${configuredToken}_',
                'suffix': configuredSuffix,
              },
            },
          ],
        },
        {
          'select': [
            {
              'path': {
                'prefix': '${container}other/',
                'basename_contains': configuredToken,
                'suffix': configuredSuffix,
              },
            },
          ],
        },
        {
          'select': [
            {
              'path': {'exact': 'foreign/$token/plain$suffix'},
              'owner': 'a',
            },
          ],
        },
      ];
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
          'projects': <Object?>[],
          'scope': ['P/', 'foreign/'],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'a',
              'responsibility': 'A',
              'owns': ['P/'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
            {
              'id': 'b',
              'responsibility': 'B',
              'owns': ['foreign/'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'structure': {
            'forbidden_paths': [
              for (final row in rows) {...row, 'comparison': comparison},
            ],
          },
        }),
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          ('/structure/forbidden_paths/0', 'P/$token/plain$suffix', null, null),
          ('/structure/forbidden_paths/0', 'P/denied/plain$suffix', null, null),
          (
            '/structure/forbidden_paths/0',
            'P/$token/exempt_extra$suffix',
            null,
            null,
          ),
          (
            '/structure/forbidden_paths/1',
            'P/${token}_plain$suffix',
            null,
            null,
          ),
          (
            '/structure/forbidden_paths/2',
            'P/other/name_$token$suffix',
            null,
            null,
          ),
        },
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
            .map((row) => row['rule_pointer'])
            .toSet(),
        contains('/structure/forbidden_paths/0'),
      );
      expect(report.status, 'incomplete');
      expect(
        jsonObject(report.payload['observed'])['files'],
        suffix == '.g.dart' ? 9 : 8,
      );
      if (suffix == '.g.dart') {
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['files'])
              .map((row) => row['path']),
          contains('P/denied/not_generated.dart'),
        );
      }
    }
  });

  test('unread source coverage honors exact bounds and exemptions', () async {
    final (root, policyFile, boundedPolicy) = await _boundedPathFixture();
    await Link('${root.path}/src').create('outside');
    await policyFile.writeAsString(jsonEncode(boundedPolicy));
    final exempt = await Inspection().check(RepositorySelection(root.path));
    expect(exempt.diagnostics, isEmpty);
    expect(
      jsonObjects(exempt.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
    );
    expect(
      jsonObjects(exempt.payload['unknowns'])
          .where(
            (row) =>
                (row['rule_pointer'] as String?)?.startsWith(
                  '/structure/forbidden_paths/',
                ) ??
                false,
          )
          .map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/3',
          'src/',
          null,
          null,
        ),
      ],
    );
    expect(jsonObject(exempt.payload['observed'])['files'], 1);
    _narrowSourceScope(boundedPolicy);
    await policyFile.writeAsString(jsonEncode(boundedPolicy));
    final bounded = await Inspection().check(RepositorySelection(root.path));
    expect(bounded.diagnostics, isEmpty);
    expect(
      jsonObjects(bounded.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
    );
    expect(
      jsonObjects(bounded.payload['unknowns'])
          .where(
            (row) =>
                (row['rule_pointer'] as String?)?.startsWith(
                  '/structure/forbidden_paths/',
                ) ??
                false,
          )
          .map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/3',
          'src/a.dart',
          null,
          null,
        ),
      ],
    );
    expect(jsonObject(bounded.payload['observed'])['files'], 1);
  });

  test(
    'unread source directories affect only possible forbidden candidates',
    () async {
      final (root, policyFile, policy) = await _boundedPathFixture();
      const unread = ['src.dart', 'pkg/allowed'];
      for (final path in unread) {
        await File('${root.path}/$path/entry.txt').create(recursive: true);
      }
      policy['scope'] = ['./'];
      (policy['structure'] as Map)['forbidden_paths'] = [
        for (final predicate in [
          {'exact': 'bad/blocked.dart'},
          {'exact': 'src.dart'},
          {'exact': 'src.dart/never.txt'},
          {'exact': 'src.dart/possible.dart'},
          {
            'prefix': 'pkg/',
            'immediate_tokens': ['blocked'],
          },
          {
            'prefix': 'pkg/',
            'immediate_tokens': ['allowed'],
          },
        ])
          {
            'select': [
              {'kind': 'source', 'path': predicate},
            ],
          },
      ];
      await policyFile.writeAsString(jsonEncode(policy));
      final unreadEntries = {
        for (final path in unread)
          p.joinAll([root.path, ...path.split('/'), 'entry.txt']),
      };
      final refused = <String>{};
      final report = await runZoned(
        () => Inspection().check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeInventoryEntryStat: (String path) {
            if (unreadEntries.contains(path)) {
              refused.add(path);
              throw FileSystemException('Unavailable test directory', path);
            }
          },
        },
      );
      expect(refused, unreadEntries);
      expect(report.diagnostics, isEmpty);
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['violations']).map(
          (row) => (
            row['code'],
            row['rule_pointer'],
            row['path'],
            row['project_id'],
            row['source_range'],
          ),
        ),
        [
          (
            'STRUCTURE_PATH_FORBIDDEN',
            '/structure/forbidden_paths/0',
            'bad/blocked.dart',
            null,
            null,
          ),
        ],
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          ('/structure/forbidden_paths/3', 'src.dart/', null, null),
          ('/structure/forbidden_paths/5', 'pkg/allowed/', null, null),
        },
      );
    },
  );

  for (final (scenario, failedRootInventory, mainKind) in [
    ('nested gap', false, 'file'),
    ('failed inventory with file', true, 'file'),
    ('failed inventory with absence', true, 'absent'),
    ('failed inventory with non-file', true, 'directory'),
  ]) {
    test(
      'explicit MAIN roots ignore unrelated discovery gaps: $scenario',
      () async {
        final (root, policyFile, policy) = await _boundedPathFixture();
        await Directory('${root.path}/pkg/lib').create(recursive: true);
        if (failedRootInventory) {
          await File('${root.path}/pkg/entry.txt').create();
        } else {
          await Link('${root.path}/pkg/hidden').create('../outside');
        }
        final mainPath = '${root.path}/pkg/pubspec.yaml';
        if (mainKind == 'file') {
          await File(mainPath).writeAsString('name: pkg\n');
        } else if (mainKind == 'directory') {
          await Directory(mainPath).create();
        }
        final checksMismatchedName = failedRootInventory && mainKind == 'file';
        policy['projects'] = [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ];
        policy['scope'] = <Object?>[];
        policy['external_dependencies'] = {
          'packages': [
            {'project': 'app', 'root': 'pkg/'},
          ],
        };
        policy['structure'] = {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['pkg/'],
              'scope': ['pkg/'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
          'forbidden_paths': [
            for (final (prefix, binding, name) in [
              ('pkg/', 'pkg/', failedRootInventory ? 'pkg' : null),
              if (checksMismatchedName) ('pkg/', 'pkg/', 'other'),
              ('pkg/hidden/', null, null),
            ])
              {
                'profile': 'workspace',
                'select': [
                  {
                    'kind': 'main',
                    'root': ?binding,
                    'package_name': ?name,
                    'path': {'prefix': prefix},
                  },
                ],
              },
          ],
        };
        await policyFile.writeAsString(jsonEncode(policy));
        var inventoryRefused = false;
        final report = await runZoned(
          () => Inspection(
            startProcess:
                (
                  command,
                  arguments, {
                  required workingDirectory,
                  required environment,
                }) async => throw ProcessException(
                  command,
                  arguments,
                  'Unavailable SDK',
                ),
          ).check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeInventoryEntryStat: (String path) {
              if (path != p.join(root.path, 'pkg', 'entry.txt')) return;
              inventoryRefused = true;
              throw FileSystemException('Unavailable package listing', path);
            },
          },
        );
        expect(inventoryRefused, failedRootInventory);
        expect(report.diagnostics, isEmpty);
        expect(report.status, 'incomplete');
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
              .map(
                (row) => (
                  row['rule_pointer'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            if (mainKind == 'file')
              ('/structure/forbidden_paths/0', 'pkg/pubspec.yaml', 'app', null),
          ],
          reason: mainKind,
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/forbidden_paths/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['rule_pointer'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              'STRUCTURE_UNAVAILABLE',
              checksMismatchedName
                  ? '/structure/forbidden_paths/2'
                  : '/structure/forbidden_paths/1',
              failedRootInventory ? 'pkg/' : 'pkg/hidden/',
              'app',
              null,
            ),
          ],
          reason: mainKind,
        );
      },
    );
  }

  for (final cancelled in [false, true]) {
    test(
      'discovery MAIN gaps honor profile bounds when ${cancelled ? 'cancelled' : 'refused'}',
      () async {
        final (root, policyFile, policy) = await _boundedPathFixture();
        for (final path in ['pkg/selected/', 'pkg/sibling/', 'stop/']) {
          await Directory('${root.path}/$path').create(recursive: true);
        }
        await File('${root.path}/pkg/entry.txt').create();
        policy['projects'] = [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ];
        policy['scope'] = <Object?>[];
        policy['structure'] = {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': <Object?>[],
              'scope': [cancelled ? './' : 'pkg/selected/'],
              'exclude': [if (cancelled) 'stop/pubspec.yaml'],
              'source_roots': ['lib/'],
            },
          },
          'forbidden_paths': [
            for (final path
                in cancelled
                    ? ['stop/pubspec.yaml', 'stop/nested/pubspec.yaml']
                    : ['pkg/sibling/pubspec.yaml', 'pkg/selected/pubspec.yaml'])
              {
                'profile': 'workspace',
                'select': [
                  {
                    'kind': 'main',
                    'path': {'exact': path},
                  },
                ],
              },
          ],
        };
        await policyFile.writeAsString(jsonEncode(policy));
        final cancellation = Completer<void>();
        var refused = false;
        var replay = false;
        final report = await runZoned(
          () =>
              Inspection(cancelled: cancelled ? cancellation.future : null)
                  .check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeInputRecheck: () => replay = true,
            #archwayBeforeObservationCanonical: (String path) {
              if (cancelled &&
                  !replay &&
                  path == p.join(root.path, 'stop') &&
                  !cancellation.isCompleted) {
                cancellation.complete();
              }
            },
            #archwayBeforeInventoryEntryStat: (String path) {
              if (cancelled || path != p.join(root.path, 'pkg', 'entry.txt')) {
                return;
              }
              refused = true;
              throw FileSystemException('Unavailable package listing', path);
            },
          },
        );
        expect(cancelled ? cancellation.isCompleted : refused, isTrue);
        expect(report.diagnostics, isEmpty);
        expect(report.status, 'incomplete');
        expect(
          jsonObjects(report.payload['unknowns'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/forbidden_paths/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['rule_pointer'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/1',
              cancelled ? './' : 'pkg/selected/',
              'app',
              null,
            ),
          ],
        );
      },
    );
  }

  for (final overlap in [false, true]) {
    test(
      'folded discovery MAIN gaps honor an exact exclusion: ${overlap ? 'overlapping scopes' : 'single scope'}',
      () async {
        final (root, policyFile, policy) = await _boundedPathFixture();
        await Directory('${root.path}/123').create();
        final inventoryEntry = p.joinAll([
          root.path,
          if (!overlap) '123',
          'entry.txt',
        ]);
        await File(inventoryEntry).create();
        await File('${root.path}/123/pubspec.yaml')
            .writeAsString('name: masked\n');
        policy['projects'] = [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ];
        policy['scope'] = <Object?>[];
        policy['structure'] = {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': <Object?>[],
              'scope': [if (overlap) './', '123/'],
              'exclude': ['123/pubspec.yaml'],
              'source_roots': ['lib/'],
            },
          },
          'forbidden_paths': [
            for (final (comparison, path) in [
              ('exact', '123/pubspec.yaml'),
              ('unicode_lowercase', '123/PUBSPEC.YAML'),
              ('unicode_lowercase', '123/456/PUBSPEC.YAML'),
            ])
              {
                'profile': 'workspace',
                'comparison': comparison,
                'select': [
                  {
                    'kind': 'main',
                    'path': {'exact': path},
                  },
                ],
              },
          ],
        };
        await policyFile.writeAsString(jsonEncode(policy));
        var refused = false;
        final report = await runZoned(
          () => Inspection().check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeInventoryEntryStat: (String path) {
              if (path != inventoryEntry) return;
              refused = true;
              throw FileSystemException('Unavailable package listing', path);
            },
          },
        );
        expect(refused, isTrue);
        expect(report.diagnostics, isEmpty);
        expect(report.status, 'incomplete');
        expect(
          jsonObjects(report.payload['unknowns'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/forbidden_paths/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['rule_pointer'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/2',
              overlap ? './' : '123/',
              'app',
              null,
            ),
          ],
        );
      },
    );
  }

  for (final typedDirectory in [true, false]) {
    test(
      'discovery gaps contain only possible MAIN files: ${typedDirectory ? 'directory gap' : 'literal basename'}',
      () async {
        final (root, policyFile, policy) = await _boundedPathFixture();
        final gap = typedDirectory ? 'pkg/pubspec.yaml' : 'pkg';
        final inventoryEntry = p.joinAll([
          root.path,
          ...p.posix.split(gap),
          'entry.txt',
        ]);
        await File(inventoryEntry).create(recursive: true);
        final selected = File('${root.path}/selected/pubspec.yaml');
        await selected.create(recursive: true);
        await selected.writeAsString('name: selected\n');
        policy['projects'] = [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ];
        policy['scope'] = <Object?>[];
        policy['external_dependencies'] = {
          'packages': [
            {
              'project': 'app',
              'root': 'selected/',
              'dependencies': {'allow': <Object?>[]},
            },
          ],
        };
        final predicates = typedDirectory
            ? [
                {'exact': 'pkg/pubspec.yaml'},
                {'exact': 'pkg/pubspec.yaml/child/pubspec.yaml'},
              ]
            : [
                {'exact': 'pkg/other.yaml'},
                {'prefix': 'pkg/', 'basename_contains': 'other'},
                {'prefix': 'pkg/', 'filename_prefix': 'other'},
                {'prefix': 'pkg/', 'suffix': '.toml'},
                {'prefix': 'pkg/', 'basename_contains': 'pubspec'},
              ];
        policy['structure'] = {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': <Object?>[],
              'scope': ['pkg/'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
          'forbidden_paths': [
            for (final path in predicates)
              {
                'profile': 'workspace',
                'select': [
                  {'kind': 'main', 'path': path},
                ],
              },
            {
              'select': [
                {
                  'kind': 'main',
                  'path': {'exact': 'selected/pubspec.yaml'},
                },
              ],
            },
          ],
        };
        await policyFile.writeAsString(jsonEncode(policy));
        var refused = false;
        final report = await runZoned(
          () => Inspection(
            startProcess:
                (
                  command,
                  arguments, {
                  required workingDirectory,
                  required environment,
                }) async => throw ProcessException(
                  command,
                  arguments,
                  'Unavailable SDK',
                ),
          ).check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeInventoryEntryStat: (String path) {
              if (path != inventoryEntry) return;
              refused = true;
              throw FileSystemException('Unavailable package listing', path);
            },
          },
        );
        expect(refused, isTrue);
        expect(report.diagnostics, isEmpty);
        expect(report.status, 'incomplete');
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
              .map(
                (row) => (
                  row['rule_pointer'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              '/structure/forbidden_paths/${predicates.length}',
              'selected/pubspec.yaml',
              'app',
              null,
            ),
          ],
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/forbidden_paths/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['rule_pointer'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/${predicates.length - 1}',
              '$gap/',
              'app',
              null,
            ),
          ],
        );
      },
    );
  }

  test(
    'unread sources cannot satisfy incompatible route and placement predicates',
    () async {
      final (root, policyFile, policy) = await _boundedPathFixture();
      for (final path in [
        'lib/first/seen.dart',
        'lib/first/gap/entry.txt',
        'lib/second/seen.dart',
      ]) {
        await File('${root.path}/$path').create(recursive: true);
      }
      await File('${root.path}/pubspec.yaml').writeAsString('name: sample\n');
      policy['projects'] = [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ];
      policy['scope'] = ['lib/'];
      policy['nodes'] = [
        {
          'id': 'a',
          'responsibility': 'A',
          'owns': ['lib/'],
          'public': <Object?>[],
          'allows': <Object?>[],
          'routes': ['first', 'second'],
        },
      ];
      policy['external_dependencies'] = {
        'packages': [
          {'project': 'app', 'root': './'},
        ],
      };
      const placement =
          '/structure/discovery/workspace/membership/placements/0/rows/0';
      policy['structure'] = {
        'routes': {
          'first': {'path': 'first/', 'match': 'subtree'},
          'second': {'path': 'second/', 'match': 'subtree'},
        },
        'discovery': {
          'workspace': {
            'project': 'app',
            'bindings': ['./'],
            'scope': ['./'],
            'exclude': <Object?>[],
            'source_roots': ['lib/'],
            'membership': {
              'placements': [
                {
                  'root': './',
                  'rows': [
                    for (final route in ['first', 'second'])
                      {'owner': 'a', 'route': route, 'source_root': 'lib/'},
                  ],
                },
              ],
            },
          },
        },
        'forbidden_paths': [
          for (final (route, path) in [
            ('second', 'lib/first/gap/unread.dart'),
            ('first', 'lib/first/gap/unread.dart'),
            ('first', 'lib/first/seen.dart'),
          ])
            {
              'profile': 'workspace',
              'select': [
                {
                  'kind': 'source',
                  'route': route,
                  'placement': placement,
                  'path': {'exact': path},
                },
              ],
            },
          {
            'profile': 'workspace',
            'select': [
              {
                'kind': 'source',
                'route': 'second',
                'path': {'exact': 'lib/first/gap/unread.dart'},
              },
            ],
          },
          {
            'profile': 'workspace',
            'select': [
              {
                'kind': 'source',
                'placement': '/structure/discovery/workspace/membership/placements/0/rows/1',
                'path': {'exact': 'lib/first/gap/unread.dart'},
              },
            ],
          },
        ],
      };
      await policyFile.writeAsString(jsonEncode(policy));
      var refused = false;
      final report = await runZoned(
        () => Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
        ).check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeInventoryEntryStat: (String path) {
            if (path != p.join(root.path, 'lib', 'first', 'gap', 'entry.txt')) {
              return;
            }
            refused = true;
            throw FileSystemException('Unavailable source listing', path);
          },
        },
      );
      expect(refused, isTrue);
      expect(report.diagnostics, isEmpty);
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [('/structure/forbidden_paths/2', 'lib/first/seen.dart', 'app', null)],
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/1',
            'lib/first/gap/',
            'app',
            null,
          ),
        ],
      );
    },
  );

  test(
    'unread sources honor the fixed prefix of a pending placement',
    () async {
      final (root, policyFile, policy) = await _boundedPathFixture();
      const live = 'lib/second/sample/live.dart';
      const compatibleGap = 'lib/second/sample/gap/';
      const foreign = 'lib/first/gap/unread.dart';
      const narrowFaults = [
        'lib/first/gap/entry.txt',
        '${compatibleGap}entry.txt',
      ];
      const wideFault = 'lib/entry.txt';
      String nativePath(String path) =>
          p.normalize(p.joinAll([root.path, ...path.split('/')]));
      for (final path in [...narrowFaults, wideFault, live]) {
        await File(nativePath(path)).create(recursive: true);
      }
      policy['projects'] = [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ];
      policy['scope'] = ['lib/'];
      policy['nodes'] = [
        {
          'id': 'a',
          'responsibility': 'A',
          'owns': ['lib/'],
          'public': <Object?>[],
          'allows': <Object?>[],
          'routes': ['second'],
        },
      ];
      policy['external_dependencies'] = {
        'packages': [
          {'project': 'app', 'root': './'},
        ],
      };
      policy['structure'] = {
        'routes': {
          'second': {
            'template': 'second/{package.name}/',
            'match': 'subtree',
            'coordinates': <String, Object?>{},
            'shapes': {
              'none': {
                'required': <String>[],
                'optional': <String>[],
                'absent': <String>[],
              },
            },
          },
        },
        'discovery': {
          'workspace': {
            'project': 'app',
            'bindings': ['./'],
            'scope': ['./'],
            'exclude': <Object?>[],
            'source_roots': ['lib/'],
            'membership': {
              'placements': [
                {
                  'root': './',
                  'rows': [
                    {
                      'owner': 'a',
                      'route': 'second',
                      'shape': 'none',
                      'coordinates': <String, String>{},
                      'source_root': 'lib/',
                    },
                  ],
                },
              ],
            },
          },
        },
        'forbidden_paths': [
          for (final (path, comparison) in [
            ({'exact': foreign}, null),
            ({'exact': live}, null),
            ({'exact': '${compatibleGap}unread.dart'}, null),
            ({'prefix': 'lib/first/'}, null),
            ({'exact': foreign.toUpperCase()}, 'unicode_lowercase'),
          ])
            for (final selection in [
              {'route': 'second'},
              {
                'placement': '/structure/discovery/workspace/membership/placements/0/rows/0',
              },
            ])
              {
                'profile': 'workspace',
                'comparison': ?comparison,
                'select': [
                  {'kind': 'source', ...selection, 'path': path},
                ],
              },
        ],
      };
      await policyFile.writeAsString(jsonEncode(policy));
      for (final (wide, name, category, code) in [
        (false, 'sample', 'violations', 'STRUCTURE_PATH_FORBIDDEN'),
        (false, 'invalid-name', 'unknowns', 'STRUCTURE_UNAVAILABLE'),
        (true, 'sample', 'unknowns', 'STRUCTURE_UNAVAILABLE'),
        (true, 'invalid-name', 'unknowns', 'STRUCTURE_UNAVAILABLE'),
      ]) {
        await File('${root.path}/pubspec.yaml').writeAsString('name: $name\n');
        final faultPaths = (wide ? [wideFault] : narrowFaults)
            .map(nativePath)
            .toSet();
        final refused = <String>{};
        final report = await runZoned(
          () => Inspection(
            startProcess:
                (
                  command,
                  arguments, {
                  required workingDirectory,
                  required environment,
                }) async => throw ProcessException(
                  command,
                  arguments,
                  'Unavailable SDK',
                ),
          ).check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeInventoryEntryStat: (String path) {
              final original = p.normalize(path);
              if (!faultPaths.contains(original)) return;
              refused.add(original);
              throw FileSystemException('Unavailable source listing', path);
            },
          },
        );
        expect(refused, faultPaths);
        expect(report.diagnostics, isEmpty);
        expect(report.status, 'incomplete');
        expect(
          [
            for (final kind in ['violations', 'unknowns'])
              for (final row in jsonObjects(report.payload[kind]))
                if ((row['rule_pointer'] as String?)?.startsWith(
                      '/structure/forbidden_paths/',
                    ) ??
                    false)
                  (kind, row['code'], row['path'], row['rule_pointer']),
          ],
          unorderedEquals([
            (
              category,
              code,
              wide ? 'lib/' : live,
              '/structure/forbidden_paths/2',
            ),
            (
              category,
              code,
              wide ? 'lib/' : live,
              '/structure/forbidden_paths/3',
            ),
            (
              'unknowns',
              'STRUCTURE_UNAVAILABLE',
              wide ? 'lib/' : compatibleGap,
              '/structure/forbidden_paths/4',
            ),
            (
              'unknowns',
              'STRUCTURE_UNAVAILABLE',
              wide ? 'lib/' : compatibleGap,
              '/structure/forbidden_paths/5',
            ),
          ]),
          reason: 'Native package name: $name, listing faults: $faultPaths',
        );
      }
    },
  );

  test(
    'pending placement gaps retain affixes tails and repeated names',
    () async {
      final (root, policyFile, policy) = await _boundedPathFixture();
      await Directory('${root.path}/lib').create();
      await Link('${root.path}/lib/other').create('../outside');
      await Link('${root.path}/lib/feature_right').create('../outside');
      await Link('${root.path}/lib/feature_dart').create('../outside');
      await File('${root.path}/pubspec.yaml')
          .writeAsString('description: unnamed');
      policy['scope'] = ['lib/'];
      policy['projects'] = [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ];
      policy['nodes'] = [
        {
          'id': 'a',
          'responsibility': 'A',
          'owns': ['lib/'],
          'public': <String>[],
          'allows': <String>[],
          'routes': ['area'],
        },
      ];
      policy['external_dependencies'] = {
        'packages': [
          {'project': 'app', 'root': './'},
        ],
      };
      for (final (template, possible, impossible, folded, special, expected)
          in [
            (
              'feature_{package.name}/',
              'lib/feature_right/',
              'lib/other/',
              false,
              null,
              [0, 2],
            ),
            (
              'feature_{package.name}/fixed/',
              'lib/feature_right/fixed/',
              'lib/feature_right/other/',
              false,
              null,
              [0, 2],
            ),
            (
              'feature_{package.name}/{package.name}/',
              'lib/feature_right/right/',
              'lib/feature_right/wrong/',
              false,
              null,
              [0, 2],
            ),
            (
              'feature_{package.name}/{package.name}/',
              'lib/feature_right/right/',
              'lib/feature_right/wrong/',
              true,
              null,
              [0, 2],
            ),
            (
              'feature_{package.name}/',
              'lib/feature_right/',
              'lib/other/',
              true,
              'fixed.txt',
              <int>[],
            ),
            (
              'feature_{package.name}/',
              'lib/feature_right/',
              'lib/other/',
              true,
              '{package.name}.yaml',
              <int>[],
            ),
            (
              'feature_{package.name}/',
              'lib/feature_right/',
              'lib/other/',
              true,
              'entry.{package.name}',
              <int>[],
            ),
            (
              'feature_{package.name}/',
              'lib/feature_dart/',
              'lib/other/',
              true,
              'entry.{package.name}',
              [2],
            ),
            (
              'feature_{package.name}/',
              'lib/feature_right/',
              'lib/other/',
              true,
              '{package.name}.dart',
              [2],
            ),
          ]) {
        if (folded && await Link('${root.path}/lib/feature_right').exists()) {
          await Link('${root.path}/lib/feature_right').delete();
          await Link('${root.path}/lib/feature_Right').create('../outside');
        }
        policy['structure'] = {
          'routes': {
            'area': {
              'template': template,
              'match': 'subtree',
              'coordinates': <String, Object?>{},
              'shapes': {
                'none': {
                  'required': <String>[],
                  'optional': <String>[],
                  'absent': <String>[],
                },
              },
            },
          },
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['./'],
              'scope': ['./'],
              'exclude': <String>[],
              'source_roots': ['lib/'],
              'membership': {
                'placements': [
                  {
                    'root': './',
                    'rows': [
                      {
                        'owner': 'a',
                        'route': 'area',
                        'source_root': 'lib/',
                        'shape': 'none',
                        'special_template': ?special,
                        'coordinates': <String, String>{},
                      },
                    ],
                  },
                ],
              },
            },
          },
          'forbidden_paths': [
            for (final predicate in [
              {'exact': '${possible}file.dart'},
              {'exact': '${impossible}file.dart'},
              {'prefix': possible},
              {'prefix': impossible},
            ])
              {
                'profile': 'workspace',
                if (folded) 'comparison': 'unicode_lowercase',
                'select': [
                  {'kind': 'source', 'route': 'area', 'path': predicate},
                ],
              },
          ],
        };
        await policyFile.writeAsString(jsonEncode(policy));
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
        ).check(RepositorySelection(root.path));
        expect(report.diagnostics, isEmpty);
        expect(_forbiddenRuleRows(report.payload['violations']), isEmpty);
        expect(_forbiddenRuleRows(report.payload['unknowns']), [
          for (final row in expected)
            ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/$row'),
        ], reason: template);
      }
    },
  );

  for (final secondRootAvailable in [false, true]) {
    test(
      'explicit source roots qualify names despite competing roots: ${secondRootAvailable ? 'two qualify' : 'one qualifies'}',
      () async {
        final (root, policyFile, policy) = await _boundedPathFixture();
        final input = secondRootAvailable
            ? 'outer/nested/pending/input.dart'
            : 'outer/nested/input.dart';
        await File('${root.path}/$input').create(recursive: true);
        await File('${root.path}/outer/pubspec.yaml')
            .writeAsString('name: outer\n');
        if (secondRootAvailable) {
          await File('${root.path}/outer/nested/pubspec.yaml')
              .writeAsString('name: nested\n');
        }
        final bindings = [
          'outer/',
          'outer/nested/',
          if (secondRootAvailable) 'outer/nested/pending/',
        ];
        policy['projects'] = [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ];
        policy['scope'] = ['bad/', 'outer/'];
        policy['external_dependencies'] = {
          'packages': [
            for (final binding in bindings) {'project': 'app', 'root': binding},
          ],
        };
        policy['structure'] = {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': bindings,
              'scope': ['outer/'],
              'exclude': <Object?>[],
              'source_roots': ['./'],
              'membership': <String, Object?>{},
            },
          },
          'forbidden_paths': [
            {
              'select': [
                {
                  'kind': 'source',
                  'path': {'exact': 'bad/blocked.dart'},
                },
              ],
            },
            for (final name in ['outer', 'other'])
              {
                'profile': 'workspace',
                'select': [
                  {
                    'kind': 'source',
                    'root': 'outer/',
                    'package_name': name,
                    'path': {'exact': input},
                  },
                ],
              },
          ],
        };
        await policyFile.writeAsString(jsonEncode(policy));
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
        ).check(RepositorySelection(root.path));
        expect(report.diagnostics, isEmpty);
        expect(report.status, 'incomplete');
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
              .map(
                (row) => (
                  row['rule_pointer'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/forbidden_paths/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['rule_pointer'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            if (!secondRootAvailable)
              (
                'STRUCTURE_UNAVAILABLE',
                '/structure/forbidden_paths/1',
                input,
                'app',
                null,
              ),
          ],
        );
      },
    );
  }

  test('cancelled path coverage retains completed child domains', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-cancelled-paths-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/123').create();
    for (final path in [
      'a/lib/blocked.dart',
      'b/plain.dart',
      'c/lib/blocked.dart',
    ]) {
      await File('${root.path}/$path').create(recursive: true);
    }
    for (final package in ['a', 'c']) {
      await File('${root.path}/$package/pubspec.yaml')
          .writeAsString('name: $package\n');
    }
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['./'],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': <Object?>[],
              'scope': ['./'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
          'forbidden_paths': [
            for (final (kind, path, comparison) in [
              ('source', 'a/lib/blocked.dart', null),
              ('source', 'a/lib/missing.dart', null),
              ('source', 'c/lib/blocked.dart', null),
              ('main', 'a/pubspec.yaml', null),
              ('main', 'a/lib/pubspec.yaml', null),
              ('main', 'c/pubspec.yaml', null),
              ('source', '123/456.dart', 'unicode_lowercase'),
              ('source', 'c/lib/blocked.dart', 'unicode_lowercase'),
            ])
              {
                'comparison': ?comparison,
                'select': [
                  {
                    'kind': kind,
                    'path': {'exact': path},
                  },
                ],
              },
          ],
        },
      }),
    );
    final cancellation = Completer<void>();
    final visits = <String>[];
    var replay = false;
    final report = await runZoned(
      () =>
          Inspection(cancelled: cancellation.future)
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeObservationCanonical: (String path) {
          if (replay) return;
          visits.add(path);
          if (path == p.join(root.path, 'b')) cancellation.complete();
        },
        #archwayBeforeInputRecheck: () => replay = true,
      },
    );
    expect(cancellation.isCompleted, isTrue);
    expect(visits, isNot(contains(p.join(root.path, 'c'))));
    expect(report.diagnostics, isEmpty);
    expect(report.status, 'incomplete');
    expect(jsonObject(report.payload['observed'])['files'], 1);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], isTrue);
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        ('/structure/forbidden_paths/0', 'a/lib/blocked.dart', null, null),
        ('/structure/forbidden_paths/3', 'a/pubspec.yaml', 'app', null),
      ],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where(
            (row) =>
                (row['rule_pointer'] as String?)?.startsWith(
                  '/structure/forbidden_paths/',
                ) ??
                false,
          )
          .map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/2',
          './',
          null,
          null,
        ),
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/5',
          './',
          'app',
          null,
        ),
        (
          'STRUCTURE_UNAVAILABLE',
          '/structure/forbidden_paths/7',
          './',
          null,
          null,
        ),
      ],
    );
  });

  test('source gaps exclude suffixes no recognized source can have', () async {
    final (root, policyFile, policy) = await _boundedPathFixture();
    await Link('${root.path}/src').create('outside');
    (policy['structure'] as Map)['forbidden_paths'] = [
      for (final suffix in ['.yaml', '.dart', '.g.dart', 'art', '.dart.yaml'])
        {
          'select': [
            {
              'kind': 'source',
              'path': {'prefix': 'src/', 'suffix': suffix},
            },
          ],
        },
    ];
    await policyFile.writeAsString(jsonEncode(policy));
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.diagnostics, isEmpty);
    expect(report.status, 'incomplete');
    expect(_forbiddenRuleRows(report.payload['unknowns']), [
      for (final row in [1, 2, 3])
        ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/$row'),
    ]);
    expect(_forbiddenRuleRows(report.payload['violations']), isEmpty);
  });

  test('missing MAIN leaves only present profiled sources unknown', () async {
    final (root, policyFile, policy) = await _boundedPathFixture();
    final lib = await Directory('${root.path}/lib').create();
    policy['scope'] = ['lib/'];
    policy['projects'] = [
      {
        'id': 'app',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
    ];
    policy['external_dependencies'] = {
      'packages': [
        {'project': 'app', 'root': './'},
      ],
    };
    policy['structure'] = {
      'discovery': {
        'workspace': {
          'project': 'app',
          'bindings': ['./'],
          'scope': ['./'],
          'exclude': <Object?>[],
          'source_roots': ['lib/'],
          'membership': <String, Object?>{},
        },
      },
      'forbidden_paths': [
        {
          'profile': 'workspace',
          'select': [
            {
              'kind': 'source',
              'root': './',
              'package_name': 'sample',
              'path': {'exact': 'lib/blocked.dart'},
            },
          ],
        },
      ],
    };
    await policyFile.writeAsString(jsonEncode(policy));
    final inspection = Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    );
    for (final present in [false, true]) {
      if (present) await File('${lib.path}/blocked.dart').create();
      final report = await inspection.check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(report.status, 'incomplete');
      expect(jsonObject(report.payload['observed'])['files'], present ? 1 : 0);
      expect(
        jsonObjects(report.payload['violations'])
            .map((row) => (row['code'], row['path'], row['rule_pointer'])),
        contains((
          'STRUCTURE_PACKAGE_MISSING',
          './',
          '/structure/discovery/workspace',
        )),
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .map((row) => (row['code'], row['path'], row['rule_pointer'])),
        contains((
          'STRUCTURE_UNAVAILABLE',
          'pubspec.yaml',
          '/structure/discovery/workspace',
        )),
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where(
              (row) => row['rule_pointer'] == '/structure/forbidden_paths/0',
            )
            .map((row) => (row['code'], row['path'], row['project_id'])),
        [if (present) ('STRUCTURE_UNAVAILABLE', 'lib/blocked.dart', 'app')],
      );
    }
  });

  test('profiled path bans intersect C and membership scope', () async {
    final (root, policyFile, boundedPolicy) = await _boundedPathFixture();
    await Link('${root.path}/src').create('outside');
    _narrowSourceScope(boundedPolicy);
    await File('${root.path}/pubspec.yaml').writeAsString('name: domain');
    boundedPolicy['projects'] = [
      {
        'id': 'app',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
    ];
    boundedPolicy['external_dependencies'] = {
      'packages': [
        {'project': 'app', 'root': './'},
      ],
    };
    final structure = boundedPolicy['structure'] as Map;
    final membership = <String, Object?>{};
    structure['discovery'] = {
      'workspace': {
        'project': 'app',
        'bindings': ['./'],
        'scope': ['./'],
        'exclude': <Object?>[],
        'source_roots': ['src/'],
        'membership': membership,
      },
    };
    (structure['forbidden_paths'] as List).addAll([
      {
        'profile': 'workspace',
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'src/a.dart'},
          },
        ],
      },
      {
        'profile': 'workspace',
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'src/b.dart'},
          },
        ],
      },
    ]);
    for (final selection in ['full', 'selected', 'aligned', 'endpoint']) {
      if (selection != 'full') {
        membership['scope'] = [selection == 'endpoint' ? 'src' : 'src/a.dart'];
      }
      membership.remove('exclude');
      if (selection == 'aligned') membership['exclude'] = ['src/a.dart'];
      await policyFile.writeAsString(jsonEncode(boundedPolicy));
      final profiled = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(profiled.diagnostics, isEmpty);
      expect(
        jsonObjects(profiled.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/3',
            'src/a.dart',
            null,
            null,
          ),
          if (!['aligned', 'endpoint'].contains(selection))
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/5',
              'src/a.dart',
              'app',
              null,
            ),
        },
        reason: selection,
      );
      expect(
        jsonObjects(profiled.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
      );
      expect(jsonObject(profiled.payload['observed'])['files'], 1);
    }
  });

  test('folded path bans use original owners of refused paths', () async {
    final (root, policyFile, boundedPolicy) = await _boundedPathFixture();
    await Link('${root.path}/src').create('outside');
    _narrowSourceScope(boundedPolicy);
    final structure = boundedPolicy['structure'] as Map;
    boundedPolicy['nodes'] = [
      (boundedPolicy['nodes'] as List).first,
      {
        'id': 'b',
        'responsibility': 'B',
        'owns': ['SRC/'],
        'public': <Object?>[],
        'allows': <Object?>[],
      },
    ];
    final ownerRules = structure['forbidden_paths'] as List;
    ownerRules.addAll([
      {
        'select': [
          {
            'kind': 'source',
            'owner': 'b',
            'path': {'exact': 'src/a.dart'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'owner': 'a',
            'path': {'exact': 'src/a.dart'},
          },
        ],
      },
    ]);
    await policyFile.writeAsString(jsonEncode(boundedPolicy));
    final owned = await Inspection().check(RepositorySelection(root.path));
    expect(owned.diagnostics, isEmpty);
    expect(
      jsonObjects(owned.payload['unknowns'])
          .where(
            (row) =>
                (row['rule_pointer'] as String?)?.startsWith(
                  '/structure/forbidden_paths/',
                ) ??
                false,
          )
          .map(
            (row) => (
              row['code'],
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          )
          .toSet(),
      {
        for (final row in [3, 6])
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/$row',
            'src/a.dart',
            null,
            null,
          ),
      },
    );
    await Link('${root.path}/src').delete();
    await Link('${root.path}/SRC').create('outside');
    boundedPolicy['exclude'] = ['src/a.dart'];
    ownerRules.addAll([
      for (final owner in ['b', 'a'])
        {
          'comparison': 'unicode_lowercase',
          'select': [
            {
              'kind': 'source',
              'owner': owner,
              'path': {'exact': 'src/a.dart'},
            },
          ],
        },
    ]);
    final foldedReports = <Report>[];
    for (final selected in ['SRC/', 'SRC/a.dart']) {
      boundedPolicy['scope'] = ['bad/', selected];
      await policyFile.writeAsString(jsonEncode(boundedPolicy));
      final foldedOwner = await Inspection().check(
        RepositorySelection(root.path),
      );
      expect(foldedOwner.diagnostics, isEmpty);
      expect(
        jsonObjects(foldedOwner.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          (
            'STRUCTURE_UNAVAILABLE',
            '/structure/forbidden_paths/7',
            selected,
            null,
            null,
          ),
        },
      );
      foldedReports.add(foldedOwner);
    }
    for (final report in [owned, ...foldedReports]) {
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
      );
      expect(jsonObject(report.payload['observed'])['files'], 1);
    }
  });

  test('path bans respect source exclusions and preserve MAINs', () async {
    final (root, policyFile, boundedPolicy) = await _boundedPathFixture();
    final structure = boundedPolicy['structure'] as Map;
    await File('${root.path}/pubspec.yaml').writeAsString('name: domain');
    await Directory('${root.path}/src').create();
    await File('${root.path}/src/a.dart').create();
    await File('${root.path}/src/live.dart').create();
    await Link('${root.path}/src/hidden').create('../outside');
    boundedPolicy['scope'] = ['bad/', 'src/'];
    boundedPolicy['exclude'] = ['src/a.dart', 'src/hidden/', 'pubspec.yaml'];
    boundedPolicy['projects'] = [
      {
        'id': 'app',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
    ];
    boundedPolicy['external_dependencies'] = {
      'packages': [
        {'project': 'app', 'root': './'},
      ],
    };
    structure['discovery'] = {
      'workspace': {
        'project': 'app',
        'bindings': ['./'],
        'scope': ['./'],
        'exclude': <Object?>[],
        'source_roots': ['src/'],
        'membership': <String, Object?>{},
      },
    };
    structure['forbidden_paths'] = <Object?>[
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'bad/blocked.dart'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'src/a.dart'},
          },
        ],
      },
      {
        'profile': 'workspace',
        'select': [
          {
            'kind': 'source',
            'path': {'prefix': 'src/hidden/'},
          },
        ],
      },
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'src/uncertain/a.dart'},
          },
        ],
      },
      {
        'select': [
          {
            'path': {'exact': 'pubspec.yaml'},
          },
        ],
      },
    ];
    for (final state in [
      'complete',
      'child-gap',
      'ancestor-gap',
      'exact-exclude',
      'membership-exact',
      'membership-prefix',
    ]) {
      if (state == 'child-gap') {
        await Link('${root.path}/src/uncertain').create('../outside');
      }
      if (state == 'ancestor-gap') {
        await Directory('${root.path}/src').delete(recursive: true);
        await Link('${root.path}/src').create('outside');
      }
      if (state == 'exact-exclude') boundedPolicy['exclude'] = ['src'];
      final membershipExcluded = state.startsWith('membership-');
      if (membershipExcluded) {
        boundedPolicy['exclude'] = ['pubspec.yaml'];
        ((structure['discovery'] as Map)['workspace'] as Map)['membership'] = {
          'exclude': [
            state == 'membership-exact' ? 'src/a.dart' : 'src/hidden/',
          ],
        };
        final rules = structure['forbidden_paths'] as List;
        for (final index in [1, 3]) {
          rules[index] = <String, Object?>{
            ...jsonObject(rules[index]),
            'profile': 'workspace',
          };
        }
      }
      await policyFile.writeAsString(jsonEncode(boundedPolicy));
      final excluded = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(excluded.diagnostics, isEmpty);
      expect(
        jsonObjects(excluded.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          if (['exact-exclude', 'membership-prefix'].contains(state))
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/1',
              'src/',
              membershipExcluded ? 'app' : null,
              null,
            ),
          if (['exact-exclude', 'membership-exact'].contains(state))
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/2',
              'src/',
              'app',
              null,
            ),
          if (state != 'complete')
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/3',
              ['ancestor-gap', 'exact-exclude'].contains(state) ||
                      membershipExcluded
                  ? 'src/'
                  : 'src/uncertain/',
              membershipExcluded ? 'app' : null,
              null,
            ),
        },
        reason: 'ordinary exclusions, state=$state',
      );
      expect(
        jsonObjects(excluded.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          ('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null),
          ('/structure/forbidden_paths/4', 'pubspec.yaml', 'app', null),
        ],
      );
      expect(
        jsonObject(excluded.payload['observed'])['files'],
        ['ancestor-gap', 'exact-exclude'].contains(state) || membershipExcluded
            ? 1
            : 2,
      );
    }
  });

  test('unread sources use qualified names from selected roots', () async {
    final (root, policyFile, boundedPolicy) = await _boundedPathFixture();
    final structure = boundedPolicy['structure'] as Map;
    boundedPolicy['projects'] = [
      {
        'id': 'app',
        'adapter': 'dart',
        'package_roots': ['./'],
      },
    ];
    boundedPolicy['external_dependencies'] = {
      'packages': [
        {'project': 'app', 'root': './'},
      ],
    };
    // The available original root supplies native name truth even when a
    // selected descendant cannot be traversed. A mismatched name is false.
    await File('${root.path}/lib/visible.dart').create(recursive: true);
    await Link('${root.path}/lib/hidden').create('../outside');
    boundedPolicy['scope'] = ['bad/', 'lib/'];
    boundedPolicy['exclude'] = <Object?>[];
    (((boundedPolicy['nodes'] as List).first as Map)['owns'] as List).add(
      'lib/',
    );
    structure['discovery'] = {
      'workspace': {
        'project': 'app',
        'bindings': ['./'],
        'scope': ['./'],
        'exclude': <Object?>[],
        'source_roots': ['lib/'],
        'membership': <String, Object?>{},
      },
    };
    structure['forbidden_paths'] = [
      {
        'select': [
          {
            'kind': 'source',
            'path': {'exact': 'bad/blocked.dart'},
          },
        ],
      },
      for (final name in ['actual', 'other'])
        {
          'profile': 'workspace',
          'select': [
            {
              'kind': 'source',
              'root': './',
              'package_name': name,
              'path': {'prefix': 'lib/hidden/'},
            },
          ],
        },
    ];
    for (final (document, refusedRoot) in [
      ('name: actual\n', false),
      ('[invalid, MAIN]', false),
      ('name: actual\n', true),
    ]) {
      if (refusedRoot) {
        await Directory('${root.path}/lib').delete(recursive: true);
        await Link('${root.path}/lib').create('outside');
      }
      await File('${root.path}/pubspec.yaml').writeAsString(document);
      await policyFile.writeAsString(jsonEncode(boundedPolicy));
      final namedGap = await Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path));
      expect(namedGap.diagnostics, isEmpty);
      expect(
        jsonObjects(namedGap.payload['unknowns'])
            .where(
              (row) =>
                  (row['rule_pointer'] as String?)?.startsWith(
                    '/structure/forbidden_paths/',
                  ) ??
                  false,
            )
            .map(
              (row) => (
                row['code'],
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          if (document.startsWith('name:'))
            (
              'STRUCTURE_UNAVAILABLE',
              '/structure/forbidden_paths/1',
              refusedRoot ? 'lib/' : 'lib/hidden/',
              'app',
              null,
            ),
        },
        reason: document,
      );
      expect(
        jsonObjects(namedGap.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [('/structure/forbidden_paths/0', 'bad/blocked.dart', null, null)],
      );
      expect(
        jsonObjects(namedGap.payload['unknowns']).any(
          (row) =>
              row['code'] == 'STRUCTURE_UNAVAILABLE' &&
              !(row['rule_pointer'] as String).startsWith(
                '/structure/forbidden_paths/',
              ),
        ),
        isTrue,
      );
      expect(
        jsonObject(namedGap.payload['observed'])['files'],
        refusedRoot ? 1 : 2,
      );
      expect(
        jsonObject(namedGap.payload['input_identity'])['rechecked'],
        isTrue,
      );
    }
  });

  test('retired path bans include actual unowned source and selected or discovered MAIN', () async {
    final root = await _retiredPathFixture();
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(root.path));
    expect(report.diagnostics, isEmpty);
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          )
          .toSet(),
      {
        ('/structure/forbidden_paths/0', 'retired/free.dart', null, null),
        (
          '/structure/forbidden_paths/2',
          'retired/discovered/pubspec.yaml',
          'app',
          null,
        ),
        for (final index in [0, 1])
          for (final name in ['selected', 'discovered'])
            (
              '/structure/forbidden_paths/$index',
              'retired/$name/pubspec.yaml',
              'app',
              null,
            ),
      },
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map((row) => row['rule_pointer'])
          .toSet(),
      containsAll([
        '/structure/forbidden_paths/0',
        '/structure/forbidden_paths/1',
      ]),
    );
    expect(report.status, 'incomplete');
    expect(jsonObject(report.payload['observed'])['files'], 3);
  });

  test('conflicted retired MAINs do not erase independent source violations', () async {
    final root = await _retiredPathFixture();
    // A second actual project read observes new MAIN kinds after the first
    // retained their bytes. Old invalid/nonmatching names are no longer facts.
    final policyFile = File('${root.path}/architecture.yaml');
    final conflictedPolicy = jsonObject(
      jsonDecode(await policyFile.readAsString()),
    );
    (conflictedPolicy['projects'] as List).add({
      'id': 'z',
      'adapter': 'dart',
      'package_roots': ['./'],
    });
    ((conflictedPolicy['external_dependencies'] as Map)['packages'] as List)
        .addAll([
          {
            'project': 'z',
            'root': 'retired/selected/',
            'dependencies': {'allow': <Object?>[]},
          },
          {
            'project': 'z',
            'root': 'retired/discovered/',
            'dependencies': {'allow': <Object?>[]},
          },
        ]);
    final structure = conflictedPolicy['structure'] as Map;
    ((structure['discovery'] as Map)['workspace'] as Map)['membership'] =
        <String, Object?>{};
    final bans = structure['forbidden_paths'] as List;
    (((bans[2] as Map)['select'] as List).single as Map)['package_name'] =
        'different';
    bans.add({
      'profile': 'workspace',
      'select': [
        {
          'kind': 'source',
          'package_name': 'any_name',
          'path': {'prefix': 'retired/'},
        },
      ],
    });
    final source = File('${root.path}/retired/selected/lib/a.dart');
    await source.create(recursive: true);
    await source.writeAsString('class A {}');
    await policyFile.writeAsString(jsonEncode(conflictedPolicy));
    final conflicted = await runZoned(
      () => Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
      ).check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeProjectInspection: (String project) {
          if (project != 'z') return;
          for (final name in ['selected', 'discovered']) {
            final main = File('${root.path}/retired/$name/pubspec.yaml');
            main.deleteSync();
            Directory(main.path).createSync();
          }
        },
      },
    );
    expect(conflicted.diagnostics, isEmpty);
    expect(
      jsonObjects(conflicted.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      containsAll([
        (
          '/structure/forbidden_paths/2',
          'retired/discovered/pubspec.yaml',
          'app',
          null,
        ),
        (
          '/structure/forbidden_paths/3',
          'retired/selected/lib/a.dart',
          'app',
          null,
        ),
      ]),
    );
    expect(
      jsonObjects(conflicted.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map((row) => (row['rule_pointer'], row['path']))
          .toSet(),
      {
        ('/structure/forbidden_paths/0', 'retired/free.dart'),
        ('/structure/forbidden_paths/0', 'retired/selected/lib/a.dart'),
      },
    );
    expect(
      jsonObjects(
        jsonObject(conflicted.payload['input_identity'])['changed_inputs'],
      ).map((row) => row['path']),
      containsAll([
        'retired/selected/pubspec.yaml',
        'retired/discovered/pubspec.yaml',
      ]),
    );
    expect(conflicted.status, 'incomplete');
  });

  test('declaration path targets select forbidden MAINs before SDK admission', () async {
    // A declaration path target selects its MAIN before SDK admission, without
    // discovery or a native declaration rule on the registered target binding.
    final targetTemporary = await Directory.systemTemp.createTemp(
      'archway-target-main-',
    );
    final targetRoot = Directory(await targetTemporary.resolveSymbolicLinks());
    addTearDown(() => targetRoot.delete(recursive: true));
    for (final path in ['selected/lib/a.dart', 'retired/target/lib/core.api']) {
      await File('${targetRoot.path}/$path').create(recursive: true);
    }
    await File('${targetRoot.path}/selected/pubspec.yaml').writeAsString(
      'name: selected\ndependencies: {core: {path: ../retired/target}}\n',
    );
    await File('${targetRoot.path}/retired/target/pubspec.yaml')
        .writeAsString('name: core\n');
    await File('${targetRoot.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 1,
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['selected/lib/'],
        'exclude': <Object?>[],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['selected/lib/'],
            'public': <Object?>[],
            'allows': <Object?>[],
          },
        ],
        'external_dependencies': {
          'packages': [
            {
              'project': 'app',
              'root': 'selected/',
              'owner': 'a',
              'dependencies': {
                'constraints': {
                  'core': {
                    'source': 'path',
                    'roots': [
                      {'project': 'app', 'root': 'retired/target/'},
                    ],
                    'entrypoint': 'lib/core.api',
                  },
                },
              },
            },
            {'project': 'app', 'root': 'retired/target/', 'owner': 'a'},
          ],
        },
        'structure': {
          'forbidden_paths': [
            {
              'select': [
                {
                  'kind': 'main',
                  'path': {'prefix': 'retired/'},
                },
              ],
            },
          ],
        },
      }),
    );
    final targetSelected = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(targetRoot.path));
    expect(targetSelected.diagnostics, isEmpty);
    expect(
      jsonObjects(targetSelected.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
          .map(
            (row) => (
              row['rule_pointer'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        (
          '/structure/forbidden_paths/0',
          'retired/target/pubspec.yaml',
          'app',
          null,
        ),
      ],
    );
    expect(jsonObject(targetSelected.payload['observed'])['files'], 1);
    expect(
      jsonObject(targetSelected.payload['input_identity'])['rechecked'],
      isTrue,
    );
  });

  // Ordinary context and later package resolution select actual MAINs even
  // with no declaration/discovery configuration. Other metadata is not MAIN.
  for (final scenario in ['ordinary', 'malformed', 'extraction']) {
    test('native $scenario MAIN reads contribute forbidden paths', () async {
      final ordinary = await dartFixture(
        main: scenario == 'extraction'
            ? "import 'package:dep/api.dart';\nclass Main extends Api {}"
            : 'class Main {}',
      );
      final ordinaryManifest = File('${ordinary.path}/pubspec.yaml');
      if (scenario == 'malformed') {
        await ordinaryManifest.writeAsString('[not, a, mapping]');
      }
      await File('${ordinary.path}/pubspec_overrides.yaml')
          .writeAsString('dependency_overrides: {}');
      if (scenario == 'extraction') {
        await ordinaryManifest.writeAsString(
          'name: fixture\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\ndependencies:\n  dep:\n    path: dependency\n',
        );
        await Directory('${ordinary.path}/dependency/lib')
            .create(recursive: true);
        await File(
          '${ordinary.path}/dependency/pubspec.yaml',
        ).writeAsString('name: dep\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n');
        await File('${ordinary.path}/dependency/lib/api.dart')
            .writeAsString('class Api {}');
        await File('${ordinary.path}/pubspec.lock').writeAsString(
          'packages:\n  dep:\n    dependency: direct main\n    description:\n      path: dependency\n      relative: true\n    source: path\n    version: "0.0.0"\n',
        );
        final config = File('${ordinary.path}/.dart_tool/package_config.json');
        final mapping = jsonObject(jsonDecode(await config.readAsString()));
        (mapping['packages'] as List).add({
          'name': 'dep',
          'rootUri': '../dependency/',
          'packageUri': 'lib/',
          'languageVersion': '3.13',
        });
        await config.writeAsString(jsonEncode(mapping));
      }
      await File('${ordinary.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': ['lib/'],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'a',
              'responsibility': 'A',
              'owns': ['./'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'structure': {
            'forbidden_paths': [
              {
                'select': [
                  {'kind': 'main'},
                ],
              },
            ],
          },
        }),
      );
      final selected = await Inspection().check(
        RepositorySelection(ordinary.path),
      );
      expect(selected.diagnostics, isEmpty);
      expect(
        jsonObjects(selected.payload['violations'])
            .where((row) => row['code'] == 'STRUCTURE_PATH_FORBIDDEN')
            .map(
              (row) => (
                row['rule_pointer'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            )
            .toSet(),
        {
          ('/structure/forbidden_paths/0', 'pubspec.yaml', 'app', null),
          if (scenario == 'extraction')
            (
              '/structure/forbidden_paths/0',
              'dependency/pubspec.yaml',
              'app',
              null,
            ),
        },
        reason: scenario,
      );
      expect(jsonObject(selected.payload['observed'])['files'], 2);
      expect(
        jsonObject(selected.payload['input_identity'])['rechecked'],
        isTrue,
      );
      expect(
        selected.status,
        scenario == 'malformed' ? 'incomplete' : 'negative',
        reason: scenario,
      );
    });
  }
}

Future<(Directory, File, Map<String, Object?>)> _boundedPathFixture() async {
  final temporary = await Directory.systemTemp.createTemp(
    'archway-path-domain-',
  );
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/bad/blocked.dart').create(recursive: true);
  await Directory('${root.path}/outside').create();
  final boundedPolicy = jsonObject(jsonDecode(_boundedPathPolicy));
  final policyFile = File('${root.path}/architecture.yaml');
  return (root, policyFile, boundedPolicy);
}

void _narrowSourceScope(Map<String, Object?> policy) {
  policy['scope'] = ['bad/', 'src/a.dart'];
  // The adjacent filename must stay outside the new exact source scope.
  ((policy['structure'] as Map)['forbidden_paths'] as List).add({
    'select': [
      {
        'kind': 'source',
        'path': {'exact': 'src/b.dart'},
      },
    ],
  });
}

Future<Directory> _retiredPathFixture() async {
  final temporary = await Directory.systemTemp.createTemp('archway-retired-');
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  for (final path in [
    'retired/free.dart',
    'replacement/free.dart',
    'retired_extra/free.dart',
    'retired/selected/pubspec.yaml',
    'retired/discovered/pubspec.yaml',
    'replacement/pubspec.yaml',
    'retired_extra/pubspec.yaml',
  ]) {
    await File('${root.path}/$path').create(recursive: true);
    await File('${root.path}/$path').writeAsString(
      path.endsWith('.yaml') ? '[invalid, MAIN]' : 'class Free {}',
    );
  }
  await File('${root.path}/retired/discovered/pubspec.yaml')
      .writeAsString('name: actual_name');
  await Directory('${root.path}/outside').create();
  await Link('${root.path}/retired/hidden').create('../outside');
  await File('${root.path}/architecture.yaml')
      .writeAsString(jsonEncode(_retiredPathPolicy));
  return root;
}

const _boundedPathPolicy = '''
{
  "version": 1,
  "projects": [],
  "scope": ["bad/", "src/"],
  "exclude": [],
  "nodes": [
    {
      "id": "a", "responsibility": "A", "owns": ["bad/", "src/"],
      "public": [], "allows": []
    }
  ],
  "structure": {
    "forbidden_paths": [
      {"select": [{"kind": "source", "path": {"exact": "bad/blocked.dart"}}]},
      {
        "comparison": "unicode_lowercase",
        "select": [{"kind": "source", "path": {"exact": "SRC/a.dart"}}],
        "exempt": ["src/A.dart"]
      },
      {
        "select": [
          {"kind": "source", "path": {"exact": "src/a.dart", "filename_prefix": "other_"}}
        ]
      },
      {
        "select": [
          {"kind": "source", "path": {"exact": "src/exempt.dart"}},
          {"kind": "source", "path": {"exact": "src/a.dart"}}
        ],
        "exempt": ["src/exempt.dart"]
      }
    ]
  }
}
''';

const _retiredPathPolicy = {
  'version': 1,
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': ['retired/', 'replacement/', 'retired_extra/'],
  'exclude': <Object?>[],
  'nodes': <Object?>[],
  'external_dependencies': {
    'packages': [
      {'project': 'app', 'root': 'retired/selected/'},
    ],
  },
  'structure': {
    'discovery': {
      'workspace': {
        'project': 'app',
        'bindings': ['retired/selected/'],
        'scope': ['retired/', 'replacement/', 'retired_extra/'],
        'exclude': <Object?>[],
        'source_roots': ['lib/'],
      },
    },
    'forbidden_paths': [
      {
        'select': [
          {
            'path': {'prefix': 'retired/'},
          },
        ],
      },
      {
        'profile': 'workspace',
        'select': [
          {
            'kind': 'main',
            'path': {'prefix': 'retired/'},
          },
        ],
      },
      {
        'profile': 'workspace',
        'select': [
          {
            'kind': 'main',
            'package_name': 'actual_name',
            'path': {'prefix': 'retired/'},
          },
        ],
      },
    ],
  },
};

void _testPrunedPathCoverage() {
  test('cancelled path coverage retains reached cuts and replays their parent kind', () async {
    for (final replaceDirectory in [false, true]) {
      final root = await _prunedPathFixture();
      final report = await _inspectPrunedPaths(
        root,
        replaceDirectory: replaceDirectory,
      );
      expect(report.diagnostics, isEmpty);
      expect(report.status, 'incomplete');
      expect(_forbiddenRuleRows(report.payload['violations']), [
        ('STRUCTURE_PATH_FORBIDDEN', '/structure/forbidden_paths/0'),
        ('STRUCTURE_PATH_FORBIDDEN', '/structure/forbidden_paths/1'),
      ]);
      expect(_forbiddenRuleRows(report.payload['unknowns']), [
        ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/4'),
        ('STRUCTURE_UNAVAILABLE', '/structure/forbidden_paths/5'),
      ]);
      final inputs = jsonObject(report.payload['input_identity']);
      expect(inputs['rechecked'], isTrue);
      expect(jsonObjects(inputs['changed_inputs']).map((row) => row['path']), [
        if (replaceDirectory) 'a',
      ]);
    }
  });
}

Future<Report> _inspectPrunedPaths(
  Directory root, {
  required bool replaceDirectory,
}) async {
  final cancellation = Completer<void>();
  final cut = p.join(root.path, 'a', 'skip.dart');
  final report = await runZoned(
    () => Inspection(
      cancelled: cancellation.future,
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
    ).check(RepositorySelection(root.path)),
    zoneValues: {
      #archwayBeforeObservationCanonical: (String path) {
        if (path == p.join(root.path, 'a', 'stop') &&
            !cancellation.isCompleted) {
          cancellation.complete();
        }
      },
      #archwayBeforeInputRecheck: () {
        if (!replaceDirectory) return;
        Directory(cut).deleteSync(recursive: true);
        File(cut).writeAsStringSync('class Replacement {}');
      },
    },
  );
  expect(cancellation.isCompleted, isTrue);
  return report;
}

Iterable<(Object?, Object?)> _forbiddenRuleRows(Object? rows) =>
    jsonObjects(rows)
        .where(
          (row) =>
              (row['rule_pointer'] as String?)?.startsWith(
                '/structure/forbidden_paths/',
              ) ??
              false,
        )
        .map((row) => (row['code'], row['rule_pointer']));

Future<Directory> _prunedPathFixture() async {
  final temporary = await Directory.systemTemp.createTemp(
    'archway-pruned-paths-',
  );
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  for (final (parent, package) in [
    ('a', 'known'),
    ('a', 'skip.dart'),
    ('c', 'skip.dart'),
  ]) {
    await _writePrunedPathPackage(p.join(root.path, parent, package));
  }
  await Directory(p.join(root.path, 'a', 'stop')).create();
  await Directory(p.join(root.path, 'a', 'pubspec.yaml')).create();
  await File(p.join(root.path, 'architecture.yaml'))
      .writeAsString(_prunedPathPolicy);
  return root;
}

Future<void> _writePrunedPathPackage(String path) async {
  await Directory(p.join(path, 'lib')).create(recursive: true);
  await File(p.join(path, 'pubspec.yaml')).writeAsString('name: bounded');
  await File(p.join(path, 'forbidden.dart')).create();
}

const _prunedPathPolicy = '''
version: 1
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [./]
exclude: []
exclude_directory_basenames: [skip.dart]
nodes: []
structure:
  discovery:
    workspace:
      project: app
      bindings: []
      scope: [./]
      exclude: []
      exclude_directory_basenames: [skip.dart, pubspec.yaml]
      source_roots: [lib/]
  forbidden_paths:
    - select: [{kind: source, path: {exact: a/known/forbidden.dart}}]
    - select: [{kind: main, path: {exact: a/known/pubspec.yaml}}]
    - select: [{kind: source, path: {exact: a/skip.dart/forbidden.dart}}]
    - select: [{kind: main, path: {exact: a/skip.dart/pubspec.yaml}}]
    - select: [{kind: source, path: {exact: c/skip.dart/forbidden.dart}}]
    - select: [{kind: main, path: {exact: c/skip.dart/pubspec.yaml}}]
    - select: [{kind: source, path: {exact: a/skip.dart}}]
    - select: [{kind: main, path: {exact: a/pubspec.yaml}}]
''';
