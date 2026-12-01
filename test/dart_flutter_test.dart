// Direct CLI/Inspection Flutter checks reuse policy, isolated Git and package
// copy fixtures with pinned metadata, path operations and JSON assertions.
// ignore_for_file: number-of-imports
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/ci/fixture_pins.dart';
import 'dart_inspection_test.dart' show dartPolicy;
import 'dart_package_mutations_test.dart' show isolatedGit;
import 'dart_package_origins_test.dart' show copyTree;
import 'support/json_values.dart';

// This suite uses a real, separately prepared Flutter project. Preparation may
// fetch dependencies; Inspection.check and CLI.run below never prepare it.
final prepared = Platform.environment['ARCHWAY_FLUTTER_FIXTURE'];

// Register Flutter package, embedder, metadata, and refusal scenarios together under the same optional fixture requirements.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test(
    'verified Flutter SDK package and dart:ui mappings produce builtin facts',
    () async {
      final root = await flutterFixture(
        "import 'package:flutter/foundation.dart';\nimport 'dart:ui';\n",
      );
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
      ], CliStreams(out, err));
      final report = jsonObject(jsonDecode(out.toString()));
      expect(exit, 0, reason: jsonEncode(report['payload']));
      expect(report['status'], 'ok');
      expect(jsonObject(report['payload'])['analysis_complete'], true);
      expect(
        jsonObjects(jsonObject(jsonObject(report['payload'])['facts'])['edges'])
            .map((e) => e['resolution']),
        [
          {'kind': 'builtin', 'identity': 'package:flutter/foundation.dart'},
          {'kind': 'builtin', 'identity': 'dart:ui'},
        ],
      );
      expect(
        jsonObject(report['tool_versions'])['dart_sdk'],
        Platform.version.split(' ').first,
      );
      expect(
        jsonObject(
          jsonObject(report['payload'])['input_identity'],
        )['rechecked'],
        true,
      );
      expect(err.toString(), '');
      expect(out.toString().split('\n'), hasLength(2));
      final policy = File('${root.path}/architecture.yaml');
      await policy.writeAsString(
        '${await policy.readAsString()}\nexternal_dependencies: {modules: {app: {deny: [package:flutter]}}}\n',
      );
      out.clear();
      err.clear();
      final deniedExit = await CLI().run([
        '--root',
        root.path,
        'check',
      ], CliStreams(out, err));
      final denied = jsonObject(jsonDecode(out.toString()));
      expect(deniedExit, 1);
      final violation = jsonObjects(jsonObject(denied['payload'])['violations'])
          .single;
      expect(violation['code'], 'EXTERNAL_DEPENDENCY_NOT_ALLOWED');
      expect(
        violation['rule_pointer'],
        '/external_dependencies/modules/app/deny/0',
      );
      expect(violation['message'], contains('package:flutter'));
      expect(violation['path'], 'lib/app/main.dart');
      expect(
        jsonObjects(jsonObject(jsonObject(denied['payload'])['facts'])['edges'])
            .map((edge) => edge['resolution']),
        [
          {'kind': 'builtin', 'identity': 'package:flutter/foundation.dart'},
          {'kind': 'builtin', 'identity': 'dart:ui'},
        ],
      );
      expect(err.toString(), '');
    },
    skip: prepared == null
        ? 'Set ARCHWAY_FLUTTER_FIXTURE to a real prepared compatible Flutter project.'
        : false,
  );
  test(
    'real Flutter URI parts and generated Dart sources remain fully analyzed',
    () async {
      final root = await flutterFixture(
        "library app; import 'package:flutter/foundation.dart'; import 'dart:ui'; import '../core/value.g.dart'; part 'part.g.dart';",
      );
      await File('${root.path}/lib/app/part.g.dart')
          .writeAsString("part of 'main.dart'; class Part {}");
      await File('${root.path}/lib/core/value.g.dart')
          .writeAsString('class Generated {}');
      final report = await Inspection().check(RepositorySelection(root.path));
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
        'edges': 5,
      });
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
    final report = await Inspection().check(RepositorySelection(root.path));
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
      final report = await Inspection().check(RepositorySelection(root.path));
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
        final converted = await Inspection().check(
          RepositorySelection(root.path),
        );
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
      final report = await Inspection().check(RepositorySelection(root.path));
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
      final report = await Inspection().check(RepositorySelection(root.path));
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
    final report = await Inspection().check(RepositorySelection(root.path));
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
      final report = await Inspection().check(RepositorySelection(root.path));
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
