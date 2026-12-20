// Bounded installed-CLI checks for real nonregular Dart analyzer resources.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../tool/validation/json_schema.dart';
import '../tool/validation/json_values.dart';
import 'support/json_values.dart';
import 'support/process_support.dart';

// Calibrate a working SDK before nonregular version, libraries and options faults, then verify recovery and retained alias identity.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> main(List<String> arguments) async {
  if (arguments.length != 2) {
    stderr.writeln(
      'Usage: dart run test/dart_resource_process_smoke.dart <executable> <dart-sdk>',
    );
    exitCode = 64;
    return;
  }
  final executable = File(arguments[0]).resolveSymbolicLinksSync();
  final sdk = Directory(arguments[1]).resolveSymbolicLinksSync();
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
        .createTempSync('archway-resource-types-')
        .resolveSymbolicLinksSync(),
  );
  var count = 0;
  try {
    final root = Directory(p.join(base.path, 'project'))..createSync();
    File at(String name) => File(p.join(root.path, name));
    Directory(p.join(root.path, 'lib')).createSync();
    Directory(p.join(root.path, '.dart_tool')).createSync();
    at('lib/main.dart').writeAsStringSync('class App {}');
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
    at('architecture.yaml').writeAsStringSync('''version: 3
subsystems: []
projects: [{id: dart, adapter: dart, package_roots: [./]}]
scope: [lib/]
exclude: []
nodes:
  - {id: app, responsibility: Application, owns: [lib/], allows: [], public: []}
''');
    // Resource invocation validation keeps exit, schema, stream, and incomplete-evidence checks inseparable.
    Future<Map<String, Object?>> invoke(String runtime, int expected) async {
      final result = await runProcess(
        [executable, '--root', root.path, 'check', '--detail', 'full'],
        timeout: const Duration(seconds: 5),
        workingDirectory: base.path,
        environment: {...Platform.environment, 'PATH': p.join(runtime, 'bin')},
      );
      final output = result.stdout, errors = result.stderr;
      _check(
        result.exitCode == expected,
        '$runtime: exit ${result.exitCode}; stdout=$output; stderr=$errors',
      );
      _check(errors.isEmpty, '$runtime: unexpected stderr=$errors');
      _check(
        output.where((byte) => byte == 10).length == 1,
        '$runtime: expected one JSON line',
      );
      final value = jsonObject(jsonDecode(utf8.decode(output)));
      final violations = schema.errors(value);
      _check(
        violations.isEmpty,
        '$runtime: invalid public schema: $violations',
      );
      _check(
        value['exit_code'] == expected,
        '$runtime: envelope exit mismatch',
      );
      count++;
      return value;
    }

    _check(
      jsonObject((await invoke(sdk, 0))['payload'])['analysis_complete'] ==
          true,
      'Prepared SDK must produce complete analysis',
    );
    final damaged = Directory(p.join(base.path, 'damaged SDK'))..createSync();
    Directory(p.join(damaged.path, 'bin')).createSync();
    String dartExecutable(String directory) =>
        p.join(directory, 'bin', Platform.isWindows ? 'dart.exe' : 'dart');
    File(dartExecutable(sdk)).copySync(dartExecutable(damaged.path));
    final version = p.join(damaged.path, 'version');
    Directory(version).createSync();
    try {
      final value = await invoke(damaged.path, 2);
      _check(
        sameJson(
          jsonObjects(jsonObject(value['payload'])['tool_errors'])
              .map((row) => row['code'])
              .toList(),
          ['DART_SDK_METADATA_INVALID', 'DART_SDK_UNAVAILABLE'],
        ),
        'Nonregular SDK version must reject the runtime',
      );
    } finally {
      Directory(version).deleteSync();
    }
    File(p.join(sdk, 'version')).copySync(version);
    Directory(p.join(damaged.path, 'lib')).createSync();
    final libraries = p.join(damaged.path, 'lib', 'libraries.json');
    Directory(libraries).createSync();
    try {
      _check(
        sameJson(
          jsonObjects(
            jsonObject(
              (await invoke(damaged.path, 2))['payload'],
            )['tool_errors'],
          ).map((row) => row['code']).toList(),
          ['DART_SDK_METADATA_INVALID', 'DART_SDK_UNAVAILABLE'],
        ),
        'Nonregular SDK libraries must reject the runtime',
      );
      final options = at('analysis_options.yaml');
      Directory(options.path).createSync();
      try {
        _check(
          jsonObject((await invoke(sdk, 2))['payload'])['analysis_complete'] ==
              false,
          'Nonregular analyzer options cannot become a complete analysis',
        );
      } finally {
        Directory(options.path).deleteSync();
      }
      _check(
        jsonObject((await invoke(sdk, 0))['payload'])['analysis_complete'] ==
            true,
        'Analysis must recover after removing nonregular options',
      );
      final actualOptions = at('options.actual.yaml')
        ..writeAsStringSync('analyzer:\n  language:\n    strict-casts: true\n');
      Link(options.path).createSync(actualOptions.path);
      final value = await invoke(sdk, 0);
      _check(
        jsonObjects(
          jsonObject(jsonObject(value['payload'])['input_identity'])['aliases'],
        ).any(
          (alias) => sameJson(alias, {
            'observed_file_uri': options.uri.toString(),
            'canonical_file_uri': actualOptions.uri.toString(),
          }),
        ),
        'Options alias must retain observed and canonical file identities',
      );
    } finally {
      Directory(libraries).deleteSync();
    }
  } finally {
    base.deleteSync(recursive: true);
  }
  const mechanism = 'nonregular directories';
  stdout.writeln(
    '$count bounded real-process resource-type checks passed; mechanism=$mechanism',
  );
}

void _check(bool valid, String message) {
  if (!valid) throw StateError(message);
}
