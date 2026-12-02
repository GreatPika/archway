import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
// Capability inputs come from the locked dependency, not production admission.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/experiments.dart';

import 'support/json_values.dart';

// Actual analyzer contexts retain exact directive spans and known violations
// through sibling failure, conditionals and part-owner gaps. Prepared mapping,
// language and SDK controls forbid unsupported evidence from becoming clean.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  test('rejected first descriptor retains the healthy sibling and independent denial', () async {
    final root = await siblingContextFixture();
    for (final rejected in [null, 'a', 'z']) {
      for (final name in ['a', 'z']) {
        await File('${root.path}/$name/analysis_options.yaml').writeAsString(
          name == rejected
              ? 'plugins:\n  custom_analyzer:\n    path: tools/custom_analyzer\n'
              : 'analyzer:\n  language:\n    strict-casts: true\n',
        );
      }
      final report = await Inspection().check(RepositorySelection(root.path));
      final paths = jsonObjects(report.payload['violations'])
          .map((v) => v['path'])
          .toSet();
      expect(paths, contains('m/lib/entry.dart'));
      for (final name in ['a', 'z']) {
        expect(paths.contains('$name/lib/entry.dart'), name != rejected);
      }
      final projects = jsonObjects(
        jsonObject(report.payload['coverage'])['projects'],
      );
      expect(
        jsonObjects(projects.first['contexts']),
        hasLength(rejected == null ? 2 : 1),
      );
      expect(
        jsonObjects(projects.first['contexts'])
            .map((context) => jsonObject(context['descriptor'])['root'])
            .toSet(),
        {
          for (final name in ['a', 'z'])
            if (name != rejected) name,
        },
      );
      if (rejected != null) {
        final rows = jsonObjects(
          jsonObject(report.payload['coverage'])['files'],
        );
        final rejectedRows = rows
            .where((row) => (row['path'] as String).startsWith('$rejected/'))
            .toList();
        expect(
          rejectedRows.map((row) => row['path']),
          unorderedEquals([
            '$rejected/lib/entry.dart',
            '$rejected/lib/helper.dart',
            '$rejected/lib/value.dart',
          ]),
        );
        expect(
          rejectedRows.every((row) => jsonObjects(row['candidates']).isEmpty),
          true,
        );
      }

      expect(report.status, rejected == null ? 'negative' : 'incomplete');
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    }
  });
  test(
    'prepared Dart import checks its physical boundary and CLI envelope',
    () async {
      final languageVersion = Platform.version.split('.').take(2).join('.');
      final root = await dartFixture(
        policy: layeredPolicy,
        languageVersion: languageVersion,
        main:
            "// @dart=$languageVersion\nimport '../core/private.dart' "
            "if (dart.library.io) '../core/private.dart';\n",
      );
      final prepared = await Process.run(Platform.resolvedExecutable, [
        '--suppress-analytics',
        'pub',
        'get',
        '--offline',
      ], workingDirectory: root.path);
      expect(
        prepared.exitCode,
        0,
        reason: '${prepared.stdout}\n${prepared.stderr}',
      );
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
      ], CliStreams(out, err));
      final report = jsonObject(jsonDecode(out.toString()));
      expect(exit, 1, reason: jsonEncode(report));
      expect(err.toString(), '');
      expect(out.toString().split('\n'), hasLength(2));
      expect(report['status'], 'negative');
      expect(report['exit_code'], 1);
      expect(jsonObject(report['payload'])['analysis_complete'], true);
      expect(jsonObject(report['payload'])['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
      final edge = jsonObjects(
        jsonObject(jsonObject(report['payload'])['facts'])['edges'],
      ).single;
      expect(edge['source'], 'lib/app/main.dart');
      expect(edge['source_range'], {
        'path': 'lib/app/main.dart',
        'start': {'line': 2, 'column': 1},
        'end': {'line': 2, 'column': 75},
      });
      expect(edge['kind'], 'import');
      expect(edge['specifier'], '../core/private.dart');
      expect(edge['resolution'], {
        'kind': 'local',
        'path': 'lib/core/private.dart',
        'canonical_file_uri': File('${root.path}/lib/core/private.dart').uri
            .toString(),
        'via_path': null,
      });
      expect(
        jsonObjects(jsonObject(report['payload'])['violations']).single['code'],
        'LAYER_DEPENDENCY_NOT_ALLOWED',
      );
      expect(
        jsonObjects(jsonObject(report['payload'])['violations'])
            .single['rule_pointer'],
        '/subsystems/1/layers',
      );
      expect(jsonObject(report['payload'])['unknowns'], isEmpty);
      expect(jsonObject(report['payload'])['tool_errors'], isEmpty);
      expect(
        jsonObject(
          jsonObject(report['payload'])['input_identity'],
        )['rechecked'],
        true,
      );
      expect(
        jsonObject(report['tool_versions'])['dart_sdk'],
        Platform.version.split(' ').first,
      );
      final sdkMetadata = File.fromUri(
        File(Platform.resolvedExecutable).uri.resolve('../version'),
      );
      expect(
        await sdkMetadata.readAsString().then((value) => value.trim()),
        Platform.version.split(' ').first,
      );
      expect(
        jsonObject(jsonObject(report['payload'])['input_identity'])['inputs'],
        contains(
          allOf(
            containsPair('location', {
              'kind': 'external',
              'canonical_file_uri': File(
                await sdkMetadata.resolveSymbolicLinks(),
              ).uri.toString(),
            }),
            containsPair(
              'hash',
              'sha256:${sha256.convert(await sdkMetadata.readAsBytes())}',
            ),
          ),
        ),
      );
    },
  );
  test('conditional branches retain unique facts and diagnostics at distinct spans', () async {
    final root = await dartFixture(
      main:
          "import '../core/private.dart' if (dart.library.io) '../core/private.dart';\n"
          "import '../core/private.dart';\n"
          "export '../core/private.dart' if (dart.library.html) '../core/other.dart';\n"
          "export '../core/missing.dart' if (dart.library.io) '../core/missing.dart';\n"
          "export '../core/missing.dart';\n",
    );
    await File('${root.path}/lib/core/other.dart')
        .writeAsString('class Other {}\n');
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(report.payload['analysis_complete'], false);
    expect(report.payload['observed'], {
      'files': 3,
      'analyzed_files': 3,
      'edges': 6,
    });
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(
      edges.map(
        (e) => [
          jsonObject(jsonObject(e['source_range'])['start'])['line'],
          e['kind'],
          e['specifier'],
          jsonObject(e['resolution'])['kind'],
        ],
      ),
      [
        [1, 'import', '../core/private.dart', 'local'],
        [2, 'import', '../core/private.dart', 'local'],
        [3, 'export', '../core/other.dart', 'local'],
        [3, 'export', '../core/private.dart', 'local'],
        [4, 'export', '../core/missing.dart', 'unresolved'],
        [5, 'export', '../core/missing.dart', 'unresolved'],
      ],
    );
    expect(
      jsonObjects(report.payload['violations']).map(
        (d) => [
          jsonObject(jsonObject(d['source_range'])['start'])['line'],
          d['code'],
        ],
      ),
      [
        [1, 'DEPENDENCY_NOT_ALLOWED'],
        [2, 'DEPENDENCY_NOT_ALLOWED'],
        [3, 'DEPENDENCY_NOT_ALLOWED'],
      ],
    );
    expect(
      jsonObjects(report.payload['unknowns']).map(
        (d) => [
          jsonObject(jsonObject(d['source_range'])['start'])['line'],
          d['code'],
        ],
      ),
      [
        [4, 'UNRESOLVED_IMPORT'],
        [5, 'UNRESOLVED_IMPORT'],
      ],
    );
    expect(report.payload['tool_errors'], isEmpty);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  test('every conditional export branch keeps known violations beside missing targets', () async {
    final root = await dartFixture(
      main: "export '../core/private.dart' if (dart.library.html) '../core/missing.dart';\n",
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.map((e) => e['specifier']), [
      '../core/missing.dart',
      '../core/private.dart',
    ]);
    expect(edges.map((e) => jsonObject(e['resolution'])['kind']), [
      'unresolved',
      'local',
    ]);
    expect(
      jsonObjects(report.payload['unknowns']).map((e) => e['code']),
      contains('UNRESOLVED_IMPORT'),
    );
    final inputs = jsonObjects(
      jsonObject(report.payload['input_identity'])['inputs'],
    );
    expect(
      inputs.any(
        (i) =>
            jsonObject(i['location'])['path'] == 'lib/core/missing.dart' &&
            i['presence'] == 'absent',
      ),
      true,
    );
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  test('multiple actual Dart contexts carry independently hashed option descriptors', () async {
    final root = await dartFixture(
      main: 'class App {}',
      policy: dartPolicy.replaceFirst(
        'package_roots: [./]',
        'package_roots: [lib/app, lib/core]',
      ),
    );
    await File('${root.path}/shared.yaml')
        .writeAsString('analyzer:\n  language:\n    strict-casts: true\n');
    for (final name in ['app', 'core']) {
      await Directory('${root.path}/lib/$name/.dart_tool').create();
      await File('${root.path}/lib/$name/.dart_tool/package_config.json')
          .writeAsString(
            jsonEncode({
              'configVersion': 2,
              'packages': [
                {
                  'name': name,
                  'rootUri': '../',
                  'packageUri': './',
                  'languageVersion': '3.13',
                },
              ],
            }),
          );
      await File('${root.path}/lib/$name/analysis_options.yaml')
          .writeAsString('include: ../../shared.yaml\n');
    }
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'ok', reason: jsonEncode(report.payload));
    final coverage = jsonObject(report.payload['coverage']);
    final contexts = jsonObjects(
      jsonObjects(coverage['projects']).single['contexts'],
    );
    expect(contexts, hasLength(2));
    for (final name in ['app', 'core']) {
      final descriptor = {
        'excluded_paths': <String>[],
        'included_paths': ['lib/$name'],
        'options_paths': ['lib/$name/analysis_options.yaml', 'shared.yaml'],
        'package_config_path': 'lib/$name/.dart_tool/package_config.json',
        'root': 'lib/$name',
        'sdk_version': Platform.version.split(' ').first,
      };
      final context = contexts.singleWhere(
        (c) => jsonObject(c['descriptor'])['root'] == 'lib/$name',
      );
      expect(context['descriptor'], descriptor);
      expect(
        context['context_id'],
        'dart:app:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}',
      );
    }
    final rows = jsonObjects(coverage['files']);
    expect(rows.every((f) => f['assignment'] == 'assigned'), true);
    expect(
      rows.map((f) => f['context_id']).toSet(),
      contexts.map((c) => c['context_id']).toSet(),
    );
  });

  for (final direction in ['direct', 'part', 'part_of']) {
    test(
      'named parts retain physical source owners and directed public policy: $direction',
      () async {
        var policy = layeredPolicy
            .replaceFirst(
              '    allows: []\n    public: []',
              '    allows: [app]\n    public: [lib/core/private.dart]',
            )
            .replaceFirst('    public: []', '    public: [lib/app/main.dart]');
        if (direction == 'part_of') {
          policy = policy
              .replaceFirst('first, members: [core]', 'first, members: [inner]')
              .replaceFirst('last, members: [inner]', 'last, members: [core]');
        }
        final root = await dartFixture(
          policy: direction == 'direct' ? dartPolicy : policy,
          main: "library named_app; part '../core/private.dart';\n",
        );
        await File('${root.path}/lib/core/private.dart')
            .writeAsString('part of named_app; class Thing {}\n');
        final report = await Inspection().check(RepositorySelection(root.path));
        expect(
          report.status,
          'negative',
          reason: jsonEncode(report.payload['tool_errors']),
        );
        expect(report.payload['analysis_complete'], true);
        final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(
          edges.map(
            (e) => [
              e['source'],
              e['kind'],
              jsonObject(e['resolution'])['path'],
            ],
          ),
          [
            ['lib/app/main.dart', 'part', 'lib/core/private.dart'],
            ['lib/core/private.dart', 'part_of', 'lib/app/main.dart'],
          ],
        );
        expect(
          jsonObjects(report.payload['violations'])
              .map((d) => [d['path'], d['code']]),
          [
            if (direction != 'part_of')
              [
                'lib/app/main.dart',
                direction == 'direct'
                    ? 'DEPENDENCY_NOT_ALLOWED'
                    : 'LAYER_DEPENDENCY_NOT_ALLOWED',
              ],
            if (direction != 'part')
              [
                'lib/core/private.dart',
                direction == 'direct'
                    ? 'DEPENDENCY_NOT_ALLOWED'
                    : 'LAYER_DEPENDENCY_NOT_ALLOWED',
              ],
          ],
        );
      },
    );
  }
  test('an unimported prepared dependency prevents a false unique part owner', () async {
    final root = await dartFixture(
      main: "library named_app; part '../core/private.dart';\n",
      policy: dartPolicy.replaceFirst('exclude: []', 'exclude: [lib/core/]'),
    );
    await File('${root.path}/lib/core/private.dart')
        .writeAsString('part of named_app;');
    final dependency = await Directory.systemTemp.createTemp(
      'archway-dart-dependency-',
    );
    addTearDown(() => dependency.delete(recursive: true));
    await File('${dependency.path}/other.dart').writeAsString(
      "library named_app; part '${File('${root.path}/lib/core/private.dart').uri}';",
    );
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await configFile.readAsString()));
    jsonObjects(config['packages']).add({
      'name': 'other',
      'rootUri': dependency.uri.toString(),
      'packageUri': './',
      'languageVersion': '3.13',
    });
    await configFile.writeAsString(jsonEncode(config));
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'LOCAL_TARGET_EXCLUDED',
    );
    expect(
      jsonObjects(report.payload['unknowns']).map((d) => d['code']),
      contains('DART_PART_OWNER_UNPROVEN'),
    );
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  test(
    'a physical part cannot masquerade as a standalone imported library',
    () async {
      final root = await dartFixture();
      await File('${root.path}/lib/core/api.dart')
          .writeAsString("part 'private.dart';");
      await File('${root.path}/lib/core/private.dart')
          .writeAsString("part of 'api.dart'; class Thing {}");
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['unknowns']).map((d) => d['code']),
        contains('UNRESOLVED_IMPORT'),
      );
      final import = jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .first;
      expect(import['resolution'], {'kind': 'unresolved'});
    },
  );

  test(
    'an empty prepared package map cannot certify a declared Dart package',
    () async {
      final root = await dartFixture();
      await File('${root.path}/.dart_tool/package_config.json')
          .writeAsString('{"configVersion":2,"packages":[]}');
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['tool_errors']).map((d) => d['code']),
        contains('DART_ANALYSIS_FAILED'),
      );
      expect(
        jsonObject(report.payload['coverage'])['files'],
        everyElement(containsPair('assignment', 'failed')),
      );
    },
  );

  final capability = ExperimentStatus.currentVersion;
  final selected = Platform.version.split('.');
  for (final version in {
    '${capability.major}.${capability.minor + 1}',
    '${selected[0]}.${int.parse(selected[1]) + 1}',
  }) {
    test(
      'unsupported package language $version cannot silently use the pinned parser',
      () async {
        final root = await dartFixture();
        final configFile = File('${root.path}/.dart_tool/package_config.json');
        final config = jsonObject(jsonDecode(await configFile.readAsString()));
        jsonObjects(config['packages'])[0]['languageVersion'] = version;
        await configFile.writeAsString(jsonEncode(config));
        final report = await Inspection().check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        expect(report.payload['analysis_complete'], false);
        expect(
          jsonObjects(report.payload['tool_errors'])
              .map((error) => error['code']),
          contains('DART_ANALYSIS_FAILED'),
        );
        expect(
          report.toolVersions['dart_sdk'],
          Platform.version.split(' ').first,
        );
      },
    );
  }

  test(
    'a per-file language override cannot exceed its prepared package version',
    () async {
      final root = await dartFixture(
        policy: layeredPolicy,
        main: "// @dart=3.13\nimport '../core/private.dart';\n",
      );
      final configFile = File('${root.path}/.dart_tool/package_config.json');
      final config = jsonObject(jsonDecode(await configFile.readAsString()));
      jsonObjects(config['packages'])[0]['languageVersion'] = '3.12';
      await configFile.writeAsString(jsonEncode(config));
      await File('${root.path}/lib/app/unsupported.dart').writeAsString(
        '// @dart=${capability.major}.${capability.minor + 1}\n'
        'class FutureLanguage {}',
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'LAYER_DEPENDENCY_NOT_ALLOWED',
      );
      expect(
        jsonObjects(report.payload['unknowns']).any(
          (d) =>
              d['code'] == 'UNSUPPORTED_ANALYSIS_CONFIGURATION' &&
              d['path'] == 'lib/app/main.dart',
        ),
        true,
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .any((d) => d['path'] == 'lib/app/unsupported.dart'),
        true,
      );
    },
  );
  test('explicit SDK imports use verified physical SDK provenance without synthetic edges', () async {
    final root = await dartFixture(
      main: "import 'dart:io';\nimport 'dart:io/io.dart';\nimport 'dart:async';\n",
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'ok');
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.map((edge) => edge['resolution']), [
      {'kind': 'builtin', 'identity': 'dart:io'},
      {'kind': 'builtin', 'identity': 'dart:io/io.dart'},
      {'kind': 'builtin', 'identity': 'dart:async'},
    ]);
    expect(report.payload['observed'], {
      'files': 2,
      'analyzed_files': 2,
      'edges': 3,
    });
    for (final (targets, lines, pointer) in <(String, List<int>, String?)>[
      ('{deny: [lib/io/../io/io.dart, lib/io/io.dart]}', [1, 2], 'deny/0'),
      ('{allow: [lib/io/io.dart]}', [], null),
      ('{allow: [io.dart]}', [1, 2], 'allow'),
      ('{allow: []}', [1, 2], 'allow'),
    ]) {
      await File('${root.path}/architecture.yaml').writeAsString(
        '$dartPolicy\nexternal_dependencies: {modules: {app: {entrypoints: {dart:io: {targets: $targets}}}}}\n',
      );
      final selected = await Inspection().check(RepositorySelection(root.path));
      expect(selected.status, lines.isEmpty ? 'ok' : 'negative');
      expect(selected.payload['analysis_complete'], true);
      expect(jsonObject(selected.payload['facts'])['edges'], edges);
      expect(selected.payload['observed'], report.payload['observed']);
      expect(
        jsonObjects(jsonObject(selected.payload['input_identity'])['inputs'])
            .where((input) => input['kind'] != 'policy'),
        jsonObjects(jsonObject(report.payload['input_identity'])['inputs'])
            .where((input) => input['kind'] != 'policy'),
      );
      expect(jsonObject(selected.payload['input_identity'])['rechecked'], true);
      expect(
        jsonObject(selected.payload['input_identity'])['changed_inputs'],
        isEmpty,
      );
      expect(selected.payload['unknowns'], isEmpty);
      expect(selected.payload['tool_errors'], isEmpty);
      final findings = jsonObjects(selected.payload['violations']);
      expect(findings.map((v) => v['rule_pointer']), [
        for (final _ in lines)
          '/external_dependencies/modules/app/entrypoints/dart:io/targets/$pointer',
      ]);
      expect(findings.map((v) => v['source_range']), [
        for (final line in lines)
          {
            'path': 'lib/app/main.dart',
            'start': {'line': line, 'column': 1},
            'end': {'line': line, 'column': line == 1 ? 18 : 26},
          },
      ]);
      expect(findings.map((v) => v['project_id']), everyElement('app'));
      expect(findings.map((v) => v['path']), everyElement('lib/app/main.dart'));
      expect(
        findings.map((v) => v['code']),
        everyElement('EXTERNAL_DEPENDENCY_NOT_ALLOWED'),
      );
    }
    await File('${root.path}/architecture.yaml').writeAsString(
      '$dartPolicy\nexternal_dependencies:\n  modules:\n    app:\n'
      '      deny: [dart:io, dart:io]\n',
    );
    final denied = await Inspection().check(RepositorySelection(root.path));
    expect(denied.status, 'negative');
    expect(denied.payload['analysis_complete'], true);
    expect(jsonObject(denied.payload['facts'])['edges'], edges);
    expect(
      jsonObjects(denied.payload['violations']).map(
        (issue) => [
          issue['code'],
          issue['rule_pointer'],
          jsonObject(jsonObject(issue['source_range'])['start'])['line'],
        ],
      ),
      [
        [
          'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          '/external_dependencies/modules/app/deny/0',
          1,
        ],
        [
          'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          '/external_dependencies/modules/app/deny/0',
          2,
        ],
      ],
    );
    expect(denied.payload['unknowns'], isEmpty);
    expect(denied.payload['tool_errors'], isEmpty);
    await File('${root.path}/architecture.yaml').writeAsString(
      '$dartPolicy\nexternal_dependencies: {modules: {app: {entrypoints: {dart:io: {targets: {deny: [lib/io/io.dart]}}}}}}\n',
    );
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import 'dart:io';\nimport 'dart:io/io.dart';\nimport 'dart:async';\n"
      "import 'dart:ordinary_missing';\nimport 'dart:io/ordinary_missing.dart';\n",
    );
    final missing = await Inspection().check(RepositorySelection(root.path));
    expect(missing.status, 'incomplete');
    expect(jsonObjects(missing.payload['violations']), hasLength(2));
    expect(
      jsonObjects(jsonObject(missing.payload['facts'])['edges'])
          .skip(3)
          .map((edge) => edge['resolution']),
      [
        {'kind': 'unresolved'},
        {'kind': 'unresolved'},
      ],
    );
    expect(jsonObjects(missing.payload['unknowns']), hasLength(2));
  });
}

