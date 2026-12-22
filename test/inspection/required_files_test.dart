import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';

import '../support/json_values.dart';

// Keep the required-file cases with the fixture mutations that distinguish
// refused routes and incomplete evidence from absent or misowned files.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  _testPrunedSourceCoverage();

  test('attempted required metadata refusals retain each rule and independent exact proofs', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-required-metadata-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    final deniedPath = File.fromUri(root.uri.resolve('pkg/denied')).path;
    await Directory(deniedPath).create(recursive: true);
    await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: actual');
    await File('${root.path}/pkg/denied/TARGET')
        .writeAsString('ordinary bytes');
    await File('${root.path}/pkg/GOOD').writeAsString('ordinary bytes');
    await Directory('${root.path}/pkg/DIRECTORY').create();
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 4,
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
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'pkg/'},
          ],
        },
        'structure': {
          'required_files': [
            for (final path in [
              'denied/TARGET',
              'denied/TARGET',
              'ABSENT',
              'DIRECTORY',
              'GOOD',
            ])
              {'project': 'app', 'root': 'pkg/', 'path': path},
          ],
        },
      }),
    );
    final outside = Zone.current;
    final attempts = <String>[];
    final report = await IOOverrides.runZoned(
      () => Inspection(
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async =>
                throw ProcessException(command, arguments, 'Unavailable SDK'),
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path)),
      fseGetTypeSync: (path, followLinks) {
        if (path == deniedPath) {
          attempts.add(path);
          // Bounded refusal of the actual attempted component metadata call.
          throw FileSystemException(
            'private metadata exception',
            path,
            const OSError('denied', 13),
          );
        }
        return outside.run(
          () => FileSystemEntity.typeSync(path, followLinks: followLinks),
        );
      },
    );
    expect(report.diagnostics, isEmpty);
    final unknowns = jsonObjects(report.payload['unknowns'])
        .where(
          (row) =>
              (row['rule_pointer'] as String?)?.startsWith(
                '/structure/required_files/',
              ) ==
              true,
        )
        .toList();
    expect(
      unknowns.map(
        (row) => (
          row['code'],
          row['path'],
          row['project_id'],
          row['rule_pointer'],
          row['source_range'],
        ),
      ),
      [
        for (final index in [0, 1])
          (
            'STRUCTURE_UNAVAILABLE',
            'pkg/denied/TARGET',
            'app',
            '/structure/required_files/$index',
            null,
          ),
      ],
    );
    for (final row in unknowns) {
      expect(row['message'], contains('inspect kind'));
      expect(row['message'], contains('pkg/denied'));
      expect(row['message'], isNot(contains('pkg/denied/TARGET:')));
      expect(row['message'], contains('permission denied'));
      expect(row['message'], isNot(contains('private metadata')));
      expect(row['recovery_hints'], [
        allOf(
          contains('Restore access'),
          contains('stable physical route'),
          contains('run check'),
        ),
      ]);
    }
    expect(attempts, [
      deniedPath,
    ], reason: 'Shared exact target has one issuing attempt.');
    final findings = jsonObjects(report.payload['violations']).where(
      (row) =>
          (row['rule_pointer'] as String?)?.startsWith(
            '/structure/required_files/',
          ) ==
          true,
    );
    expect(
      findings.map((row) => (row['code'], row['path'], row['rule_pointer'])),
      [
        (
          'STRUCTURE_REQUIRED_MISSING',
          'pkg/ABSENT',
          '/structure/required_files/2',
        ),
        (
          'STRUCTURE_REQUIRED_KIND',
          'pkg/DIRECTORY',
          '/structure/required_files/3',
        ),
      ],
    );
    final identity = jsonObject(report.payload['input_identity']);
    expect(identity['rechecked'], true);
    expect(identity['changed_inputs'], isEmpty);
    expect(
      jsonObjects(identity['inputs']).where(
        (row) => jsonObject(row['location'])['path'] == 'pkg/denied/TARGET',
      ),
      isEmpty,
    );
    expect(
      jsonObjects(identity['inputs'])
          .where((row) => row['kind'] == 'resolution')
          .map((row) => (jsonObject(row['location'])['path'], row['presence'])),
      [('pkg/ABSENT', 'absent')],
    );
  });

  test('required exact files retain acquired refused routes through delivered cancellation', () async {
    for (final cancel in [false, true]) {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-required-refusal-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/pkg').create();
      await File('${root.path}/pkg/blocked')
          .writeAsString('regular extensionless prefix');
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: actual');
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 4,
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
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': 'pkg/'},
            ],
          },
          'structure': {
            'discovery': {
              'current': {
                'project': 'app',
                'bindings': ['pkg/'],
                'scope': ['pkg/'],
                'exclude': <Object?>[],
                'source_roots': ['blocked/child/'],
              },
            },
            'required_files': [
              {'project': 'app', 'root': 'pkg/', 'path': 'blocked/child'},
            ],
          },
        }),
      );
      final cancellation = Completer<void>();
      final report = await Inspection(
        cancelled: cancellation.future,
        startProcess:
            (
              command,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              if (cancel && !cancellation.isCompleted) {
                cancellation.complete();
                await Future<void>.delayed(Duration.zero);
              }
              throw ProcessException(command, arguments, 'Unavailable SDK');
            },
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      const pointer = '/structure/required_files/0';
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['rule_pointer'] == pointer)
            .map(
              (row) => (
                row['code'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [('STRUCTURE_REQUIRED_MISSING', 'pkg/blocked/child', 'app', null)],
        reason: 'cancel=$cancel',
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['rule_pointer'] == pointer),
        isEmpty,
        reason: 'cancel=$cancel',
      );
      expect(jsonObject(report.payload['input_identity'])['rechecked'], isTrue);
      expect(jsonObject(report.payload['observed'])['files'], 0);
      expect(
        jsonObjects(report.payload['tool_errors'])
            .any((row) => row['code'] == 'INSPECTION_CANCELLED'),
        cancel,
      );
    }
  });

  test(
    'required exact files assert kind owner and exact public independently',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-required-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/pkg/lib/directory').create(recursive: true);
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: exact');
      for (final name in [
        'ENTRY',
        'PRIVATE',
        'FOREIGN',
        'PRESENT',
        'blocked',
      ]) {
        await File('${root.path}/pkg/$name').writeAsString('ordinary bytes');
      }
      await File('${root.path}/pkg/lib/api.dart').writeAsString('class Api {}');
      await Link('${root.path}/pkg/LINK').create('ENTRY');
      final rows = <Map<String, Object?>>[
        {'path': 'ENTRY', 'owner': 'a', 'public': true},
        {'path': 'MISSING'},
        {'path': 'lib/directory'},
        {'path': 'LINK'},
        {'path': 'FOREIGN', 'owner': 'a'},
        {'path': 'PRIVATE', 'owner': 'a', 'public': true},
        {'path': 'PRESENT'},
        {'path': 'blocked/child'},
        {'path': 'MISSING'},
        {
          'path': 'lib/api.dart',
          'owner': 'a',
          'in_corpus': true,
          'public': true,
        },
      ];
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 4,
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
              'id': 'a',
              'responsibility': 'A',
              'owns': [
                'pkg/ENTRY',
                'pkg/PRIVATE',
                'pkg/PRIVATE.extra',
                'pkg/lib/',
              ],
              'public': ['pkg/ENTRY', 'pkg/PRIVATE.extra', 'pkg/lib/api.dart'],
              'allows': <Object?>[],
            },
            {
              'id': 'b',
              'responsibility': 'B',
              'owns': ['pkg/FOREIGN'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': 'pkg/'},
            ],
          },
          'structure': {
            'required_files': [
              for (final row in rows)
                {'project': 'app', 'root': 'pkg/', ...row},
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
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(
        jsonObjects(report.payload['violations'])
            .where(
              (row) => (row['code'] as String).startsWith('STRUCTURE_REQUIRED'),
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
          for (final (index, code, path) in [
            (1, 'MISSING', 'MISSING'),
            (2, 'KIND', 'lib/directory'),
            (3, 'KIND', 'LINK'),
            (4, 'OWNER', 'FOREIGN'),
            (5, 'PUBLIC', 'PRIVATE'),
            (7, 'MISSING', 'blocked/child'),
            (8, 'MISSING', 'MISSING'),
          ])
            (
              'STRUCTURE_REQUIRED_$code',
              '/structure/required_files/$index',
              'pkg/$path',
              'app',
              null,
            ),
        ]..sort((a, b) => a.$3.compareTo(b.$3)),
      );
      expect(jsonObject(report.payload['observed'])['files'], 1);
    },
  );

  test(
    'conditional exact facades consume only fixed current source membership',
    () async {
      for (final scenario in [
        'positive',
        'missing',
        'other-name',
        'empty',
        'unfinished',
        'scope-hidden',
        'probe-only',
      ]) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-facade-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        await Directory('${root.path}/pkg/src').create(recursive: true);
        await Directory('${root.path}/pkg/lib').create();
        await File('${root.path}/pkg/pubspec.yaml')
            .writeAsString('name: facade');
        if (!['empty', 'unfinished', 'probe-only'].contains(scenario)) {
          await File('${root.path}/pkg/src/a.dart').writeAsString('class A {}');
        }
        await File('${root.path}/pkg/src/b.dart').writeAsString('class B {}');
        if (['positive', 'scope-hidden', 'probe-only'].contains(scenario)) {
          await File('${root.path}/pkg/lib/facade.dart')
              .writeAsString('class Facade {}');
        }
        if (scenario == 'other-name') {
          await File('${root.path}/pkg/lib/another.dart')
              .writeAsString('class Other {}');
        }
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 4,
            'subsystems': <Object?>[],
            'projects': [
              {
                'id': 'app',
                'adapter': 'dart',
                'package_roots': ['./'],
              },
            ],
            'scope': scenario == 'unfinished'
                ? ['pkg/src/b.dart']
                : [
                    'pkg/src/',
                    if (!['scope-hidden', 'probe-only'].contains(scenario))
                      'pkg/lib/',
                  ],
            'exclude': <Object?>[],
            'nodes': [
              {
                'id': 'a',
                'responsibility': 'A',
                'owns': ['pkg/src/a.dart'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
              {
                'id': 'b',
                'responsibility': 'B',
                'owns': ['pkg/src/b.dart', 'pkg/lib/'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
            ],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'pkg/', 'owner': 'b'},
              ],
            },
            'structure': {
              'discovery': {
                'current': {
                  'project': 'app',
                  'bindings': ['pkg/'],
                  'scope': ['pkg/'],
                  'exclude': <Object?>[],
                  'source_roots': ['src/'],
                  'membership': <String, Object?>{},
                },
              },
              'required_files': [
                {
                  'project': 'app',
                  'root': 'pkg/',
                  'path': 'lib/facade.dart',
                  'in_corpus': true,
                  'when': {
                    'has_current_owned_source': {
                      'profile': 'current',
                      'owner': 'a',
                    },
                  },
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
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.diagnostics, isEmpty, reason: scenario);
        const pointer = '/structure/required_files/0';
        final negative = ['missing', 'other-name'].contains(scenario);
        final unknown = ['unfinished', 'scope-hidden'].contains(scenario);
        for (final (field, expected) in [
          ('violations', negative ? 'STRUCTURE_REQUIRED_MISSING' : null),
          ('unknowns', unknown ? 'STRUCTURE_UNAVAILABLE' : null),
        ]) {
          expect(
            jsonObjects(report.payload[field])
                .where((row) => row['rule_pointer'] == pointer)
                .map(
                  (row) => (
                    row['code'],
                    row['path'],
                    row['project_id'],
                    row['source_range'],
                  ),
                ),
            [
              if (expected != null)
                (expected, 'pkg/lib/facade.dart', 'app', null),
            ],
            reason: scenario,
          );
        }
        expect(
          jsonObject(report.payload['observed'])['files'],
          switch (scenario) {
            'positive' || 'other-name' => 3,
            'missing' || 'scope-hidden' => 2,
            _ => 1,
          },
          reason: scenario,
        );
      }
    },
  );

  test(
    'required exact templates consume actual native names without discovery',
    () async {
      for (final scenario in [
        'missing',
        'present',
        'invalid-render',
        'invalid-name',
        'missing-name',
      ]) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-required-name-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        await Directory('${root.path}/pkg').create();
        final name = scenario == 'invalid-render' ? 'con' : 'native_name';
        await File('${root.path}/pkg/pubspec.yaml').writeAsString(
          scenario == 'missing-name'
              ? 'description: no name'
              : scenario == 'invalid-name'
              ? 'name: invalid-name'
              : 'name: $name',
        );
        if (scenario == 'present') {
          await File('${root.path}/pkg/native_name').writeAsString('entry');
        }
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 4,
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
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'pkg/'},
              ],
            },
            'structure': {
              'required_files': [
                {
                  'project': 'app',
                  'root': 'pkg/',
                  'template': '{package.name}',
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
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.diagnostics, isEmpty, reason: scenario);
        const pointer = '/structure/required_files/0';
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['rule_pointer'] == pointer)
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            if (scenario == 'missing')
              ('STRUCTURE_REQUIRED_MISSING', 'pkg/native_name', 'app', null),
            if (scenario == 'invalid-render')
              ('STRUCTURE_REQUIRED_INVALID', 'pkg/', 'app', null),
          ],
          reason: scenario,
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where((row) => row['rule_pointer'] == pointer)
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            if (['invalid-name', 'missing-name'].contains(scenario))
              ('STRUCTURE_UNAVAILABLE', 'pkg/', 'app', null),
          ],
          reason: scenario,
        );
        expect(jsonObject(report.payload['observed'])['files'], 0);
      }
    },
  );

  test(
    'required probes requalify raw MAIN conflicts and replay later originals',
    () async {
      for (final name in ['actual', 'con']) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-required-conflict-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        await Directory('${root.path}/pkg/src').create(recursive: true);
        await File('${root.path}/pkg/src/a.dart').writeAsString('class A {}');
        final main = File('${root.path}/pkg/pubspec.yaml');
        await main.writeAsString('name: $name');
        await File('${root.path}/architecture.yaml').writeAsString(
          jsonEncode({
            'version': 4,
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
            'nodes': [
              {
                'id': 'a',
                'responsibility': 'A',
                'owns': ['pkg/src/'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
            ],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'pkg/'},
              ],
            },
            'structure': {
              'required_files': [
                {'project': 'app', 'root': 'pkg/', 'path': 'pubspec.yaml'},
                {
                  'project': 'app',
                  'root': 'pkg/',
                  'template': '{package.name}',
                },
                {'project': 'app', 'root': 'pkg/', 'path': 'independent'},
                {'project': 'app', 'root': 'pkg/', 'path': 'later'},
              ],
            },
          }),
        );
        var replaced = false;
        final report = await runZoned(
          () => Inspection(
            startProcess:
                (
                  command,
                  arguments, {
                  required workingDirectory,
                  required environment,
                }) async {
                  if (!replaced) {
                    replaced = true;
                    await main.delete();
                    await Directory(main.path).create();
                  }
                  throw ProcessException(command, arguments, 'Unavailable SDK');
                },
            bindings: InspectionBindings([dartAdapterBinding]),
          ).check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeInputRecheck: () {
              Directory(main.path).deleteSync();
              Link(main.path).createSync('unavailable-target');
              File('${root.path}/pkg/later')
                  .writeAsStringSync('appeared after absence');
            },
          },
        );
        expect(report.diagnostics, isEmpty);
        expect(
          jsonObjects(report.payload['violations'])
              .where(
                (row) =>
                    (row['rule_pointer'] as String?)?.startsWith(
                      '/structure/required_files/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              'STRUCTURE_REQUIRED_MISSING',
              'pkg/independent',
              '/structure/required_files/2',
              'app',
              null,
            ),
            (
              'STRUCTURE_REQUIRED_MISSING',
              'pkg/later',
              '/structure/required_files/3',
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
                      '/structure/required_files/',
                    ) ??
                    false,
              )
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [
            (
              'STRUCTURE_UNAVAILABLE',
              name == 'con' ? 'pkg/' : 'pkg/actual',
              '/structure/required_files/1',
              'app',
              null,
            ),
            (
              'STRUCTURE_UNAVAILABLE',
              'pkg/pubspec.yaml',
              '/structure/required_files/0',
              'app',
              null,
            ),
          ],
        );
        expect(
          jsonObjects(
            jsonObject(report.payload['input_identity'])['changed_inputs'],
          ).map((row) => row['path']),
          containsAll(['pkg/pubspec.yaml', 'pkg/later']),
        );
        expect(
          jsonObject(report.payload['input_identity'])['rechecked'],
          isFalse,
        );
      }
    },
  );

  for (final scenario in [
    'non-source',
    'hidden',
    'missing-hidden',
    if (!Platform.isWindows) 'unreadable',
  ]) {
    test('required current corpus reports $scenario target evidence', () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-required-corpus-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/pkg/src').create(recursive: true);
      await Directory('${root.path}/pkg/lib').create();
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: actual');
      await File('${root.path}/pkg/src/a.dart').writeAsString('class A {}');
      final relative = scenario == 'non-source'
          ? 'lib/ENTRY'
          : 'lib/facade.dart';
      final target = File('${root.path}/pkg/$relative');
      if (scenario != 'missing-hidden') {
        await target.writeAsString('class Facade {}');
      }
      if (scenario == 'unreadable') {
        expect(
          (await Process.run('/bin/chmod', ['000', target.path])).exitCode,
          0,
        );
        addTearDown(() => Process.runSync('/bin/chmod', ['600', target.path]));
        try {
          target.readAsBytesSync();
          markTestSkipped('Host identity can read a mode-000 file.');
          return;
        } on FileSystemException {
          // The concrete source read must be unavailable on this host.
        }
      }
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 4,
          'subsystems': <Object?>[],
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': [
            'pkg/src/',
            if (['non-source', 'unreadable'].contains(scenario)) 'pkg/lib/',
          ],
          'exclude': <Object?>[],
          'nodes': [
            {
              'id': 'a',
              'responsibility': 'A',
              'owns': ['pkg/'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': 'pkg/'},
            ],
          },
          'structure': {
            'discovery': {
              'current': {
                'project': 'app',
                'bindings': ['pkg/'],
                'scope': ['pkg/src/'],
                'exclude': <Object?>[],
                'source_roots': ['src/'],
                'membership': <String, Object?>{},
              },
            },
            'required_files': [
              {
                'project': 'app',
                'root': 'pkg/',
                'path': relative,
                'in_corpus': true,
                'when': {
                  'has_current_owned_source': {
                    'profile': 'current',
                    'owner': 'a',
                  },
                },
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
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty, reason: scenario);
      const pointer = '/structure/required_files/0';
      for (final (field, code) in [
        (
          'violations',
          switch (scenario) {
            'non-source' => 'STRUCTURE_REQUIRED_CORPUS',
            'missing-hidden' => 'STRUCTURE_REQUIRED_MISSING',
            _ => null,
          },
        ),
        (
          'unknowns',
          ['hidden', 'unreadable'].contains(scenario)
              ? 'STRUCTURE_UNAVAILABLE'
              : null,
        ),
      ]) {
        expect(
          jsonObjects(report.payload[field])
              .where((row) => row['rule_pointer'] == pointer)
              .map(
                (row) => (
                  row['code'],
                  row['path'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          [if (code != null) (code, 'pkg/$relative', 'app', null)],
          reason: scenario,
        );
      }
      expect(
        jsonObject(report.payload['observed'])['files'],
        1,
        reason: scenario,
      );
    });
  }
}

// The literal full-domain/pruned-domain comparison retains one fixture and
// typed acquisition composition; splitting it would obscure the retained gap.
// The constructor-only migration raises its measured volume to 1027.902.
// ignore: halstead-volume
void _testPrunedSourceCoverage() {
  test('pruned source leaves full-domain obligations unavailable', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-pruned-coverage-',
    );
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/pkg/drop/facade.dart').create(recursive: true);
    await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: actual');
    await Directory('${root.path}/empty').create();
    await File('${root.path}/architecture.yaml')
        .writeAsString(_prunedSourceCoveragePolicy);
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.diagnostics, isEmpty);
    _expectPrunedSourceObligations(report.payload);
    expect(jsonObject(report.payload['observed'])['files'], 0);
  });
}

