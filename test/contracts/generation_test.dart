import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../../contracts/run_tests.dart' show verifyManifest;
import '../support/json_values.dart';
import '../../tool/validation/generate_policy_path_pattern.dart';

Future<ProcessResult> _run(Directory root, {bool check = false}) =>
    Process.run(Platform.resolvedExecutable, [
      '--packages=${File('.dart_tool/package_config.json').absolute.path}',
      File('tool/validation/generate_contracts.dart').absolute.path,
      if (check) '--check',
    ], workingDirectory: root.path);

// One disposable tree binds synthetic schema versions/minimum to every output
// directory; extracting mutations would obscure that complete setup.
// ignore: halstead-volume
Directory _fixture() {
  final root = Directory.systemTemp.createTempSync('archway-generation-');
  addTearDown(() => root.deleteSync(recursive: true));
  Directory('${root.path}/contracts/json').createSync(recursive: true);
  Directory('${root.path}/lib/src/policy_loading').createSync(recursive: true);
  Directory('${root.path}/lib/src/adapters/dart').createSync(recursive: true);
  Directory('${root.path}/lib/src/cli').createSync(recursive: true);
  Directory('${root.path}/lib/src/bootstrap').createSync(recursive: true);
  for (final name in [
    'policy',
    'public-result',
    'policy-v5',
    'public-result-v7',
  ]) {
    final path = 'contracts/json/$name.schema.json';
    File(path).copySync('${root.path}/$path');
  }
  _setVersion(root, 'policy-v5', 'version', 10);
  _setVersion(root, 'public-result-v7', 'schema_version', 16);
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
  if (name == 'policy-v5') {
    jsonObject(jsonObject(schema['properties'])['projects'])['minItems'] = 3;
  }
  if (name == 'public-result-v7') _changeDiagnostic(schema);
  if (name.startsWith('public-result')) {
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
  _policyProjectionTests();
  _selectorGenerationTests();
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
  expect(manifest['extended_policy_version'], 10);
  expect(manifest['extended_public_schema_version'], 16);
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
  _verifyExtended(root);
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

// Keep admitted shape mutations and projected literals together at the generator
// boundary; wrappers would scatter this closed schema compatibility matrix.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void _policyProjectionTests() {
  test('direct rule projection refuses unsupported forms', () {
    final accepted = <String>[];
    final mutations = <String, void Function(Map<String, Object?>)>{
      'non-map rules': (root) => root['type'] = 'number',
      'open rules': (root) => root['additionalProperties'] = true,
      'missing items': (root) =>
          ((root['additionalProperties'] as Map<String, Object?>)['properties']
              as Map<String, Object?>)['from'] = {
            'type': 'array',
            'minItems': 1,
          },
      'non-string pattern': (root) =>
          (root['propertyNames'] as Map<String, Object?>)['pattern'] = 7,
      'wrong rule role': (root) =>
          root['additionalProperties'] = {'type': 'string', 'pattern': '^x'},
      'non-object alternative': (root) =>
          ((((root['additionalProperties']
                          as Map<String, Object?>)['properties']
                      as Map<String, Object?>)['from']
                  as Map<String, Object?>)['items']
              as Map<String, Object?>)['oneOf'] = [
            {'type': 'string'},
          ],
      'duplicate alternatives': (root) {
        final choice =
            (((root['additionalProperties']
                            as Map<String, Object?>)['properties']
                        as Map<String, Object?>)['from']
                    as Map<String, Object?>)['items']
                as Map<String, Object?>;
        final rows = choice['oneOf'] as List<Object?>;
        choice['oneOf'] = [rows.first, rows.first];
      },
      'overlapping alternatives': (root) {
        final choice =
            (((root['additionalProperties']
                            as Map<String, Object?>)['properties']
                        as Map<String, Object?>)['to']
                    as Map<String, Object?>)['items']
                as Map<String, Object?>;
        final rows = choice['oneOf'] as List<Object?>;
        (rows.last as Map<String, Object?>)['required'] = ['dependency'];
      },
    };
    for (final mutation in mutations.entries) {
      final schema = jsonObject(
        jsonDecode(File(policySchemaSource).readAsStringSync()),
      );
      final root =
          (schema['properties']
                  as Map<String, Object?>)['forbidden_dependencies']
              as Map<String, Object?>;
      mutation.value(root);
      try {
        renderPolicyPatterns(jsonEncode(schema));
        accepted.add(mutation.key);
      } on FormatException {
        /* Expected fail-closed generation. */
      }
    }
    for (final (name, definition) in <(String, Map<String, Object?>)>[
      ('directPackageSelector', {'type': 'string'}),
      ('useSelector', {'type': 'string'}),
      (
        'directPackageSelector',
        {
          'type': 'array',
          'items': {'type': 'string'},
        },
      ),
      ('directPackageSelector', {'type': 'string', 'pattern': '['}),
    ]) {
      final schema = jsonObject(
        jsonDecode(File(policySchemaSource).readAsStringSync()),
      );
      (schema[r'$defs'] as Map<String, Object?>)[name] = definition;
      try {
        renderPolicyPatterns(jsonEncode(schema));
        accepted.add('$name: $definition');
      } on FormatException {
        /* Expected rejection at the resolved selector role. */
      }
    }
    expect(
      accepted,
      isEmpty,
      reason: 'Every unsupported form must fail at generation.',
    );
  });
  test('committed policy patterns match their schema source', () {
    final expected = renderPolicyPatterns(
      File(policySchemaSource).readAsStringSync(),
      extended: jsonObject(
        jsonDecode(File(extendedPolicySchemaSource).readAsStringSync()),
      ),
    );
    for (final projection in expected.entries) {
      expect(
        File(projection.key).readAsBytesSync(),
        orderedEquals(utf8.encode(projection.value)),
        reason:
            'Stale policy projection. Run '
            'dart run tool/validation/generate_contracts.dart.',
      );
    }
  });

  test('policy projection follows added and removed root properties', () {
    final schema = jsonObject(
      jsonDecode(File(policySchemaSource).readAsStringSync()),
    );
    final properties = jsonObject(schema['properties']);
    properties.remove('examples');
    properties['future_property'] = {'type': 'boolean'};
    schema['properties'] = properties;
    final source = jsonEncode(schema);
    final rendered = renderPolicyPatterns(source);
    expect(renderPolicyPatterns(source), rendered);
    final text = rendered[policySchemaDerivative]!;
    expect(text, contains('"future_property"'));
    expect(text, isNot(contains('"examples"')));
  });

  test('policy projection follows the public use selector pattern', () {
    final schema = jsonObject(
      jsonDecode(File(policySchemaSource).readAsStringSync()),
    );
    final definitions = jsonObject(schema[r'$defs']);
    definitions['useSelector'] = {
      'type': 'string',
      'pattern': '^future:only\u0024',
    };
    schema[r'$defs'] = definitions;
    final source = jsonEncode(schema);
    final rendered = renderPolicyPatterns(source);
    expect(renderPolicyPatterns(source), rendered);
    expect(rendered[dartSelectorsDerivative]!, contains(r'"^future:only\$"'));
  });

  test('policy projection rejects unsupported root and selector shapes', () {
    for (final change in <void Function(Map<String, Object?>)>[
      (schema) => schema['patternProperties'] = <String, Object?>{},
      (schema) => schema['additionalProperties'] = true,
      (schema) => schema['allOf'] = [true],
      (schema) {
        final definitions = jsonObject(schema[r'$defs']);
        definitions['useSelector'] = {
          'type': 'string',
          'pattern': '^future:',
          'maxLength': 20,
        };
        schema[r'$defs'] = definitions;
      },
    ]) {
      final schema = jsonObject(
        jsonDecode(File(policySchemaSource).readAsStringSync()),
      );
      change(schema);
      expect(
        () => renderPolicyPatterns(jsonEncode(schema)),
        throwsFormatException,
      );
    }
  });
}

void _selectorGenerationTests() {
  for (final (name, referenced, supported) in [
    ('supported unreferenced selector', false, true),
    ('unsupported referenced selector', true, false),
    ('unsupported unreferenced selector', false, false),
  ]) {
    test('generation validates $name before publication', () async {
      final root = _selectorGenerationFixture(
        referenced: referenced,
        supported: supported,
      );
      final before = _fileBytes(root);
      final result = await _run(root);
      expect(result.exitCode, supported ? 0 : 1, reason: '${result.stderr}');
      _verifySelectorPublication(root, before, supported, result);
    });
  }
}

Directory _selectorGenerationFixture({
  required bool referenced,
  required bool supported,
}) {
  final root = Directory.systemTemp.createTempSync(
    'archway-selector-generation-',
  );
  addTearDown(() => root.deleteSync(recursive: true));
  for (final path in [
    'contracts/json/public-result.schema.json',
    'contracts/json/public-result-v7.schema.json',
    'contracts/json/policy-v5.schema.json',
    'contracts/json/public-contract.md',
    'contracts/manifest.json',
    'lib/src/bootstrap/policy_version.g.dart',
    'lib/src/cli/response_version.g.dart',
    policySchemaDerivative,
    dartSelectorsDerivative,
  ]) {
    final target = File('${root.path}/$path');
    target.parent.createSync(recursive: true);
    File(path).copySync(target.path);
  }
  for (final path in [policySchemaDerivative, dartSelectorsDerivative]) {
    File('${root.path}/$path').writeAsStringSync('sentinel');
  }
  final schema = _selectorGenerationSchema(
    referenced: referenced,
    supported: supported,
  );
  File('${root.path}/$policySchemaSource')
      .writeAsStringSync(jsonEncode(schema));
  return root;
}

Map<String, Object?> _selectorGenerationSchema({
  required bool referenced,
  required bool supported,
}) {
  final schema = jsonObject(
    jsonDecode(File(policySchemaSource).readAsStringSync()),
  );
  if (!referenced) {
    final rules = jsonObject(
      jsonObject(schema['properties'])['forbidden_dependencies'],
    );
    final fields = jsonObject(
      jsonObject(rules['additionalProperties'])['properties'],
    );
    final choice = jsonObject(jsonObject(fields['to'])['items']);
    (choice['oneOf'] as List<Object?>).removeWhere(
      (row) =>
          jsonObject(jsonObject(row)['properties']).containsKey('target_file'),
    );
  }
  if (!supported) {
    jsonObject(
      jsonObject(schema[r'$defs'])['directPackageSelector'],
    )['maxLength'] = 7;
  }
  return schema;
}

void _verifySelectorPublication(
  Directory root,
  Map<String, List<int>> before,
  bool supported,
  ProcessResult result,
) {
  final after = _fileBytes(root);
  if (supported) {
    expect(after, isNot(equals(before)));
    for (final path in [policySchemaDerivative, dartSelectorsDerivative]) {
      expect(File('${root.path}/$path').readAsStringSync(), isNot('sentinel'));
    }
  } else {
    expect(result.stderr, contains('Unsupported'));
    expect(
      after,
      before,
      reason: 'Rejected input must leave every byte intact.',
    );
  }
}

Map<String, List<int>> _fileBytes(Directory root) => {
  for (final file in root.listSync(recursive: true).whereType<File>())
    file.path: file.readAsBytesSync(),
};

void _verifyExtended(Directory root) {
  String read(String path) => File('${root.path}/$path').readAsStringSync();
  for (final file in [
    'bootstrap/policy_version.g.dart',
    'policy_loading/policy_schema.g.dart',
  ]) {
    expect(
      read('lib/src/$file'),
      contains('const extendedPolicyVersion = 10;'),
    );
  }
  expect(
    read('lib/src/policy_loading/policy_schema.g.dart'),
    contains('const extendedMinimumProjects = 3;'),
  );
  final versions = read('lib/src/cli/response_version.g.dart');
  expect(versions, contains('const responseSchemaVersion = 15;'));
  expect(versions, contains('const extendedResponseSchemaVersion = 16;'));
  for (final name in ['public-result', 'export-diagnostics']) {
    final path = 'contracts/json/$name-v7.schema.json';
    final expected = jsonObject(jsonDecode(File(path).readAsStringSync()));
    _changeDiagnostic(expected);
    expected[r'$id'] = 'urn:archway:$name:16';
    jsonObject(expected['properties'])['schema_version'] = {'const': 16};
    expect(jsonDecode(read(path)), expected);
  }
}

void _changeDiagnostic(Map<String, Object?> schema) {
  final diagnostic = jsonObject(jsonObject(schema[r'$defs'])['diagnostic']);
  jsonObject(diagnostic['properties'])['message'] = {
    'type': 'string',
    'minLength': 11,
  };
}
