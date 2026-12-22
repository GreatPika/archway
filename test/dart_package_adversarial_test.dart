import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

// Reuse package/workspace fixture preparation while directly checking CLI,
// Inspection, path, version, and YAML provenance boundaries.
// ignore_for_file: number-of-imports, number-of-external-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:path/path.dart' as p;
import 'package:pub_semver/pub_semver.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../tool/ci/fixture_pins.dart';

import 'support/dart_fixture.dart' show dartFixture;
import 'support/dart_package_fixtures.dart'
    show
        addPackageDeny,
        copyTree,
        hostedFixture,
        hostedPartFixture,
        isolatedGit,
        isolatedHosted,
        pathFixture,
        prepare,
        readLockedPackage;
import 'support/dart_workspace_fixture.dart' show workspaceFixture;
import 'support/json_values.dart';
import 'support/yaml_scalar.dart' show replaceYamlScalar;

// Independent hosted, path, Git and workspace cases check provenance attribution
// and real diagnostic inputs. Contradiction controls preserve unrelated facts and
// reference-local recovery, while valid aliases and remotes retain proved origins.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test('a stale lock row affects only imports of that package', () async {
    final root = await hostedFixture();
    final path = await readLockedPackage(Directory.current, 'path');
    final spec = File('${root.path}/pubspec.yaml');
    await spec.writeAsString(
      "  path: ${path['version']}\n",
      mode: FileMode.append,
    );
    await prepare(root);
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import 'package:path/path.dart';\nimport 'package:collection/collection.dart';\n",
    );
    await replaceYamlScalar(
      File('${root.path}/pubspec.lock'),
      ['packages', 'collection', 'version'],
      fixtureCollectionVersion,
      _otherHostedVersion,
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.map((edge) => jsonObject(edge['resolution'])['kind']), [
      'external',
      'unresolved',
    ]);
    expect(report.status, 'incomplete');
    final issue = jsonObjects(report.payload['unknowns'])
        .singleWhere((entry) => entry['code'] == 'UNRESOLVED_IMPORT');
    expect(issue['message'], contains('installed version conflicts'));
  });

  test(
    'direct entry proof loss keeps real command partial and known denial',
    () async {
      final (root, dependency) = await isolatedHosted();
      final entry = File('${dependency.path}/lib/e\u0301.dart');
      await entry.writeAsString('class Entry {}\n');
      await File('${root.path}/lib/app/main.dart')
          .writeAsString("import '${entry.uri}';\n");
      final policy = File('${root.path}/architecture.yaml');
      await policy.writeAsString('''${await policy.readAsString()}
forbidden_dependencies:
  exact:
    from: [{module: app}]
    to: [{dependency: package:collection, target_file: é.dart}]
  known:
    from: [{module: app}]
    to: [{dependency: package:collection}]
''');
      final out = StringBuffer(), err = StringBuffer();
      expect(
        await CLI().run([
          '--root',
          root.path,
          'check',
          '--detail',
          'full',
        ], CliStreams(out, err)),
        2,
      );
      final result = jsonObject(jsonDecode(out.toString()));
      expect(result['status'], 'incomplete');
      final payload = jsonObject(result['payload']);
      expect(jsonObjects(payload['unknowns']).map((row) => row['code']), [
        'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
      ]);
      expect(
        jsonObjects(payload['violations'])
            .map((row) => [row['code'], row['rule_pointer']]),
        [
          ['DEPENDENCY_FORBIDDEN', '/forbidden_dependencies/known'],
        ],
      );
      expect(
        jsonObjects(
          jsonObject(payload['coverage'])['files'],
        ).firstWhere((row) => row['path'] == 'lib/app/main.dart')['analysis'],
        'partial',
      );
      final text = StringBuffer();
      expect(
        await CLI().run([
          '--root',
          root.path,
          'check',
          '--detail',
          'full',
        ], CliStreams(text, err)),
        2,
      );
      expect(text.toString(), contains('DEPENDENCY_FORBIDDEN'));
      expect(text.toString(), contains('EXTERNAL_DEPENDENCY_ANALYSIS_FAILED'));
      expect(text.toString(), contains('/forbidden_dependencies/known'));
    },
  );
  test('package targets use the selected custom namespace and canonical file without new inputs', () async {
    for (final origin in [
      'hosted',
      if (Platform.environment['ARCHWAY_PUB_GIT_FIXTURE'] != null) 'git',
    ]) {
      final Directory root, dependency;
      final String name;
      if (origin == 'hosted') {
        (root, dependency) = await isolatedHosted();
        name = 'collection';
      } else {
        final (project, checkout, _) = await isolatedGit();
        root = project;
        dependency = Directory(await _verifiedGitPackage(root, checkout));
        name = fixtureGitPackageName;
      }
      final namespace = Directory('${dependency.path}/custom/api');
      await Directory('${namespace.path}/src').create(recursive: true);
      await File('${namespace.path}/src/private.dart')
          .writeAsString('class Private {}');
      await Link('${namespace.path}/public.dart')
          .create(p.join('src', 'private.dart'));
      final configFile = File('${root.path}/.dart_tool/package_config.json');
      final config = jsonObject(jsonDecode(await configFile.readAsString()));
      final entry = jsonObjects(config['packages'])
          .singleWhere((e) => e['name'] == name);
      entry['packageUri'] = 'custom/api/';
      await configFile.writeAsString(jsonEncode(config));
      final main = File('${root.path}/lib/app/main.dart');
      final physical = File('${namespace.path}/src/private.dart').uri
          .toString();
      await main.writeAsString(
        "import 'package:$name/public.dart';\nexport '$physical';\nimport 'package:fixture/core/private.dart';\nimport 'package:missing/entry.dart';\n",
      );
      final policy = File('${root.path}/architecture.yaml');
      final original = await policy.readAsString();
      final baseline = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      await policy.writeAsString(
        '$original\nexternal_dependencies: ${jsonEncode({
          'modules': {
            'app': {
              'entrypoints': {
                'package:$name': {
                  'targets': {
                    'deny': ['src/../src/private.dart', 'src/private.dart'],
                  },
                  'specifiers': {
                    'allow': ['package:$name/public.dart'],
                  },
                },
                'package:fixture': {
                  'targets': {'allow': <String>[]},
                },
                'package:missing': {
                  'targets': {'allow': <String>[]},
                },
              },
            },
          },
        })}\n',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      final findings = jsonObjects(report.payload['violations'])
          .where((v) => v['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED')
          .toList();
      expect(
        findings.map((v) => v['rule_pointer']),
        List.filled(
          2,
          '/external_dependencies/modules/app/entrypoints/package:$name/targets/deny/0',
        ),
        reason: jsonEncode(report.payload),
      );
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(edges.map((e) => jsonObject(e['resolution'])['kind']), [
        'external',
        'external',
        'local',
        'unresolved',
      ]);
      expect(
        edges.take(2).map((e) => e['resolution']),
        jsonObjects(jsonObject(baseline.payload['facts'])['edges'])
            .take(2)
            .map((e) => e['resolution']),
      );
      expect(
        findings.map((v) => v['source_range']),
        edges.take(2).map((e) => e['source_range']),
      );
      expect(findings.map((v) => v['project_id']), everyElement('app'));
      expect(jsonObjects(report.payload['unknowns']).map((v) => v['code']), [
        'UNRESOLVED_IMPORT',
      ]);
      final ledger = jsonObject(report.payload['input_identity']);
      expect(ledger['rechecked'], true);
      expect(
        jsonObjects(ledger['inputs']).where((v) => v['kind'] != 'policy'),
        jsonObjects(jsonObject(baseline.payload['input_identity'])['inputs'])
            .where((v) => v['kind'] != 'policy'),
      );
      // Native characters are transported as physical relative text, not parsed URIs.
      for (final (filename, portable) in [
        ('Literal%#.dart', true),
        ('Case.dart', true),
        if (!Platform.isWindows) (r'literal\entry.dart', false),
        ('e\u0301.dart', false),
      ]) {
        final file = File('${namespace.path}/$filename');
        await file.writeAsString('class Entry {}');
        await main.writeAsString("import '${file.uri}';\n");
        await policy.writeAsString(
          '$original\nexternal_dependencies: ${jsonEncode({
            'modules': {
              'app': {
                'entrypoints': {
                  'package:$name': {
                    'targets': {
                      'allow': ['Literal%#.dart', 'Case.dart'],
                    },
                    'specifiers': {
                      'deny': [file.uri.toString()],
                    },
                  },
                },
              },
            },
          })}\n',
        );
        final native = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(
          native.status,
          portable ? 'negative' : 'incomplete',
          reason: '$filename ${jsonEncode(native.payload)}',
        );
        expect(
          jsonObject(
            jsonObjects(jsonObject(native.payload['facts'])['edges'])
                .single['resolution'],
          )['kind'],
          'external',
        );
        expect(jsonObjects(native.payload['unknowns']).map((v) => v['code']), [
          if (!portable) 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
        ]);
        if (!portable) {
          expect(jsonObjects(native.payload['unknowns']), [
            {
              'code': 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
              'severity': 'error',
              'rule_pointer': null,
              'message':
                  'The selected entry file for external dependency package:$name is unavailable: the canonical entry path is not a portable repository file path.',
              'path': 'lib/app/main.dart',
              'project_id': 'app',
              'source_range': {
                'path': 'lib/app/main.dart',
                'start': {'line': 1, 'column': 1},
                'end': {
                  'line': 1,
                  'column': "import '${file.uri}';".length + 1,
                },
              },
              'recovery_hints': [
                'Use a portable canonical entry path in the prepared dependency namespace, then rerun check.',
              ],
            },
          ]);
        }
        expect(
          jsonObjects(native.payload['violations']).single['rule_pointer'],
          '/external_dependencies/modules/app/entrypoints/package:$name/specifiers/deny/0',
        );
      }
    }
  });

  test(
    'proven path package aliases retain local provenance and input aliases',
    () async {
      final root = await pathFixture();
      await addPackageDeny(root, ['package:outside_pkg']);
      final policy = File('${root.path}/architecture.yaml');
      await policy.writeAsString(
        '${await policy.readAsString()}  owners: {package:outside_pkg: core}\n',
      );
      final configFile = File('${root.path}/.dart_tool/package_config.json');
      final config = jsonObject(jsonDecode(await configFile.readAsString()));
      final entry = jsonObjects(config['packages'])
          .singleWhere((e) => e['name'] == 'outside_pkg');
      final original = configFile.uri.resolve(entry['rootUri'] as String);
      await Link('${root.path}/dependency-alias').create(original.toFilePath());
      entry['rootUri'] = '../dependency-alias/';
      await configFile.writeAsString(jsonEncode(config));
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative', reason: jsonEncode(report.payload));
      expect(
        jsonObject(
          jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single['resolution'],
        )['kind'],
        'local',
      );
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'LOCAL_TARGET_OUTSIDE_SCOPE',
      );
      expect(
        jsonObject(report.payload['input_identity'])['aliases'],
        contains(
          equals({
            'observed_file_uri': File(
              '${await root.resolveSymbolicLinks()}/dependency-alias',
            ).uri.toString(),
            'canonical_file_uri': File(
              await Directory(original.toFilePath()).resolveSymbolicLinks(),
            ).uri.toString(),
          }),
        ),
      );
    },
  );
  for (final damage in [
    'missing lock',
    'version',
    'description name',
    'configured root',
  ]) {
    test(
      'hosted $damage stays incomplete beside independent local and SDK facts',
      () async {
        final root = await hostedFixture();
        await addPackageDeny(root, ['package:collection']);
        final policy = File('${root.path}/architecture.yaml');
        await policy.writeAsString(
          '${await policy.readAsString()}  owners: {package:collection: core}\n',
        );
        final lock = File('${root.path}/pubspec.lock');
        if (damage == 'missing lock') {
          await lock.delete();
        } else if (damage == 'version') {
          await replaceYamlScalar(
            lock,
            ['packages', 'collection', 'version'],
            fixtureCollectionVersion,
            _otherHostedVersion,
          );
        } else if (damage == 'description name') {
          await replaceYamlScalar(
            lock,
            ['packages', 'collection', 'description', 'name'],
            'collection',
            'other',
          );
        } else {
          final configFile = File(
            '${root.path}/.dart_tool/package_config.json',
          );
          final config = jsonObject(
            jsonDecode(await configFile.readAsString()),
          );
          jsonObjects(config['packages'])
                  .singleWhere((e) => e['name'] == 'collection')['rootUri'] =
              '../fake/';
          await configFile.writeAsString(jsonEncode(config));
          await Directory('${root.path}/fake/lib').create(recursive: true);
          await File('${root.path}/fake/pubspec.yaml')
              .writeAsString('name: other\nversion: 1.19.1\n');
          await File('${root.path}/fake/lib/collection.dart')
              .writeAsString('class Fake {}');
        }
        await File('${root.path}/lib/app/main.dart').writeAsString(
          "import 'package:collection/collection.dart'; import '../core/private.dart'; import 'dart:io';",
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(edges.map((e) => jsonObject(e['resolution'])['kind']), [
          'unresolved',
          'local',
          'builtin',
        ]);
        expect(
          jsonObjects(report.payload['violations']).single['code'],
          'DEPENDENCY_NOT_ALLOWED',
        );
        final provenance = jsonObjects(report.payload['unknowns']).singleWhere(
          (u) =>
              u['code'] == 'UNRESOLVED_IMPORT' &&
              u['path'] == 'lib/app/main.dart',
        );
        final expected = switch (damage) {
          'missing lock' => 'required pub lock is missing',
          'version' => 'installed version conflicts',
          _ => 'mapping conflicts',
        };
        expect(provenance['message'], contains(expected));
        expect(
          provenance['recovery_hints'],
          contains(
            contains(
              damage == 'configured root'
                  ? 'fake/pubspec.yaml'
                  : 'pubspec.lock',
            ),
          ),
        );
        if (damage == 'missing lock') {
          expect(provenance['recovery_hints'], [
            'Prepare the selected pub lock at pubspec.lock outside check with the package resolver, then rerun check.',
          ]);
        }
      },
    );
  }

  for (final input in ['pubspec.yaml', 'pubspec_overrides.yaml']) {
    test('effective $input version conflict names its real declaration', () async {
      final root = await hostedFixture();
      final file = File('${root.path}/$input');
      final override =
          'dependency_overrides:\n  collection:\n    version: $_otherHostedVersion\n';
      await file.writeAsString(
        input == 'pubspec.yaml'
            ? '${await file.readAsString()}$override'
            : override,
      );
      final yaml = loadYaml(await file.readAsString()) as YamlMap;
      final overrides = yaml['dependency_overrides'] as YamlMap;
      final collection = overrides['collection'] as YamlMap;
      final written = collection['version'] as String;
      expect(written, _otherHostedVersion);
      expect(
        VersionConstraint.parse(written)
            .allows(Version.parse(fixtureCollectionVersion)),
        isFalse,
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      final issue = jsonObjects(report.payload['unknowns'])
          .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
      expect(issue['message'], contains('installed version conflicts'));
      expect(issue['recovery_hints'], contains(contains(input)));
      expect(issue['recovery_hints'], contains(contains('package overrides')));
      if (input == 'pubspec.yaml') {
        expect(
          jsonEncode(issue['recovery_hints']),
          isNot(contains('pubspec_overrides.yaml')),
        );
      }
    });
  }

  test('workspace peer version conflict names that peer manifest', () async {
    final root = await workspaceFixture();
    await addPackageDeny(root, ['package:core']);
    final peer = File('${root.path}/packages/core/pubspec.yaml');
    await peer.writeAsString(
      '${await peer.readAsString()}dependencies:\n  core: ^9.0.0\n',
    );
    await File('${root.path}/packages/app/lib/main.dart')
        .writeAsString("import 'package:core/value.g.dart'; import 'dart:io';");
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final issue = jsonObjects(report.payload['unknowns'])
        .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
    expect(issue['message'], contains('installed version conflicts'));
    expect(
      issue['recovery_hints'],
      contains(contains('packages/core/pubspec.yaml')),
    );
    expect(
      jsonEncode(issue['recovery_hints']),
      isNot(contains('packages/app/pubspec.yaml')),
    );
    expect(
      jsonObject(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .last['resolution'],
      )['kind'],
      'builtin',
    );
  });

  test(
    'a proven hosted part_of reports its missing lock as provenance only',
    () async {
      final root = await hostedPartFixture();
      await File('${root.path}/pubspec.lock').delete();
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(out, err));
      final envelope = jsonObject(jsonDecode(out.toString()));
      expect(exit, 2);
      expect(err.toString(), isEmpty);
      final edges = jsonObjects(
        jsonObject(jsonObject(envelope['payload'])['facts'])['edges'],
      );
      final part = edges.singleWhere(
        (e) =>
            e['kind'] == 'part_of' &&
            e['source'] ==
                'lib/app/vendor/fe/lib/src/exhaustiveness/shapes/bool.dart',
      );
      expect(part['resolution'], {'kind': 'unresolved'});
      final unknowns = jsonObjects(jsonObject(envelope['payload'])['unknowns']);
      expect(
        unknowns.where(
          (u) =>
              u['path'] == part['source'] &&
              u['code'] == 'DART_PART_OWNER_UNPROVEN',
        ),
        isEmpty,
      );
      final issue = unknowns.singleWhere(
        (u) => u['path'] == part['source'] && u['code'] == 'UNRESOLVED_IMPORT',
      );
      expect(
        issue['message'],
        "Dart directive URI '../types.dart' at branch 0 has unproven target provenance: required pub lock is missing.",
      );
      expect(issue['source_range'], {
        'path': 'lib/app/vendor/fe/lib/src/exhaustiveness/shapes/bool.dart',
        'start': {'line': 5, 'column': 1},
        'end': {'line': 5, 'column': 25},
      });
      expect(issue['project_id'], 'app');
      expect(issue['recovery_hints'], contains(contains('pubspec.lock')));
    },
  );

  for (final damage in [
    'nonregular lock',
    'malformed lock',
    'duplicate-key lock',
    'invalid UTF-8 lock',
    if (!Platform.isWindows) 'unreadable lock',
  ]) {
    test(
      '$damage is isolated and diagnostic text does not expose metadata',
      () async {
        final root = await hostedFixture();
        final lock = File('${root.path}/pubspec.lock');
        if (damage != 'unreadable lock') await lock.delete();
        const sensitive =
            'https://user:secret@example.invalid/PRIVATE_SENTINEL';
        if (damage == 'unreadable lock') {
          expect((await Process.run('chmod', ['000', lock.path])).exitCode, 0);
          addTearDown(() async {
            await Process.run('chmod', ['600', lock.path]);
          });
          Object? denied;
          try {
            lock.readAsBytesSync();
          } on FileSystemException catch (error) {
            denied = error;
          }
          if (denied == null) {
            markTestSkipped('Host can bypass POSIX file read permissions.');
            return;
          }
          expect(denied, isA<FileSystemException>());
        } else if (damage == 'nonregular lock') {
          await Directory(lock.path).create();
        } else if (damage == 'duplicate-key lock') {
          await lock.writeAsString('packages: {}\npackages: {}\n');
        } else if (damage == 'invalid UTF-8 lock') {
          await lock.writeAsBytes([0xff, 0xfe]);
        } else {
          await lock.writeAsString('packages: [$sensitive');
        }
        await File('${root.path}/lib/app/main.dart').writeAsString(
          "import 'package:collection/collection.dart'; import '../core/private.dart'; import 'dart:io';",
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(edges.map((e) => jsonObject(e['resolution'])['kind']), [
          'unresolved',
          'local',
          'builtin',
        ]);
        expect(
          jsonObjects(report.payload['violations']).single['code'],
          'DEPENDENCY_NOT_ALLOWED',
        );
        final issue = jsonObjects(report.payload['unknowns'])
            .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
        expect(
          issue['message'],
          contains(
            (damage == 'nonregular lock' || damage == 'unreadable lock')
                ? 'could not be checked'
                : damage == 'invalid UTF-8 lock'
                ? 'invalid UTF-8'
                : 'could not be parsed',
          ),
        );
        if (damage == 'unreadable lock') {
          expect(
            issue['message'],
            contains(
              'required input could not be checked during File.exists: File.exists failed (FileSystemException)',
            ),
          );
          expect(issue['recovery_hints'], [
            'Restore readable regular input for the selected pub lock at pubspec.lock and rerun check.',
          ]);
          expect(
            jsonObjects(jsonObject(report.payload['input_identity'])['inputs'])
                .where(
                  (v) =>
                      jsonObject(v['location'])['path'] == 'pubspec.lock' &&
                      v['presence'] == 'absent',
                ),
            isEmpty,
          );
        } else if (damage == 'nonregular lock') {
          expect(
            issue['message'],
            contains(
              'required input could not be checked during File.exists: FileSystemException: Analyzer input is not a regular file',
            ),
          );
          expect(issue['recovery_hints'], [
            'Restore readable regular input for the selected pub lock at pubspec.lock and rerun check.',
          ]);
        } else if (damage == 'invalid UTF-8 lock') {
          expect(
            issue['message'],
            contains('required input has invalid UTF-8 during readTextInput'),
          );
          expect(issue['recovery_hints'], [
            'Restore valid UTF-8 for the selected pub lock at pubspec.lock, then rerun check.',
          ]);
        } else {
          expect(
            issue['message'],
            contains(
              damage == 'duplicate-key lock'
                  ? 'required input could not be parsed during loadYaml: Duplicate mapping key.'
                  : 'required input could not be parsed during loadYaml',
            ),
          );
          expect(issue['recovery_hints'], [
            'Repair the selected pub lock at pubspec.lock using valid metadata syntax and shape, then rerun check.',
          ]);
        }
        _expectMetadataSentinelsAbsent(report.payload, report.diagnostics);
        expect(report.payload['tool_errors'], isEmpty);
      },
    );
  }

  test('same-span URI occurrences retain each identity and distinct input hints', () async {
    final root = await dartFixture(
      main: "import '../core/missing_a.dart' if (dart.library.io) '../core/missing_b.dart' if (dart.library.html) '../core/missing_a.dart';",
    );
    Future<List<Map<String, Object?>>> diagnostics() async {
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(out, err));
      expect(exit, 2);
      expect(err.toString(), isEmpty);
      final envelope = jsonObject(jsonDecode(out.toString()));
      return jsonObjects(jsonObject(envelope['payload'])['unknowns'])
          .where((u) => u['code'] == 'UNRESOLVED_IMPORT')
          .toList();
    }

    final first = await diagnostics();
    final second = await diagnostics();
    expect(first, second);
    expect(first, hasLength(3));
    expect(
      first.map((u) => jsonEncode(u['source_range'])).toSet(),
      hasLength(1),
    );
    expect(
      first.map((u) => u['message']),
      everyElement(contains('compiler target is unavailable')),
    );
    expect(first.map((u) => u['code']).toSet(), {'UNRESOLVED_IMPORT'});
    expect(first.map((u) => u['message']), [
      for (final (uri, ordinal) in [('a', 0), ('a', 2), ('b', 1)])
        "Dart directive URI '../core/missing_$uri.dart' at branch $ordinal has unproven target provenance: compiler target is unavailable.",
    ]);
    expect(first.map((u) => u['recovery_hints']).toList(), [
      [
        'Verify the directive URI and the prepared compiler target at lib/core/missing_a.dart, then rerun check.',
      ],
      [
        'Verify the directive URI and the prepared compiler target at lib/core/missing_a.dart, then rerun check.',
      ],
      [
        'Verify the directive URI and the prepared compiler target at lib/core/missing_b.dart, then rerun check.',
      ],
    ]);
  });

  test(
    'a nonportable external input is identified by its lossless file URI',
    () async {
      final root = await pathFixture();
      final configFile = File('${root.path}/.dart_tool/package_config.json');
      final config = jsonObject(jsonDecode(await configFile.readAsString()));
      final entry = jsonObjects(config['packages'])
          .singleWhere((e) => e['name'] == 'outside_pkg');
      final original = Directory(
        configFile.uri.resolve(entry['rootUri'] as String).toFilePath(),
      );
      final strange = await Directory.systemTemp.createTemp(
        'archway-e\u0301-path-',
      );
      addTearDown(() => strange.delete(recursive: true));
      await copyTree(original, strange);
      await File('${strange.path}/pubspec.yaml').writeAsString(
        'name: [https://user:secret@example.invalid/PRIVATE_SENTINEL',
      );
      entry['rootUri'] = strange.uri.toString();
      await configFile.writeAsString(jsonEncode(config));
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      final issue = jsonObjects(report.payload['unknowns'])
          .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
      expect(issue['message'], contains('could not be parsed'));
      final expected = File(
        '${await strange.resolveSymbolicLinks()}/pubspec.yaml',
      ).uri.toString();
      expect(issue['recovery_hints'], contains(contains(expected)));
      expect(expected, startsWith('file:'));
      _expectMetadataSentinelsAbsent(report.payload, report.diagnostics);
    },
  );

  test(
    'an in-root configured package cannot borrow the source self identity',
    () async {
      final root = await dartFixture(
        main: "import 'package:pretender/value.dart'; import '../core/private.dart';",
      );
      await Directory('${root.path}/vendored/lib').create(recursive: true);
      await File('${root.path}/vendored/pubspec.yaml')
          .writeAsString('name: pretender\nversion: 1.0.0\n');
      await File('${root.path}/vendored/lib/value.dart')
          .writeAsString('class Value {}');
      final file = File('${root.path}/.dart_tool/package_config.json');
      final config = jsonObject(jsonDecode(await file.readAsString()));
      jsonObjects(config['packages']).add({
        'name': 'pretender',
        'rootUri': '../vendored/',
        'packageUri': 'lib/',
        'languageVersion': '3.13',
      });
      await file.writeAsString(jsonEncode(config));
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .map((e) => jsonObject(e['resolution'])['kind']),
        ['unresolved', 'local'],
      );
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
    },
  );

  for (final damage in [
    'local Git URL',
    'wrong Git subpath',
    'wrong Git commit',
  ]) {
    test(
      '$damage cannot prove a remote installed origin',
      () async {
        final (root, checkout, _) = await isolatedGit();
        final lock = File('${root.path}/pubspec.lock');
        final selected = await _verifiedGitPackage(root, checkout);
        final (key, before, after) = switch (damage) {
          'local Git URL' => ('url', fixtureGitUrl, 'file:///tmp/local-core'),
          'wrong Git subpath' => (
            'path',
            fixtureGitPackageSubpath,
            'fixture-other-path',
          ),
          _ => (
            'resolved-ref',
            fixtureGitRef,
            '0000000000000000000000000000000000000000',
          ),
        };
        await replaceYamlScalar(
          lock,
          ['packages', fixtureGitPackageName, 'description', key],
          before,
          after,
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        expect(
          jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single['resolution'],
          {'kind': 'unresolved'},
        );
        final issue = jsonObjects(report.payload['unknowns'])
            .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
        final expected = damage == 'wrong Git commit'
            ? File('${checkout.path}/.git/HEAD').uri.toString()
            : 'pubspec.lock';
        expect(issue['recovery_hints'], contains(contains(expected)));
        if (damage != 'wrong Git commit') {
          expect(
            issue['recovery_hints'],
            contains(
              'Repair the mapping evidence for the source package manifest at pubspec.yaml outside check, then rerun check.',
            ),
          );
        }
        _rejectNestedHeadHint(issue['recovery_hints'], selected);
      },
      skip: Platform.environment['ARCHWAY_PUB_GIT_FIXTURE'] == null
          ? 'Requires prepared Git fixture.'
          : false,
    );
  }
  for (final damage in ['checkout config', 'bare origin config']) {
    test(
      'Git $damage rejection names its actual metadata file',
      () async {
        final (root, checkout, cache) = await isolatedGit();
        final file = File(
          damage == 'checkout config'
              ? '${checkout.path}/.git/config'
              : '${cache.path}/config',
        );
        final selected = await _verifiedGitPackage(root, checkout);
        await _replaceGitOrigin(
          file,
          damage == 'checkout config' ? cache.path : fixtureGitUrl,
          'https://example.invalid/other.git',
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        final issue = jsonObjects(report.payload['unknowns'])
            .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
        expect(issue['message'], contains('mapping conflicts'));
        expect(
          issue['recovery_hints'],
          contains(contains(file.uri.toString())),
        );
        _rejectNestedHeadHint(issue['recovery_hints'], selected);
      },
      skip: Platform.environment['ARCHWAY_PUB_GIT_FIXTURE'] == null
          ? 'Requires prepared Git fixture.'
          : false,
    );
  }
  for (final input in ['pubspec.yaml', 'pubspec_overrides.yaml']) {
    test('a conflicting effective hosted URL in $input names its source', () async {
      final root = await hostedFixture();
      final file = File('${root.path}/$input');
      const override =
          'dependency_overrides:\n  collection:\n    hosted: https://other.example\n    version: $fixtureCollectionVersion\n';
      await file.writeAsString(
        input == 'pubspec.yaml'
            ? '${await file.readAsString()}$override'
            : override,
      );
      final yaml = loadYaml(await file.readAsString()) as YamlMap;
      final overrides = yaml['dependency_overrides'] as YamlMap;
      final written = overrides['collection'] as YamlMap;
      expect(written['version'], fixtureCollectionVersion);
      expect(written['hosted'], 'https://other.example');
      final lock = loadYaml(
        await File('${root.path}/pubspec.lock').readAsString(),
      ) as YamlMap;
      final packages = lock['packages'] as YamlMap;
      final collection = packages['collection'] as YamlMap;
      final locked = collection['description'] as YamlMap;
      expect(written['hosted'], isNot(locked['url']));
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .single['resolution'],
        {'kind': 'unresolved'},
      );
      final issue = jsonObjects(report.payload['unknowns'])
          .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
      expect(issue['message'], contains('mapping conflicts'));
      expect(issue['recovery_hints'], contains(contains(input)));
      expect(issue['recovery_hints'], contains(contains('package overrides')));
      if (input == 'pubspec.yaml') {
        expect(
          jsonEncode(issue['recovery_hints']),
          isNot(contains('pubspec_overrides.yaml')),
        );
      }
    });
  }

  test('workspace membership cannot override a conflicting effective path override', () async {
    final root = await workspaceFixture();
    await File('${root.path}/pubspec_overrides.yaml')
        .writeAsString('dependency_overrides:\n  core:\n    path: elsewhere\n');
    await File('${root.path}/packages/app/lib/main.dart')
        .writeAsString("import 'package:core/value.g.dart'; import 'dart:io';");
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .map((e) => jsonObject(e['resolution'])['kind']),
      ['unresolved', 'builtin'],
    );
  });
  test(
    'workspace member path fault stays reference-local with actual input',
    () async {
      final root = await workspaceFixture();
      final spec = File('${root.path}/pubspec.yaml');
      await spec.writeAsString(
        (await spec.readAsString()).replaceFirst(
          'workspace: [packages/app, packages/core]',
          'workspace: [packages/app, packages/core, ghost]',
        ),
      );
      await File(
        '${root.path}/packages/app/lib/main.dart',
      ).writeAsString("import 'package:core/value.g.dart'; import 'dart:io';");
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .map((e) => jsonObject(e['resolution'])['kind']),
        ['unresolved', 'builtin'],
        reason: jsonEncode({
          'unknowns': jsonObjects(report.payload['unknowns']).take(5).toList(),
          'errors': report.payload['tool_errors'],
        }),
      );
      final issue = jsonObjects(report.payload['unknowns'])
          .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
      expect(issue['recovery_hints'], [
        'Restore the required directory at ghost and verify the workspace manifest, then rerun check.',
      ]);
      expect(
        issue['message'],
        contains(
          'required input is confirmed absent during DartResources.canonicalPath(directory)',
        ),
      );
      expect(report.payload['tool_errors'], isEmpty);
    },
  );
  test(
    'workspace recovery preserves a parent-dot route through an alias',
    () async {
      final root = await workspaceFixture();
      await Directory('${root.path}/actual/child').create(recursive: true);
      await Link('${root.path}/alias').create('actual/child');
      await Directory('${root.path}/ghost').create();
      expect(await Directory('${root.path}/alias/../ghost').exists(), isFalse);
      final spec = File('${root.path}/pubspec.yaml');
      await spec.writeAsString(
        (await spec.readAsString()).replaceFirst(
          'workspace: [packages/app, packages/core]',
          'workspace: [packages/app, packages/core, alias/../ghost]',
        ),
      );
      await File(
        '${root.path}/packages/app/lib/main.dart',
      ).writeAsString("import 'package:core/value.g.dart'; import 'dart:io';");
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .map((edge) => jsonObject(edge['resolution'])['kind']),
        ['unresolved', 'builtin'],
      );
      final issue = jsonObjects(report.payload['unknowns'])
          .singleWhere((unknown) => unknown['code'] == 'UNRESOLVED_IMPORT');
      expect(issue['recovery_hints'], [
        'Restore the required directory at ${root.uri}alias/../ghost and verify the workspace manifest, then rerun check.',
      ]);
      expect(
        issue['message'],
        contains(
          'required input is confirmed absent during DartResources.canonicalPath(directory)',
        ),
      );
      expect(report.payload['tool_errors'], isEmpty);
    },
    skip: Platform.isWindows
        ? 'POSIX expands aliases before parent-dot traversal.'
        : false,
  );
  test('an absolute file URI joins an aliased hosted package root', () async {
    final root = await hostedFixture();
    final file = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await file.readAsString()));
    final entry = jsonObjects(config['packages'])
        .singleWhere((e) => e['name'] == 'collection');
    final targetRoot = Uri.parse(entry['rootUri'] as String).toFilePath();
    await Link('${root.path}/.dart_tool/hosted-alias').create(targetRoot);
    entry['rootUri'] = 'hosted-alias/';
    await file.writeAsString(jsonEncode(config));
    await File(
      '${root.path}/lib/app/main.dart',
    ).writeAsString("import '${File('$targetRoot/lib/collection.dart').uri}';");
    final policy = File('${root.path}/architecture.yaml');
    final original = await policy.readAsString();
    for (final (owners, rule, code, pointer) in [
      (
        '{package:collection: core}',
        '{allow: [], deny: [package:collection]}',
        'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER',
        '/external_dependencies/owners/package:collection',
      ),
      (
        '{package:collection: app}',
        '{allow: []}',
        'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
        '/external_dependencies/modules/app/allow',
      ),
      (
        '{package:collection: app}',
        '{deny: [package:collection, package:collection]}',
        'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
        '/external_dependencies/modules/app/deny/0',
      ),
      (
        '{}',
        '{deny: [package:collection, package:collection]}',
        'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
        '/external_dependencies/modules/app/deny/0',
      ),
    ]) {
      await policy.writeAsString(
        '$original\nexternal_dependencies: {owners: $owners, modules: {app: $rule}}\n',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative', reason: jsonEncode(report.payload));
      final violation = jsonObjects(report.payload['violations']).single;
      expect(violation['code'], code);
      expect(violation['rule_pointer'], pointer);
      expect(violation['message'], contains('package:collection'));
      expect(violation['message'], contains(pointer));
      if (code == 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER') {
        expect(violation['message'], contains('another module'));
      }
      expect(violation['path'], 'lib/app/main.dart');
      expect(violation['project_id'], 'app');
      expect(violation['source_range'], isNotNull);
      expect(
        jsonObject(
          jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single['resolution'],
        )['kind'],
        'external',
      );
    }
  });

  final origin = Uri.parse(fixtureGitUrl);
  for (final remote in [
    'ssh://git@${origin.authority}${origin.path}',
    'git://${origin.authority}${origin.path}',
    'git@${origin.host}:${origin.path.replaceFirst(RegExp(r'^/'), '')}',
  ]) {
    test(
      'prepared Git metadata accepts remote spelling $remote',
      () async {
        final (root, _, cache) = await isolatedGit();
        // Adapt a real prepared instance's metadata only; this is a consistency
        // test, not a claim that the alternate transport was fetched here.
        await replaceYamlScalar(
          File('${root.path}/pubspec.yaml'),
          ['dependencies', fixtureGitPackageName, 'git', 'url'],
          fixtureGitUrl,
          remote,
        );
        await replaceYamlScalar(
          File('${root.path}/pubspec.lock'),
          ['packages', fixtureGitPackageName, 'description', 'url'],
          fixtureGitUrl,
          remote,
        );
        await _replaceGitOrigin(
          File('${cache.path}/config'),
          fixtureGitUrl,
          remote,
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'ok', reason: jsonEncode(report.payload));
        expect(
          jsonObject(
            jsonObjects(jsonObject(report.payload['facts'])['edges'])
                .single['resolution'],
          )['kind'],
          'external',
        );
      },
      skip: Platform.environment['ARCHWAY_PUB_GIT_FIXTURE'] == null
          ? 'Requires prepared Git fixture.'
          : false,
    );
  }

  test(
    'Git cache origin dot segments retain verified remote provenance',
    () async {
      final (root, checkout, cache) = await isolatedGit();
      final config = File('${checkout.path}/.git/config');
      final cacheConfig = File('${cache.path}/config');
      final canonicalConfig = File(await cacheConfig.resolveSymbolicLinks());
      final origin = '${cache.path}/.';
      expect(
        await Directory(origin).resolveSymbolicLinks(),
        await cache.resolveSymbolicLinks(),
      );
      await config.writeAsString(
        (await config.readAsString()).replaceFirst(cache.path, origin),
      );
      final packageRoot = await _verifiedGitPackage(root, checkout);
      final physical = File('$packageRoot/lib/path.dart').uri.toString();
      await File('${root.path}/lib/app/main.dart').writeAsString(
        "import 'package:path/path.dart';\nexport '$physical';\n",
      );
      await addPackageDeny(root, ['package:path']);
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative', reason: jsonEncode(report.payload));
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(edges.map((edge) => edge['resolution']), [
        {'kind': 'external', 'identity': 'package:path/path.dart'},
        {'kind': 'external', 'identity': 'package:path/path.dart'},
      ]);
      expect(edges.last['specifier'], physical);
      final violations = jsonObjects(report.payload['violations']);
      expect(violations, hasLength(2));
      expect(
        violations.map((item) => item['code']),
        everyElement('EXTERNAL_DEPENDENCY_NOT_ALLOWED'),
      );
      expect(
        violations.map((item) => item['rule_pointer']),
        everyElement('/external_dependencies/modules/app/deny/0'),
      );
      expect(
        jsonObject(report.payload['input_identity'])['inputs'],
        contains(
          allOf(
            containsPair('location', {
              'kind': 'external',
              'canonical_file_uri': canonicalConfig.uri.toString(),
            }),
            containsPair('presence', 'present'),
          ),
        ),
      );
    },
    skip: Platform.environment['ARCHWAY_PUB_GIT_FIXTURE'] == null
        ? 'Requires prepared Git fixture.'
        : false,
  );

  for (final subpath in [r'pkgs\path', '../pkgs/path', 'C:/pkgs/path']) {
    test(
      'Git subpath $subpath cannot replace portable lock metadata',
      () async {
        final (root, _, _) = await isolatedGit();
        // Change the declaration and lock together so mismatch alone cannot
        // account for rejection of a nonportable or escaping Git subpath.
        await replaceYamlScalar(
          File('${root.path}/pubspec.yaml'),
          ['dependencies', fixtureGitPackageName, 'git', 'path'],
          fixtureGitPackageSubpath,
          subpath,
        );
        await replaceYamlScalar(
          File('${root.path}/pubspec.lock'),
          ['packages', fixtureGitPackageName, 'description', 'path'],
          fixtureGitPackageSubpath,
          subpath,
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        expect(
          jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single['resolution'],
          {'kind': 'unresolved'},
        );
      },
      skip: Platform.environment['ARCHWAY_PUB_GIT_FIXTURE'] == null
          ? 'Requires prepared Git fixture.'
          : false,
    );
  }

  test(
    'missing nested installed manifest cannot borrow an enclosing self package',
    () async {
      final root = await hostedFixture();
      final file = File('${root.path}/.dart_tool/package_config.json');
      final config = jsonObject(jsonDecode(await file.readAsString()));
      final entry = jsonObjects(config['packages'])
          .singleWhere((e) => e['name'] == 'collection');
      await copyTree(
        Directory('${Uri.parse(entry['rootUri'] as String).toFilePath()}/lib'),
        Directory('${root.path}/lib/app/vendor/collection/lib'),
      );
      entry['rootUri'] = '../lib/app/vendor/collection/';
      await file.writeAsString(jsonEncode(config));
      final policy = File('${root.path}/architecture.yaml');
      await policy.writeAsString(
        (await policy.readAsString()).replaceFirst(
          'exclude: []',
          'exclude: [lib/app/vendor/]',
        ),
      );
      await File('${root.path}/lib/app/main.dart').writeAsString(
        "import 'vendor/collection/lib/collection.dart'; import '../core/private.dart';",
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .map((e) => jsonObject(e['resolution'])['kind']),
        ['unresolved', 'local'],
      );
      final issue = jsonObjects(report.payload['unknowns'])
          .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
      expect(issue['message'], contains('mapping conflicts'));
      expect(
        issue['recovery_hints'],
        contains(
          'Repair the mapping evidence for the installed target manifest at lib/app/vendor/collection/pubspec.yaml outside check, then rerun check.',
        ),
      );
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
    },
  );
}

