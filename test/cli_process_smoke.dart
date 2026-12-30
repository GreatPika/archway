// Installed CLI transport and schema acceptance with runtime discovery disabled.
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../tool/validation/json_schema.dart';
import '../tool/validation/json_values.dart';
import 'support/json_values.dart';
import 'support/process_support.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln('Usage: dart run test/cli_process_smoke.dart <executable>');
    exitCode = 64;
    return;
  }
  final probe = _CliProbe(File(arguments.single).absolute.path);
  try {
    final policyBytes = await probe.checkBootstrap();
    await probe.checkSelectedPolicies(policyBytes);
    await probe.checkGrammar();
    await probe.checkExamples();
  } finally {
    probe.dispose();
  }
  stdout.writeln(
    '${probe.count} real executable transport/schema checks passed (runtime PATH cleared).'
    '${Platform.isWindows ? ' 2 policy FIFO scenarios skipped (mkfifo unavailable).' : ''}',
  );
}

// The executable, scratch root, foreign cwd, schemas and single admitted-process count have one issuer across transport and semantic phases.
// ignore: response-for-class, weighted-methods-per-class
class _CliProbe {
  _CliProbe(this.executable);
  final String executable;
  final base = Directory(
    Directory.systemTemp
        .createTempSync('archway-process-')
        .resolveSymbolicLinksSync(),
  );
  late final cwd = Directory(p.join(base.path, 'unrelated cwd ü'))
    ..createSync();
  late final public = _schema('public-result');
  late final export = _schema('export-diagnostics');
  int count = 0;
  Future<CapturedProcess> run(List<String> args) => runProcess(
    [executable, ...args],
    timeout: const Duration(seconds: 10),
    workingDirectory: cwd.path,
    environment: {...Platform.environment, 'PATH': '/no-runtime-here'},
  );

  // One invocation validates the complete CLI transport envelope before returning it to grammar probes.
  // ignore: halstead-volume
  Future<Map<String, Object?>> invoke(
    List<String> args,
    int expected, {
    bool exportMode = false,
  }) async {
    final result = await run(args);
    _check(
      result.exitCode == expected,
      '$args: exit ${result.exitCode}; stdout=${result.stdout}; stderr=${result.stderr}',
    );
    final content = exportMode ? result.stderr : result.stdout;
    final other = exportMode ? result.stdout : result.stderr;
    _check(other.isEmpty, '$args: unexpected other stream: $other');
    _check(
      content.isNotEmpty &&
          content.last == 10 &&
          content.where((byte) => byte == 10).length == 1 &&
          !(content.length >= 3 &&
              content[0] == 0xef &&
              content[1] == 0xbb &&
              content[2] == 0xbf),
      '$args: expected one newline-terminated JSON value without BOM',
    );
    final value = jsonObject(jsonDecode(utf8.decode(content)));
    final errors = (exportMode ? export : public).errors(value);
    _check(errors.isEmpty, '$args: $errors');
    _check(
      value['exit_code'] == result.exitCode,
      '$args: envelope exit mismatch',
    );
    count++;
    return value;
  }

