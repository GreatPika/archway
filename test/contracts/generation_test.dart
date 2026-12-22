import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../../contracts/run_tests.dart' show verifyManifest;
import '../support/json_values.dart';

Future<ProcessResult> _run(Directory root, {bool check = false}) =>
    Process.run(Platform.resolvedExecutable, [
      '--packages=${File('.dart_tool/package_config.json').absolute.path}',
      File('tool/validation/generate_contracts.dart').absolute.path,
      if (check) '--check',
    ], workingDirectory: root.path);

// One disposable tree binds synthetic schema versions/minimum to every output
// directory; extracting mutations would obscure that complete setup (HV 1151.016).
// ignore: halstead-volume
Directory _fixture() {
  final root = Directory.systemTemp.createTempSync('archway-generation-');
  addTearDown(() => root.deleteSync(recursive: true));
  Directory('${root.path}/contracts/json').createSync(recursive: true);
  Directory('${root.path}/lib/src/policy_loading').createSync(recursive: true);
  Directory('${root.path}/lib/src/adapters/dart').createSync(recursive: true);
  Directory('${root.path}/lib/src/cli').createSync(recursive: true);
  Directory('${root.path}/lib/src/bootstrap').createSync(recursive: true);
  for (final name in ['policy', 'public-result']) {
    final path = 'contracts/json/$name.schema.json';
    File(path).copySync('${root.path}/$path');
  }
  _setVersion(root, 'policy', 'version', 9);
  final policyFile = File('${root.path}/contracts/json/policy.schema.json');
  final policy = jsonObject(jsonDecode(policyFile.readAsStringSync()));
  jsonObject(jsonObject(policy['properties'])['projects'])['minItems'] = 2;
  policyFile.writeAsStringSync(jsonEncode(policy));
  _setVersion(root, 'public-result', 'schema_version', 15);
  File('${root.path}/contracts/manifest.json').writeAsStringSync(
    '{"design_revision":12,"artifact_revision":7,"files":{"gone":"old"}}',
  );
  return root;
}

void _setVersion(Directory root, String name, String field, int value) {
  final file = File('${root.path}/contracts/json/$name.schema.json');
  final schema = jsonObject(jsonDecode(file.readAsStringSync()));
  jsonObject(schema['properties'])[field] = {'const': value};
  if (name == 'public-result') {
    schema.remove('oneOf');
    jsonObject(schema['properties']).remove('command');
  }
  file.writeAsStringSync(jsonEncode(schema));
}

void main() {
  test('generation repairs stale outputs once and preserves authored text', () async {
    final root = _fixture();
    final docs = File('${root.path}/contracts/json/public-contract.md');
    const stale =
        '## CLI grammar\n\n```text\nold\n```\n\n'
        '## Exact status/exit mapping\n\n```text\nstale\n```\n\nKeep this rule.\n';
    docs.writeAsStringSync(stale);
    final export = File(
      '${root.path}/contracts/json/export-diagnostics.schema.json',
    );
    await _verifyStaleOutputs(root, docs, stale, export);
    final result = await _run(root);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    _verifyProjections(root, docs, export);
    await _verifyReceipt(root);
  });

  test('checked-in contract outputs are current', () async {
    final result = await _run(Directory.current, check: true);
    expect(result.exitCode, 0, reason: result.stderr.toString());
  });

  _invalidInputTests();
}

void _invalidInputTests() {
  test('invalid grammar boundaries leave every output untouched', () async {
    final root = _fixture();
    final docs = File('${root.path}/contracts/json/public-contract.md');
    const missing = '## CLI grammar\n\n```text\nmissing end';
    docs.writeAsStringSync(missing);
    final result = await _run(root);
    expect(result.exitCode, 1, reason: result.stderr.toString());
    expect(result.stderr, contains('CLI grammar'));
    const truncated =
        '## CLI grammar\n\n```text\nold\n```\n\n'
        '## Exact status/exit mapping\n\n```text\nold\n## Keep this\n```\n';
    docs.writeAsStringSync(truncated);
    final rejected = await _run(root);
    expect(rejected.exitCode, 1);
    expect(rejected.stderr, contains('Exact status/exit mapping'));
    expect(docs.readAsStringSync(), truncated);
    expect(
      File('${root.path}/lib/src/policy_loading/policy_schema.g.dart')
          .existsSync(),
      isFalse,
    );
  });
}

