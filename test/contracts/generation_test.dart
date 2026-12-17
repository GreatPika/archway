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

Directory _fixture() {
  final root = Directory.systemTemp.createTempSync('archway-generation-');
  addTearDown(() => root.deleteSync(recursive: true));
  Directory('${root.path}/contracts/json').createSync(recursive: true);
  Directory('${root.path}/lib/src/plan').createSync(recursive: true);
  for (final name in ['policy', 'public-result', 'export-diagnostics']) {
    final path = 'contracts/json/$name.schema.json';
    File(path).copySync('${root.path}/$path');
  }
  _setVersion(root, 'policy', 'version', 9);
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
  file.writeAsStringSync(jsonEncode(schema));
}

void main() {
  test(
    'generation repairs stale outputs once and preserves authored text',
    () async {
      final root = _fixture();
      final docs = File('${root.path}/contracts/json/public-contract.md');
      const stale = '## CLI grammar\n\n```text\nold\n```\n\nKeep this rule.\n';
      docs.writeAsStringSync(stale);
      final export = File(
        '${root.path}/contracts/json/export-diagnostics.schema.json',
      );
      _breakVersions(export);
      await _verifyStaleOutputs(root, docs, stale, export);
      final result = await _run(root);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      _verifyProjections(root, docs, export);
      await _verifyReceipt(root);
    },
  );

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
    docs.writeAsStringSync('## CLI grammar\n\n```text\nmissing end');
    final result = await _run(root);
    expect(result.exitCode, 1, reason: result.stderr.toString());
    expect(result.stderr, contains('CLI grammar'));
    expect(
      File('${root.path}/lib/src/plan/policy_path_pattern.g.dart').existsSync(),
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

Object? _versions(File file) {
  final schema = jsonObject(jsonDecode(file.readAsStringSync()));
  return jsonObject(schema[r'$defs'])['versions'];
}

void _breakVersions(File export) {
  final schema = jsonObject(jsonDecode(export.readAsStringSync()));
  jsonObject(schema[r'$defs'])['versions'] = {'type': 'null'};
  export.writeAsStringSync(jsonEncode(schema));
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
  expect(check.stderr, contains('export-diagnostics.schema.json'));
  expect(check.stderr, contains('policy_path_pattern.g.dart'));
  expect(check.stderr, contains('manifest.json'));
  expect(docs.readAsStringSync(), stale);
  expect(_versions(export), {'type': 'null'});
}

void _verifyProjections(Directory root, File docs, File export) {
  expect(
    docs.readAsStringSync(),
    contains('check [--policy PATH] [--format text]'),
  );
  expect(docs.readAsStringSync(), endsWith('Keep this rule.\n'));
  expect(
    File('${root.path}/lib/src/plan/policy_path_pattern.g.dart').existsSync(),
    isTrue,
  );
  final generated = jsonObject(jsonDecode(export.readAsStringSync()));
  expect(jsonObject(generated['properties'])['schema_version'], {'const': 15});
  final source = File('contracts/json/public-result.schema.json');
  expect(_versions(export), _versions(source));
}