// Both malformed-metadata fixtures inspect the emitted diagnostic channels.
// Raw fact specifiers remain independent contract evidence.
void _expectMetadataSentinelsAbsent(
  Map<String, Object?> payload,
  List<Map<String, Object?>> diagnostics,
) {
  final text = jsonEncode([
    diagnostics,
    payload['unknowns'],
    payload['tool_errors'],
    payload['violations'],
    payload['warnings'],
  ]);
  expect(text, isNot(contains('PRIVATE_SENTINEL')));
  expect(text, isNot(contains('user:secret')));
}

final _otherHostedVersion =
    '${Version.parse(fixtureCollectionVersion).major + 1}.0.0';

Future<void> _replaceGitOrigin(File file, String before, String after) async {
  final text = await file.readAsString();
  RegExpMatch origin(String input) => RegExp(
    r'^\[remote "origin"\]\r?$\n(?:[ \t]+[^\r\n]*\r?\n)*?[ \t]+url[ \t]*=[ \t]*([^\r\n]+)',
    multiLine: true,
  ).allMatches(input).single;
  final row = origin(text);
  expect(row[1], before);
  expect(after, isNot(before));
  await file.writeAsString(
    text.replaceRange(row.end - before.length, row.end, after),
  );
  expect(origin(await file.readAsString())[1], after);
}

