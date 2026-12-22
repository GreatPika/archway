import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/adapters/dart/project_format.dart';

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

// Competing-fault policies assert the first original diagnostic and pointer
// alongside the exact-byte policy hash. Warning-discard controls distinguish
// fatal admission precedence from otherwise valid policy observations.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  // expectInvalid asserts the loaded status, exact bytes hash and diagnostic fields.
  // ignore: missing-test-assertion
  test(
    'closed root and version errors precede shape and semantic errors',
    () async {
      await expectInvalid(
        {
          ...policy(),
          'version': 3,
          'scope': [false],
          'unknown/key': true,
        },
        'POLICY_SCHEMA_INVALID',
        '/unknown~1key',
        'Unknown policy property.',
      );
      await expectInvalid(
        {
          ...policy(),
          'version': 3,
          'scope': [false],
        },
        'POLICY_VERSION_UNSUPPORTED',
        '/version',
        'Only policy version 4 is supported.',
      );
      await expectInvalid(
        policy()..remove('subsystems'),
        'POLICY_SCHEMA_INVALID',
        '/subsystems',
        'Missing or incorrectly typed subsystems.',
      );
      await expectInvalid(
        {
          'version': 1,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': ['./'],
          'exclude': <Object?>[],
          'nodes': <Object?>[],
        },
        'POLICY_VERSION_UNSUPPORTED',
        '/version',
        'Only policy version 4 is supported.',
      );
    },
  );

  // expectInvalid asserts the loaded status, exact bytes hash and diagnostic fields.
  // ignore: missing-test-assertion
  test('duplicate IDs precede lexical path errors', () async {
    await expectInvalid(
      {
        ...policy(),
        'scope': ['../outside'],
        'nodes': [node('a'), node('a')],
      },
      'DUPLICATE_NODE_ID',
      '/nodes/1/id',
      'Duplicate ID a.',
    );
  });

  // expectInvalid asserts the loaded status, exact bytes hash and diagnostic fields.
  // ignore: missing-test-assertion
  test(
    'missing contract warnings are discarded when a later path fails',
    () async {
      await expectInvalid(
        {
          ...policy(),
          'nodes': [
            {
              ...node('a'),
              'contracts': ['missing.md'],
              'public': ['../bad.dart'],
            },
          ],
        },
        'POLICY_PATH_INVALID',
        '/nodes/0/public/0',
        'Path escapes repository root.',
      );
    },
  );

  // expectInvalid asserts the loaded status, exact bytes hash and diagnostic fields.
  // ignore: missing-test-assertion
  test(
    'unknown allows precede scope errors and suppress contract warnings',
    () async {
      await expectInvalid(
        {
          ...policy(),
          'scope': ['../outside'],
          'nodes': [
            {
              ...node('a'),
              'contracts': ['missing.md'],
              'allows': ['missing'],
            },
          ],
        },
        'UNKNOWN_NODE_ID',
        '/nodes/0/allows/0',
        'Unknown permission target missing.',
      );
    },
  );

  // expectInvalid asserts the loaded status, exact bytes hash and diagnostic fields.
  // ignore: missing-test-assertion
  test(
    'scope path errors precede overlap and public ownership errors',
    () async {
      await expectInvalid(
        {
          ...policy(),
          'scope': ['../outside'],
          'nodes': [
            {
              ...node('a'),
              'owns': ['lib/'],
            },
            {
              ...node('b'),
              'owns': ['lib/'],
              'public': ['elsewhere.dart'],
            },
          ],
        },
        'POLICY_PATH_INVALID',
        '/scope/0',
        'Path escapes repository root.',
      );
    },
  );
}

Map<String, Object?> policy() => {
  'version': 4,
  'subsystems': <Object?>[],
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': ['./'],
  'exclude': <Object?>[],
  'nodes': <Object?>[],
};

Map<String, Object?> node(String id) => {
  'id': id,
  'responsibility': id,
  'owns': <Object?>[],
  'public': <Object?>[],
  'allows': <Object?>[],
};

Future<void> expectInvalid(
  Map<String, Object?> source,
  String code,
  String pointer,
  String message,
) async {
  final root = await Directory.systemTemp.createTemp('archway-loader-order-');
  addTearDown(() => root.delete(recursive: true));
  final bytes = utf8.encode(jsonEncode(source));
  await File('${root.path}/architecture.yaml').writeAsBytes(bytes);
  final result = await loadPlan(
    RepositorySelection(root.path),
    formats: ProjectFormats([dartProjectFormat]),
  );
  expect(result.status, 'invalid_policy');
  expect(result.policyHash, 'sha256:${sha256.convert(bytes)}');
  expect(result.plan, isNull);
  final diagnostic = result.diagnostics.single;
  expect(diagnostic.code, code);
  expect(diagnostic.severity, 'error');
  expect(diagnostic.rulePointer, pointer);
  expect(diagnostic.message, message);
  expect(diagnostic.path, isNull);
}
