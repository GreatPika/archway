import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

// Direct CLI/Inspection Flutter checks reuse policy, isolated Git and package
// copy fixtures with pinned metadata, path operations and JSON assertions.
// ignore_for_file: number-of-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:crypto/crypto.dart';

import '../tool/ci/fixture_pins.dart';
import 'support/dart_fixture.dart' show dartPolicy;
import 'support/dart_package_fixtures.dart' show copyTree, isolatedGit;
import 'support/json_values.dart';

// This suite uses a real, separately prepared Flutter project. Preparation may
// fetch dependencies; Inspection.check and CLI.run below never prepare it.
final prepared = Platform.environment['ARCHWAY_FLUTTER_FIXTURE'];

// Register Flutter package, embedder, metadata, and refusal scenarios together under the same optional fixture requirements.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test(
    'Flutter reachability retains selected SDK package and embedder identities',
    () async {
      final root = await flutterFixture("import 'bridge.dart';\n");
      await File('${root.path}/lib/app/bridge.dart').writeAsString(
        "import 'package:flutter/foundation.dart';\nimport 'package:flutter_test/flutter_test.dart';\nimport 'dart:ui';\nimport 'dart:nativewrappers';\nimport '../core/private.dart';\nimport 'package:missing/unknown.dart';\n",
      );
      final original = dartPolicy;
      final rules = <String, Object?>{
        'flutter': {
          'from': [
            {'path': 'lib/app/main.dart'},
          ],
          'to': [
            {'dependency': 'package:flutter'},
          ],
        },
        'flutter_test': {
          'from': [
            {'path': 'lib/app/main.dart'},
          ],
          'to': [
            {'dependency': 'package:flutter_test'},
          ],
        },
        'ui': {
          'from': [
            {'path': 'lib/app/main.dart'},
          ],
          'to': [
            {'dependency': 'dart:ui'},
          ],
        },
        'nativewrappers': {
          'from': [
            {'path': 'lib/app/main.dart'},
          ],
          'to': [
            {'dependency': 'dart:nativewrappers'},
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
              row['specifier'] == '../core/private.dart',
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
        unorderedEquals([
          '/forbidden_reachability/flutter',
          '/forbidden_reachability/flutter_test',
          '/forbidden_reachability/ui',
          '/forbidden_reachability/nativewrappers',
        ]),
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
              'flutter',
              'package:flutter',
              'package:flutter/foundation.dart',
              1,
              42,
            ),
            (
              'flutter_test',
              'package:flutter_test',
              'package:flutter_test/flutter_test.dart',
              2,
              49,
            ),
            ('ui', 'dart:ui', 'dart:ui', 3, 18),
            (
              'nativewrappers',
              'dart:nativewrappers',
              'dart:nativewrappers',
              4,
              30,
            ),
          ]) {
        final finding = findings.singleWhere(
          (row) => row['rule_pointer'] == '/forbidden_reachability/$id',
        );
        expect(finding, {
          'witness': [
            for (final (source, target, targetOwner, edgeLine, endColumn) in [
              ('lib/app/main.dart', 'lib/app/bridge.dart', 'app', 1, 22),
              ('lib/app/bridge.dart', key, null, line, end),
            ])
              {
                'dependency': {
                  'source': source,
                  'target': target,
                  'source_module_id': 'app',
                  'target_module_id': targetOwner,
                  'kind': 'import',
                  'branch': 0,
                },
                'project_id': 'app',
                'context_id': context,
                'source_range': {
                  'path': source,
                  'start': {'line': edgeLine, 'column': 1},
                  'end': {'line': edgeLine, 'column': endColumn},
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
    },
    skip: prepared == null
        ? 'Set ARCHWAY_FLUTTER_FIXTURE to a real prepared compatible Flutter project.'
        : false,
  );

  test(
    'verified Flutter SDK packages and embedder keys follow exact module rules',
    () async {
      final root = await flutterFixture(
        "import 'package:flutter/foundation.dart';\n"
        "import 'package:flutter_test/flutter_test.dart';\n"
        "import 'dart:ui';\n"
        "import 'dart:nativewrappers';\n",
      );
      final out = StringBuffer(), err = StringBuffer();
      final policy = File('${root.path}/architecture.yaml');
      final original = await policy.readAsString();
      const keys = [
        'package:flutter',
        'package:flutter_test',
        'dart:ui',
        'dart:nativewrappers',
      ];
      const resolutions = [
        {'kind': 'builtin', 'identity': 'package:flutter/foundation.dart'},
        {
          'kind': 'builtin',
          'identity': 'package:flutter_test/flutter_test.dart',
        },
        {'kind': 'builtin', 'identity': 'dart:ui'},
        {'kind': 'builtin', 'identity': 'dart:nativewrappers'},
      ];
      List<Map<String, Object?>>? baselineInputs;
      for (final (rule, owners, deniedLines, pointers)
          in <(String?, String, List<int>, List<String>)>[
            (null, '{}', [], []),
            (
              '{entrypoints: {dart:ui: {targets: {deny: [ui/../ui/ui.dart, ui/ui.dart]}}, dart:nativewrappers: {targets: {allow: []}}}}',
              '{}',
              [3, 4],
              [
                'entrypoints/dart:ui/targets/deny/0',
                'entrypoints/dart:nativewrappers/targets/allow',
              ],
            ),
            (
              '{entrypoints: {dart:ui: {targets: {allow: [ui/ui.dart]}}, dart:nativewrappers: {targets: {allow: [_empty.dart]}}}}',
              '{}',
              [],
              [],
            ),
            (
              '{entrypoints: {dart:ui: {targets: {allow: [lib/ui/ui.dart]}}}}',
              '{}',
              [3],
              ['entrypoints/dart:ui/targets/allow'],
            ),
            (
              '{entrypoints: {package:flutter: {targets: {deny: [foundation.dart, foundation.dart]}}, package:flutter_test: {targets: {allow: []}}}}',
              '{}',
              [1, 2],
              [
                'entrypoints/package:flutter/targets/deny/0',
                'entrypoints/package:flutter_test/targets/allow',
              ],
            ),
            (
              '{entrypoints: {package:flutter: {targets: {allow: [foundation.dart]}}}}',
              '{}',
              [],
              [],
            ),

            (
              '{allow: [package:flutter, package:flutter_test, dart:ui, dart:nativewrappers]}',
              '{}',
              [],
              [],
            ),
            (
              '{allow: [package:flutter, package:flutter_test, dart:ui, dart:nativewrappers], deny: [package:flutter, package:flutter_test, dart:ui, dart:nativewrappers]}',
              '{}',
              [1, 2, 3, 4],
              ['deny/0', 'deny/1', 'deny/2', 'deny/3'],
            ),
            (
              '{allow: [package:flutter, dart:ui]}',
              '{}',
              [2, 4],
              ['allow', 'allow'],
            ),
            (
              '{allow: [package:flutter, package:flutter_test, dart:ui, dart:nativewrappers], deny: [package:flutter_test]}',
              '{package:flutter_test: core}',
              [2],
              ['owners/package:flutter_test'],
            ),
          ]) {
        await policy.writeAsString(
          '$original${rule == null ? '' : '\nexternal_dependencies: {owners: $owners, modules: {app: $rule}}\n'}',
        );
        out.clear();
        err.clear();
        final exit = await CLI().run([
          '--root',
          root.path,
          'check',
          '--detail',
          'full',
        ], CliStreams(out, err));
        final report = jsonObject(jsonDecode(out.toString()));
        final payload = jsonObject(report['payload']);
        expect(exit, deniedLines.isEmpty ? 0 : 1, reason: jsonEncode(payload));
        expect(report['status'], deniedLines.isEmpty ? 'ok' : 'negative');
        expect(payload['analysis_complete'], true);
        expect(payload['observed'], {
          'files': 2,
          'analyzed_files': 2,
          'edges': 4,
        });
        expect(
          jsonObjects(jsonObject(payload['facts'])['edges'])
              .map((edge) => edge['resolution']),
          resolutions,
        );
        final violations = jsonObjects(payload['violations']);
        expect(violations, hasLength(deniedLines.length));
        for (final (index, violation) in violations.indexed) {
          final line = deniedLines[index];
          final owner = pointers[index].startsWith('owners/');
          expect(
            violation['code'],
            owner
                ? 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'
                : 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          );
          expect(
            violation['rule_pointer'],
            owner
                ? '/external_dependencies/${pointers[index]}'
                : '/external_dependencies/modules/app/${pointers[index]}',
          );
          expect(violation['message'], contains(keys[line - 1]));
          expect(violation['path'], 'lib/app/main.dart');
          expect(violation['project_id'], 'app');
          expect(violation['source_range'], {
            'path': 'lib/app/main.dart',
            'start': {'line': line, 'column': 1},
            'end': {
              'line': line,
              'column': [42, 49, 18, 30][line - 1],
            },
          });
        }
        expect(
          jsonObjects(jsonObject(report['tool_versions'])['projects'])
              .single['runtime_version'],
          Platform.version.split(' ').first,
        );
        expect(jsonObject(payload['input_identity'])['rechecked'], true);
        final inputs = jsonObjects(
          jsonObject(payload['input_identity'])['inputs'],
        ).where((input) => input['kind'] != 'policy').toList();
        baselineInputs ??= inputs;
        expect(inputs, baselineInputs);
        expect(
          jsonObject(payload['input_identity'])['changed_inputs'],
          isEmpty,
        );
        expect(err.toString(), '');
        expect(out.toString().split('\n'), hasLength(2));
      }
    },
    skip: prepared == null
        ? 'Set ARCHWAY_FLUTTER_FIXTURE to a real prepared compatible Flutter project.'
        : false,
  );
  test(
    'real Flutter URI parts and analyzer-excluded sources remain fully analyzed',
    () async {
      final root = await flutterFixture(
        "library app; import 'package:flutter/foundation.dart'; import 'dart:ui'; import '../core/value.g.dart'; part 'part.g.dart';",
      );
      await File('${root.path}/lib/app/part.g.dart')
          .writeAsString("part of 'main.dart'; class Part {}");
      await File('${root.path}/lib/core/value.g.dart')
          .writeAsString("import 'dart:ui'; class Generated {}");
      final options = File.fromUri(root.uri.resolve('analysis_options.yaml'));
      await options.writeAsString('analyzer:\n  exclude: []\n');
      final control = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      await options.writeAsString("analyzer:\n  exclude: ['**/*.g.dart']\n");
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(
        report.status,
        'negative',
        reason: jsonEncode({
          'unknowns': report.payload['unknowns'],
          'errors': report.payload['tool_errors'],
        }),
      );
      expect(report.payload['analysis_complete'], true);
      expect(report.payload['observed'], {
        'files': 4,
        'analyzed_files': 4,
        'edges': 6,
      });
      expect(report.payload['facts'], control.payload['facts']);
      expect(report.payload['violations'], control.payload['violations']);
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
    },
    skip: prepared == null ? 'Requires prepared Flutter fixture.' : false,
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test('unrelated missing installed metadata does not poison verified Flutter references', () async {
    final root = await flutterFixture(
      "import 'package:flutter/foundation.dart'; import 'dart:ui';",
    );
    final file = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await file.readAsString()));
    jsonObjects(config['packages']).insert(0, {
      'name': 'missing_dependency',
      'rootUri': '../absent/',
      'packageUri': 'lib/',
      'languageVersion': '3.13',
    });
    await file.writeAsString(jsonEncode(config));
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'ok', reason: jsonEncode(report.payload['unknowns']));
  }, skip: prepared == null ? 'Requires prepared Flutter fixture.' : false);

  test(
    'a misleading SDK package mapping stays unresolved beside genuine dart:ui',
    () async {
      final root = await flutterFixture(
        "import 'package:flutter/foundation.dart'; import 'dart:ui'; import '../core/private.dart';",
      );
      await Directory('${root.path}/fake/lib').create(recursive: true);
      await File('${root.path}/fake/pubspec.yaml')
          .writeAsString('name: flutter');
      await File('${root.path}/fake/lib/foundation.dart')
          .writeAsString('class Fake {}');
      final configFile = File('${root.path}/.dart_tool/package_config.json');
      final config = jsonObject(jsonDecode(await configFile.readAsString()));
      final flutterEntry = jsonObjects(config['packages'])
          .singleWhere((e) => e['name'] == 'flutter');
      final genuineRootUri = flutterEntry['rootUri'];
      flutterEntry['rootUri'] = '../fake/';
      await configFile.writeAsString(jsonEncode(config));
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(edges.map((e) => jsonObject(e['resolution'])['kind']), [
        'unresolved',
        'builtin',
        'local',
      ]);
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
      if (!Platform.isWindows) {
        flutterEntry['rootUri'] = genuineRootUri;
        config['flutterRoot'] = 'file://invalid.example/flutter';
        await configFile.writeAsString(jsonEncode(config));
        await File('${root.path}/lib/app/main.dart').writeAsString(
          "import 'package:flutter/foundation.dart'; import '../core/private.dart';",
        );
        final converted = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(converted.status, 'incomplete');
        expect(
          jsonObjects(jsonObject(converted.payload['facts'])['edges'])
              .map((e) => jsonObject(e['resolution'])['kind']),
          ['unresolved', 'local'],
        );
        final issue = jsonObjects(converted.payload['unknowns'])
            .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT');
        expect(issue['message'], contains('mapping conflicts'));
        expect(issue['message'], isNot(contains('could not be parsed')));
        expect(
          issue['recovery_hints'],
          contains(contains('.dart_tool/package_config.json')),
        );
      }
    },
    skip: prepared == null ? 'Requires prepared Flutter fixture.' : false,
  );

  test(
    'contradictory package origin affects that Flutter reference only',
    () async {
      final root = await flutterFixture(
        "import 'package:flutter/foundation.dart'; import 'dart:ui';",
      );
      await File('${root.path}/pubspec.lock').writeAsString(
        'packages:\n  flutter:\n    source: hosted\n    description: flutter\n    version: "0.0.0"\n',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .map((e) => jsonObject(e['resolution'])['kind']),
        ['unresolved', 'builtin'],
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .singleWhere((u) => u['code'] == 'UNRESOLVED_IMPORT')['message'],
        contains('mapping conflicts'),
      );
    },
    skip: prepared == null ? 'Requires prepared Flutter fixture.' : false,
  );

  for (final source in ['hosted', 'path']) {
    test('rejected Flutter builtin proof permits complete $source pub proof', () async {
      final root = await flutterFixture(
        "import 'package:flutter/foundation.dart'; import 'dart:ui';",
      );
      final config = jsonObject(
        jsonDecode(
          await File('${root.path}/.dart_tool/package_config.json')
              .readAsString(),
        ),
      );
      final flutterRoot = Uri.parse(config['flutterRoot'] as String)
          .toFilePath();
      final packagePath = p.join(flutterRoot, 'packages', 'flutter');
      final relative = p.relative(packagePath, from: root.path);
      final spec = File('${root.path}/pubspec.yaml');
      await spec.writeAsString(
        (await spec.readAsString()).replaceFirst(
          '  flutter:\n    sdk: flutter',
          source == 'hosted'
              ? '  flutter:\n    hosted: https://pub.dev\n    version: any'
              : '  flutter:\n    path: $relative',
        ),
      );
      final lock = File('${root.path}/pubspec.lock');
      final original = await lock.readAsString();
      const sdkRow =
          '  flutter:\n    dependency: "direct main"\n    description: flutter\n    source: sdk\n    version: "0.0.0"';
      final replacement = source == 'hosted'
          ? '  flutter:\n    dependency: "direct main"\n    description:\n      name: flutter\n      sha256: "${List.filled(64, '0').join()}"\n      url: "https://pub.dev"\n    source: hosted\n    version: "0.0.0"'
          : '  flutter:\n    dependency: "direct main"\n    description:\n      path: "$relative"\n      relative: true\n    source: path\n    version: "0.0.0"';
      expect(original, contains(sdkRow));
      await lock.writeAsString(original.replaceFirst(sdkRow, replacement));
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(
        jsonObject(edges.first['resolution'])['kind'],
        source == 'hosted' ? 'external' : 'local',
        reason: jsonEncode({
          'unknowns': report.payload['unknowns'],
          'errors': report.payload['tool_errors'],
        }),
      );
      expect(jsonObject(edges.last['resolution'])['kind'], 'builtin');
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((u) => u['code'] == 'UNRESOLVED_IMPORT'),
        isEmpty,
      );
    }, skip: prepared == null ? 'Requires prepared Flutter fixture.' : false);
  }

  test(
    'rejected synthetic Flutter candidate permits complete Git pub proof',
    () async {
      final (root, checkout, _) = await isolatedGit();
      final package = Directory('${checkout.path}/packages/path');
      await copyTree(
        Directory(
          p.joinAll([checkout.path, ...fixtureGitPackageSubpath.split('/')]),
        ),
        package,
      );
      final configFile = File('${root.path}/.dart_tool/package_config.json');
      final config = jsonObject(jsonDecode(await configFile.readAsString()));
      jsonObjects(config['packages']).singleWhere(
        (e) => e['name'] == fixtureGitPackageName,
      )['rootUri'] = package.uri
          .toString();
      await configFile.writeAsString(jsonEncode(config));
      for (final name in ['pubspec.yaml', 'pubspec.lock']) {
        final file = File('${root.path}/$name');
        await file.writeAsString(
          (await file.readAsString()).replaceFirst(
            fixtureGitPackageSubpath,
            'packages/path',
          ),
        );
      }

      // This disposable selected tree tests dispatch only. Genuine Flutter
      // builtin acceptance is exercised by the prepared-installation cases.
      final actualSdk = Directory(
        p.dirname(p.dirname(Platform.resolvedExecutable)),
      );
      final actualFlutter = Directory(
        p.dirname(p.dirname(p.dirname(actualSdk.path))),
      );
      final syntheticSdk = Directory('${checkout.path}/bin/cache/dart-sdk');
      await Directory('${syntheticSdk.path}/bin').create(recursive: true);
      await File(Platform.resolvedExecutable)
          .copy('${syntheticSdk.path}/bin/dart');
      await File('${actualSdk.path}/version')
          .copy('${syntheticSdk.path}/version');
      await Link('${syntheticSdk.path}/lib').create('${actualSdk.path}/lib');
      await File('${actualFlutter.path}/bin/cache/flutter.version.json')
          .copy('${checkout.path}/bin/cache/flutter.version.json');
      await File('${actualFlutter.path}/bin/cache/engine.stamp')
          .copy('${checkout.path}/bin/cache/engine.stamp');
      final result = await Process.run(
        Platform.resolvedExecutable,
        [
          '--suppress-analytics',
          'run',
          'bin/archway.dart',
          '--root',
          root.path,
          'check',
          '--detail',
          'full',
        ],
        environment: {
          'PATH':
              '${syntheticSdk.path}/bin${Platform.isWindows ? ';' : ':'}${Platform.environment['PATH'] ?? ''}',
        },
      );
      final envelope = jsonObject(jsonDecode(result.stdout as String));
      expect(
        result.exitCode,
        0,
        reason:
            '${result.stderr}\n${jsonEncode(jsonObject(envelope['payload'])['tool_errors'])}',
      );
      expect(
        jsonObject(
          jsonObjects(
            jsonObject(jsonObject(envelope['payload'])['facts'])['edges'],
          ).single['resolution'],
        )['kind'],
        'external',
      );
      expect(jsonObject(envelope['payload'])['analysis_complete'], true);
    },
    skip: Platform.isWindows
        ? 'Synthetic SDK link requires a POSIX fixture.'
        : prepared == null ||
              Platform.environment['ARCHWAY_PUB_GIT_FIXTURE'] == null
        ? 'Requires prepared Flutter and Git fixtures.'
        : false,
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('independent SDK mappings suffice without a lock and generated absence stays incomplete', () async {
    final root = await flutterFixture(
      "import 'package:flutter/foundation.dart'; import 'dart:ui'; import '../core/missing.g.dart';",
    );
    await File('${root.path}/pubspec.lock').delete();
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .map((e) => jsonObject(e['resolution'])['kind']),
      ['builtin', 'builtin', 'unresolved'],
    );
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  }, skip: prepared == null ? 'Requires prepared Flutter fixture.' : false);

  test('Flutter bin on PATH follows the platform runtime contract', () async {
    final root = await flutterFixture(
      "import 'package:flutter_test/flutter_test.dart'; import 'dart:ui';",
    );
    final config = jsonObject(
      jsonDecode(
        await File('${root.path}/.dart_tool/package_config.json')
            .readAsString(),
      ),
    );
    final flutterRoot = Uri.parse(config['flutterRoot'] as String).toFilePath();
    final process = await Process.run(
      Platform.resolvedExecutable,
      [
        '--suppress-analytics',
        'run',
        'bin/archway.dart',
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ],
      environment: {'PATH': '$flutterRoot/bin'},
    );
    expect(process.stderr, '');
    final report = jsonObject(jsonDecode(process.stdout as String));
    if (Platform.isWindows) {
      // Flutter/bin only provides dart.bat on Windows. The supported route
      // selects bin/cache/dart-sdk/bin; inspection never executes a launcher.
      expect(process.exitCode, 2, reason: '${process.stdout}');
      expect(report['status'], 'incomplete');
      expect(jsonObject(report['payload'])['analysis_complete'], false);
      expect(
        jsonObjects(jsonObject(report['payload'])['tool_errors'])
            .map((e) => e['code']),
        contains('DART_SDK_UNAVAILABLE'),
      );
      return;
    }
    expect(process.exitCode, 0, reason: '${process.stdout}');
    expect(jsonObject(report['payload'])['analysis_complete'], true);
    expect(
      jsonObjects(jsonObject(jsonObject(report['payload'])['facts'])['edges'])
          .map((e) => jsonObject(e['resolution'])['kind']),
      ['builtin', 'builtin'],
    );
  }, skip: prepared == null ? 'Requires prepared Flutter fixture.' : false);
  test(
    'named Flutter parts stay incomplete when shipped SDK internals leave discovery gaps',
    () async {
      final root = await flutterFixture(
        "library named; import 'dart:ui'; import '../core/private.dart'; part 'part.g.dart';",
      );
      await File('${root.path}/lib/app/part.g.dart')
          .writeAsString('part of named; class Part {}');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['analysis_complete'], false);
      expect(
        jsonObjects(report.payload['unknowns']).map((u) => u['code']),
        contains('DART_PART_OWNER_UNPROVEN'),
      );
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
    },
    skip: prepared == null ? 'Requires prepared Flutter fixture.' : false,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}

Future<Directory> flutterFixture(String main) async {
  final temporary = await Directory.systemTemp.createTemp('archway-flutter-');
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  for (final path in ['.dart_tool', 'lib/app', 'lib/core']) {
    await Directory('${root.path}/$path').create(recursive: true);
  }
  for (final path in [
    'pubspec.yaml',
    'pubspec.lock',
    '.dart_tool/package_config.json',
  ]) {
    await File('$prepared/$path').copy('${root.path}/$path');
  }
  await File('${root.path}/architecture.yaml').writeAsString(dartPolicy);
  await File('${root.path}/lib/app/main.dart').writeAsString(main);
  await File('${root.path}/lib/core/private.dart')
      .writeAsString('class Value {}');
  return root;
}
