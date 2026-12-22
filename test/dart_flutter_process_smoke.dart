// Real prepared Flutter AOT checks. Preparation is separate from inspection.
// No pub, Flutter, project code or builds; Linux tracing is host evidence only.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../tool/validation/json_schema.dart';
import '../tool/validation/json_values.dart';
import 'support/flutter_sdk_copy.dart';
import 'support/process_support.dart';
import 'support/json_values.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

// With strace -xx each printed string is a quoted sequence of UTF-8 bytes.
// Match complete executable/argv fields rather than parsing general strace text.
void validateFlutterTrace(
  String calls, {
  required String executable,
  required String embedded,
  required String root,
}) {
  String hex(String value) =>
      '"${utf8.encode(value).map((byte) => '\\x${byte.toRadixString(16).padLeft(2, '0')}').join()}"';
  String launch(String program, List<String> args) =>
      'execve(${hex(program)}, [${[program, ...args].map(hex).join(', ')}],';
  final launches = const LineSplitter()
      .convert(calls)
      .where((line) => line.contains('execve('))
      .toList();
  check(launches.length == 2, 'Unexpected launches: $launches');
  check(
    launches[0].contains(
      launch(executable, ['--root', root, 'check', '--detail', 'full']),
    ),
    'Unexpected Archway executable or arguments: $launches',
  );
  check(
    launches[1].contains(
      launch(embedded, ['--suppress-analytics', '--version']),
    ),
    'Unexpected embedded SDK executable or arguments: $launches',
  );
  check(!calls.contains('connect('), 'Unexpected network connection: $calls');
}

