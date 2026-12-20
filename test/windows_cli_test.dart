import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';

import 'support/json_values.dart';

// One Windows init invocation binds the CLI result to both files on disk.
// ignore: halstead-volume
void main() {
  test('Windows CLI init creates the policy and project skill', () async {
    // Existing approved CLI.run seam; the expected success comes from the
    // init contract. A Linux run or dependency/load failure is not Windows red.
    final runnerTemp = Platform.environment['RUNNER_TEMP'];
    final base = runnerTemp == null
        ? Directory.systemTemp
        : Directory(runnerTemp);
    final root = await base.createTemp('archway windows café ');
    print('CLI_TEST_ROOT=${root.path}');
    addTearDown(() => root.delete(recursive: true));
    final out = StringBuffer();
    final err = StringBuffer();
    final result = await CLI().run([
      'init',
      '--root',
      root.path,
    ], CliStreams(out, err));
    // Keep the observed diagnostic before the assertion; do not bless exit 2.
    print('CLI_RUN_COMPLETED actual_exit=$result expected_exit=0');
    print('stdout=${out.toString()}');
    print('stderr=${err.toString()}');
    expect(result, 0, reason: 'Fresh-root init is contractually successful.');
    expect(err.toString(), isEmpty);
    final value = jsonObject(jsonDecode(out.toString()));
    expect(value['status'], 'ok');
    expect(value['exit_code'], 0);
    expect(jsonObject(value['payload'])['outcome'], 'created');
    expect(
      await root
          .list(recursive: true, followLinks: false)
          .where((entry) => entry is! Directory)
          .map((entry) => entry.uri)
          .toList(),
      unorderedEquals([
        root.uri.resolve('architecture.yaml'),
        root.uri.resolve('.agents/skills/archway/SKILL.md'),
      ]),
    );
  }, skip: !Platform.isWindows ? 'Requires a real Windows runner.' : false);
}