  // Each view keeps actual exit/status, streams, byte hashes and original authored
  // pointers in one absent-file policy transaction without an analysis runtime.
  // Keep those oracles together; its measured maintainability index is 0.49.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  Future<void> checkExamples() async {
    final root = Directory(p.join(base.path, 'examples root'))..createSync();
    const name = 'selected.yaml';
    final policy = File(p.join(root.path, name));
    const header = """
version: 5
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [ui/, billing/]
exclude: []
subsystems: []
nodes:
  - {id: UI, responsibility: UI, owns: [ui/], allows: [Billing], public: []}
  - {id: Billing, responsibility: Billing, owns: [billing/], allows: [], public: [billing/api.dart]}
examples:
""";
    const pass =
        '  - {from: ui/future.dart, to: {path: billing/api.dart}, expect: allowed}\n';
    const failures = """
  - {from: ui/future.dart, to: {path: billing/api.dart}, expect: denied}
  - {from: ui/future.dart, to: {path: ui/other.dart}, expect: allowed}
  - {from: ui/future.dart, to: {path: billing/private.dart}, expect: denied, reason: not_allowed}
""";
    for (final failed in [false, true]) {
      final bytes = utf8.encode('$header${failed ? failures : pass}');
      policy.writeAsBytesSync(bytes);
      for (final command in ['validate', 'check']) {
        final args = ['--root', root.path, command, '--policy', name];
        final checking = command == 'check';
        final value = await invoke(args, failed || checking ? 2 : 0);
        _check(value['policy_path'] == name, '$command: selected policy');
        _check(
          value['policy_hash'] == 'sha256:${sha256.convert(bytes)}',
          '$command: accepted bytes',
        );
        _check(
          value['status'] ==
              (failed
                  ? 'invalid_policy'
                  : checking
                  ? 'incomplete'
                  : 'ok'),
          '$command: example status',
        );
        final diagnostics = jsonObjects(value['diagnostics']);
        _check(
          sameJson(
            diagnostics.map((d) => d['rule_pointer']).toList(),
            failed ? ['/examples/0', '/examples/2'] : [],
          ),
          '$command: original failing rows',
        );
        if (failed) {
          _check(
            diagnostics.every((d) => d['code'] == 'POLICY_EXAMPLE_MISMATCH'),
            '$command: diagnostic codes',
          );
          _check(
            (diagnostics[1]['message'] as String).contains(
                  'expected denied/not_allowed',
                ) &&
                (diagnostics[1]['message'] as String).contains(
                  'actual denied/target_not_public',
                ) &&
                (diagnostics[1]['message'] as String).contains(
                  '/nodes/1/public',
                ),
            '$command: exact reason and governing pointer',
          );
        }
        if (checking && !failed) _checkUnavailableRuntime(value);
        final retired = await invoke([...args, '--format=text'], 64);
        _check(retired['status'] == 'usage_error', '$command: retired text');
        count++;
      }
    }
    _check(
      !Directory(p.join(root.path, 'ui')).existsSync() &&
          !Directory(p.join(root.path, 'billing')).existsSync(),
      'example files must remain absent',
    );
  }

  // Explicit Dart preview, creation, byte identity, validation and conflict form one bootstrap lifecycle with default and unsupported-template controls.
  // ignore: source-lines-of-code, halstead-volume, maintainability-index
  Future<List<int>> checkBootstrap() async {
    final root = Directory(p.join(base.path, 'dart root café'))..createSync();
    final preview = await invoke([
      '--root',
      root.path,
      'init',
      '--template',
      'dart',
      '--dry-run',
    ], 0);
    _check(root.listSync().isEmpty, 'dart: dry-run wrote files');
    final created = await invoke([
      'init',
      '--template=dart',
      '--root=${root.path}',
    ], 0);
    _check(
      jsonObject(created['payload'])['outcome'] == 'created',
      'dart: init outcome',
    );
    final names =
        root.listSync().map((entry) => p.basename(entry.path)).toList()..sort();
    _check(
      sameJson(names, ['.agents', 'architecture.yaml']),
      'dart: unexpected bootstrap files: $names',
    );
    for (final file in jsonObjects(
      jsonObject(preview['payload'])['planned_files'],
    )) {
      _check(
        sameJson(
          File(p.join(root.path, file['path'] as String)).readAsBytesSync(),
          utf8.encode(file['content'] as String),
        ),
        'dart: preview differs from written bytes',
      );
    }
    await invoke(['skill', 'sync', '--root', root.path, '--check'], 0);
    final validated = await invoke(['validate', '--root', root.path], 0);
    final policy = File(p.join(root.path, 'architecture.yaml'))
        .readAsBytesSync();
    _check(
      validated['policy_hash'] == 'sha256:${sha256.convert(policy)}',
      'dart: policy hash differs from exact bytes',
    );
    _check(
      sameJson(validated['payload'], {
        'policy_valid': true,
        'projects': 1,
        'nodes': 0,
      }),
      'dart: validation payload',
    );
    _check(
      sameJson(
        jsonObjects(validated['diagnostics']).map((d) => d['code']).toList(),
        <Object?>[],
      ),
      'dart: explicit starter has no warnings',
    );
    final conflict = await invoke([
      'init',
      '--root',
      root.path,
      '--template',
      'dart',
      '--dry-run',
    ], 2);
    _check(
      jsonObject(conflict['payload'])['outcome'] == 'conflict',
      'dart: expected conflict',
    );
    _check(
      (jsonObject(conflict['payload'])['planned_files'] as List<Object?>)
              .length ==
          2,
      'dart: conflict must retain both planned files',
    );
    final defaultRoot = Directory(p.join(base.path, 'default Dart'))
      ..createSync();
    final defaultInit = await invoke(['--root', defaultRoot.path, 'init'], 0);
    _check(
      jsonObject(defaultInit['payload'])['template'] == 'dart',
      'Default template must be Dart',
    );
    final typescriptRoot = Directory(p.join(base.path, 'TypeScript'))
      ..createSync();
    final typescript = await invoke([
      '--root',
      typescriptRoot.path,
      'init',
      '--template',
      'typescript',
    ], 0);
    final payload = jsonObject(typescript['payload']);
    _check(
      payload['template'] == 'typescript' && payload['outcome'] == 'created',
      'Explicit TypeScript template must be created',
    );
    await invoke(['init', '--template', 'mixed'], 64);
    return File(p.join(defaultRoot.path, 'architecture.yaml'))
        .readAsBytesSync();
  }

  // One selected pathname transitions through regular, linked, missing and nonregular states while exact hashes and new/existing export outputs remain independently checked.
  // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
  Future<void> checkSelectedPolicies(List<int> policyBytes) async {
    final policyRoot = Directory(p.join(base.path, 'policy targets'))
      ..createSync();
    final policyPath = File(p.join(policyRoot.path, 'architecture.yaml'));
    policyPath.writeAsBytesSync(policyBytes);
    final expectedHash = 'sha256:${sha256.convert(policyBytes)}';
    Future<Map<String, Object?>> policyCommand(
      List<String> args,
      int exit, {
      bool exportMode = false,
    }) => invoke(
      ['--root', policyRoot.path, ...args],
      exit,
      exportMode: exportMode,
    );
    Future<void> acceptedPolicy(String kind) async {
      for (final args in [
        ['validate'],
        ['check'],
      ]) {
        final checking = args.first == 'check';
        final result = await policyCommand(args, checking ? 2 : 0);
        _check(
          result['status'] == (checking ? 'incomplete' : 'ok') &&
              result['policy_hash'] == expectedHash &&
              jsonObject(result['payload'])['policy_valid'] == true,
          '$args: $kind policy result or exact-byte hash changed',
        );
        if (checking) _checkUnavailableRuntime(result);
      }
    }

    await acceptedPolicy('regular');
    policyPath.deleteSync();
    Link(policyPath.path).createSync('regular.yaml');
    File(p.join(policyRoot.path, 'regular.yaml')).writeAsBytesSync(policyBytes);
    await acceptedPolicy('linked regular');
    Link(policyPath.path).deleteSync();
    Future<void> rejectedPolicy() async {
      for (final args in [
        ['validate'],
        ['check'],
      ]) {
        final result = await policyCommand(args, 2);
        _check(
          result['status'] == 'error' &&
              result['policy_hash'] == null &&
              jsonObjects(result['diagnostics'])
                  .any((d) => d['code'] == 'POLICY_READ_FAILED') &&
              (args.first != 'check' ||
                  (result['payload'] is Map<String, Object?> &&
                      jsonObject(result['payload'])['policy_valid'] == false &&
                      jsonObject(result['payload'])['analysis_complete'] ==
                          false)),
          '$args: policy read failure response: $result',
        );
      }
    }

    await rejectedPolicy(); // Missing selected policy.
    Directory(policyPath.path).createSync();
    await rejectedPolicy();
    final originalOutput = File(p.join(policyRoot.path, 'graph.mmd'))
      ..writeAsStringSync('existing output');
    for (final (out, overwrite) in [('new.mmd', false), ('graph.mmd', true)]) {
      final result = await policyCommand(
        [
          'export',
          '--format',
          'mermaid',
          '--out',
          out,
          if (overwrite) '--overwrite',
        ],
        2,
        exportMode: true,
      );
      _check(
        result['status'] == 'error' &&
            result['policy_hash'] == null &&
            jsonObjects(result['diagnostics'])
                .any((d) => d['code'] == 'POLICY_READ_FAILED'),
        'export: policy read failure response: $result',
      );
    }
    _check(
      !File(p.join(policyRoot.path, 'new.mmd')).existsSync() &&
          originalOutput.readAsStringSync() == 'existing output',
      'Rejected policy changed export output',
    );
    Directory(policyPath.path).deleteSync();
    Link(policyPath.path).createSync('missing-target.yaml');
    await rejectedPolicy();
    Link(policyPath.path).deleteSync();
    if (!Platform.isWindows) {
      final fifo = await Process.run('mkfifo', [policyPath.path]);
      _check(fifo.exitCode == 0, 'Cannot prepare policy FIFO: ${fifo.stderr}');
      await rejectedPolicy();
      policyPath.deleteSync();
    }
  }

  void _checkUnavailableRuntime(Map<String, Object?> result) {
    final payload = jsonObject(result['payload']);
    _check(
      result['status'] == 'incomplete' &&
          payload['policy_valid'] == true &&
          payload['analysis_complete'] == false &&
          sameJson(
            jsonObjects(payload['tool_errors'])
                .map((row) => row['code'])
                .toList(),
            ['DART_SDK_NOT_FOUND', 'DART_SDK_UNAVAILABLE'],
          ) &&
          sameJson(jsonObject(result['tool_versions'])['projects'], [
            {
              'project_id': 'app',
              'adapter_version': '0.1.0',
              'runtime_version': null,
            },
          ]),
      'PATH-cleared check must retain its accepted project and unavailable SDK: $result',
    );
  }

  // Grammar refusals and informational commands must retain their selected stream and exact installed transport contract.
  // ignore: halstead-volume
  Future<void> checkGrammar() async {
    await invoke(['validate'], 2); // No parent/repository search from cwd.
    await invoke(['init', '--template', 'dart', '--policy', 'x'], 64);
    await invoke(['validate', '--policy', '../escape'], 64);
    await invoke(['not-a-command'], 64);
    await invoke(['export'], 64, exportMode: true);
    File(p.join(cwd.path, 'architecture.yaml')).writeAsStringSync('[');
    final invalid = await invoke(['validate'], 2);
    _check(
      invalid['status'] == 'invalid_policy' && invalid['policy_hash'] != null,
      'Malformed bytes must retain their policy hash',
    );
    for (final args in [
      ['--help'],
      ['--version'],
      ['init', '--help'],
    ]) {
      final result = await run(args);
      _check(
        result.exitCode == 0 &&
            result.stderr.isEmpty &&
            utf8.decode(result.stdout).startsWith('archway'),
        '$args: informational transport: ${result.stdout}; ${result.stderr}',
      );
      count++;
    }
  }

  void dispose() => base.deleteSync(recursive: true);
}

ContractSchema _schema(String name) => ContractSchema(
  jsonObject(
    jsonDecode(
      File.fromUri(
        Platform.script.resolve('../contracts/json/$name.schema.json'),
      ).readAsStringSync(),
    ),
  ),
);

void _check(bool valid, String message) {
  if (!valid) throw StateError(message);
}