// Mutate one prepared Flutter SDK copy in sequence to compare identity, refusal, and cleanup against the same baseline.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
Future<void> main(List<String> args) async {
  if (args.length != 3) {
    stderr.writeln(
      'Usage: dart run test/dart_flutter_process_smoke.dart '
      '<executable> <Flutter SDK> <prepared fixture>',
    );
    exitCode = 64;
    return;
  }
  final executable = File(args[0]).resolveSymbolicLinksSync();
  final flutter = Directory(args[1]).resolveSymbolicLinksSync();
  final fixture = Directory(args[2]).resolveSymbolicLinksSync();
  final schema = ContractSchema(
    jsonDecode(
      File.fromUri(
        Platform.script.resolve('../contracts/json/public-result.schema.json'),
      ).readAsStringSync(),
    ),
  );
  final base = Directory(
    Directory(p.dirname(flutter))
        .createTempSync('archway-flutter-process-')
        .resolveSymbolicLinksSync(),
  );
  final trace = Platform.environment['ARCHWAY_SYSCALL_TRACE'] == '1';
  var count = 0;
  void passed(String scenario, int processExit) {
    count++;
    stdout.writeln('PASS flutter $scenario (exit $processExit)');
  }

  try {
    final sdk = Directory(p.join(base.path, 'Flutter café SDK'));
    copyFlutterSdk(Directory(flutter), sdk);
    stdout.writeln('SDK copy: ${sdk.path}');
    final marker = File(p.join(base.path, 'launcher-executed'));
    for (final name
        in Platform.isWindows
            ? ['dart.bat', 'flutter.bat']
            : ['dart', 'flutter']) {
      final launcher = File(p.join(sdk.path, 'bin', name));
      launcher.deleteSync(); // Never write through into the installed SDK.
      launcher.writeAsStringSync(
        Platform.isWindows
            ? '@echo off\r\necho invoked > "${marker.path}"\r\nexit /b 99\r\n'
            : '#!/bin/sh\necho invoked > "${marker.path}"\nexit 99\n',
      );
      makeFlutterLauncherExecutable(launcher);
    }
    final runtimeBin = Platform.isWindows
        ? p.join(sdk.path, 'bin', 'cache', 'dart-sdk', 'bin')
        : p.join(sdk.path, 'bin');
    final root = Directory(p.join(base.path, 'prepared app'));
    File at(String name) => File(p.join(root.path, name));
    for (final name in ['lib/app', 'lib/core', '.dart_tool']) {
      Directory(p.join(root.path, name)).createSync(recursive: true);
    }
    for (final name in ['pubspec.yaml', 'pubspec.lock']) {
      File(p.join(fixture, name)).copySync(at(name).path);
    }
    final config = jsonObject(
      jsonDecode(
        File(p.join(fixture, '.dart_tool', 'package_config.json'))
            .readAsStringSync(),
      ),
    );
    // Match Python Path.as_uri (no trailing slash). Hosted/plugin package roots
    // outside Flutter stay exactly as prepared; only SDK-owned roots relocate.
    final oldUri = Uri.file(flutter).toString();
    final newUri = Uri.file(sdk.path).toString();
    for (final entry in jsonObjects(config['packages'])) {
      final uri = entry['rootUri'] as String;
      if (uri.startsWith(oldUri)) {
        entry['rootUri'] = uri.replaceFirst(oldUri, newUri);
      }
    }
    config['flutterRoot'] = newUri;
    at('.dart_tool/package_config.json').writeAsStringSync(jsonEncode(config));
    at('architecture.yaml').writeAsStringSync('''version: 4
subsystems: []
projects:
  - {id: app, adapter: dart, package_roots: [./]}
scope: [lib/]
exclude: []
nodes:
  - {id: app, responsibility: App, owns: [lib/app/], allows: [], public: []}
  - {id: core, responsibility: Core, owns: [lib/core/], allows: [], public: []}
''');
    at('lib/app/main.dart').writeAsStringSync(
      "import 'package:flutter/foundation.dart';\n"
      "import 'package:flutter_test/flutter_test.dart';\n"
      "import 'dart:ui';\nimport 'dart:nativewrappers';\n"
      "import '../core/value.g.dart';\n"
      "part 'part.g.dart';\n",
    );
    at('lib/app/part.g.dart')
        .writeAsStringSync("part of 'main.dart'; class Part {}\n");
    at('lib/core/value.g.dart').writeAsStringSync('class Generated {}\n');
    Map<String, String> snapshot() => {
      for (final file
          in root
              .listSync(recursive: true, followLinks: false)
              .whereType<File>())
        p.relative(file.path, from: root.path): sha256
            .convert(file.readAsBytesSync())
            .toString(),
    };
    // Check framing, schema, freshness, and unchanged inputs together for each real installed-command invocation.
    // ignore: halstead-volume, source-lines-of-code
    Future<Map<String, Object?>> invoke(
      int expected, {
      bool trace = false,
    }) async {
      final before = snapshot();
      final traceFile = File(p.join(base.path, 'syscalls.log'));
      final result = await runProcess(
        [
          if (trace) ...[
            '/usr/bin/strace',
            // Keep fixture paths/arguments untruncated (default is 32 bytes).
            '-s',
            '1048576',
            '-xx',
            '-f',
            '-qq',
            '-e',
            'trace=process,network',
            '-o',
            traceFile.path,
          ],
          executable,
          '--root',
          root.path,
          'check',
          '--detail',
          'full',
        ],
        workingDirectory: base.path,
        environment: {...Platform.environment, 'PATH': runtimeBin},
        timeout: const Duration(seconds: 60),
      );
      check(
        result.exitCode == expected,
        'Exit ${result.exitCode}, expected $expected: '
        '${utf8.decode(result.stdout)}; ${utf8.decode(result.stderr)}',
      );
      check(result.stderr.isEmpty, 'Unexpected stderr: ${result.stderr}');
      check(
        result.stdout.isNotEmpty &&
            result.stdout.last == 10 &&
            result.stdout.where((byte) => byte == 10).length == 1,
        'Expected one JSON line',
      );
      final value = jsonObject(jsonDecode(utf8.decode(result.stdout)));
      final errors = schema.errors(value);
      check(errors.isEmpty, 'Invalid public schema: $errors');
      check(value['exit_code'] == expected, 'Envelope exit mismatch');
      check(
        jsonObject(
              jsonObject(value['payload'])['input_identity'],
            )['rechecked'] ==
            true,
        'Inputs were not rechecked',
      );
      check(sameJson(snapshot(), before), 'Check mutated the prepared project');
      check(!marker.existsSync(), 'Check ran a Flutter launcher');
      if (trace) {
        validateFlutterTrace(
          traceFile.readAsStringSync(),
          executable: executable,
          embedded: p.join(
            sdk.path,
            'bin',
            'cache',
            'dart-sdk',
            'bin',
            Platform.isWindows ? 'dart.exe' : 'dart',
          ),
          root: root.path,
        );
      }
      return value;
    }

    var value = await invoke(1, trace: trace);
    check(
      jsonObject(value['payload'])['analysis_complete'] == true,
      'Baseline incomplete',
    );
    check(
      sameJson(jsonObject(value['payload'])['observed'], {
        'files': 3,
        'analyzed_files': 3,
        'edges': 7,
      }),
      'Baseline observations',
    );
    check(
      jsonObjects(jsonObject(jsonObject(value['payload'])['facts'])['edges'])
              .where((e) => jsonObject(e['resolution'])['kind'] == 'builtin')
              .length ==
          4,
      'Expected four builtin edges',
    );
    void checkViolation(Map<String, Object?> value) => check(
      sameJson(
        [
          for (final row in jsonObjects(
            jsonObject(value['payload'])['violations'],
          ))
            row['code'],
        ],
        ['DEPENDENCY_NOT_ALLOWED'],
      ),
      'Independent violation lost',
    );
    checkViolation(value);
    final manifest = File(p.join(sdk.path, 'bin/cache/flutter.version.json'));
    final manifestInput =
        jsonObjects(
          jsonObject(jsonObject(value['payload'])['input_identity'])['inputs'],
        ).firstWhere(
          (i) =>
              jsonObject(i['location'])['canonical_file_uri'] ==
              manifest.uri.toString(),
        );
    check(
      manifestInput['hash'] ==
          'sha256:${sha256.convert(manifest.readAsBytesSync())}',
      'Flutter manifest hash mismatch',
    );

    passed('baseline', 1);
    final originalPolicy = at('architecture.yaml').readAsStringSync();
    final originalMain = at('lib/app/main.dart').readAsStringSync();
    for (final (rule, pointers, scenario) in <(String, List<String>, String)>[
      (
        '{entrypoints: {package:flutter: {targets: {deny: [foundation.dart]}}, package:flutter_test: {targets: {allow: []}}, dart:ui: {targets: {deny: [ui/../ui/ui.dart, ui/ui.dart]}}, dart:nativewrappers: {targets: {allow: []}}}}',
        [
          'entrypoints/package:flutter/targets/deny/0',
          'entrypoints/package:flutter_test/targets/allow',
          'entrypoints/dart:ui/targets/deny/0',
          'entrypoints/dart:nativewrappers/targets/allow',
        ],
        'entrypoint deny and closed misses',
      ),
      (
        '{allow: [package:flutter, package:flutter_test, dart:ui, dart:nativewrappers]}',
        [],
        'matching allow',
      ),
      (
        '{allow: [package:flutter], deny: [package:flutter]}',
        ['deny/0', 'allow', 'allow', 'allow'],
        'module deny and closed misses',
      ),
    ]) {
      at('architecture.yaml').writeAsStringSync(
        '$originalPolicy\nexternal_dependencies: {modules: {app: $rule}}\n',
      );
      for (final incomplete in [false, true]) {
        at('lib/app/main.dart').writeAsStringSync(
          incomplete
              ? originalMain.replaceFirst(
                  "part 'part.g.dart';",
                  "import 'missing.dart';\npart 'part.g.dart';",
                )
              : originalMain,
        );
        value = await invoke(incomplete ? 2 : 1);
        final payload = jsonObject(value['payload']);
        final violations = jsonObjects(payload['violations']);
        check(
          value['status'] == (incomplete ? 'incomplete' : 'negative'),
          'Flutter permission status',
        );
        check(
          payload['analysis_complete'] == !incomplete,
          'Flutter permission completeness',
        );
        check(
          sameJson(payload['observed'], {
            'files': 3,
            'analyzed_files': 3,
            'edges': incomplete ? 8 : 7,
          }),
          'Flutter permission observations',
        );
        check(
          violations.length == pointers.length + 1,
          'Flutter permission count',
        );
        check(
          violations.last['code'] == 'DEPENDENCY_NOT_ALLOWED',
          'Independent local violation lost',
        );
        for (final (index, item) in violations.take(pointers.length).indexed) {
          check(
            item['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED' &&
                item['rule_pointer'] ==
                    '/external_dependencies/modules/app/${pointers[index]}' &&
                item['project_id'] == 'app' &&
                item['path'] == 'lib/app/main.dart' &&
                (item['message'] as String).contains(
                  [
                    'package:flutter',
                    'package:flutter_test',
                    'dart:ui',
                    'dart:nativewrappers',
                  ][index],
                ) &&
                sameJson(item['source_range'], {
                  'path': 'lib/app/main.dart',
                  'start': {'line': index + 1, 'column': 1},
                  'end': {
                    'line': index + 1,
                    'column': [42, 49, 18, 30][index],
                  },
                }),
            'Flutter permission attribution',
          );
        }
        check(
          sameJson(
            jsonObjects(jsonObject(payload['facts'])['edges'])
                .take(4)
                .map((edge) => edge['resolution'])
                .toList(),
            [
              {
                'kind': 'builtin',
                'identity': 'package:flutter/foundation.dart',
              },
              {
                'kind': 'builtin',
                'identity': 'package:flutter_test/flutter_test.dart',
              },
              {'kind': 'builtin', 'identity': 'dart:ui'},
              {'kind': 'builtin', 'identity': 'dart:nativewrappers'},
            ],
          ),
          'Flutter permission changed public identities',
        );
        passed(
          'SDK package/embedder $scenario incomplete=$incomplete',
          incomplete ? 2 : 1,
        );
      }
    }
    at('architecture.yaml').writeAsStringSync(originalPolicy);
    at('lib/app/main.dart').writeAsStringSync(originalMain);
    final embedder = File(
      p.join(sdk.path, 'bin/cache/pkg/sky_engine/lib/_embedder.yaml'),
    );
    final embedderBytes = embedder.readAsBytesSync();
    final embedderText = utf8.decode(embedderBytes);
    check(
      embedderText.contains('"ui/ui.dart"'),
      'Prepared embedder mapping missing',
    );
    // The private mapping and distinct target exercise full key transport.
    // This substitution supplies no fetched origin or authenticity evidence.
    final probe = File(
      p.join(embedder.parent.path, 'ui', 'permission_probe.dart'),
    );
    File(p.join(embedder.parent.path, '_empty.dart')).copySync(probe.path);
    embedder.writeAsStringSync(
      '$embedderText\n  "dart:ui/permission_probe.dart": "ui/permission_probe.dart"\n',
    );
    at('architecture.yaml').writeAsStringSync(
      '$originalPolicy\nexternal_dependencies: {modules: {app: {allow: [package:flutter, package:flutter_test, dart:ui, dart:nativewrappers]}}}\n',
    );
    at('lib/app/main.dart').writeAsStringSync(
      originalMain.replaceFirst(
        "part 'part.g.dart';",
        "import 'dart:ui/permission_probe.dart';\npart 'part.g.dart';",
      ),
    );
    value = await invoke(1);
    final probePayload = jsonObject(value['payload']);
    check(
      probePayload['analysis_complete'] == true,
      'Exact embedder probe incomplete',
    );
    check(
      sameJson(probePayload['observed'], {
        'files': 3,
        'analyzed_files': 3,
        'edges': 8,
      }),
      'Exact embedder observations',
    );
    check(
      jsonObjects(jsonObject(probePayload['input_identity'])['inputs']).any(
        (input) =>
            input['kind'] == 'source' &&
            input['presence'] == 'present' &&
            jsonObject(input['location'])['canonical_file_uri'] ==
                probe.uri.toString(),
      ),
      'Distinct embedder target was not observed',
    );
    final probeEdge = jsonObjects(jsonObject(probePayload['facts'])['edges'])
        .firstWhere(
          (edge) => edge['specifier'] == 'dart:ui/permission_probe.dart',
        );
    check(
      sameJson(probeEdge['resolution'], {
        'kind': 'builtin',
        'identity': 'dart:ui/permission_probe.dart',
      }),
      'Full embedder identity lost',
    );
    final probeViolations = jsonObjects(probePayload['violations']);
    check(
      probeViolations.length == 2 &&
          probeViolations.first['code'] == 'DEPENDENCY_NOT_ALLOWED',
      'Exact embedder violation count',
    );
    final deniedProbe = probeViolations.last;
    check(
      deniedProbe['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED' &&
          deniedProbe['rule_pointer'] ==
              '/external_dependencies/modules/app/allow' &&
          deniedProbe['project_id'] == 'app' &&
          deniedProbe['path'] == 'lib/app/main.dart' &&
          (deniedProbe['message'] as String).contains(
            'dart:ui/permission_probe.dart',
          ) &&
          sameJson(deniedProbe['source_range'], {
            'path': 'lib/app/main.dart',
            'start': {'line': 6, 'column': 1},
            'end': {'line': 6, 'column': 40},
          }),
      'Closed allow granted a prefix of the full embedder key',
    );
    passed('exact nonstandard embedder key', 1);
    embedder.writeAsBytesSync(embedderBytes);
    probe.deleteSync();
    at('architecture.yaml').writeAsStringSync(originalPolicy);
    at('lib/app/main.dart').writeAsStringSync(originalMain);
    embedder.deleteSync();
    embedder.writeAsStringSync(
      embedderText.replaceAll('"ui/ui.dart"', '"ui/../ui/ui.dart"'),
    );
    value = await invoke(1);
    Map<String, Object?> uiEdge(Map<String, Object?> value) => jsonObject(
      jsonObjects(jsonObject(jsonObject(value['payload'])['facts'])['edges'])
          .firstWhere((e) => e['specifier'] == 'dart:ui'),
    );
    check(
      sameJson(uiEdge(value)['resolution'], {
        'kind': 'builtin',
        'identity': 'dart:ui',
      }),
      'Normalized embedder mapping',
    );
    check(
      jsonObject(value['payload'])['analysis_complete'] == true,
      'Dot-segment analysis incomplete',
    );

    passed('normalized embedder', 1);
    // Analyzer selects the lexical ui/ui.dart target. The native mapping below
    // reaches a distinct real file, so it cannot prove that compiler target.
    final nativeRoot = Directory(p.join(embedder.parent.path, 'native-target'));
    Directory(p.join(nativeRoot.path, 'child')).createSync(recursive: true);
    final nativeTarget = File(p.join(nativeRoot.path, 'ui/ui.dart'));
    nativeTarget.parent.createSync();
    File(p.join(embedder.parent.path, '_empty.dart'))
        .copySync(nativeTarget.path);
    final nativeAlias = Link(p.join(embedder.parent.path, 'native-alias'))
      ..createSync('native-target/child');
    embedder.writeAsStringSync(
      embedderText.replaceAll('"ui/ui.dart"', '"native-alias/../ui/ui.dart"'),
    );
    value = await invoke(2);
    final nativePayload = jsonObject(value['payload']);
    check(
      nativePayload['analysis_complete'] == false,
      'Native mapping admitted',
    );
    check(
      sameJson(uiEdge(value)['resolution'], {'kind': 'unresolved'}),
      'A lexical substitute proved the native embedder mapping',
    );
    final nativeIdentity = jsonObject(nativePayload['input_identity']);
    check(
      jsonObjects(nativeIdentity['aliases']).any(
        (alias) =>
            alias['observed_file_uri'] == '${nativeAlias.uri}/../ui/ui.dart' &&
            alias['canonical_file_uri'] == nativeTarget.uri.toString(),
      ),
      'Original native embedder route or actual baseline lost',
    );
    check(
      sameJson(nativeIdentity['changed_inputs'], []),
      'Stable route changed',
    );
    checkViolation(value);
    passed('native embedder differs from compiler target', 2);
    nativeAlias.deleteSync();
    nativeRoot.deleteSync(recursive: true);
    embedder.deleteSync();
    value = await invoke(2);
    check(
      jsonObject(value['payload'])['analysis_complete'] == false,
      'Missing embedder accepted',
    );
    check(!embedder.existsSync(), 'Missing embedder repaired');
    check(
      jsonObjects(jsonObject(value['payload'])['tool_errors'])
          .any((e) => e['code'] == 'DART_ANALYSIS_FAILED'),
      'Missing analysis error',
    );
    check(
      jsonObjects(
        jsonObject(jsonObject(value['payload'])['input_identity'])['inputs'],
      ).any(
        (i) =>
            i['presence'] == 'absent' &&
            jsonObject(i['location'])['canonical_file_uri'] ==
                embedder.uri.toString(),
      ),
      'Missing embedder absence evidence',
    );

    passed('missing embedder', 2);
    embedder.writeAsBytesSync(embedderBytes);
    final uiSource = File(
      p.join(sdk.path, 'bin/cache/pkg/sky_engine/lib/ui/ui.dart'),
    );
    uiSource.deleteSync();
    value = await invoke(2);
    check(
      sameJson(uiEdge(value)['resolution'], {'kind': 'unresolved'}),
      'Missing SDK source resolved',
    );
    check(!uiSource.existsSync(), 'Missing SDK source repaired');
    checkViolation(value);

    passed('missing SDK source', 2);
    final metadata = jsonObject(jsonDecode(manifest.readAsStringSync()));
    metadata['channel'] = 'beta';
    manifest.deleteSync();
    manifest.writeAsStringSync(jsonEncode(metadata));
    value = await invoke(2);
    check(
      jsonObjects(jsonObject(value['tool_versions'])['projects'])
              .single['runtime_version'] ==
          null,
      'Beta SDK version accepted',
    );
    check(
      jsonObjects(jsonObject(value['payload'])['tool_errors'])
          .any((e) => e['code'] == 'DART_SDK_UNAVAILABLE'),
      'Missing SDK error',
    );
    passed('refused SDK metadata', 2);
  } finally {
    base.deleteSync(recursive: true);
    stdout.writeln('SDK copy removed: ${base.path}');
  }
  stdout.writeln(
    '$count real Flutter AOT checks passed; no launcher execution '
    'or project writes; syscall tracing=$trace',
  );
}