const dartPolicy = '''
version: 1
projects:
  - id: app
    adapter: dart
    package_roots: [./]
scope: [lib/]
exclude: []
nodes:
  - id: app
    responsibility: Application
    owns: [lib/app/]
    allows: []
    public: []
  - id: core
    responsibility: Core
    owns: [lib/core/]
    allows: []
    public: []
''';

// Build policy, package metadata, and source files together before exposing the fixture.
// ignore: halstead-volume
Future<Directory> dartFixture({
  String? main,
  String? policy,
  String languageVersion = '3.13',
}) async {
  final temporary = await Directory.systemTemp.createTemp('archway-dart-');
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  await Directory('${root.path}/lib/app').create(recursive: true);
  await Directory('${root.path}/lib/core').create(recursive: true);
  await Directory('${root.path}/.dart_tool').create();
  await File('${root.path}/architecture.yaml')
      .writeAsString(policy ?? dartPolicy);
  await File('${root.path}/pubspec.yaml').writeAsString(
    'name: fixture\nenvironment:\n  sdk: ">=$languageVersion.0 <4.0.0"\n',
  );
  await File('${root.path}/.dart_tool/package_config.json').writeAsString(
    jsonEncode({
      'configVersion': 2,
      'packages': [
        {
          'name': 'fixture',
          'rootUri': '../',
          'packageUri': 'lib/',
          'languageVersion': languageVersion,
        },
      ],
      'generator': 'pub',
      'generatorVersion': '3.13.3',
    }),
  );
  await File('${root.path}/lib/app/main.dart')
      .writeAsString(main ?? "import '../core/private.dart';\n");
  await File('${root.path}/lib/core/private.dart')
      .writeAsString('class Thing {}\n');
  return root;
}

