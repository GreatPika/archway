// Bounded installed-CLI checks for ordinary filesystem aliases.
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../tool/validation/json_schema.dart';
import 'support/json_values.dart';
import 'support/process_support.dart';

// Calibrate a valid root alias before cycle and hop-limit refusals, binding every native path result to the same independently written policy.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> main(List<String> arguments) async {
  if (arguments.length != 2) {
    stderr.writeln(
      'Usage: dart run test/physical_path_process_smoke.dart <executable> <sdk>',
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
  var count = 0;
  final base = Directory(
    Directory.systemTemp
        .createTempSync('archway-physical-process-')
        .resolveSymbolicLinksSync(),
  );
  Future<Map<String, Object?>> invoke(
    String selected,
    int expected, {
    String command = 'validate',
    String? binary,
  }) async {
    final result = await runProcess(
      [binary ?? executable, '--root', selected, command],
      timeout: const Duration(seconds: 10),
      environment: {...Platform.environment, 'PATH': p.join(sdk, 'bin')},
    );
    _check(result.exitCode == expected, 'Expected exit $expected: $result');
    _check(result.stderr.isEmpty, 'Unexpected stderr: $result');
    _check(
      result.stdout.where((b) => b == 10).length == 1,
      'Expected one JSON line: $result',
    );
    final value = jsonObject(jsonDecode(utf8.decode(result.stdout)));
    _check(
      schema.errors(value).isEmpty,
      'Public schema: ${schema.errors(value)}',
    );
    _check(value['exit_code'] == expected, 'Public exit code: $value');
    count++;
    return value;
  }

  Future<void> link(String path, String target) => Link(path).create(target);

  const emptyConfig =
      'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n';
  try {
    final root = Directory(p.join(base.path, 'project'))..createSync();
    File(p.join(root.path, 'architecture.yaml')).writeAsStringSync(emptyConfig);
    _check((await invoke(root.path, 0))['status'] == 'ok', 'Baseline status');
    final longAlias = p.join(base.path, 'long-root');
    final longTarget =
        '${List.filled(200, '.${Platform.pathSeparator}').join()}project';
    _check(utf8.encode(longTarget).length == 407, 'Long target byte count');
    await link(longAlias, longTarget);
    _check(
      FileSystemEntity.isLinkSync(longAlias) &&
          Directory(longAlias).existsSync(),
      'Long alias not traversable',
    );
    _check(
      Directory(longAlias).resolveSymbolicLinksSync() == root.path,
      'Long alias identity',
    );
    _check(
      File(p.join(longAlias, 'architecture.yaml')).readAsStringSync() ==
          emptyConfig,
      'Long alias contents',
    );
    stdout.writeln(
      'LONG_ALIAS_FIXTURE_READY target_text_utf8_bytes=407 dot_components=200',
    );
    _check(
      (await invoke(longAlias, 0))['resolved_root'] == root.path,
      'Long alias CLI identity',
    );
    final cycle = p.join(base.path, 'cycle');
    await link(cycle, 'cycle');
    _check((await invoke(cycle, 2))['status'] == 'error', 'Cycle status');
    for (var index = 0; index < 41; index++) {
      await link(
        p.join(base.path, 'hop$index'),
        index < 40 ? 'hop${index + 1}' : 'project',
      );
    }
    _check(
      (await invoke(p.join(base.path, 'hop0'), 2))['status'] == 'error',
      'Hop-limit status',
    );
    final alias = p.join(base.path, 'linked root café');
    await link(alias, root.path);
    _check(
      (await invoke(alias, 0))['resolved_root'] == root.path,
      'Ordinary alias CLI identity',
    );
  } finally {
    base.deleteSync(recursive: true);
  }
  stdout.writeln('$count real-process physical path checks passed.');
}

void _check(bool condition, String message) {
  if (!condition) throw StateError(message);
}