Future<String> _verifiedGitPackage(Directory root, Directory checkout) async {
  final lock = loadYaml(
    await File('${root.path}/pubspec.lock').readAsString(),
  ) as YamlMap;
  final packages = lock['packages'] as YamlMap;
  final package = packages[fixtureGitPackageName] as YamlMap;
  final description = package['description'] as YamlMap;
  expect(description['path'], fixtureGitPackageSubpath);
  expect(description['resolved-ref'], fixtureGitRef);
  expect(description['url'], fixtureGitUrl);
  final config = File('${root.path}/.dart_tool/package_config.json');
  final entry = jsonObjects(
    jsonObject(jsonDecode(await config.readAsString()))['packages'],
  ).singleWhere((entry) => entry['name'] == fixtureGitPackageName);
  final selected = Directory.fromUri(
    config.uri.resolve(entry['rootUri'] as String),
  );
  final physical = await selected.resolveSymbolicLinks();
  expect(
    physical,
    p.joinAll([checkout.path, ...fixtureGitPackageSubpath.split('/')]),
  );
  return physical;
}

void _rejectNestedHeadHint(Object? hints, String selected) {
  final head = File(p.join(selected, '.git', 'HEAD'));
  expect(
    hints,
    isNot(contains(anyOf(contains(head.path), contains(head.uri.toString())))),
  );
}