// Real acquisition and lifecycle cases share the same nested, unlayered policy.
final hierarchyPolicy = dartPolicy
    .replaceFirst('version: 1', 'version: 2')
    .replaceFirst(
      'nodes:',
      'subsystems: [{id: inner, responsibility: Inner, parent: outer}, {id: outer, responsibility: Outer}]\nnodes:',
    )
    .replaceFirst(
      'nodes:\n  - id: app',
      'nodes:\n  - id: app\n    parent: inner',
    );

// Direct grants exist; the outer local order takes precedence over publicity.
final layeredPolicy = hierarchyPolicy
    .replaceFirst('allows: []', 'allows: [core]')
    .replaceFirst(
      '    responsibility: Core',
      '    parent: outer\n    responsibility: Core',
    )
    .replaceFirst(
      '{id: outer, responsibility: Outer}',
      '{id: outer, responsibility: Outer, layers: [{id: first, members: [core]}, {id: last, members: [inner]}]}',
    );

// Three prepared ordinary packages produce two genuine sibling contexts in one
// declared project and an independent denial, without a resolver or installer.
Future<Directory> siblingContextFixture() async {
  final temporary = await Directory.systemTemp.createTemp('archway-siblings-');
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  for (final name in ['a', 'm', 'z']) {
    await _writeSiblingPackage(root, name);
  }
  await File('${root.path}/architecture.yaml').writeAsString('''version: 1
projects:
  - id: combined
    adapter: dart
    package_roots: [a/, z/]
  - id: independent
    adapter: dart
    package_roots: [m/]
scope: [a/lib/, m/lib/, z/lib/]
exclude: []
nodes:
  - id: owners
    responsibility: Owning libraries and parts
    owns: [a/lib/entry.dart, a/lib/helper.dart, m/lib/entry.dart, m/lib/helper.dart, z/lib/entry.dart, z/lib/helper.dart]
    allows: []
    public: []
  - id: values
    responsibility: Values
    owns: [a/lib/value.dart, m/lib/value.dart, z/lib/value.dart]
    allows: []
    public: []
''');
  return root;
}

