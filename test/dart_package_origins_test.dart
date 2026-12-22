import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

// Direct CLI/Inspection provenance assertions reuse hosted, path, Git, and
// workspace fixture owners so their physical preparation is not duplicated.
// Exact expected context hashes additionally require crypto, independently of production rendering.
// ignore_for_file: number-of-imports, number-of-external-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:crypto/crypto.dart';
import 'package:yaml/yaml.dart';

import '../tool/ci/fixture_pins.dart';

import 'support/dart_fixture.dart' show dartFixture;
import 'support/dart_package_fixtures.dart';
import 'support/dart_workspace_fixture.dart' show workspaceFixture;
import 'support/json_values.dart';

// Genuine Pub fixtures distinguish local self, path and workspace targets from
// hosted and Git origins even under broad policy ownership. Valid library/part
// mappings are paired with explicit unresolved outcomes for contradictory
// override metadata. Each callback owns its full physical origin/control setup.
// ignore: halstead-volume, source-lines-of-code, maintainability-index, cyclomatic-complexity
void main() {
  test('shared SDK and local targets retain each import and export', () async {
    const imports =
        "import 'dart:async';\nimport 'package:fixture/core/private.dart';";
    final root = await dartFixture(main: imports);
    final sibling = File('${root.path}/lib/app/nested/second.dart');
    await sibling.parent.create();
    await sibling.writeAsString(imports.replaceAll('import', 'export'));
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(
      edges.map(
        (edge) => (
          edge['source'],
          edge['kind'],
          jsonObject(edge['resolution'])['kind'],
        ),
      ),
      [
        ('lib/app/main.dart', 'import', 'builtin'),
        ('lib/app/main.dart', 'import', 'local'),
        ('lib/app/nested/second.dart', 'export', 'builtin'),
        ('lib/app/nested/second.dart', 'export', 'local'),
      ],
    );
    expect(report.payload['unknowns'], isEmpty);
  });

  test('direct package rules use physical aliases and canonical entries', () async {
    final root = await hostedFixture();
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final package = jsonObjects(
      jsonObject(jsonDecode(await configFile.readAsString()))['packages'],
    ).singleWhere((row) => row['name'] == 'collection');
    final physical = Directory.fromUri(
      configFile.uri.resolve(package['rootUri'] as String),
    ).uri.resolve('lib/collection.dart').toString();
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import '$physical';\nimport 'package:collection/collection.dart';\nimport 'package:collection/src/priority_queue.dart';\nimport 'package:fixture/core/private.dart';\n",
    );
    final policy = File('${root.path}/architecture.yaml');
    await policy.writeAsString('''${await policy.readAsString()}
forbidden_dependencies:
  whole:
    from: [{module: app}]
    to: [{dependency: package:collection}]
  entry:
    from: [{module: app}]
    to: [{dependency: package:collection, target_file: collection.dart}]
  local_is_not_named:
    from: [{module: app}]
    to: [{dependency: package:fixture}]
''');
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.payload['unknowns'], isEmpty);
    final direct = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'DEPENDENCY_FORBIDDEN');
    expect(
      direct.map((row) => [row['rule_pointer'], row['source_range']]),
      unorderedEquals([
        for (final (rule, line, end) in [
          ('whole', 1, physical.length + 11),
          ('entry', 1, physical.length + 11),
          ('whole', 2, 45),
          ('entry', 2, 45),
          ('whole', 3, 53),
        ])
          [
            '/forbidden_dependencies/$rule',
            {
              'path': 'lib/app/main.dart',
              'start': {'line': line, 'column': 1},
              'end': {'line': line, 'column': end},
            },
          ],
      ]),
    );
    expect(
      direct.every(
        (row) => (row['message'] as String).contains('package:collection'),
      ),
      isTrue,
    );
    final local = Directory('${root.path}/vendor/collection/lib');
    await local.create(recursive: true);
    await File('${local.parent.path}/pubspec.yaml').writeAsString(
      'name: collection\nversion: $fixtureCollectionVersion\nenvironment:\n  sdk: ^3.13.0\n',
    );
    await File('${local.path}/collection.dart')
        .writeAsString('class LocalCollection {}\n');
    final manifest = File('${root.path}/pubspec.yaml');
    await manifest.writeAsString(
      '${await manifest.readAsString()}dependency_overrides:\n  collection:\n    path: vendor/collection\n',
    );
    await File('${root.path}/lib/app/main.dart')
        .writeAsString("import 'package:collection/collection.dart';\n");
    await prepare(root);
    final overridden = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObject(
        jsonObjects(jsonObject(overridden.payload['facts'])['edges'])
            .single['resolution'],
      )['kind'],
      'local',
    );
    expect(
      jsonObjects(overridden.payload['violations'])
          .where((row) => row['code'] == 'DEPENDENCY_FORBIDDEN'),
      isEmpty,
    );
    expect(
      jsonObjects(overridden.payload['violations']).map((row) => row['code']),
      ['LOCAL_TARGET_OUTSIDE_SCOPE'],
    );
  });
  test('hosted reachability preserves physical alias proof and local controls', () async {
    final root = await hostedFixture();
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final package = jsonObjects(
      jsonObject(jsonDecode(await configFile.readAsString()))['packages'],
    ).singleWhere((row) => row['name'] == 'collection');
    final physical = Directory.fromUri(
      configFile.uri.resolve(package['rootUri'] as String),
    ).uri.resolve('lib/collection.dart').toString();
    await File('${root.path}/lib/app/main.dart')
        .writeAsString("import 'bridge.dart';\n");
    await File('${root.path}/lib/app/bridge.dart').writeAsString(
      "export '$physical';\nimport 'package:collection/collection.dart';\nimport 'package:fixture/core/private.dart';\nimport 'package:missing/unknown.dart';\n",
    );
    final original = await File('${root.path}/architecture.yaml')
        .readAsString();
    final rules = <String, Object?>{
      'hosted': {
        'from': [
          {'path': 'lib/app/main.dart'},
        ],
        'to': [
          {'dependency': 'package:collection'},
        ],
      },
      'local': {
        'from': [
          {'path': 'lib/app/main.dart'},
        ],
        'to': [
          {'dependency': 'package:fixture'},
        ],
      },
      'missing': {
        'from': [
          {'path': 'lib/app/main.dart'},
        ],
        'to': [
          {'dependency': 'package:missing'},
        ],
      },
    };
    await File('${root.path}/architecture.yaml').writeAsString(
      '$original\nforbidden_reachability: ${jsonEncode(rules)}\n',
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final originalFacts = jsonObjects(
      jsonObject(report.payload['facts'])['edges'],
    );
    expect(
      originalFacts.singleWhere(
        (row) =>
            row['source'] == 'lib/app/bridge.dart' &&
            row['specifier'] == 'package:fixture/core/private.dart',
      )['resolution'],
      {
        'kind': 'local',
        'path': 'lib/core/private.dart',
        'canonical_file_uri': File('${root.path}/lib/core/private.dart').uri
            .toString(),
        'via_path': null,
      },
    );
    expect(
      originalFacts.singleWhere(
        (row) =>
            row['source'] == 'lib/app/bridge.dart' &&
            row['specifier'] == 'package:missing/unknown.dart',
      )['resolution'],
      {'kind': 'unresolved'},
    );
    final findings = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN')
        .toList();
    expect(
      findings.map((row) => row['rule_pointer']),
      unorderedEquals(['/forbidden_reachability/hosted']),
    );
    final descriptor = {
      'excluded_paths': <String>[],
      'included_paths': ['./'],
      'options_paths': <String>[],
      'package_config_path': '.dart_tool/package_config.json',
      'root': './',
      'sdk_version': Platform.version.split(' ').first,
    };
    final context =
        'dart:app:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
    for (final (id, key, uri, line, end)
        in <(String, String, String, int, int)>[
          (
            'hosted',
            'package:collection',
            'package:collection/collection.dart',
            1,
            physical.length + 11,
          ),
        ]) {
      final finding = findings.singleWhere(
        (row) => row['rule_pointer'] == '/forbidden_reachability/$id',
      );
      expect(finding, {
        'witness': [
          for (final (source, target, targetOwner, kind, edgeLine, edgeEnd) in [
            (
              'lib/app/main.dart',
              'lib/app/bridge.dart',
              'app',
              'import',
              1,
              22,
            ),
            ('lib/app/bridge.dart', key, null, 'export', line, end),
          ])
            {
              'dependency': {
                'source': source,
                'target': target,
                'source_module_id': 'app',
                'target_module_id': targetOwner,
                'kind': kind,
                'branch': 0,
              },
              'project_id': 'app',
              'context_id': context,
              'source_range': {
                'path': source,
                'start': {'line': edgeLine, 'column': 1},
                'end': {'line': edgeLine, 'column': edgeEnd},
              },
            },
        ],
        'code': 'REACHABILITY_FORBIDDEN',
        'severity': 'error',
        'message':
            'Forbidden reachability rule "$id": "lib/app/main.dart" → "lib/app/bridge.dart" → dependency("$key", ${jsonEncode(uri)}). Edges: "lib/app/main.dart":1:1-1:22 (project "app", context "$context"); "lib/app/bridge.dart":$line:1-$line:$end (project "app", context "$context").',
        'rule_pointer': '/forbidden_reachability/$id',
        'path': 'lib/app/main.dart',
        'project_id': 'app',
        'source_range': {
          'path': 'lib/app/main.dart',
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': 22},
        },
        'recovery_hints': <String>[],
      });
    }
  });

  test(
    'self package identity remains local without an ordinary lock',
    () async {
      final root = await dartFixture(
        main: "import 'package:fixture/core/private.dart';",
      );
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(out, err));
      final report = jsonObject(jsonDecode(out.toString()));
      expect(exit, 1, reason: out.toString());
      expect(err.toString(), '');
      expect(out.toString().split('\n'), hasLength(2));
      expect(report['status'], 'negative');
      expect(jsonObject(report['payload'])['analysis_complete'], true);
      expect(
        jsonObject(
          jsonObjects(
            jsonObject(jsonObject(report['payload'])['facts'])['edges'],
          ).single['resolution'],
        )['kind'],
        'local',
      );
      expect(
        jsonObjects(jsonObject(report['payload'])['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
      expect(
        jsonObject(
          jsonObject(report['payload'])['input_identity'],
        )['rechecked'],
        true,
      );
    },
  );
  test('closed module allow checks every proved occurrence and preserves controls', () async {
    final root = await hostedFixture();
    final file = File('${root.path}/architecture.yaml');
    final original = await file.readAsString();
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import 'package:collection/collection.dart' if (dart.library.io) 'package:collection/collection.dart' if (dart.library.html) 'package:collection/collection.dart';\n"
      "export 'package:collection/collection.dart' if (dart.library.io) 'package:collection/collection.dart';\n"
      "import 'dart:io';\nimport '../core/private.dart';\nimport 'missing.dart';\n",
    );
    for (final (rule, pointers) in <(Map<String, Object?>, List<String>)>[
      ({}, []),
      (
        {'allow': <String>[]},
        ['allow', 'allow', 'allow', 'allow', 'allow', 'allow'],
      ),
      (
        {
          'allow': ['package:collection', 'dart:io'],
        },
        [],
      ),
      (
        {
          'allow': ['dart:io'],
        },
        ['allow', 'allow', 'allow', 'allow', 'allow'],
      ),
      (
        {
          'allow': ['package:collection', 'dart:io'],
          'deny': ['package:collection', 'package:collection'],
        },
        ['deny/0', 'deny/0', 'deny/0', 'deny/0', 'deny/0'],
      ),
    ]) {
      await file.writeAsString(
        '$original\nexternal_dependencies: ${jsonEncode({
          'modules': {'app': rule},
        })}\n',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      final violations = jsonObjects(report.payload['violations']);
      final named = violations
          .where((issue) => issue['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED')
          .toList();
      expect(
        named.map((issue) => issue['rule_pointer']),
        pointers.map(
          (pointer) => '/external_dependencies/modules/app/$pointer',
        ),
        reason: jsonEncode(report.payload),
      );
      expect(named.map((issue) => issue['source_range']), [
        if (pointers.isNotEmpty)
          for (final (line, end) in [
            (1, 163),
            (1, 163),
            (1, 163),
            (2, 103),
            (2, 103),
            if (pointers.length == 6) (3, 18),
          ])
            {
              'path': 'lib/app/main.dart',
              'start': {'line': line, 'column': 1},
              'end': {'line': line, 'column': end},
            },
      ]);
      expect(
        violations.where((issue) => issue['code'] == 'DEPENDENCY_NOT_ALLOWED'),
        hasLength(1),
      );
      expect(jsonObjects(report.payload['unknowns']), hasLength(1));
    }
    await file.writeAsString(
      '${original.replaceFirst('owns: [lib/app/]', 'owns: [lib/ordinary/]')}\nexternal_dependencies: {owners: {package:collection: core}, modules: {app: {allow: []}}}\n',
    );
    final unowned = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(unowned.payload['violations']).map((issue) => issue['code']),
      ['SOURCE_UNOWNED'],
    );
    await file.writeAsString(
      '$original\nexternal_dependencies: {modules: {app: {deny: [package:collection]}}}\n',
    );
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import 'dart:async' if (dart.library.io) 'package:collection/collection.dart';\n"
      "export 'dart:math' if (dart.library.html) 'package:collection/collection.dart';\n",
    );
    final conditional = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(conditional.payload['analysis_complete'], true);
    expect(
      jsonObjects(jsonObject(conditional.payload['facts'])['edges']).map(
        (edge) => {
          'kind': edge['kind'],
          'specifier': edge['specifier'],
          'resolution': edge['resolution'],
        },
      ),
      [
        {
          'kind': 'import',
          'specifier': 'dart:async',
          'resolution': {'kind': 'builtin', 'identity': 'dart:async'},
        },
        {
          'kind': 'import',
          'specifier': 'package:collection/collection.dart',
          'resolution': {
            'kind': 'external',
            'identity': 'package:collection/collection.dart',
          },
        },
        {
          'kind': 'export',
          'specifier': 'dart:math',
          'resolution': {'kind': 'builtin', 'identity': 'dart:math'},
        },
        {
          'kind': 'export',
          'specifier': 'package:collection/collection.dart',
          'resolution': {
            'kind': 'external',
            'identity': 'package:collection/collection.dart',
          },
        },
      ],
    );
    expect(
      jsonObjects(conditional.payload['violations']).map(
        (issue) => {
          'code': issue['code'],
          'rule_pointer': issue['rule_pointer'],
          'path': issue['path'],
          'project_id': issue['project_id'],
          'source_range': issue['source_range'],
        },
      ),
      [
        {
          'code': 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          'rule_pointer': '/external_dependencies/modules/app/deny/0',
          'path': 'lib/app/main.dart',
          'project_id': 'app',
          'source_range': {
            'path': 'lib/app/main.dart',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 79},
          },
        },
        {
          'code': 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          'rule_pointer': '/external_dependencies/modules/app/deny/0',
          'path': 'lib/app/main.dart',
          'project_id': 'app',
          'source_range': {
            'path': 'lib/app/main.dart',
            'start': {'line': 2, 'column': 1},
            'end': {'line': 2, 'column': 80},
          },
        },
      ],
    );
    expect(conditional.status, 'negative');
  });
  test('literal entry decisions follow genuine keys across imports exports and conditional spellings', () async {
    final root = await hostedFixture();
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await configFile.readAsString()));
    final entry = jsonObjects(config['packages'])
        .singleWhere((e) => e['name'] == 'collection');
    final physical = Directory.fromUri(
      configFile.uri.resolve(entry['rootUri'] as String),
    ).uri.resolve('lib/collection.dart').toString();
    final policy = File('${root.path}/architecture.yaml');
    final original = await policy.readAsString();
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import 'package:collection/collection.dart' if (dart.library.io) '$physical';\n"
      "export '$physical' if (dart.library.html) 'package:collection/collection.dart';\n"
      r"import 'pack\u0061ge:collection/collection.dart';"
      '\n'
      "import 'dart:io/io.dart';\n"
      "import 'package:fixture/core/private.dart';\n"
      "import 'package:missing/unknown.dart';\n",
    );
    List<Object?>? baselineInputs;
    for (final module in ['client', 'courier']) {
      for (final mode in ['name', 'literal']) {
        await policy.writeAsString(
          '${original.replaceFirst('id: app\n    responsibility:', 'id: $module\n    responsibility:')}\nexternal_dependencies: ${jsonEncode({
            'modules': {
              module: mode == 'name' ? {
                      'deny': ['package:collection', 'dart:io'],
                    } : {
                      'entrypoints': {
                        'package:collection': {
                          'specifiers': {
                            'allow': ['package:collection/collection.dart'],
                            'deny': [physical, physical],
                          },
                        },
                        'dart:io': {
                          'specifiers': {
                            'allow': ['dart:io'],
                          },
                        },
                        'package:fixture': {
                          'specifiers': {'allow': <String>[]},
                        },
                        'package:missing': {
                          'specifiers': {'allow': <String>[]},
                        },
                      },
                    },
            },
          })}\n',
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete', reason: jsonEncode(report.payload));
        final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(edges.map((edge) => jsonObject(edge['resolution'])['kind']), [
          'external',
          'external',
          'external',
          'external',
          'external',
          'builtin',
          'local',
          'unresolved',
        ], reason: jsonEncode(report.payload));
        expect(
          edges.take(5).map((edge) => edge['resolution']),
          everyElement({
            'kind': 'external',
            'identity': 'package:collection/collection.dart',
          }),
        );
        expect(edges[4]['specifier'], 'package:collection/collection.dart');
        final violations = jsonObjects(report.payload['violations']);
        final named = violations
            .where((v) => v['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED')
            .toList();
        final prefix = '/external_dependencies/modules/$module';
        expect(
          named.map((v) => v['rule_pointer']),
          mode == 'name'
              ? [
                  '$prefix/deny/0',
                  '$prefix/deny/0',
                  '$prefix/deny/0',
                  '$prefix/deny/0',
                  '$prefix/deny/0',
                  '$prefix/deny/1',
                ]
              : [
                  '$prefix/entrypoints/package:collection/specifiers/deny/0',
                  '$prefix/entrypoints/package:collection/specifiers/deny/0',
                  '$prefix/entrypoints/dart:io/specifiers/allow',
                ],
        );
        expect(
          named.map((v) => v['source_range']),
          (mode == 'name'
                  ? [edges[0], edges[1], edges[2], edges[3], edges[4], edges[5]]
                  : [edges[1], edges[2], edges[5]])
              .map((edge) => edge['source_range']),
        );
        expect(named.map((v) => v['project_id']), everyElement('app'));
        expect(
          violations.where((v) => v['code'] == 'DEPENDENCY_NOT_ALLOWED'),
          hasLength(1),
        );
        expect(jsonObjects(report.payload['unknowns']).map((v) => v['code']), [
          'UNRESOLVED_IMPORT',
        ]);
        final inputs = jsonObjects(
          jsonObject(report.payload['input_identity'])['inputs'],
        ).where((input) => input['kind'] != 'policy').toList();
        baselineInputs ??= inputs;
        expect(
          inputs,
          baselineInputs,
          reason: 'Literal-only rules add no native acquisition.',
        );
      }
    }
  });
  test('real hosted instance outside root is external', () async {
    final root = await hostedFixture();
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'ok', reason: jsonEncode(report.payload));
    expect(report.payload['analysis_complete'], true);
    expect(
      jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .single['resolution'],
      {'kind': 'external', 'identity': 'package:collection/collection.dart'},
    );
    final inputs = jsonObjects(
      jsonObject(report.payload['input_identity'])['inputs'],
    );
    expect(
      inputs.any((i) => jsonObject(i['location'])['path'] == 'pubspec.lock'),
      true,
    );
  });
  test('a genuine hosted part_of agrees with its imported library origin', () async {
    final root = await hostedPartFixture();
    final owner = File(
      '${root.path}/lib/app/vendor/fe/lib/src/exhaustiveness/types.dart',
    );
    const packageUri =
        'package:_fe_analyzer_shared/src/exhaustiveness/types.dart';
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import '$packageUri';\n"
      "import '${owner.uri}' if (dart.library.io) '$packageUri';\n"
      "export '$packageUri' if (dart.library.html) '${owner.uri}';\n",
    );
    final policy = File('${root.path}/architecture.yaml');
    await policy.writeAsString(
      (await policy.readAsString()).replaceFirst(
        'exclude: [lib/app/vendor/fe/lib/src/exhaustiveness/types.dart]',
        'exclude: []',
      ),
    );
    final original = await policy.readAsString();
    for (final field in ['deny', 'allow']) {
      await policy.writeAsString(
        '$original\nexternal_dependencies: {modules: {app: {$field: ${field == 'deny' ? '[package:_fe_analyzer_shared]' : '[]'}}}}\n',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(
        edges,
        isNotEmpty,
        reason: jsonEncode({
          'unknowns': jsonObjects(report.payload['unknowns']).take(5).toList(),
          'tool_errors': report.payload['tool_errors'],
        }),
      );
      final appEdges = edges.where((e) => e['source'] == 'lib/app/main.dart');
      final part = edges.singleWhere(
        (e) =>
            e['kind'] == 'part_of' &&
            e['source'] ==
                'lib/app/vendor/fe/lib/src/exhaustiveness/shapes/bool.dart',
      );
      expect(appEdges, hasLength(5));
      expect(appEdges.map((e) => e['kind']), [
        'import',
        'import',
        'import',
        'export',
        'export',
      ]);
      expect(
        appEdges.map((e) => jsonObject(e['resolution'])['kind']),
        everyElement('external'),
      );
      expect(
        appEdges.where((e) => e['specifier'] == owner.uri.toString()),
        hasLength(2),
      );
      expect(jsonObject(part['resolution'])['kind'], 'external');
      final forward = edges.where(
        (edge) =>
            edge['kind'] == 'part' &&
            edge['source'] ==
                'lib/app/vendor/fe/lib/src/exhaustiveness/types.dart',
      );
      expect(forward, isNotEmpty);
      expect(
        forward.map((edge) => jsonObject(edge['resolution'])['kind']),
        everyElement('external'),
      );
      final violations = jsonObjects(report.payload['violations']);
      _expectPackageDeniedEdges(
        [...appEdges, part, ...forward],
        violations,
        pointer: field == 'deny' ? 'deny/0' : 'allow',
      );
    }
  });
  test('hosted instance inside broad ownership remains external through a relative URI', () async {
    final root = await hostedFixture();
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await configFile.readAsString()));
    final entry = jsonObjects(config['packages'])
        .singleWhere((e) => e['name'] == 'collection');
    final original = Directory(
      Uri.parse(entry['rootUri'] as String).toFilePath(),
    );
    final copied = Directory('${root.path}/lib/app/vendor/collection');
    await copyTree(original, copied);
    // Installed sources are real; their development-only lints are outside
    // this fixture's prepared dependency closure.
    for (final entity in copied.listSync(recursive: true)) {
      if (entity is File &&
          entity.uri.pathSegments.last == 'analysis_options.yaml') {
        await entity.writeAsString('{}');
      }
    }
    entry['rootUri'] = '../lib/app/vendor/collection/';
    final policy = File('${root.path}/architecture.yaml');
    await policy.writeAsString(
      (await policy.readAsString()).replaceFirst(
        'exclude: []',
        'exclude: [lib/app/vendor/]',
      ),
    );
    await configFile.writeAsString(jsonEncode(config));
    await File('${root.path}/lib/app/main.dart')
        .writeAsString("import 'vendor/collection/lib/collection.dart';");
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'ok', reason: jsonEncode(report.payload));
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    final app = edges.singleWhere((e) => e['source'] == 'lib/app/main.dart');
    expect(jsonObject(app['resolution'])['kind'], 'external');
    expect(report.payload['violations'], isEmpty);
  });

  test(
    'real pub workspace membership wins over hosted-looking constraints',
    () async {
      final root = await workspaceFixture();
      final app = File('${root.path}/packages/app/pubspec.yaml');
      await app.writeAsString(
        '${await app.readAsString()}dependencies:\n  core: ^1.0.0\n',
      );
      final core = File('${root.path}/packages/core/pubspec.yaml');
      await core.writeAsString('${await core.readAsString()}version: 1.0.0\n');
      await File('${root.path}/packages/app/lib/main.dart')
          .writeAsString("import 'package:core/value.g.dart';");
      await prepare(root);
      await addPackageDeny(root, ['package:core']);
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative', reason: jsonEncode(report.payload));
      expect(report.payload['analysis_complete'], true);
      expect(
        jsonObject(
          jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single['resolution'],
        )['kind'],
        'local',
      );
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
    },
  );

  test('effective local override cannot be relabeled by stale hosted lock metadata', () async {
    final root = await hostedFixture();
    await File('${root.path}/pubspec_overrides.yaml').writeAsString(
      'dependency_overrides:\n  collection:\n    path: ../different-collection\n',
    );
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
  });

  test(
    'real pub path package outside root remains a known local violation',
    () async {
      final root = await pathFixture();
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative', reason: jsonEncode(report.payload));
      expect(report.payload['analysis_complete'], true);
      final edge = jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .single;
      expect(jsonObject(edge['resolution'])['kind'], 'local');
      expect(jsonObject(edge['resolution'])['path'], isNull);
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'LOCAL_TARGET_OUTSIDE_SCOPE',
      );
    },
  );
  for (final (name, filename) in [
    ('declared', 'pubspec.yaml'),
    ('lock', 'pubspec.lock'),
  ]) {
    test('$name native path uses the actual alias parent target', () async {
      final root = await pathFixture();
      final config = File('${root.path}/.dart_tool/package_config.json');
      final entry = jsonObjects(
        jsonObject(jsonDecode(await config.readAsString()))['packages'],
      ).singleWhere((item) => item['name'] == 'outside_pkg');
      final dependency = Directory.fromUri(
        config.uri.resolve(entry['rootUri'] as String),
      );
      final alias = Link('${root.path}/native-alias');
      await alias.create(
        Platform.isWindows ? dependency.path : p.join(dependency.path, 'lib'),
      );
      final native = Platform.isWindows
          ? 'native-alias/lib/..'
          : 'native-alias/..';
      final spec = File('${root.path}/$filename');
      await spec.writeAsString(
        (await spec.readAsString()).replaceFirst(
          RegExp(r'path: [^\n]+'),
          'path: $native',
        ),
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative', reason: jsonEncode(report.payload));
      expect(report.payload['analysis_complete'], true);
      expect(
        jsonObject(
          jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single['resolution'],
        )['kind'],
        'local',
      );
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(
        jsonObjects(identity['aliases']),
        contains(
          equals({
            'observed_file_uri': '${root.uri}$native',
            'canonical_file_uri': File(await dependency.resolveSymbolicLinks())
                .uri
                .toString(),
          }),
        ),
      );
    });
  }
  test(
    'real remote Git checkout joins pinned commit and package subpath',
    () async {
      final root = await gitFixture();
      // Pub's package subpath remains slash-separated metadata on every host.
      expect(
        ((await readLockedPackage(root, fixtureGitPackageName))['description']
            as YamlMap)['path'],
        fixtureGitPackageSubpath,
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'ok', reason: jsonEncode(report.payload));
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .single['resolution'],
        {'kind': 'external', 'identity': 'package:path/path.dart'},
      );
    },
    skip: Platform.environment['ARCHWAY_PUB_GIT_FIXTURE'] == null
        ? 'Requires maintainer-prepared official Git fixture.'
        : false,
  );
}

void _expectPackageDeniedEdges(
  Iterable<Map<String, Object?>> edges,
  List<Map<String, Object?>> violations, {
  String pointer = 'deny/0',
}) {
  for (final edge in edges) {
    expect(
      violations,
      contains(
        predicate<Map<String, Object?>>(
          (item) =>
              item['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED' &&
              item['rule_pointer'] ==
                  '/external_dependencies/modules/app/$pointer' &&
              item['path'] == edge['source'] &&
              jsonEncode(item['source_range']) ==
                  jsonEncode(edge['source_range']),
        ),
      ),
    );
  }
}