Future<void> _verifyReceipt(Directory root) async {
  expect(verifyManifest(Directory('${root.path}/contracts')), isEmpty);
  final receipt = File('${root.path}/contracts/manifest.json');
  final bytes = receipt.readAsStringSync();
  final manifest = jsonObject(jsonDecode(bytes));
  expect(manifest['design_revision'], 12);
  expect(manifest['artifact_revision'], 8);
  expect(manifest['policy_version'], 9);
  expect(manifest['public_schema_version'], 15);
  expect((await _run(root)).exitCode, 0);
  expect((await _run(root, check: true)).exitCode, 0);
  expect(receipt.readAsStringSync(), bytes);
}

Future<void> _verifyStaleOutputs(
  Directory root,
  File docs,
  String stale,
  File export,
) async {
  final check = await _run(root, check: true);
  expect(check.exitCode, 1, reason: check.stderr.toString());
  expect(check.stderr, contains('public-contract.md'));
  expect(check.stderr, contains('public-result.schema.json'));
  expect(check.stderr, contains('export-diagnostics.schema.json'));
  expect(check.stderr, contains('policy_schema.g.dart'));
  expect(check.stderr, contains('policy_selectors.g.dart'));
  expect(check.stderr, contains('manifest.json'));
  expect(docs.readAsStringSync(), stale);
  expect(export.existsSync(), isFalse);
}

void _verifyProjections(Directory root, File docs, File export) {
  final text = docs.readAsStringSync();
  expect(text, contains('check [--policy PATH] [--detail full]'));
  expect(text, contains('Policy version: 9'));
  expect(text, contains('JSON schema version: 15'));
  expect(text, contains('usage_error: 64'));
  expect(text, isNot(contains('stale')));
  expect(text, endsWith('Keep this rule.\n'));
  expect(
    File('${root.path}/lib/src/policy_loading/policy_schema.g.dart')
        .existsSync(),
    isTrue,
  );
  final compiled = File(
    '${root.path}/lib/src/policy_loading/policy_schema.g.dart',
  ).readAsStringSync();
  expect(compiled, contains('const policyVersion = 9;'));
  expect(compiled, contains('const policyMinimumProjects = 2;'));
  expect(
    File('${root.path}/lib/src/bootstrap/policy_version.g.dart')
        .readAsStringSync(),
    contains('const policyVersion = 9;'),
  );
  _verifyResult(root);
  _verifyExport(export);
}

void _verifyExport(File export) {
  final original = File('contracts/json/export-diagnostics.schema.json');
  final expected = jsonObject(jsonDecode(original.readAsStringSync()));
  expected[r'$id'] = 'urn:archway:export-diagnostics:15';
  jsonObject(expected['properties'])['schema_version'] = {'const': 15};
  expect(jsonDecode(export.readAsStringSync()), expected);
}

void _verifyResult(Directory root) {
  final file = File('${root.path}/contracts/json/public-result.schema.json');
  final schema = jsonObject(jsonDecode(file.readAsStringSync()));
  expect(schema[r'$id'], 'urn:archway:public-result:15');
  final fields = jsonObject(schema['properties']);
  final commands = jsonObject(fields['command'])['enum'] as List<Object?>;
  expect(commands, containsAll(['check', 'init', null]));
  expect(commands, isNot(contains('export')));
  final rows = jsonObjects(schema['oneOf']);
  expect(
    rows,
    contains(
      equals({
        'properties': {
          'command': {'const': 'check'},
          'status': {'const': 'incomplete'},
          'exit_code': {'const': 2},
          'payload': {r'$ref': r'#/$defs/check'},
        },
      }),
    ),
  );
}
