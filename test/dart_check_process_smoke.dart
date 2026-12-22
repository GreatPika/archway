// Real installed AOT Dart checks; not clean-platform certification.
// Keep the existing AOT harness imports; crypto independently derives the
// authored expected compiler-context identity at this process seam.
// ignore_for_file: number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';
// The locked analyzer owns the independently authored future-language input.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/experiments.dart';

import '../tool/validation/json_schema.dart';
import '../tool/ci/fixture_pins.dart';
import '../tool/validation/json_values.dart';
import 'support/copy_process_fixture.dart';
import 'support/json_values.dart';
import 'support/process_support.dart';

void check(bool condition, String message) {
  if (!condition) throw StateError(message);
}

String dartExecutable(String sdk) =>
    p.join(sdk, 'bin', Platform.isWindows ? 'dart.exe' : 'dart');

Future<CapturedProcess> checked(
  List<String> command, {
  required int seconds,
  String? cwd,
}) async {
  final result = await runProcess(
    command,
    timeout: Duration(seconds: seconds),
    workingDirectory: cwd,
  );
  check(
    result.exitCode == 0,
    '$command: ${result.exitCode}\n${utf8.decode(result.stdout)}\n${utf8.decode(result.stderr)}',
  );
  return result;
}

// Preparation-only native executable, never a script masquerading as Dart.
// One fixture owns delegation and controlled version replies at the OS boundary.
// ignore: number-of-parameters
Future<void> compileTripwire(
  String sdk,
  String destination,
  File marker, {
  String? delegate,
  String? versionOutput,
}) async {
  String literal(String value) =>
      "utf8.decode(base64Decode('${base64Encode(utf8.encode(value))}'))";
  final temporary = Directory.systemTemp.createTempSync('archway-tripwire-');
  try {
    final program = File(p.join(temporary.path, 'tripwire.dart'));
    program.writeAsStringSync('''import 'dart:convert';
import 'dart:io';

void main(List<String> args) {
  File(${literal(marker.path)}).writeAsStringSync('query\\n', mode: FileMode.append);
  ${versionOutput == null ? '' : '''if (args.contains('--version')) {
    stdout.writeln('Dart SDK version: $versionOutput (stable)');
    return;
  }'''}
  ${delegate == null ? 'exitCode = 99;' : '''final result = Process.runSync(${literal(delegate)}, args);
  stdout.write(result.stdout);
  stderr.write(result.stderr);
  exitCode = result.exitCode;'''}
}
''');
    File(destination).parent.createSync(recursive: true);
    await checked([
      dartExecutable(sdk),
      '--suppress-analytics',
      'compile',
      'exe',
      program.path,
      '-o',
      destination,
    ], seconds: 90);
    check(
      File(destination).existsSync(),
      'Compiler did not create $destination',
    );
  } finally {
    temporary.deleteSync(recursive: true);
  }
}