void _expectPrunedSourceObligations(Map<String, Object?> payload) {
  expect(
    [
      for (final field in ['violations', 'unknowns'])
        for (final row in jsonObjects(payload[field]))
          if ((row['rule_pointer'] as String?)?.startsWith('/structure/') ??
              false)
            (field, row['code'], row['path'], row['rule_pointer']),
    ],
    unorderedEquals([
      (
        'violations',
        'STRUCTURE_NODE_EMPTY',
        null,
        '/structure/occupancy/nodes/1',
      ),
      (
        'unknowns',
        'STRUCTURE_UNAVAILABLE',
        null,
        '/structure/occupancy/nodes/0',
      ),
      (
        'unknowns',
        'STRUCTURE_UNAVAILABLE',
        'pkg/drop/facade.dart',
        '/structure/required_files/0',
      ),
    ]),
  );
}

const _prunedSourceCoveragePolicy = '''
version: 4
subsystems: []
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [pkg/, empty/]
exclude: []
exclude_directory_basenames: [drop]
nodes:
  - id: package
    responsibility: Own the package
    owns: [pkg/]
    public: []
    allows: []
  - id: empty
    responsibility: Own the empty control
    owns: [empty/]
    public: []
    allows: []
external_dependencies:
  packages: [{project: app, root: pkg/}]
structure:
  occupancy:
    nodes: [package, empty]
  discovery:
    workspace:
      project: app
      bindings: [pkg/]
      scope: [pkg/]
      exclude: []
      source_roots: [drop/]
  required_files:
    - project: app
      root: pkg/
      path: drop/facade.dart
      in_corpus: true
    - project: app
      root: pkg/
      path: drop/facade.dart
''';
