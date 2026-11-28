// Installed CLI transport and schema acceptance with runtime discovery disabled.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../tool/validation/json_schema.dart';
import '../tool/validation/json_values.dart';
import 'support/json_values.dart';

// Standalone CLI grammar and stream probes share one executable and temporary-root lifetime.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<void> main(List<String> arguments) async {
  if (arguments.length != 1) {
    stderr.writeln('Usage: dart run test/cli_process_smoke.dart <executable>');
    exitCode = 64;
    return;
  }
  final executable = File(arguments.single).absolute.path;
  ContractSchema schema(String name) => ContractSchema(
    jsonObject(
      jsonDecode(
        File.fromUri(
          Platform.script.resolve('../contracts/json/$name.schema.json'),
        ).readAsStringSync(),
      ),
    ),
  );
  final public = schema('public-result');
  final export = schema('export-diagnostics');
  final base = Directory(
    Directory.systemTemp
        .createTempSync('archway-process-')
        .resolveSymbolicLinksSync(),
  );
  var count = 0;
  try {
    final cwd = Directory(p.join(base.path, 'unrelated cwd ü'))..createSync();
    // Child capture binds deadline kill/reap and both byte streams to one process result.
    // ignore: halstead-volume
    Future<ProcessResult> run(List<String> args) async {
      final process = await Process.start(
        executable,
        args,
        workingDirectory: cwd.path,
        environment: {...Platform.environment, 'PATH': '/no-runtime-here'},
        includeParentEnvironment: false,
      );
      final output = <int>[], errors = <int>[];
      final completion = Future.wait<Object?>([
        process.exitCode,
        process.stdout.forEach(output.addAll),
        process.stderr.forEach(errors.addAll),
        process.stdin.close(),
      ]);
      List<Object?> result;
      try {
        result = await completion.timeout(const Duration(seconds: 10));
      } on TimeoutException catch (_, stack) {
        process.kill(ProcessSignal.sigkill);
        await completion.timeout(const Duration(seconds: 2));
        Error.throwWithStackTrace(
          TimeoutException(
            'CLI timed out: $args; stdout=$output; stderr=$errors',
          ),
          stack,
        );
      }
      return ProcessResult(process.pid, result.first as int, output, errors);
    }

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
      final content = (exportMode ? result.stderr : result.stdout) as List<int>;
      final other = (exportMode ? result.stdout : result.stderr) as List<int>;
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

    final policies = <String>{};
    for (final template in ['dart']) {
      final root = Directory(p.join(base.path, '$template root café'))
        ..createSync();
      final preview = await invoke([
        '--root',
        root.path,
        'init',
        '--template',
        template,
        '--dry-run',
      ], 0);
      _check(root.listSync().isEmpty, '$template: dry-run wrote files');
      final created = await invoke([
        'init',
        '--template=$template',
        '--root=${root.path}',
      ], 0);
      _check(
        jsonObject(created['payload'])['outcome'] == 'created',
        '$template: init outcome',
      );
      final names =
          root.listSync().map((entry) => p.basename(entry.path)).toList()
            ..sort();
      _check(
        sameJson(names, ['ARCHITECTURE.md', 'architecture.yaml']),
        '$template: unexpected bootstrap files: $names',
      );
      for (final file in jsonObjects(
        jsonObject(preview['payload'])['planned_files'],
      )) {
        _check(
          sameJson(
            File(p.join(root.path, file['path'] as String)).readAsBytesSync(),
            utf8.encode(file['content'] as String),
          ),
          '$template: preview differs from written bytes',
        );
      }
      final validated = await invoke(['validate', '--root', root.path], 0);
      final policy = File(p.join(root.path, 'architecture.yaml'))
          .readAsBytesSync();
      _check(
        validated['policy_hash'] == 'sha256:${sha256.convert(policy)}',
        '$template: policy hash differs from exact bytes',
      );
      _check(
        sameJson(validated['payload'], {
          'policy_valid': true,
          'projects': 0,
          'nodes': 0,
        }),
        '$template: validation payload',
      );
      _check(
        sameJson(
          jsonObjects(validated['diagnostics']).map((d) => d['code']).toList(),
          ['EMPTY_PLAN'],
        ),
        '$template: expected EMPTY_PLAN',
      );
      policies.add(
        utf8
            .decode(policy)
            .split('\n')
            .where((line) => !line.startsWith('#'))
            .join('\n'),
      );
      final conflict = await invoke([
        'init',
        '--root',
        root.path,
        '--template',
        template,
        '--dry-run',
      ], 2);
      _check(
        jsonObject(conflict['payload'])['outcome'] == 'conflict',
        '$template: expected conflict',
      );
      _check(
        (jsonObject(conflict['payload'])['planned_files'] as List<Object?>)
                .length ==
            2,
        '$template: conflict must retain both planned files',
      );
    }
    _check(policies.length == 1, 'Templates differ beyond policy comments');
    final defaultRoot = Directory(p.join(base.path, 'default Dart'))
      ..createSync();
    final defaultInit = await invoke(['--root', defaultRoot.path, 'init'], 0);
    _check(
      jsonObject(defaultInit['payload'])['template'] == 'dart',
      'Default template must be Dart',
    );
    for (final unsupported in ['typescript', 'mixed']) {
      await invoke(['init', '--template', unsupported], 64);
    }
    final policyRoot = Directory(p.join(base.path, 'policy targets'))
      ..createSync();
    final policyPath = File(p.join(policyRoot.path, 'architecture.yaml'));
    final policyBytes = File(p.join(defaultRoot.path, 'architecture.yaml'))
        .readAsBytesSync();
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
    for (final args in [
      ['validate'],
      ['check'],
    ]) {
      final result = await policyCommand(args, 0);
      _check(
        result['status'] == 'ok' && result['policy_hash'] == expectedHash,
        '$args: regular policy result or exact-byte hash changed',
      );
    }
    policyPath.deleteSync();
    Link(policyPath.path).createSync('regular.yaml');
    File(p.join(policyRoot.path, 'regular.yaml')).writeAsBytesSync(policyBytes);
    for (final args in [
      ['validate'],
      ['check'],
    ]) {
      final result = await policyCommand(args, 0);
      _check(
        result['status'] == 'ok' && result['policy_hash'] == expectedHash,
        '$args: linked regular policy result or exact-byte hash changed',
      );
    }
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
            (result.stderr as List<Object?>).isEmpty &&
            utf8.decode(result.stdout as List<int>).startsWith('archway'),
        '$args: informational transport: ${result.stdout}; ${result.stderr}',
      );
      count++;
    }
  } finally {
    base.deleteSync(recursive: true);
  }
  stdout.writeln(
    '$count real executable transport/schema checks passed (runtime PATH cleared).'
    '${Platform.isWindows ? ' 2 policy FIFO scenarios skipped (mkfifo unavailable).' : ''}',
  );
}

void _check(bool valid, String message) {
  if (!valid) throw StateError(message);
}