// Runtime admission calibrates a native tripwire, verifies one preflight, and rejects unsupported, mismatched, missing or project-local SDKs while preserving independent facts.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> main(List<String> args) async {
  if (args.length != 2 || args.any((arg) => arg.startsWith('--'))) {
    stderr.writeln(
      'Usage: dart run test/dart_check_process_smoke.dart '
      '<executable> <sdk>',
    );
    exitCode = 64;
    return;
  }
  final executable = File(args[0]).resolveSymbolicLinksSync();
  final sdk = Directory(args[1]).resolveSymbolicLinksSync();
  final schema = ContractSchema(
    jsonObject(
      jsonDecode(
        File.fromUri(
          Platform.script.resolve(
            '../contracts/json/public-result.schema.json',
          ),
        ).readAsStringSync(),
      ),
    ),
  );
  final base = Directory(
    Directory.systemTemp
        .createTempSync('archway-dart-process-')
        .resolveSymbolicLinksSync(),
  );
  var count = 0;
  try {
    final binary = File(executable);
    final root = Directory(p.join(base.path, 'prepared project'));
    File at(String name) => File(p.join(root.path, name));
    for (final name in ['lib/app', 'lib/core', '.dart_tool']) {
      Directory(p.join(root.path, name)).createSync(recursive: true);
    }
    at('lib/app/main.dart')
        .writeAsStringSync("import '../core/private.dart';\n");
    at('lib/core/private.dart').writeAsStringSync('class Thing {}\n');
    at('lib/app/main.ts').writeAsStringSync("import '../core/private';\n");
    at('lib/core/private.ts').writeAsStringSync('export const thing = 1;\n');
    at('pubspec.yaml').writeAsStringSync(
      'name: fixture\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
    );
    at('.dart_tool/package_config.json').writeAsStringSync(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          {
            'name': 'fixture',
            'rootUri': '../',
            'packageUri': 'lib/',
            'languageVersion': '3.13',
          },
        ],
      }),
    );
    final policy = at('architecture.yaml')
      ..writeAsStringSync('''version: 4
subsystems: []
projects:
  - {id: dart, adapter: dart, package_roots: [./]}
scope: [lib/]
exclude: []
nodes:
  - {id: app, responsibility: Application, owns: [lib/app/], allows: [], public: []}
  - {id: core, responsibility: Core, owns: [lib/core/], allows: [], public: []}
''');
    String path(List<String> dirs) => dirs.join(Platform.isWindows ? ';' : ':');
    final realPath = path([p.join(sdk, 'bin')]);
    final selectedSdkVersion = File(p.join(sdk, 'version'))
        .readAsStringSync()
        .trim();
    // A single installed invocation binds exit, framed streams, schema, version metadata, and input recheck evidence.
    // Expected IDs stay independent of returned coverage (44 SLOC, HV 1764.280).
    // ignore: halstead-volume, source-lines-of-code
    Future<Map<String, Object?>> invoke(
      int expected,
      String runtimePath, {
      required String? expectedSdk,
      List<String> expectedProjectIds = const ['dart'],
    }) async {
      final result = await runProcess(
        [binary.path, '--root', root.path, 'check', '--detail', 'full'],
        workingDirectory: base.path,
        environment: {...Platform.environment, 'PATH': runtimePath},
        timeout: const Duration(seconds: 45),
      );
      check(
        result.exitCode == expected,
        'Exit ${result.exitCode}, expected $expected: ${utf8.decode(result.stdout)}; ${utf8.decode(result.stderr)}',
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
      final versions = jsonObject(value['tool_versions']);
      check(
        versions.length == 2 &&
            versions.containsKey('archway') &&
            sameJson(versions['projects'], [
              for (final id in expectedProjectIds)
                {
                  'project_id': id,
                  'adapter_version': '0.1.0',
                  'runtime_version': expectedSdk,
                },
            ]),
        'Unexpected Dart version metadata for selected policy: ${utf8.decode(result.stdout)}',
      );
      check(
        jsonObject(
              jsonObject(value['payload'])['input_identity'],
            )['rechecked'] ==
            true,
        'Inputs were not rechecked',
      );
      count++;
      return value;
    }

    var value = await invoke(1, realPath, expectedSdk: selectedSdkVersion);
    check(value['status'] == 'negative', 'Dart result must be negative');
    check(
      jsonObject(value['payload'])['analysis_complete'] == true,
      'Dart analysis incomplete',
    );
    check(
      sameJson(jsonObject(value['payload'])['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      }),
      'Dart observation mismatch',
    );
    check(
      sameJson(
        {
          for (final edge in jsonObjects(
            jsonObject(jsonObject(value['payload'])['facts'])['edges'],
          ))
            edge['project_id']: [
              jsonObject(edge['resolution'])['kind'],
              jsonObject(edge['resolution'])['path'],
            ],
        },
        {
          'dart': ['local', 'lib/core/private.dart'],
        },
      ),
      'Dart edge mismatch',
    );
    check(
      jsonObjects(jsonObject(value['tool_versions'])['projects'])
              .single['runtime_version'] ==
          File(p.join(sdk, 'version')).readAsStringSync().trim(),
      'Dart version mismatch',
    );

    final originalPolicy = policy.readAsStringSync();
    final originalMain = at('lib/app/main.dart').readAsStringSync();
    final originalSpec = at('pubspec.yaml').readAsStringSync();
    // A same-owner acyclic chain can fail solely for its named reachability rule.
    // Coordinates below come from the authored directives, never returned facts.
    final contextDescriptor = {
      'excluded_paths': <String>[],
      'included_paths': ['./'],
      'options_paths': <String>[],
      'package_config_path': '.dart_tool/package_config.json',
      'root': './',
      'sdk_version': selectedSdkVersion,
    };
    final reachabilityContext =
        'dart:dart:${sha256.convert(utf8.encode(jsonEncode(contextDescriptor)))}';
    at('lib/app/main.dart').writeAsStringSync("import 'bridge.dart';\n");
    at('lib/app/end.dart').writeAsStringSync('class End {}\n');
    for (final mode in ['violation', 'warning', 'incomplete', 'inactive']) {
      final incomplete = mode == 'incomplete';
      final active = mode != 'inactive';
      final warningOnly = mode == 'warning';
      at('lib/app/bridge.dart').writeAsStringSync(
        "export 'end.dart';\n${incomplete ? "import 'missing.dart';\n" : ''}",
      );
      policy.writeAsStringSync(
        '$originalPolicy${active ? """
forbidden_reachability:
  boundary:
    from: [{path: lib/app/main.dart}]
    to: [{path: lib/app/end.dart}]
    ignore_edges:
      - {from: lib/app/main.dart, to: {path: lib/app/end.dart}}
      ${warningOnly ? '- {from: lib/app/main.dart, to: {path: lib/app/bridge.dart}}' : ''}
""" : ''}',
      );
      final result = await invoke(
        incomplete ? 2 : (active && !warningOnly ? 1 : 0),
        realPath,
        expectedSdk: selectedSdkVersion,
      );
      final payload = jsonObject(result['payload']);
      check(
        result['status'] ==
            (incomplete
                ? 'incomplete'
                : (active && !warningOnly ? 'negative' : 'ok')),
        'Reachability $mode status mismatch: $result',
      );
      check(
        payload['analysis_complete'] == !incomplete,
        'Reachability $mode completeness mismatch',
      );
      check(
        sameJson(result['diagnostics'], []),
        'Reachability leaked into top-level diagnostics',
      );
      check(
        sameJson(payload['tool_errors'], []),
        'Reachability $mode unexpected tool errors',
      );
      check(
        sameJson(
          payload['violations'],
          active && !warningOnly
              ? [
                  {
                    'witness': [
                      for (final (source, target, kind, endColumn) in [
                        (
                          'lib/app/main.dart',
                          'lib/app/bridge.dart',
                          'import',
                          22,
                        ),
                        (
                          'lib/app/bridge.dart',
                          'lib/app/end.dart',
                          'export',
                          19,
                        ),
                      ])
                        {
                          'dependency': {
                            'source': source,
                            'target': target,
                            'source_module_id': 'app',
                            'target_module_id': 'app',
                            'kind': kind,
                            'branch': 0,
                          },
                          'project_id': 'dart',
                          'context_id': reachabilityContext,
                          'source_range': {
                            'path': source,
                            'start': {'line': 1, 'column': 1},
                            'end': {'line': 1, 'column': endColumn},
                          },
                        },
                    ],
                    'code': 'REACHABILITY_FORBIDDEN',
                    'severity': 'error',
                    'message':
                        'Forbidden reachability rule "boundary": "lib/app/main.dart" → "lib/app/bridge.dart" → "lib/app/end.dart". Edges: "lib/app/main.dart":1:1-1:22 (project "dart", context "$reachabilityContext"); "lib/app/bridge.dart":1:1-1:19 (project "dart", context "$reachabilityContext").',
                    'rule_pointer': '/forbidden_reachability/boundary',
                    'path': 'lib/app/main.dart',
                    'project_id': 'dart',
                    'source_range': {
                      'path': 'lib/app/main.dart',
                      'start': {'line': 1, 'column': 1},
                      'end': {'line': 1, 'column': 22},
                    },
                    'recovery_hints': <String>[],
                  },
                ]
              : [],
        ),
        'Reachability $mode proof or first anchor mismatch: $payload',
      );
      check(
        sameJson(
          payload['warnings'],
          active && !incomplete
              ? [
                  {
                    'code': 'REACHABILITY_EXCEPTION_UNUSED',
                    'severity': 'warning',
                    'message': 'Unused reachability exception for rule "boundary": "lib/app/main.dart" → "lib/app/end.dart".',
                    'rule_pointer':
                        '/forbidden_reachability/boundary/ignore_edges/0',
                    'path': null,
                    'project_id': null,
                    'source_range': null,
                    'recovery_hints': <String>[],
                  },
                ]
              : [],
        ),
        'Reachability $mode warning channel mismatch: $payload',
      );
      check(
        sameJson(
          jsonObjects(payload['unknowns']).map((row) => row['code']).toList(),
          incomplete ? ['UNRESOLVED_IMPORT'] : [],
        ),
        'Reachability $mode unexpected unknowns: $payload',
      );
    }
    at('lib/app/bridge.dart').deleteSync();
    at('lib/app/end.dart').deleteSync();
    at('lib/app/main.dart').writeAsStringSync(originalMain);
    policy.writeAsStringSync(originalPolicy);
    // Real delimiter-bearing filenames bind decoded proof to compiler spans.
    at('lib/app/left → right.dart').writeAsStringSync("export 'main.dart';\n");
    at('lib/app/main.dart')
        .writeAsStringSync("import 'left%20%E2%86%92%20right.dart';\n");
    for (final enabled in [false, true]) {
      policy.writeAsStringSync(
        '$originalPolicy\nintra_module_file_cycles: $enabled\n',
      );
      final fileReport = await invoke(
        enabled ? 1 : 0,
        realPath,
        expectedSdk: selectedSdkVersion,
      );
      final payload = jsonObject(fileReport['payload']);
      final findings = jsonObjects(payload['violations']);
      check(
        payload['analysis_complete'] == true,
        'Incomplete file-cycle evidence',
      );
      check(
        fileReport['status'] == (enabled ? 'negative' : 'ok'),
        'File-cycle status mismatch',
      );
      if (enabled) {
        check(
          sameJson(findings, [
            {
              'witness': [
                for (final (source, target, kind, endColumn) in [
                  (
                    'lib/app/left → right.dart',
                    'lib/app/main.dart',
                    'export',
                    20,
                  ),
                  (
                    'lib/app/main.dart',
                    'lib/app/left → right.dart',
                    'import',
                    40,
                  ),
                ])
                  {
                    'dependency': {
                      'source': source,
                      'target': target,
                      'source_module_id': 'app',
                      'target_module_id': 'app',
                      'kind': kind,
                      'branch': 0,
                    },
                    'project_id': 'dart',
                    'context_id': reachabilityContext,
                    'source_range': {
                      'path': source,
                      'start': {'line': 1, 'column': 1},
                      'end': {'line': 1, 'column': endColumn},
                    },
                  },
              ],
              'code': 'INTRA_MODULE_FILE_CYCLE',
              'severity': 'error',
              'message': 'Intra-module file cycle: "lib/app/left → right.dart" → "lib/app/main.dart" → "lib/app/left → right.dart". Edges: "lib/app/left → right.dart":1:1-1:20; "lib/app/main.dart":1:1-1:40.',
              'rule_pointer': '/intra_module_file_cycles',
              'path': 'lib/app/left → right.dart',
              'project_id': 'dart',
              'source_range': {
                'path': 'lib/app/left → right.dart',
                'start': {'line': 1, 'column': 1},
                'end': {'line': 1, 'column': 20},
              },
              'recovery_hints': <String>[],
            },
          ]),
          'File-cycle quoted proof or anchor differs: $findings',
        );
      } else {
        check(findings.isEmpty, 'Disabled file rule produced findings');
      }
    }
    at('lib/app/left → right.dart').deleteSync();
    at('lib/app/main.dart').writeAsStringSync(originalMain);
    policy.writeAsStringSync(originalPolicy);
    // Mandatory module cycles use actual imports, including when another target is unresolved.
    policy.writeAsStringSync(
      originalPolicy
          .replaceFirst(
            'allows: [], public: []}',
            'allows: [core], public: [lib/app/main.dart]}',
          )
          .replaceFirst(
            'allows: [], public: []}',
            'allows: [app], public: [lib/core/private.dart]}',
          ),
    );
    at('lib/core/private.dart')
        .writeAsStringSync("import '../app/main.dart';\n");
    for (final incomplete in [false, true]) {
      at('lib/app/main.dart').writeAsStringSync(
        '$originalMain${incomplete ? "import 'missing.dart';\n" : ''}',
      );
      final cycleReport = await invoke(
        incomplete ? 2 : 1,
        realPath,
        expectedSdk: selectedSdkVersion,
      );
      check(
        cycleReport['status'] == (incomplete ? 'incomplete' : 'negative'),
        'Module cycle status mismatch',
      );
      final payload = jsonObject(cycleReport['payload']);
      final cycles = jsonObjects(payload['violations'])
          .where((row) => row['code'] == 'MODULE_DEPENDENCY_CYCLE')
          .toList();
      check(
        cycles.length == 1 && jsonObjects(payload['violations']).length == 1,
        'Expected exactly one mandatory module cycle: $cycles',
      );
      check(
        sameJson(cycles.single, {
          'witness': [
            for (final (source, target, sourceOwner, targetOwner, endColumn)
                in [
                  (
                    'lib/app/main.dart',
                    'lib/core/private.dart',
                    'app',
                    'core',
                    31,
                  ),
                  (
                    'lib/core/private.dart',
                    'lib/app/main.dart',
                    'core',
                    'app',
                    27,
                  ),
                ])
              {
                'dependency': {
                  'source': source,
                  'target': target,
                  'source_module_id': sourceOwner,
                  'target_module_id': targetOwner,
                  'kind': 'import',
                  'branch': 0,
                },
                'project_id': 'dart',
                'context_id': reachabilityContext,
                'source_range': {
                  'path': source,
                  'start': {'line': 1, 'column': 1},
                  'end': {'line': 1, 'column': endColumn},
                },
              },
          ],
          'code': 'MODULE_DEPENDENCY_CYCLE',
          'severity': 'error',
          'message': 'Module dependency cycle: app → core → app. Edges: "lib/app/main.dart":1:1-1:31; "lib/core/private.dart":1:1-1:27.',
          'rule_pointer': null,
          'path': 'lib/app/main.dart',
          'project_id': 'dart',
          'source_range': {
            'path': 'lib/app/main.dart',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 31},
          },
          'recovery_hints': <String>[],
        }),
        'Module cycle proof or first-edge anchor mismatch: $cycles',
      );
      check(
        payload['analysis_complete'] == !incomplete,
        'Module cycle completeness mismatch',
      );
      if (incomplete) {
        check(
          jsonObjects(payload['unknowns'])
              .any((row) => row['code'] == 'UNRESOLVED_IMPORT'),
          'Missing unresolved control',
        );
      }
    }
    at('lib/core/private.dart').writeAsStringSync('class Thing {}\n');
    at('lib/app/main.dart').writeAsStringSync(originalMain);
    policy.writeAsStringSync(originalPolicy);

    at('pubspec.yaml').writeAsStringSync(
      '$originalSpec'
      'dependencies:\n  collection: $fixtureCollectionVersion\n',
    );
    await checked(
      [dartExecutable(sdk), '--suppress-analytics', 'pub', 'get', '--offline'],
      seconds: 45,
      cwd: root.path,
    );
    for (final (rule, owners, pointers) in <(String, String, List<String>)>[
      (
        '{deny: [package:collection, package:collection, dart:io, dart:io]}',
        '{}',
        ['deny/0', 'deny/0', 'deny/2', 'deny/2'],
      ),
      (
        '{allow: []}',
        '{package:collection: app}',
        ['allow', 'allow', 'allow', 'allow', 'allow'],
      ),
      (
        '{allow: [package:collection, dart:io, dart:async], deny: [package:collection, package:collection, dart:io, dart:io]}',
        '{package:collection: app}',
        ['deny/0', 'deny/0', 'deny/2', 'deny/2'],
      ),
      ('{allow: [package:collection, dart:io, dart:async]}', '{}', []),
      (
        '{allow: [], deny: [package:collection, package:collection, dart:io]}',
        '{package:collection: core}',
        [
          'owners/package:collection',
          'owners/package:collection',
          'deny/2',
          'deny/2',
          'allow',
        ],
      ),
    ]) {
      policy.writeAsStringSync(
        '$originalPolicy\nexternal_dependencies: {owners: $owners, modules: {app: $rule}}\n',
      );
      for (final incomplete in [false, true]) {
        at('lib/app/main.dart').writeAsStringSync(
          "import 'package:collection/collection.dart';\n"
          "export 'package:collection/collection.dart';\n"
          "import 'dart:io';\nimport 'dart:io/io.dart';\nimport 'dart:async';\n"
          "${incomplete ? "import 'missing.dart';\n" : ''}",
        );
        value = await invoke(
          incomplete
              ? 2
              : pointers.isEmpty
              ? 0
              : 1,
          realPath,
          expectedSdk: selectedSdkVersion,
        );
        check(
          value['status'] ==
              (incomplete
                  ? 'incomplete'
                  : pointers.isEmpty
                  ? 'ok'
                  : 'negative'),
          'External deny precedence',
        );
        final payload = jsonObject(value['payload']);
        final violations = jsonObjects(payload['violations']);
        check(
          violations.length == pointers.length,
          'External permission count',
        );
        check(
          payload['analysis_complete'] == !incomplete,
          'External completeness',
        );
        for (final (index, item) in violations.indexed) {
          final owner = pointers[index].startsWith('owners/');
          check(
            item['code'] ==
                    (owner
                        ? 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'
                        : 'EXTERNAL_DEPENDENCY_NOT_ALLOWED') &&
                item['rule_pointer'] ==
                    (owner
                        ? '/external_dependencies/${pointers[index]}'
                        : '/external_dependencies/modules/app/${pointers[index]}') &&
                item['project_id'] == 'dart' &&
                item['path'] == 'lib/app/main.dart' &&
                (item['message'] as String).contains(
                  index < 2
                      ? 'package:collection'
                      : index < 4
                      ? 'dart:io'
                      : 'dart:async',
                ) &&
                sameJson(item['source_range'], {
                  'path': 'lib/app/main.dart',
                  'start': {'line': index + 1, 'column': 1},
                  'end': {
                    'line': index + 1,
                    'column': [45, 45, 18, 26, 21][index],
                  },
                }),
            'External deny attribution',
          );
        }
        check(
          sameJson(payload['observed'], {
            'files': 2,
            'analyzed_files': 2,
            'edges': incomplete ? 6 : 5,
          }),
          'External deny observations',
        );
        final edges = jsonObjects(jsonObject(payload['facts'])['edges']);
        check(
          edges
              .take(2)
              .every(
                (edge) => sameJson(edge['resolution'], {
                  'kind': 'external',
                  'identity': 'package:collection/collection.dart',
                }),
              ),
          'Package deny URI projection',
        );
        check(
          sameJson(
            edges.skip(2).take(3).map((edge) => edge['resolution']).toList(),
            [
              {'kind': 'builtin', 'identity': 'dart:io'},
              {'kind': 'builtin', 'identity': 'dart:io/io.dart'},
              {'kind': 'builtin', 'identity': 'dart:async'},
            ],
          ),
          'SDK deny URI projection',
        );
      }
    }
    at('lib/app/main.dart').writeAsStringSync(originalMain);
    Directory(p.join(root.path, 'selected')).createSync();
    at('selected/pubspec.yaml').writeAsStringSync(
      'dependencies:\n  unused_sdk: {sdk: flutter}\n  unused_path: {path: ../elsewhere}\n  unused_workspace: {workspace: true}\n',
    );
    for (final unknown in [false, true]) {
      policy.writeAsStringSync(
        '$originalPolicy\nexternal_dependencies:\n  packages:\n'
        '    - {project: dart, root: selected/, owner: app, dependencies: {allow: [needed], required: [needed, needed]}}\n'
        '    - {project: dart, root: missing/, dependencies: ${unknown ? '{allow: []}' : '{deny: []}'}}\n',
      );
      value = await invoke(
        unknown ? 2 : 1,
        realPath,
        expectedSdk: selectedSdkVersion,
      );
      final payload = jsonObject(value['payload']);
      check(
        value['status'] == (unknown ? 'incomplete' : 'negative'),
        'Selected manifest status',
      );
      check(
        payload['analysis_complete'] == !unknown,
        'Selected manifest completeness',
      );
      final violations = jsonObjects(payload['violations']);
      check(
        violations.length == 5 &&
            violations.any((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED'),
        'Retain independent source finding',
      );
      final declarations = violations
          .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED')
          .toList();
      check(declarations.length == 3, 'Unused raw declaration count');
      final requiredRow = violations.singleWhere(
        (row) => row['code'] == 'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
      );
      check(
        requiredRow['path'] == 'selected/pubspec.yaml' &&
            requiredRow['project_id'] == 'dart' &&
            requiredRow['source_range'] == null &&
            requiredRow['rule_pointer'] ==
                '/external_dependencies/packages/0/dependencies/required/0' &&
            (requiredRow['message'] as String).contains(
              'needed in dependencies',
            ),
        'Required missing transport attribution',
      );
      for (final row in declarations) {
        check(
          row['path'] == 'selected/pubspec.yaml' &&
              row['project_id'] == 'dart' &&
              row['source_range'] == null &&
              row['rule_pointer'] ==
                  '/external_dependencies/packages/0/dependencies/allow' &&
              (row['message'] as String).contains('dependencies'),
          'Selected declaration attribution',
        );
      }
      final issues = jsonObjects(payload['unknowns']);
      check(
        issues.length == (unknown ? 1 : 0),
        'Inactive manifest must add no unknown',
      );
      if (unknown) {
        check(
          issues.single['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED' &&
              issues.single['path'] == 'missing/pubspec.yaml' &&
              issues.single['project_id'] == 'dart' &&
              issues.single['source_range'] == null &&
              issues.single['rule_pointer'] ==
                  '/external_dependencies/packages/1/dependencies',
          'Selected unknown attribution',
        );
      }
      check(
        sameJson(payload['observed'], {
          'files': 2,
          'analyzed_files': 2,
          'edges': 1,
        }),
        'No declaration source-count fabrication',
      );
    }
    Directory(p.join(root.path, 'missing')).createSync(recursive: true);
    at('selected/pubspec_overrides.yaml')
        .writeAsStringSync('dependency_overrides: {fixture_lint: null}\n');
    for (final section in ['dev_dependencies', 'dependency_overrides']) {
      at('selected/pubspec.yaml').writeAsStringSync(
        'dependencies: [inactive]\n$section: {fixture_lint: {sdk: flutter}}\n',
      );
      policy.writeAsStringSync(
        '$originalPolicy\nexternal_dependencies:\n  packages:\n'
        '    - {project: dart, root: selected/, $section: {deny: [fixture_lint, fixture_lint]}}\n'
        '    - {project: dart, root: missing/, $section: {allow: []}}\n',
      );
      value = await invoke(2, realPath, expectedSdk: selectedSdkVersion);
      final devPayload = jsonObject(value['payload']);
      final devRows = jsonObjects(devPayload['violations'])
          .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED')
          .toList();
      check(
        devRows.length == (section == 'dependency_overrides' ? 2 : 1) &&
            devRows
                    .where((row) => row['path'] == 'selected/pubspec.yaml')
                    .length ==
                1 &&
            (section != 'dependency_overrides' ||
                devRows
                        .where(
                          (row) =>
                              row['path'] == 'selected/pubspec_overrides.yaml',
                        )
                        .length ==
                    1),
        'Two-file raw declaration attribution',
      );
      for (final devRow in devRows) {
        final devIssue = jsonObjects(devPayload['unknowns']).single;
        check(
          value['status'] == 'incomplete' &&
              devPayload['analysis_complete'] == false &&
              devRow['rule_pointer'] ==
                  '/external_dependencies/packages/0/$section/deny/0' &&
              devRow['project_id'] == 'dart' &&
              devRow['source_range'] == null &&
              (devRow['message'] as String).contains(
                'fixture_lint in $section',
              ) &&
              devIssue['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED' &&
              devIssue['rule_pointer'] ==
                  '/external_dependencies/packages/1/$section' &&
              devIssue['path'] == 'missing/pubspec.yaml' &&
              devIssue['project_id'] == 'dart',
          'Dev declaration transport and incomplete precedence',
        );
      }
    }
    Directory(p.join(root.path, 'utility')).createSync();
    at('selected/pubspec.yaml')
        .writeAsStringSync('dependencies: {foreign: any}\n');
    at('utility/pubspec.yaml')
        .writeAsStringSync('dev_dependencies: {foreign: any}\n');
    at('utility/pubspec_overrides.yaml')
        .writeAsStringSync('dependency_overrides: {foreign: null}\n');
    policy.writeAsStringSync(
      '$originalPolicy\nexternal_dependencies:\n  declarations: {package:foreign: []}\n  packages:\n'
      '    - {project: dart, root: selected/, owner: app, dependencies: {required: [needed]}}\n'
      '    - {project: dart, root: utility/}\n',
    );
    value = await invoke(1, realPath, expectedSdk: selectedSdkVersion);
    final centralPayload = jsonObject(value['payload']);
    final placements = jsonObjects(centralPayload['violations'])
        .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_WRONG_ROOT')
        .toList();
    check(
      placements.length == 3,
      'Central placement includes registration-only companion root',
    );
    check(
      placements.map((row) => row['path']).toSet().containsAll({
        'selected/pubspec.yaml',
        'utility/pubspec.yaml',
        'utility/pubspec_overrides.yaml',
      }),
      'Central actual manifest paths',
    );
    check(
      placements.every(
        (row) =>
            row['project_id'] == 'dart' &&
            row['source_range'] == null &&
            row['rule_pointer'] ==
                '/external_dependencies/declarations/package:foreign',
      ),
      'Central original pointer and project transport',
    );
    check(
      placements.any(
            (row) => (row['message'] as String).contains(
              'foreign in dev_dependencies',
            ),
          ) &&
          placements.any(
            (row) => (row['message'] as String).contains(
              'foreign in dependency_overrides',
            ),
          ),
      'Central native section transport',
    );
    check(
      jsonObjects(centralPayload['violations']).any(
        (row) =>
            row['code'] == 'PACKAGE_DEPENDENCY_REQUIRED_MISSING' &&
            row['rule_pointer'] ==
                '/external_dependencies/packages/0/dependencies/required/0',
      ),
      'Central and required findings coexist',
    );
    check(
      jsonObjects(centralPayload['unknowns']).isEmpty,
      'Central placement is complete',
    );
    Directory(p.join(root.path, 'local_target', 'lib'))
        .createSync(recursive: true);
    at('local_target/lib/api.entry').writeAsStringSync('local entry');
    at('selected/pubspec.yaml').writeAsStringSync(
      'dependencies: {local_core: {path: ../local_target, version: null}}\n',
    );
    for (final validName in [false, true]) {
      at('local_target/pubspec.yaml')
          .writeAsStringSync('name: ${validName ? 'local_core' : 'wrong'}\n');
      policy.writeAsStringSync(
        '$originalPolicy\nexternal_dependencies:\n  packages:\n'
        '    - {project: dart, root: selected/, owner: app, dependencies: {constraints: {local_core: {source: path, roots: [{project: dart, root: local_target/}], entrypoint: lib/api.entry}}}}\n'
        '    - {project: dart, root: local_target/, owner: core}\n',
      );
      final pathValue = await invoke(
        1,
        realPath,
        expectedSdk: selectedSdkVersion,
      );
      final pathPayload = jsonObject(pathValue['payload']);
      final row = jsonObjects(pathPayload['violations'])
          .singleWhere((row) => row['path'] == 'selected/pubspec.yaml');
      check(
        row['code'] ==
                (validName
                    ? 'LOCAL_TARGET_OUTSIDE_SCOPE'
                    : 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION') &&
            row['rule_pointer'] ==
                (validName
                    ? null
                    : '/external_dependencies/packages/0/dependencies/constraints/local_core') &&
            row['project_id'] == 'dart' &&
            row['source_range'] == null,
        'Demanded local target principal attribution',
      );
      check(
        jsonObjects(pathPayload['unknowns']).isEmpty &&
            sameJson(pathPayload['observed'], {
              'files': 2,
              'analyzed_files': 2,
              'edges': 1,
            }),
        'Demanded local target complete authentic source counts',
      );
    }
    policy.writeAsStringSync(originalPolicy);
    at('lib/app/main.dart').writeAsStringSync(originalMain);
    at('pubspec.yaml').writeAsStringSync(originalSpec);

    final runtime = Directory(p.join(base.path, 'runtime boundary fixture'));
    Directory(p.join(runtime.path, 'bin')).createSync(recursive: true);
    File(p.join(sdk, 'version')).copySync(p.join(runtime.path, 'version'));
    copyTree(
      Directory(p.join(sdk, 'lib')),
      Directory(p.join(runtime.path, 'lib')),
    );
    final counter = File(p.join(base.path, 'version queries'))
      ..writeAsStringSync('');
    await compileTripwire(
      sdk,
      dartExecutable(runtime.path),
      counter,
      delegate: dartExecutable(sdk),
    );
    final original = policy.readAsStringSync();
    policy.writeAsStringSync(
      original.replaceFirst(
        'scope: [lib/]',
        '  - {id: dart_other, adapter: dart, package_roots: [./]}\nscope: [lib/]',
      ),
    );
    final runtimePath = path([p.join(runtime.path, 'bin')]);
    value = await invoke(
      2,
      runtimePath,
      expectedSdk: selectedSdkVersion,
      expectedProjectIds: const ['dart', 'dart_other'],
    );
    check(
      sameJson(counter.readAsLinesSync(), ['query']),
      'Expected one preflight: ${counter.readAsStringSync()}',
    );
    final dartRows = jsonObjects(
      jsonObject(jsonObject(value['payload'])['coverage'])['files'],
    ).where((row) => (row['path'] as String).endsWith('.dart'));
    check(
      dartRows.every(
        (row) =>
            row['assignment'] == 'ambiguous' &&
            (row['candidates'] as List<Object?>).length == 2,
      ),
      'Overlapping Dart assignments',
    );
    policy.writeAsStringSync(original);

    // This controlled installation is rejection evidence, never SDK acceptance.
    final capability = ExperimentStatus.currentVersion;
    final futureVersion = '${capability.major}.${capability.minor + 1}.0';
    File(p.join(runtime.path, 'version')).writeAsStringSync('$futureVersion\n');
    await compileTripwire(
      sdk,
      dartExecutable(runtime.path),
      counter,
      delegate: dartExecutable(sdk),
      versionOutput: futureVersion,
    );
    value = await invoke(2, runtimePath, expectedSdk: null);
    check(
      jsonObjects(jsonObject(value['tool_versions'])['projects'])
                  .single['runtime_version'] ==
              null &&
          jsonObjects(jsonObject(value['payload'])['tool_errors'])
              .any((error) => error['code'] == 'DART_SDK_UNAVAILABLE'),
      'SDK language beyond the bundled analyzer must fail SDK preparation',
    );
    check(
      jsonObjects(
        jsonObject(jsonObject(value['payload'])['coverage'])['projects'],
      ).every((project) => jsonObjects(project['contexts']).isEmpty),
      'Unsupported SDK language published an analysis context',
    );

    File(p.join(runtime.path, 'version')).writeAsStringSync('0.0.0\n');
    final queriesBefore = counter.readAsBytesSync();
    value = await invoke(2, runtimePath, expectedSdk: null);
    check(
      sameJson(
        jsonObjects(jsonObject(value['payload'])['tool_errors'])
            .map((row) => row['code'])
            .toList(),
        ['DART_SDK_UNAVAILABLE', 'DART_SDK_VERSION_UNSUPPORTED'],
      ),
      'Wrong SDK metadata accepted',
    );
    check(
      sameJson(counter.readAsBytesSync(), queriesBefore),
      'Wrong SDK executable was queried',
    );

    value = await invoke(2, '/no-runtime-here', expectedSdk: null);
    check(value['status'] == 'incomplete', 'Missing Dart must be incomplete');
    check(
      jsonObjects(jsonObject(value['tool_versions'])['projects'])
              .single['runtime_version'] ==
          null,
      'Missing SDK version must be null',
    );
    check(
      (jsonObject(jsonObject(value['payload'])['facts'])['edges']
              as List<Object?>)
          .isEmpty,
      'Missing SDK fabricated facts',
    );
    check(
      sameJson(
        jsonObjects(jsonObject(value['payload'])['tool_errors'])
            .map((row) => row['code'])
            .toList(),
        ['DART_SDK_NOT_FOUND', 'DART_SDK_UNAVAILABLE'],
      ),
      'Missing Dart error',
    );

    final marker = at('executed-project-code');
    final wrapper = at(p.basename(dartExecutable(sdk)));
    await compileTripwire(sdk, wrapper.path, marker);
    final calibration = await runProcess([
      wrapper.path,
      '--version',
    ], timeout: const Duration(seconds: 5));
    check(
      calibration.exitCode == 99 &&
          marker.existsSync() &&
          marker.readAsStringSync() == 'query\n',
      'Project-runtime tripwire did not record its calibration execution',
    );
    marker.deleteSync();
    final aliases = Directory(p.join(base.path, 'aliases'))..createSync();
    Link(p.join(aliases.path, p.basename(wrapper.path)))
        .createSync(wrapper.path);
    await invoke(2, path([aliases.path, root.path]), expectedSdk: null);
    check(!marker.existsSync(), 'Project-local runtime executed through alias');

    await _checkRejectedSourceSpelling(
      root,
      policy,
      original,
      () => invoke(2, realPath, expectedSdk: selectedSdkVersion),
    );
  } finally {
    base.deleteSync(recursive: true);
  }
  stdout.writeln('$count real Dart AOT process checks passed');
}

// One rejected physical spelling must remain unresolved as a policy operand while retaining the independently observed physical input.
// ignore: halstead-volume
Future<void> _checkRejectedSourceSpelling(
  Directory root,
  File policy,
  String original,
  Future<Map<String, Object?>> Function() inspect,
) async {
  File at(String name) => File(p.join(root.path, name));
  Directory(p.join(root.path, 'lib/ignored')).createSync();
  at('lib/ignored/bad[1].dart').writeAsStringSync('class Odd {}');
  at('lib/app/main.dart').writeAsStringSync("import '../ignored/bad[1].dart';");
  policy.writeAsStringSync(
    original.replaceFirst('exclude: []', 'exclude: [lib/ignored/]'),
  );
  final value = await inspect();
  final edge = jsonObjects(
    jsonObject(jsonObject(value['payload'])['facts'])['edges'],
  ).firstWhere((edge) => edge['project_id'] == 'dart');
  check(
    sameJson(edge['resolution'], {'kind': 'unresolved'}),
    'Unsupported spelling became a Plan operand',
  );
  check(
    jsonObjects(
      jsonObject(jsonObject(value['payload'])['input_identity'])['inputs'],
    ).any(
      (input) =>
          jsonObject(input['location'])['path'] == 'lib/ignored/bad[1].dart',
    ),
    'Physical input evidence lost',
  );
}
