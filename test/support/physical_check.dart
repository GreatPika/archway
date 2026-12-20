import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';

import 'json_values.dart';

Future<Map<String, Object?>> checkPhysical(
  Directory root,
  int expectedExit,
) async {
  final stdout = StringBuffer(), stderr = StringBuffer();
  final exit = await CLI().run([
    '--root',
    root.path,
    'check',
    '--detail',
    'full',
  ], CliStreams(stdout, stderr));
  expect(exit, expectedExit, reason: stdout.toString());
  expect(stderr.toString(), '');
  expect(stdout.toString().split('\n'), hasLength(2));
  final report = jsonObject(jsonDecode(stdout.toString()));
  expect(report['exit_code'], expectedExit);
  expect(report['command'], 'check');
  expect(report['schema_version'], 4);
  return report;
}