// Materialize one ordinary package with its own analyzer inputs and part files.
Future<void> _writeSiblingPackage(Directory root, String name) async {
  await Directory('${root.path}/$name/lib').create(recursive: true);
  await Directory('${root.path}/$name/.dart_tool').create();
  await File('${root.path}/$name/pubspec.yaml').writeAsString(
    'name: fixture_$name\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
  );
  await File('${root.path}/$name/.dart_tool/package_config.json').writeAsString(
    jsonEncode({
      'configVersion': 2,
      'packages': [
        {
          'name': 'fixture_$name',
          'rootUri': '../',
          'packageUri': 'lib/',
          'languageVersion': '3.13',
        },
      ],
      'generator': 'pub',
      'generatorVersion': '3.13.3',
    }),
  );
  await File('${root.path}/$name/analysis_options.yaml')
      .writeAsString('analyzer:\n  language:\n    strict-casts: true\n');
  await File('${root.path}/$name/lib/entry.dart').writeAsString(
    "import 'value.dart';\npart 'helper.dart';\nint entry() => value + offset;\n",
  );
  await File('${root.path}/$name/lib/helper.dart')
      .writeAsString("part of 'entry.dart';\nconst offset = 10;\n");
  await File('${root.path}/$name/lib/value.dart')
      .writeAsString('const value = 23;\n');
}
