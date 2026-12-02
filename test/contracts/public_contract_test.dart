import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../contracts/json/entrypoint_oracle.dart';
import '../../contracts/json/validate_contract.dart';
import '../../tool/validation/json_schema.dart';

// Table-driven fixture and exact-version cases keep structural and semantic acceptance at one conformance boundary.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  final directory = Directory('contracts/json');
  final schemas = {
    for (final name in ['public-result', 'export-diagnostics', 'policy'])
      name: jsonObject(
        jsonDecode(
          File('${directory.path}/$name.schema.json').readAsStringSync(),
        ),
      ),
  };
  final validators = {
    for (final entry in schemas.entries) entry.key: ContractSchema(entry.value),
  };
  final index = jsonObjects(
    jsonDecode(File('${directory.path}/fixture-index.json').readAsStringSync()),
  );
  test('finite path constraints reject missing principal verdicts and wrong stage attribution', () {
    final policy = _readFixture(
      directory,
      'fixtures/policy-package-declarations.json',
    );
    policy['scope'] = ['target/'];
    policy['exclude'] = <Object?>[];
    policy['nodes'] = [
      {
        'id': 'app',
        'responsibility': 'App',
        'owns': ['target/app/'],
        'public': <Object?>[],
        'allows': ['core'],
      },
      {
        'id': 'core',
        'responsibility': 'Core',
        'owns': ['target/lib/'],
        'public': ['target/lib/core.api'],
        'allows': <Object?>[],
      },
    ];
    jsonObjects(policy['projects'])[0]['package_roots'] = ['./'];
    policy['external_dependencies'] = {
      'packages': [
        {
          'project': 'app',
          'root': 'core/dependencies/source/selected/',
          'owner': 'app',
          'dependencies': {
            'constraints': {
              'core': {
                'source': 'path',
                'roots': [
                  {'project': 'app', 'root': 'target/'},
                ],
                'entrypoint': 'lib/core.api',
              },
            },
          },
        },
        {'project': 'app', 'root': 'target/', 'owner': 'core'},
      ],
    };
    for (final (stage, code, suffix) in <(String, String?, String)>[
      ('source', 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION', '/source'),
      ('roots', 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION', '/roots'),
      ('name', 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION', ''),
      ('entrypoint', 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION', '/entrypoint'),
      (
        'source-role-mismatch',
        'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
        '/entrypoint',
      ),
      ('public', 'TARGET_NOT_PUBLIC', 'public'),
      ('valid', null, ''),
      ('source-unknown', 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED', '/source'),
      ('roots-unknown', 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED', '/roots'),
      ('name-unknown', 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED', ''),
      (
        'entrypoint-unknown',
        'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
        '/entrypoint',
      ),
      (
        'source-role-unknown',
        'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
        '/entrypoint',
      ),
      (
        'target-role-unknown',
        'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
        '/entrypoint',
      ),
    ]) {
      final facts = [
        {
          'project': 'app',
          'root': 'core/dependencies/source/selected/',
          'section': 'dependencies',
          'file': 'core/dependencies/source/selected/pubspec.yaml',
          'name': 'core',
          'detail': {
            'source_form': stage == 'source-unknown'
                ? 'unknown'
                : stage == 'source'
                ? 'other'
                : 'path',
            'root_status': stage == 'roots-unknown'
                ? 'unknown'
                : stage == 'roots'
                ? 'invalid'
                : 'valid',
            'target_name_status': stage == 'name-unknown' ? 'unknown' : 'valid',
            'target_name': stage == 'name' ? 'wrong' : 'core',
            'entry_status': stage == 'entrypoint-unknown'
                ? 'unknown'
                : stage == 'entrypoint'
                ? 'invalid'
                : 'valid',
            'entry_path': stage == 'source-role-mismatch'
                ? 'target/app/api.api'
                : stage == 'public'
                ? 'target/lib/private.api'
                : 'target/lib/core.api',
            'source_role_admitted': ![
              'source-role-mismatch',
              'source-role-unknown',
            ].contains(stage),
            'target_roles_admitted': stage != 'target-role-unknown',
            'matched_bindings': [
              {'project': 'app', 'root': 'target/'},
            ],
          },
        },
      ];
      final correct = _readFixture(
        directory,
        'fixtures/check-package-declarations.json',
      );
      jsonObject(correct['payload'])['nodes'] = 2;
      jsonObject(correct['payload'])['scope'] = ['target/'];
      final unknown = code == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED';
      final principal = stage.endsWith('role-unknown')
          ? 'entrypoint'
          : stage.split('-').first;
      final payload = jsonObject(correct['payload']);
      payload['analysis_complete'] = !unknown;
      jsonObjects(jsonObject(payload['coverage'])['projects'])
          .single['status'] = unknown
          ? 'partial'
          : 'complete';
      correct['status'] = unknown
          ? 'incomplete'
          : code == null
          ? 'ok'
          : 'negative';
      correct['exit_code'] = unknown
          ? 2
          : code == null
          ? 0
          : 1;
      final diagnostic = {
        'code': code ?? 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
        'severity': 'error',
        'message':
            'Dependency core in dependencies cannot satisfy ${unknown ? principal : stage}.',
        'rule_pointer': suffix == 'public'
            ? '/nodes/1/public'
            : '/external_dependencies/packages/0/dependencies/constraints/core$suffix',
        'source_range': null,
        'project_id': 'app',
        'path': 'core/dependencies/source/selected/pubspec.yaml',
        'recovery_hints': <Object?>[],
      };
      payload['violations'] = [if (code != null && !unknown) diagnostic];
      payload['unknowns'] = [if (unknown) diagnostic];
      expect(validators['public-result']!.errors(correct), isEmpty);
      expect(() => invariants(correct), returnsNormally);
      expect(
        () => verifyLinked(correct, policy, declarations: facts),
        returnsNormally,
        reason: stage,
      );
      final wrong = jsonObject(jsonDecode(jsonEncode(correct)));
      wrong['status'] = code == null ? 'negative' : 'ok';
      jsonObject(wrong['payload'])['analysis_complete'] = true;
      jsonObjects(
        jsonObject(jsonObject(wrong['payload'])['coverage'])['projects'],
      ).single['status'] = 'complete';
      jsonObject(wrong['payload'])['unknowns'] = <Object?>[];
      wrong['exit_code'] = code == null ? 1 : 0;
      jsonObject(wrong['payload'])['violations'] = [
        if (code == null) diagnostic,
      ];
      expect(validators['public-result']!.errors(wrong), isEmpty);
      expect(() => invariants(wrong), returnsNormally);
      expect(
        () => verifyLinked(wrong, policy, declarations: facts),
        throwsFormatException,
        reason: stage,
      );
      if (unknown) {
        // Native document/section acquisition is outside these supplied path facts.
        final nativeUnknown = {
          ...diagnostic,
          'rule_pointer': null,
          'message': 'The native manifest could not be decoded.',
        };
        final withNative = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(jsonObject(withNative['payload'])['unknowns'])
            .add(nativeUnknown);
        expect(validators['public-result']!.errors(withNative), isEmpty);
        expect(() => invariants(withNative), returnsNormally);
        expect(
          () => verifyLinked(withNative, policy, declarations: facts),
          returnsNormally,
        );
        final omitted = jsonObject(jsonDecode(jsonEncode(withNative)));
        jsonObject(omitted['payload'])['unknowns'] = [nativeUnknown];
        expect(validators['public-result']!.errors(omitted), isEmpty);
        expect(() => invariants(omitted), returnsNormally);
        expect(
          () => verifyLinked(omitted, policy, declarations: facts),
          throwsFormatException,
          reason: '$stage omitted needed unknown',
        );
      }
      if (code == null || (unknown && stage != 'source-unknown')) continue;
      for (final (field, value) in [
        (
          'rule_pointer',
          '/external_dependencies/packages/0/dependencies/allow',
        ),
        ('path', 'other/pubspec.yaml'),
        ('project_id', 'other'),
        ('code', 'PACKAGE_DEPENDENCY_NOT_ALLOWED'),
        if (unknown)
          (
            'source_range',
            {
              'path': 'core/dependencies/source/selected/pubspec.yaml',
              'start': {'line': 1, 'column': 1},
              'end': {'line': 1, 'column': 2},
            },
          ),
        if (unknown)
          (
            'message',
            'Dependency core in dependencies at core/dependencies/source/selected/ cannot satisfy roots.',
          ),
        (
          'message',
          'Dependency wrong in dependencies at core/dependencies/source/selected/ violates source.',
        ),
        (
          'message',
          'Dependency core in dev_dependencies at core/dependencies/source/selected/ violates source.',
        ),
      ]) {
        final wrong = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(
          jsonObject(wrong['payload'])[unknown ? 'unknowns' : 'violations'],
        ).single[field] = value;
        expect(validators['public-result']!.errors(wrong), isEmpty);
        expect(() => invariants(wrong), returnsNormally);
        expect(
          () => verifyLinked(wrong, policy, declarations: facts),
          throwsFormatException,
          reason: '$stage $field',
        );
      }
    }
  });
  test('finite central placement rejects wrong verdict pointer and occurrence attribution', () {
    final policy = _readFixture(
      directory,
      'fixtures/policy-package-declarations.json',
    );
    policy['nodes'] = [
      {
        'id': 'app',
        'responsibility': 'App',
        'owns': <Object?>[],
        'public': <Object?>[],
        'allows': <Object?>[],
      },
    ];
    jsonObjects(policy['projects'])[0]['package_roots'] = ['./'];
    policy['external_dependencies'] = {
      'declarations': {
        'package:http': [
          {'project': 'app', 'root': './'},
        ],
        'package:closed': <Object?>[],
      },
      'packages': [
        {'project': 'app', 'root': './', 'owner': 'app'},
        {
          'project': 'app',
          'root': 'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/',
          'dependencies': {
            'deny': ['http'],
          },
        },
      ],
    };
    for (final (root, section, file, name, denied) in [
      (
        'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/./',
        'dependencies',
        'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/pubspec.yaml',
        'http',
        true,
      ),
      (
        'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/',
        'dev_dependencies',
        'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/pubspec.yaml',
        'http',
        true,
      ),
      (
        'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/',
        'dependency_overrides',
        'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/pubspec.yaml',
        'http',
        true,
      ),
      (
        'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/',
        'dependency_overrides',
        'packages/http/dependencies/dev_dependencies/dependency_overrides/nested/pubspec_overrides.yaml',
        'http',
        true,
      ),
      ('./', 'dependencies', 'pubspec.yaml', 'http', false),
      ('./', 'dependencies', 'pubspec.yaml', 'closed', true),
    ]) {
      final rows = [
        {
          'project': 'app',
          'root': root,
          'section': section,
          'file': file,
          'name': name,
        },
      ];
      final correct = _readFixture(
        directory,
        'fixtures/check-package-declarations.json',
      );
      correct['status'] = denied ? 'negative' : 'ok';
      correct['exit_code'] = denied ? 1 : 0;
      final diagnostic = {
        'code': 'PACKAGE_DEPENDENCY_WRONG_ROOT',
        'severity': 'error',
        'message': 'Dependency $name in $section is forbidden at this root.',
        'rule_pointer': '/external_dependencies/declarations/package:$name',
        'source_range': null,
        'project_id': 'app',
        'path': file,
        'recovery_hints': <Object?>[],
      };
      jsonObject(correct['payload'])['violations'] = [if (denied) diagnostic];
      expect(validators['public-result']!.errors(correct), isEmpty);
      expect(() => invariants(correct), returnsNormally);
      expect(
        () => verifyLinked(correct, policy, declarations: rows),
        returnsNormally,
      );
      final wrongVerdict = jsonObject(jsonDecode(jsonEncode(correct)));
      wrongVerdict['status'] = denied ? 'ok' : 'negative';
      wrongVerdict['exit_code'] = denied ? 0 : 1;
      jsonObject(wrongVerdict['payload'])['violations'] = [
        if (!denied) diagnostic,
      ];
      expect(validators['public-result']!.errors(wrongVerdict), isEmpty);
      expect(() => invariants(wrongVerdict), returnsNormally);
      expect(
        () => verifyLinked(wrongVerdict, policy, declarations: rows),
        throwsFormatException,
      );
      if (!denied) continue;
      for (final (field, value) in [
        (
          'rule_pointer',
          '/external_dependencies/packages/1/dependencies/deny/0',
        ),
        ('project_id', 'other'),
        ('path', 'other/pubspec.yaml'),
        ('code', 'PACKAGE_DEPENDENCY_NOT_ALLOWED'),
        ('message', 'Dependency wrong in $section at $root is forbidden.'),
        ('message', 'Dependency $name in other_section at $root is forbidden.'),
      ]) {
        final wrong = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(jsonObject(wrong['payload'])['violations'])[0][field] =
            value;
        expect(validators['public-result']!.errors(wrong), isEmpty);
        expect(() => invariants(wrong), returnsNormally);
        expect(
          () => verifyLinked(wrong, policy, declarations: rows),
          throwsFormatException,
        );
      }
    }
  });
  test('finite required presence rejects wrong verdicts and attribution from independent scan facts', () {
    final policy = _readFixture(
      directory,
      'fixtures/policy-package-declarations.json',
    );
    policy['nodes'] = [
      {
        'id': 'app',
        'responsibility': 'App',
        'owns': <Object?>[],
        'public': <Object?>[],
        'allows': <Object?>[],
      },
    ];
    jsonObjects(jsonObject(policy['external_dependencies'])['packages'])[0] = {
      'project': 'app',
      'root': 'packages/http/dependencies/nested/',
      'owner': 'app',
      'dependencies': {
        'required': ['http', 'http'],
      },
      'dev_dependencies': <String, Object?>{},
      'dependency_overrides': <String, Object?>{},
    };
    const missing = {
      'code': 'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
      'severity': 'error',
      'message': 'Dependency http in dependencies is required but missing.',
      'rule_pointer':
          '/external_dependencies/packages/0/dependencies/required/0',
      'source_range': null,
      'project_id': 'app',
      'path': 'packages/http/dependencies/nested/pubspec.yaml',
      'recovery_hints': <Object?>[],
    };
    const nested = 'packages/http/dependencies/nested/';
    for (final (
          complete,
          occurrenceFile,
          occurrenceSection,
          absent,
          scanRoot,
          occurrenceRoot,
        )
        in [
          (
            true,
            'packages/http/dependencies/nested/pubspec.yaml',
            'dev_dependencies',
            true,
            nested,
            nested,
          ),
          (
            true,
            'packages/http/dependencies/nested/pubspec_overrides.yaml',
            'dependency_overrides',
            true,
            nested,
            nested,
          ),
          (
            true,
            'packages/http/dependencies/nested/pubspec.yaml',
            'dependencies',
            false,
            nested,
            nested,
          ),
          (
            false,
            'packages/http/dependencies/nested/pubspec.yaml',
            'dev_dependencies',
            false,
            nested,
            nested,
          ),
          (
            true,
            'packages/http/dependencies/nested/pubspec.yaml',
            'dependencies',
            false,
            nested,
            'packages/http/dependencies/./nested/',
          ),
          (
            true,
            'packages/http/dependencies/nested/pubspec.yaml',
            'dev_dependencies',
            true,
            'packages/http/dependencies/nested/./',
            nested,
          ),
        ]) {
      final scans = [
        {
          'project': 'app',
          'root': scanRoot,
          'file': 'packages/http/dependencies/nested/pubspec.yaml',
          'section': 'dependencies',
          'names_complete': complete,
        },
      ];
      final declarations = [
        {
          'project': 'app',
          'root': occurrenceRoot,
          'file': occurrenceFile,
          'section': occurrenceSection,
          'name': 'http',
        },
      ];
      final correct = _readFixture(
        directory,
        'fixtures/check-package-declarations.json',
      );
      correct['status'] = absent ? 'negative' : 'ok';
      correct['exit_code'] = absent ? 1 : 0;
      jsonObject(correct['payload'])['violations'] = [
        if (absent) {...missing},
      ];
      expect(validators['public-result']!.errors(correct), isEmpty);
      expect(() => invariants(correct), returnsNormally);
      expect(
        () => verifyLinked(
          correct,
          policy,
          declarations: declarations,
          declarationScans: scans,
        ),
        returnsNormally,
      );
      final wrong = jsonObject(jsonDecode(jsonEncode(correct)));
      wrong['status'] = absent ? 'ok' : 'negative';
      wrong['exit_code'] = absent ? 0 : 1;
      jsonObject(wrong['payload'])['violations'] = [
        if (!absent) {...missing},
      ];
      expect(validators['public-result']!.errors(wrong), isEmpty);
      expect(() => invariants(wrong), returnsNormally);
      expect(
        () => verifyLinked(
          wrong,
          policy,
          declarations: declarations,
          declarationScans: scans,
        ),
        throwsFormatException,
      );
      if (!absent) continue;
      for (final (field, value) in [
        (
          'rule_pointer',
          '/external_dependencies/packages/0/dependencies/required/1',
        ),
        (
          'rule_pointer',
          '/external_dependencies/packages/0/dev_dependencies/required/0',
        ),
        ('project_id', 'other'),
        ('path', 'packages/other/pubspec.yaml'),
        ('code', 'PACKAGE_DEPENDENCY_NOT_ALLOWED'),
        (
          'message',
          'Dependency other in dependencies at packages/http/dependencies/nested/ is required but missing.',
        ),
        (
          'message',
          'Dependency http in dev_dependencies at packages/http/dependencies/nested/ is required but missing.',
        ),
      ]) {
        final changed = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(jsonObject(changed['payload'])['violations'])[0][field] =
            value;
        expect(validators['public-result']!.errors(changed), isEmpty);
        expect(() => invariants(changed), returnsNormally);
        expect(
          () => verifyLinked(
            changed,
            policy,
            declarations: declarations,
            declarationScans: scans,
          ),
          throwsFormatException,
        );
      }
    }
  });
  test('finite declaration permission uses independent names and original section pointers', () {
    final policy = _readFixture(
      directory,
      'fixtures/policy-package-declarations.json',
    );
    final correct = _readFixture(
      directory,
      'fixtures/check-package-declarations.json',
    );
    const scans = [
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec.yaml',
        'section': 'dependencies',
        'names_complete': true,
      },
    ];
    const declarations = [
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec.yaml',
        'section': 'dependency_overrides',
        'name': 'unused_sdk',
      },
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec.yaml',
        'section': 'dependency_overrides',
        'name': 'replacement',
      },

      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec.yaml',
        'section': 'dependencies',
        'name': 'unused_sdk',
      },
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec.yaml',
        'section': 'dependencies',
        'name': 'unused_path',
      },
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec.yaml',
        'section': 'dependencies',
        'name': 'allowed',
      },
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec.yaml',
        'section': 'dev_dependencies',
        'name': 'lint',
      },
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec.yaml',
        'section': 'dev_dependencies',
        'name': 'unused_path',
      },
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec_overrides.yaml',
        'section': 'dependency_overrides',
        'name': 'unused_sdk',
      },
      {
        'project': 'app',
        'root': 'packages/nested/',
        'file': 'packages/nested/pubspec_overrides.yaml',
        'section': 'dependency_overrides',
        'name': 'replacement',
      },
    ];
    expect(
      () => verifyLinked(
        correct,
        policy,
        declarations: declarations,
        declarationScans: scans,
      ),
      returnsNormally,
    );
    final wrongVerdict = jsonObject(jsonDecode(jsonEncode(correct)));
    wrongVerdict['status'] = 'ok';
    wrongVerdict['exit_code'] = 0;
    jsonObject(wrongVerdict['payload'])['violations'] = <Object?>[];
    expect(validators['public-result']!.errors(wrongVerdict), isEmpty);
    expect(() => invariants(wrongVerdict), returnsNormally);
    expect(
      () => verifyLinked(
        wrongVerdict,
        policy,
        declarations: declarations,
        declarationScans: scans,
      ),
      throwsFormatException,
    );
    final omitted = jsonObject(jsonDecode(jsonEncode(correct)));
    (jsonObject(omitted['payload'])['violations'] as List<Object?>).removeAt(4);
    expect(
      () => verifyLinked(
        omitted,
        policy,
        declarations: declarations,
        declarationScans: scans,
      ),
      throwsFormatException,
    );
    final erased = jsonObject(jsonDecode(jsonEncode(correct)));
    (jsonObject(erased['payload'])['violations'] as List<Object?>).removeAt(5);
    expect(validators['public-result']!.errors(erased), isEmpty);
    expect(() => invariants(erased), returnsNormally);
    expect(
      () => verifyLinked(
        erased,
        policy,
        declarations: declarations,
        declarationScans: scans,
      ),
      throwsFormatException,
    );
    for (final (index, field, wrong) in [
      (0, 'code', 'EXTERNAL_DEPENDENCY_NOT_ALLOWED'),
      (
        3,
        'rule_pointer',
        '/external_dependencies/packages/0/dependency_overrides/deny/1',
      ),
      (
        3,
        'rule_pointer',
        '/external_dependencies/packages/0/dependencies/deny/0',
      ),
      (4, 'project_id', 'other'),
      (4, 'path', 'packages/other/pubspec.yaml'),
      (5, 'path', 'packages/nested/pubspec.yaml'),
      (3, 'path', 'packages/nested/pubspec_overrides.yaml'),
      (5, 'project_id', 'other'),
      (
        5,
        'rule_pointer',
        '/external_dependencies/packages/0/dependencies/deny/0',
      ),
      (
        5,
        'message',
        'Dependency unused_sdk in dependencies at packages/nested/ is denied.',
      ),
      (
        4,
        'message',
        'Dependency replacement in dependencies at packages/nested/ is denied.',
      ),

      (
        0,
        'rule_pointer',
        '/external_dependencies/packages/0/dependencies/deny/0',
      ),
      (
        1,
        'rule_pointer',
        '/external_dependencies/packages/0/dependencies/deny/1',
      ),
      (
        1,
        'rule_pointer',
        '/external_dependencies/packages/0/dependencies/allow',
      ),
      (
        2,
        'rule_pointer',
        '/external_dependencies/packages/0/dependencies/deny/0',
      ),
      (
        2,
        'rule_pointer',
        '/external_dependencies/packages/0/dev_dependencies/deny/1',
      ),
      (
        2,
        'message',
        'Dependency lint in dependencies at packages/nested/ is denied.',
      ),
      (1, 'project_id', 'other'),
      (1, 'path', 'packages/other/pubspec.yaml'),
    ]) {
      final value = jsonObject(jsonDecode(jsonEncode(correct)));
      jsonObjects(jsonObject(value['payload'])['violations'])[index][field] =
          wrong;
      expect(
        () => verifyLinked(
          value,
          policy,
          declarations: declarations,
          declarationScans: scans,
        ),
        throwsFormatException,
      );
    }
  });
  test('finite SDK targets preserve SDK-root and embedder-lib operands and attribution', () {
    final policy = _readFixture(directory, 'fixtures/policy-sdk-entry.json');
    final correct = _readFixture(directory, 'fixtures/check-sdk-entry.json');
    const keys = {'dart:io/io.dart': 'dart:io', 'dart:ui': 'dart:ui'};
    final edges = jsonObjects(
      jsonObject(jsonObject(correct['payload'])['facts'])['edges'],
    );
    final files = [
      {'edge': edges[0], 'file': 'lib/io/io.dart'},
      {'edge': edges[1], 'file': 'ui/ui.dart'},
    ];
    expect(validators['policy']!.errors(policy), isEmpty);
    expect(validators['public-result']!.errors(correct), isEmpty);
    expect(() => invariants(correct), returnsNormally);
    expect(
      () => verifyLinked(correct, policy, namedKeys: keys, namedFiles: files),
      returnsNormally,
    );
    for (final index in [0, 1]) {
      for (final (field, wrong) in <(String, Object?)>[
        (
          'rule_pointer',
          '/external_dependencies/modules/app/entrypoints/${index == 0 ? 'dart:io' : 'dart:ui'}/targets/allow',
        ),
        ('project_id', 'other'),
        ('path', 'lib/app/other.dart'),
        ('source_range', edges[1 - index]['source_range']),
      ]) {
        final value = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(jsonObject(value['payload'])['violations'])[index][field] =
            wrong;
        expect(validators['public-result']!.errors(value), isEmpty);
        expect(() => invariants(value), returnsNormally);
        expect(
          () => verifyLinked(value, policy, namedKeys: keys, namedFiles: files),
          throwsFormatException,
        );
      }
      final omitted = jsonObject(jsonDecode(jsonEncode(correct)));
      (jsonObject(omitted['payload'])['violations'] as List<Object?>).removeAt(
        index,
      );
      expect(() => invariants(omitted), returnsNormally);
      expect(
        () => verifyLinked(omitted, policy, namedKeys: keys, namedFiles: files),
        throwsFormatException,
      );
      final wrongNamespace = [
        for (var n = 0; n < edges.length; n++)
          {
            'edge': edges[n],
            'file': n == index
                ? (n == 0 ? 'io/io.dart' : 'lib/ui/ui.dart')
                : files[n]['file'],
          },
      ];
      expect(
        () => verifyLinked(
          correct,
          policy,
          namedKeys: keys,
          namedFiles: wrongNamespace,
        ),
        throwsFormatException,
      );
    }
    for (final index in [0, 1]) {
      final unknown = jsonObject(jsonDecode(jsonEncode(correct)));
      unknown['status'] = 'incomplete';
      unknown['exit_code'] = 2;
      final payload = jsonObject(unknown['payload']);
      payload['analysis_complete'] = false;
      jsonObjects(jsonObject(payload['coverage'])['projects'])
              .single['status'] =
          'partial';
      jsonObjects(jsonObject(payload['coverage'])['files']).single['analysis'] =
          'partial';
      final issue = jsonObjects(payload['violations'])[index];
      payload['unknowns'] = [
        {
          ...issue,
          'code': 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
          'rule_pointer': null,
          'message':
              'Selected ${index == 0 ? 'dart:io' : 'dart:ui'} file is unavailable.',
        },
      ];
      if (index == 0) {
        (payload['violations'] as List<Object?>).removeAt(0);
      } else {
        issue['rule_pointer'] = '/external_dependencies/modules/app/entrypoints/dart:ui/specifiers/deny/0';
      }
      final unavailable = [
        for (var n = 0; n < edges.length; n++)
          {'edge': edges[n], 'file': n == index ? null : files[n]['file']},
      ];
      expect(validators['public-result']!.errors(unknown), isEmpty);
      expect(() => invariants(unknown), returnsNormally);
      expect(
        () => verifyLinked(
          unknown,
          policy,
          namedKeys: keys,
          namedFiles: unavailable,
        ),
        returnsNormally,
      );
      expect(
        () => verifyLinked(
          correct,
          policy,
          namedKeys: keys,
          namedFiles: unavailable,
        ),
        throwsFormatException,
      );
    }
    final literal = jsonObject(jsonDecode(jsonEncode(correct)));
    jsonObjects(
      jsonObject(literal['payload'])['violations'],
    )[1]['rule_pointer'] = '/external_dependencies/modules/app/entrypoints/dart:ui/specifiers/deny/0';
    expect(
      () => verifyLinked(literal, policy, namedKeys: keys, namedFiles: files),
      throwsFormatException,
    );
  });
  test('finite package targets reject wrong verdict attribution and unknown versus empty allow', () {
    final policy = _readFixture(
      directory,
      'fixtures/policy-package-entry.json',
    );
    final correct = _readFixture(
      directory,
      'fixtures/check-package-entry.json',
    );
    const identity = 'file:///installed/ordinary/lib/value.dart';
    const keys = {identity: 'package:river'};
    final occurrence = jsonObjects(
      jsonObject(jsonObject(correct['payload'])['facts'])['edges'],
    ).single;
    final files = [
      {'edge': occurrence, 'file': 'src/private.dart'},
    ];
    final unavailable = [
      {'edge': occurrence, 'file': null},
    ];
    const prefix =
        '/external_dependencies/modules/app/entrypoints/package:river';
    expect(validators['policy']!.errors(policy), isEmpty);
    for (final role in ['allow', 'deny']) {
      for (final operand in ['src/', '../private.dart', 'src/private.dart/.']) {
        final invalid = jsonObject(jsonDecode(jsonEncode(policy)));
        final entry = jsonObject(
          jsonObject(
            jsonObject(
              jsonObject(invalid['external_dependencies'])['modules'],
            )['app'],
          )['entrypoints'],
        );
        jsonObject(entry['package:river'])['targets'] = {
          role: [operand],
        };
        expect(validators['policy']!.errors(invalid), isEmpty);
        expect(
          () => validatePolicy(invalid),
          throwsFormatException,
          reason: '$role: $operand must be an exact file operand',
        );
      }
    }

    expect(validators['public-result']!.errors(correct), isEmpty);
    expect(() => invariants(correct), returnsNormally);
    expect(
      () => verifyLinked(correct, policy, namedKeys: keys, namedFiles: files),
      returnsNormally,
    );
    for (final (field, wrong) in <(String, Object?)>[
      ('code', 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'),
      ('rule_pointer', '$prefix/targets/deny/1'),
      ('rule_pointer', '$prefix/specifiers/deny/0'),
      ('project_id', 'other'),
      ('path', 'lib/app/other.dart'),
      (
        'source_range',
        {
          'path': 'lib/app/main.dart',
          'start': {'line': 2, 'column': 1},
          'end': {'line': 2, 'column': 20},
        },
      ),
    ]) {
      final value = jsonObject(jsonDecode(jsonEncode(correct)));
      jsonObjects(jsonObject(value['payload'])['violations']).single[field] =
          wrong;
      expect(validators['public-result']!.errors(value), isEmpty);
      expect(() => invariants(value), returnsNormally);
      expect(
        () => verifyLinked(value, policy, namedKeys: keys, namedFiles: files),
        throwsFormatException,
      );
    }
    final omitted = jsonObject(jsonDecode(jsonEncode(correct)));
    omitted['status'] = 'ok';
    omitted['exit_code'] = 0;
    jsonObject(omitted['payload'])['violations'] = <Object?>[];
    expect(() => invariants(omitted), returnsNormally);
    expect(
      () => verifyLinked(omitted, policy, namedKeys: keys, namedFiles: files),
      throwsFormatException,
    );
    final unknown = jsonObject(jsonDecode(jsonEncode(correct)));
    unknown['status'] = 'incomplete';
    unknown['exit_code'] = 2;
    final payload = jsonObject(unknown['payload']);
    payload['analysis_complete'] = false;
    jsonObjects(jsonObject(payload['coverage'])['projects']).single['status'] =
        'partial';
    jsonObjects(jsonObject(payload['coverage'])['files']).single['analysis'] =
        'partial';
    final issue = jsonObjects(payload['violations']).single;
    issue['rule_pointer'] = '$prefix/specifiers/deny/0';
    payload['unknowns'] = [
      {
        ...issue,
        'code': 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
        'rule_pointer': null,
        'message': 'Selected package:river file is unavailable.',
      },
    ];
    expect(() => invariants(unknown), returnsNormally);
    expect(
      () => verifyLinked(
        unknown,
        policy,
        namedKeys: keys,
        namedFiles: unavailable,
      ),
      returnsNormally,
    );
    for (final (field, wrong) in <(String, Object?)>[
      ('rule_pointer', '$prefix/targets/allow'),
      ('project_id', 'other'),
      ('path', 'lib/app/other.dart'),
      ('code', 'DART_ANALYSIS_FAILED'),
    ]) {
      final value = jsonObject(jsonDecode(jsonEncode(unknown)));
      jsonObjects(jsonObject(value['payload'])['unknowns']).single[field] =
          wrong;
      expect(validators['public-result']!.errors(value), isEmpty);
      expect(() => invariants(value), returnsNormally);
      expect(
        () => verifyLinked(
          value,
          policy,
          namedKeys: keys,
          namedFiles: unavailable,
        ),
        throwsFormatException,
      );
    }
    final empty = jsonObject(jsonDecode(jsonEncode(policy)));
    final entry = jsonObject(
      jsonObject(
        jsonObject(
          jsonObject(empty['external_dependencies'])['modules'],
        )['app'],
      )['entrypoints'],
    );
    jsonObject(entry['package:river'])['targets'] = {
      'allow': <String>[],
      'deny': ['src/private.dart'],
    };
    final fallback = jsonObject(jsonDecode(jsonEncode(correct)));
    jsonObjects(jsonObject(fallback['payload'])['violations'])
            .single['rule_pointer'] =
        '$prefix/targets/allow';
    expect(() => invariants(fallback), returnsNormally);
    expect(
      () => verifyLinked(
        fallback,
        empty,
        namedKeys: keys,
        namedFiles: unavailable,
      ),
      returnsNormally,
    );
    expect(
      () => verifyLinked(
        unknown,
        empty,
        namedKeys: keys,
        namedFiles: unavailable,
      ),
      throwsFormatException,
    );
    expect(
      () => verifyLinked(fallback, empty, namedKeys: keys, namedFiles: files),
      throwsFormatException,
    );
    // Same URI/key in distinct original occurrences can select different files.
    final pair = jsonObject(jsonDecode(jsonEncode(correct)));
    final pairPayload = jsonObject(pair['payload']);
    final other = jsonObject(jsonDecode(jsonEncode(occurrence)));
    final otherRange = jsonObject(other['source_range']);
    jsonObject(otherRange['start'])['line'] = 2;
    jsonObject(otherRange['end'])['line'] = 2;
    (jsonObject(pairPayload['facts'])['edges'] as List<Object?>).add(other);
    jsonObject(pairPayload['observed'])['edges'] = 2;
    final otherFinding = {
      ...jsonObjects(pairPayload['violations']).single,
      'source_range': otherRange,
      'rule_pointer': '$prefix/specifiers/deny/0',
    };
    (pairPayload['violations'] as List<Object?>).add(otherFinding);
    final distinct = [
      ...files,
      {'edge': other, 'file': 'public.dart'},
    ];
    expect(() => invariants(pair), returnsNormally);
    expect(
      () => verifyLinked(pair, policy, namedKeys: keys, namedFiles: distinct),
      returnsNormally,
    );
    otherFinding['rule_pointer'] = '$prefix/targets/deny/0';
    expect(
      () => verifyLinked(pair, policy, namedKeys: keys, namedFiles: distinct),
      throwsFormatException,
    );
  });
  test(
    'finite literal rules reject omitted verdicts and wrong exact attribution',
    () {
      final policy = _readFixture(
        directory,
        'fixtures/policy-literal-entry.json',
      );
      final correct = _readFixture(
        directory,
        'fixtures/check-literal-entry.json',
      );
      const keys = {
        'file:///installed/ordinary/lib/value.dart': 'package:river',
        'dart:io/io.dart': 'dart:io',
      };
      expect(validators['public-result']!.errors(correct), isEmpty);
      expect(() => invariants(correct), returnsNormally);
      expect(
        () => verifyLinked(correct, policy, namedKeys: keys),
        returnsNormally,
      );
      final clear = jsonObject(jsonDecode(jsonEncode(correct)));
      clear['status'] = 'ok';
      clear['exit_code'] = 0;
      jsonObject(clear['payload'])['violations'] = <Object?>[];
      for (final entries in <Map<String, Object?>>[
        {},
        {'package:river': <String, Object?>{}},
        {
          'package:river': {'specifiers': <String, Object?>{}},
        },
        {
          'package:river': {
            'specifiers': {'deny': <String>[]},
          },
        },
      ]) {
        final inactive = jsonObject(jsonDecode(jsonEncode(policy)));
        inactive['external_dependencies'] = {
          'modules': {
            'app': {'entrypoints': entries},
          },
        };
        expect(() => invariants(clear), returnsNormally);
        expect(
          () => verifyLinked(clear, inactive),
          returnsNormally,
          reason: '$entries',
        );
      }
      for (final (index, field, wrong) in <(int, String, Object?)>[
        (0, 'code', 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'),
        (
          0,
          'rule_pointer',
          '/external_dependencies/modules/app/entrypoints/package:river/specifiers/deny/1',
        ),
        (
          1,
          'rule_pointer',
          '/external_dependencies/modules/app/entrypoints/dart:io/specifiers/allow/0',
        ),
        (0, 'project_id', 'ordinary'),
        (0, 'path', 'src/app/other.ts'),
        (
          1,
          'source_range',
          {
            'path': 'src/app/main.ts',
            'start': {'line': 3, 'column': 1},
            'end': {'line': 3, 'column': 20},
          },
        ),
      ]) {
        final value = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(jsonObject(value['payload'])['violations'])[index][field] =
            wrong;
        expect(validators['public-result']!.errors(value), isEmpty);
        expect(() => invariants(value), returnsNormally);
        expect(
          () => verifyLinked(value, policy, namedKeys: keys),
          throwsFormatException,
        );
      }
      final omitted = jsonObject(jsonDecode(jsonEncode(correct)));
      (jsonObject(omitted['payload'])['violations'] as List<Object?>).removeAt(
        0,
      );
      expect(validators['public-result']!.errors(omitted), isEmpty);
      expect(() => invariants(omitted), returnsNormally);
      expect(
        () => verifyLinked(omitted, policy, namedKeys: keys),
        throwsFormatException,
      );
      for (final (literal, denied) in [
        ('foo', false),
        ('a/../foo', false),
        (r'.\foo', false),
        ('./foo', true),
      ]) {
        final value = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(
          jsonObject(jsonObject(value['payload'])['facts'])['edges'],
        )[0]['specifier'] = literal;
        policy['external_dependencies'] = {
          'modules': {
            'app': {
              'entrypoints': {
                'package:river': {
                  'specifiers': {
                    'deny': ['./foo'],
                  },
                },
                'dart:io': {
                  'specifiers': {
                    'allow': ['dart:io'],
                  },
                },
              },
            },
          },
        };
        if (!denied) {
          (jsonObject(value['payload'])['violations'] as List<Object?>)
              .removeAt(0);
        }
        expect(
          () => verifyLinked(value, policy, namedKeys: keys),
          returnsNormally,
        );
      }
    },
  );
  test('finite nonlocal deny checks explicit names and rejects wrong principal evidence', () {
    final policy = _readFixture(directory, 'fixtures/policy-package-deny.json');
    final correct = _readFixture(directory, 'fixtures/check-package-deny.json');
    final keys = <String, String>{
      'file:///installed/ordinary/lib/value.dart': 'package:river',
      'dart:io/io.dart': 'dart:io',
    };
    expect(
      () => verifyLinked(correct, policy, namedKeys: keys),
      returnsNormally,
    );
    for (final (index, wrongPointer) in [
      (0, '/external_dependencies/modules/app/deny/1'),
      (1, '/external_dependencies/modules/app/deny/3'),
    ]) {
      for (final (field, wrong) in [
        ('code', 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'),
        ('rule_pointer', wrongPointer),
      ]) {
        final value = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(jsonObject(value['payload'])['violations'])[index][field] =
            wrong;
        expect(
          () => verifyLinked(value, policy, namedKeys: keys),
          throwsFormatException,
        );
      }
    }
    expect(
      () => verifyLinked(
        correct,
        policy,
        namedKeys: {
          'file:///installed/ordinary/lib/value.dart': 'package:river',
          'dart:io/io.dart': 'dart:io/io.dart',
        },
      ),
      throwsFormatException,
    );
  });
  test(
    'finite closed allow rejects wrong principal and allow-field pointers',
    () {
      final policy = _readFixture(
        directory,
        'fixtures/policy-module-allow.json',
      );
      final correct = _readFixture(
        directory,
        'fixtures/check-module-allow.json',
      );
      const keys = {
        'file:///installed/ordinary/lib/value.dart': 'package:river',
        'dart:io/io.dart': 'dart:io',
      };
      expect(
        () => verifyLinked(correct, policy, namedKeys: keys),
        returnsNormally,
      );
      for (final (rule, pointers) in <(Map<String, Object?>, List<String>)>[
        ({}, []),
        ({'allow': <String>[]}, ['allow', 'allow']),
        (
          {
            'allow': ['package:river', 'dart:io'],
          },
          [],
        ),
        (
          {
            'allow': ['package:river'],
          },
          ['allow'],
        ),
      ]) {
        final input = jsonObject(jsonDecode(jsonEncode(policy)));
        input['external_dependencies'] = {
          'modules': {'app': rule},
        };
        final expected = jsonObject(jsonDecode(jsonEncode(correct)));
        final rows = jsonObjects(jsonObject(expected['payload'])['violations']);
        final selected = pointers.isEmpty
            ? <Map<String, Object?>>[]
            : pointers.length == 1
            ? [rows[1]]
            : rows;
        for (final row in selected) {
          row['rule_pointer'] = '/external_dependencies/modules/app/allow';
        }
        jsonObject(expected['payload'])['violations'] = selected;
        expected['status'] = pointers.isEmpty ? 'ok' : 'negative';
        expected['exit_code'] = pointers.isEmpty ? 0 : 1;
        expect(
          () => verifyLinked(expected, input, namedKeys: keys),
          returnsNormally,
        );
      }
      for (final (index, field, wrong) in [
        (0, 'rule_pointer', '/external_dependencies/modules/app/allow'),
        (1, 'rule_pointer', '/external_dependencies/modules/app/allow/0'),
        (1, 'code', 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'),
      ]) {
        final value = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(jsonObject(value['payload'])['violations'])[index][field] =
            wrong;
        expect(
          () => verifyLinked(value, policy, namedKeys: keys),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'finite package owners independently select the principal code and pointer',
    () {
      final policy = _readFixture(
        directory,
        'fixtures/policy-package-owner.json',
      );
      final correct = _readFixture(
        directory,
        'fixtures/check-package-owner.json',
      );
      const keys = {
        'file:///installed/ordinary/lib/value.dart': 'package:river',
      };
      expect(
        () => verifyLinked(correct, policy, namedKeys: keys),
        returnsNormally,
      );
      for (final owner in <String?>['pricing', 'app', null]) {
        for (final (rule, permissionPointer)
            in <(Map<String, Object?>, String?)>[
              ({}, null),
              (
                {'allow': <String>[]},
                '/external_dependencies/modules/app/allow',
              ),
              (
                {
                  'allow': ['package:river'],
                },
                null,
              ),
              (
                {
                  'deny': ['package:river', 'package:river'],
                },
                '/external_dependencies/modules/app/deny/0',
              ),
              (
                {
                  'allow': <String>[],
                  'deny': ['package:river'],
                },
                '/external_dependencies/modules/app/deny/0',
              ),
              (
                {
                  'allow': ['package:river'],
                  'deny': ['package:river'],
                },
                '/external_dependencies/modules/app/deny/0',
              ),
            ]) {
          final input = jsonObject(jsonDecode(jsonEncode(policy)));
          input['external_dependencies'] = {
            'owners': {'package:river': ?owner},
            if (rule.isNotEmpty) 'modules': {'app': rule},
          };
          final pointer = owner == 'pricing'
              ? '/external_dependencies/owners/package:river'
              : permissionPointer;
          final code = owner == 'pricing'
              ? 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER'
              : 'EXTERNAL_DEPENDENCY_NOT_ALLOWED';
          final expected = jsonObject(jsonDecode(jsonEncode(correct)));
          final row = jsonObjects(jsonObject(expected['payload'])['violations'])
              .single;
          row['code'] = code;
          row['rule_pointer'] = pointer;
          final rows = pointer == null ? <Map<String, Object?>>[] : [row];
          jsonObject(expected['payload'])['violations'] = rows;
          expected['status'] = pointer == null ? 'ok' : 'negative';
          expected['exit_code'] = pointer == null ? 0 : 1;
          expect(
            () => verifyLinked(expected, input, namedKeys: keys),
            returnsNormally,
            reason: 'owner=$owner rule=$rule',
          );
        }
      }
      for (final (code, pointer) in [
        (
          'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          '/external_dependencies/modules/app/deny/0',
        ),
        (
          'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          '/external_dependencies/modules/app/allow',
        ),
        (
          'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER',
          '/external_dependencies/owners/package:River',
        ),
      ]) {
        final wrong = jsonObject(jsonDecode(jsonEncode(correct)));
        final row = jsonObjects(jsonObject(wrong['payload'])['violations'])
            .single;
        row['code'] = code;
        row['rule_pointer'] = pointer;
        expect(
          () => verifyLinked(wrong, policy, namedKeys: keys),
          throwsFormatException,
        );
      }
    },
  );
  test('standalone export versions match canonical public versions', () {
    for (final name in ['public-result', 'export-diagnostics']) {
      expect(jsonObject(schemas[name]!['properties'])['tool_versions'], {
        r'$ref': r'#/$defs/versions',
      }, reason: '$name must bind only its local version definition');
    }
    expect(
      jsonObject(schemas['export-diagnostics']![r'$defs'])['versions'],
      jsonObject(schemas['public-result']![r'$defs'])['versions'],
    );
  });
  test('JSON2 requires exact query and export shapes and rejects JSON1', () {
    for (final (name, schema) in [
      ('node-id', 'public-result'),
      ('node-path', 'public-result'),
      ('node-unmatched', 'public-result'),
      ('allows-ids-denied', 'public-result'),
      ('allows-paths-allowed', 'public-result'),
      ('allows-paths-undetermined', 'public-result'),
      ('export-ok', 'export-diagnostics'),
    ]) {
      final value = jsonObject(
        jsonDecode(
          File('${directory.path}/fixtures/$name.json').readAsStringSync(),
        ),
      );
      final payload = jsonObject(value['payload']);
      final node = payload['node'] as Map<String, Object?>?;
      final metadata = value['command'] == 'allows'
          ? <String, Object?>{
              'rule_pointer': payload['policy_decision'] == 'denied'
                  ? '/nodes/0/allows'
                  : null,
            }
          : node != null
          ? <String, Object?>{'parent_id': null, 'ancestor_ids': <String>[]}
          : <String, Object?>{};
      final target = node ?? payload;
      expect(validators[schema]!.errors(value), isEmpty, reason: name);
      for (final entry in metadata.entries) {
        target.remove(entry.key);
        expect(validators[schema]!.errors(value), isNotEmpty, reason: name);
        target[entry.key] = 7;
        expect(validators[schema]!.errors(value), isNotEmpty, reason: name);
        target[entry.key] = entry.value;
      }
      if (metadata.containsKey('rule_pointer')) {
        target['rule_pointer'] = metadata['rule_pointer'] == null
            ? '/nodes/0/allows'
            : null;
        expect(validators[schema]!.errors(value), isNotEmpty, reason: name);
        target.addAll(metadata);
      }
      for (final key in metadata.keys) {
        target.remove(key);
      }
      value['schema_version'] = 1;
      expect(validators[schema]!.errors(value), isNotEmpty, reason: name);
      target.addAll(metadata);
      for (final version in <Object>[3, '2', 2.5]) {
        value['schema_version'] = version;
        expect(validators[schema]!.errors(value), isNotEmpty, reason: name);
      }
    }
  });
  test('JSON2 linked allows provenance follows original policy order', () {
    final policy = jsonObject(
      jsonDecode(
        File('${directory.path}/fixtures/policy-entrypoints.json')
            .readAsStringSync(),
      ),
    );
    policy['nodes'] = jsonObjects(policy['nodes']).reversed.toList();
    for (final (name, pointer) in <(String, String?)>[
      ('allows-private-deep-import', '/nodes/0/public'),
      ('allows-private-and-graph-denied', '/nodes/0/allows'),
      ('allows-ids-denied', '/nodes/0/allows'),
      ('allows-ids-allowed', null),
      ('allows-same-owner-private', null),
      ('allows-unowned-source', null),
    ]) {
      final value = jsonObject(
        jsonDecode(
          File('${directory.path}/fixtures/$name.json').readAsStringSync(),
        ),
      );
      final payload = jsonObject(value['payload']);
      if (name == 'allows-ids-denied') {
        payload['from_id'] = 'pricing';
        payload['to_id'] = 'app';
      }
      value['schema_version'] = 2;
      payload['rule_pointer'] = pointer;
      expect(validators['public-result']!.errors(value), isEmpty);
      expect(() => verifyLinked(value, policy), returnsNormally);
      value['schema_version'] = 2.0;
      expect(validators['public-result']!.errors(value), isEmpty);
      expect(() => verifyLinked(value, policy), returnsNormally);
      payload['rule_pointer'] = '/nodes/1/allows';
      expect(() => verifyLinked(value, policy), throwsFormatException);
    }
  });
  test('linked node details follow the selected policy forest', () {
    for (final version in [1, 2]) {
      final policy = jsonObject(
        jsonDecode(
          File('${directory.path}/fixtures/policy-entrypoints.json')
              .readAsStringSync(),
        ),
      );
      policy['version'] = version;
      if (version == 2) {
        policy['subsystems'] = [
          {'id': 'inner', 'responsibility': 'Inner', 'parent': 'outer'},
          {'id': 'outer', 'responsibility': 'Outer'},
        ];
        jsonObjects(policy['nodes']).first['parent'] = 'inner';
      }
      expect(validators['policy']!.errors(policy), isEmpty);
      for (final name in ['node-id', 'node-path']) {
        final value = jsonObject(
          jsonDecode(
            File('${directory.path}/fixtures/$name.json').readAsStringSync(),
          ),
        );
        final node = jsonObject(jsonObject(value['payload'])['node']);
        node.addAll({
          'parent_id': version == 2 ? 'inner' : null,
          'ancestor_ids': version == 2 ? ['outer', 'inner'] : <String>[],
        });
        expect(validators['public-result']!.errors(value), isEmpty);
        expect(() => verifyLinked(value, policy), returnsNormally);
        for (final (key, wrong) in <(String, Object)>[
          ('parent_id', 'invented'),
          ('ancestor_ids', ['inner', 'outer']),
        ]) {
          final original = node[key];
          node[key] = wrong;
          expect(() => verifyLinked(value, policy), throwsFormatException);
          node[key] = original;
        }
      }
    }
  });
  test('export definitions are locally referenced and all reachable', () {
    final schema = jsonObject(
      jsonDecode(
        File('${directory.path}/export-diagnostics.schema.json')
            .readAsStringSync(),
      ),
    );
    verifyExportDefinitionReachability(schema);
    jsonObject(schema[r'$defs'])['unused'] = {'type': 'string'};
    expect(
      () => verifyExportDefinitionReachability(schema),
      throwsFormatException,
    );
  });
  test('schema integer-valued numbers retain source-range semantic parity', () {
    final value = jsonObject(
      jsonDecode(
        File('contracts/json/fixtures/check-complete-fact.json')
            .readAsStringSync(),
      ),
    );
    final range = jsonObject(
      jsonObjects(
        jsonObject(jsonObject(value['payload'])['facts'])['edges'],
      )[0]['source_range'],
    );
    final start = jsonObject(range['start']);
    final end = jsonObject(range['end']);
    start['line'] = 1.0;
    start['column'] = (start['column'] as num).toDouble();
    end['line'] = (end['line'] as num).toDouble();
    end['column'] = (end['column'] as num).toDouble();
    expect(validators['public-result']!.errors(value), isEmpty);
    expect(() => invariants(value), returnsNormally);
  });
  _fixtureEvidenceControls(directory, index, validators);
  group('JSON contract fixtures', () {
    late Map<String, Map<String, Object?>> rows;
    setUpAll(() {
      rows = _requireFixtureCoverage(directory, index);
    });
    for (final row in index) {
      // _expectFixture owns stage, cause, original-field, and repair assertions.
      // ignore: missing-test-assertion
      test(row['file'] as String, () {
        final policy = _qualifiedPolicy(row, rows, directory, validators);
        _expectFixture(
          row,
          _readFixture(directory, row['file'] as String),
          validators,
          policy,
        );
      });
    }
  });
  test(
    'subsystem catalogue consumers reject incomplete or contradictory context',
    () {
      final correct = jsonObject(
        jsonDecode(
          File('${directory.path}/fixtures/subsystem-catalogue.json')
              .readAsStringSync(),
        ),
      );
      final policy = jsonObject(
        jsonDecode(
          File('${directory.path}/fixtures/policy-hierarchy.json')
              .readAsStringSync(),
        ),
      );
      final rejected = <String>[];
      for (final mutation in [
        'total',
        'order',
        'duplicate',
        'parent',
        'responsibility',
        'missing',
      ]) {
        final value = jsonObject(jsonDecode(jsonEncode(correct)));
        final payload = jsonObject(value['payload']);
        final rows = jsonObjects(payload['subsystems']);
        switch (mutation) {
          case 'total':
            payload['total'] = 3;
          case 'order':
            payload['subsystems'] = rows.reversed.toList();
          case 'duplicate':
            payload['subsystems'] = [rows.first, rows.first];
          case 'parent':
            rows.first['parent_id'] = null;
          case 'responsibility':
            rows.first['responsibility'] = 'Different';
          case 'missing':
            payload['subsystems'] = [rows.first];
            payload['total'] = 1;
        }
        expect(validators['public-result']!.errors(value), isEmpty);
        try {
          invariants(value);
          verifyLinked(value, policy);
        } on FormatException {
          rejected.add(mutation);
        }
      }
      expect(rejected, [
        'total',
        'order',
        'duplicate',
        'parent',
        'responsibility',
        'missing',
      ]);
    },
  );

  test('subsystem detail contracts reject contradictory linked context', () {
    final correct = jsonObject(
      jsonDecode(
        File('${directory.path}/fixtures/subsystem-id.json').readAsStringSync(),
      ),
    );
    final policy = jsonObject(
      jsonDecode(
        File('${directory.path}/fixtures/policy-context.json')
            .readAsStringSync(),
      ),
    );
    expect(validators['public-result']!.errors(correct), isEmpty);
    invariants(correct);
    verifyLinked(correct, policy);
    for (final mutation in [
      'parent',
      'ancestors',
      'missing',
      'kind',
      'responsibility',
      'layers',
      'absent',
      'members',
    ]) {
      final value = jsonObject(jsonDecode(jsonEncode(correct)));
      final detail = jsonObject(jsonObject(value['payload'])['subsystem']);
      switch (mutation) {
        case 'parent':
          detail['parent_id'] = 'inner';
        case 'ancestors':
          detail['ancestor_ids'] = ['a', 'z'];
        case 'missing':
          detail['children'] = [jsonObjects(detail['children']).first];
        case 'kind':
          jsonObjects(detail['children']).first['kind'] = 'module';
        case 'responsibility':
          detail['responsibility'] = 'Different';
        case 'layers':
          detail['layers'] = jsonObjects(detail['layers']).reversed.toList();
        case 'absent':
          detail['layers'] = null;
        case 'members':
          jsonObjects(detail['layers']).first['members'] = ['inner'];
      }
      expect(
        validators['public-result']!.errors(value),
        isEmpty,
        reason: mutation,
      );
      expect(
        () {
          invariants(value);
          verifyLinked(value, policy);
        },
        throwsFormatException,
        reason: mutation,
      );
    }
  });

  test('rejects semantic catalogue arithmetic after schema validation', () {
    final value = jsonObject(
      jsonDecode(
        File('contracts/json/fixtures/node-catalogue.json').readAsStringSync(),
      ),
    );
    final payload = jsonObject(value['payload']);
    payload['total'] = (payload['total'] as num) + 1;
    final schema = ContractSchema(
      jsonObject(
        jsonDecode(
          File('contracts/json/public-result.schema.json').readAsStringSync(),
        ),
      ),
    );
    expect(schema.errors(value), isEmpty);
    expect(() => invariants(value), throwsFormatException);
  });
}

Map<String, Map<String, Object?>> _requireFixtureCoverage(
  Directory directory,
  Iterable<Map<String, Object?>> index,
) {
  final fixtures = Directory('${directory.path}/fixtures');
  final physical = {
    for (final entry in fixtures.listSync(recursive: true, followLinks: false))
      if (entry is File && entry.path.endsWith('.json'))
        path.split(path.relative(entry.path, from: directory.path)).join('/'),
  };
  final rows = <String, Map<String, Object?>>{};
  for (final row in index) {
    final file = row['file'] as String;
    expect(
      rows.containsKey(file),
      isFalse,
      reason: 'duplicate fixture row: $file',
    );
    rows[file] = row;
  }
  final indexed = rows.keys.toSet();
  expect(
    indexed.difference(physical),
    isEmpty,
    reason: 'indexed fixture paths must name physical JSON files',
  );
  expect(
    physical.difference(indexed),
    isEmpty,
    reason: 'unindexed physical JSON fixtures',
  );
  return rows;
}

Map<String, Object?> _readFixture(Directory directory, String file) =>
    jsonObject(jsonDecode(File('${directory.path}/$file').readAsStringSync()));

Map<String, Object?>? _qualifiedPolicy(
  Map<String, Object?> row,
  Map<String, Map<String, Object?>> rows,
  Directory directory,
  Map<String, ContractSchema> validators,
) {
  if (!row.containsKey('policy')) return null;
  final file = row['policy'] as String;
  final policyRow = rows[file];
  expect(
    (policyRow?['schema'], policyRow?['valid']),
    ('policy', true),
    reason: 'linked backing must be an indexed positive policy: $file',
  );
  final policy = _readFixture(directory, file);
  expect(
    _firstRejection(policy, 'policy', validators, null),
    isNull,
    reason:
        'linked backing policy must independently pass schema and semantics: $file',
  );
  return policy;
}

enum _Stage { schema, own, linked }

typedef _SchemaIssue = ({String instancePath, String schemaPath});
typedef _Rejection = ({_Stage stage, Object cause});

_Rejection? _firstRejection(
  Map<String, Object?> value,
  String schema,
  Map<String, ContractSchema> validators,
  ({
    Map<String, Object?> policy,
    Map<String, String> namedKeys,
    List<Map<String, Object?>> namedFiles,
    List<Map<String, String>> declarations,
    List<Map<String, Object?>> declarationScans,
  })?
  linked,
) {
  final validator =
      validators[schema] ?? fail('unknown fixture schema: $schema');
  final structural = validator.violations(value);
  if (structural.isNotEmpty) {
    return (
      stage: _Stage.schema,
      cause: <_SchemaIssue>[
        for (final error in structural)
          (instancePath: error.instancePath, schemaPath: error.schemaPath),
      ],
    );
  }
  try {
    if (schema == 'policy') {
      validatePolicy(value);
    } else {
      invariants(value);
    }
  } on FormatException catch (error) {
    return (stage: _Stage.own, cause: error);
  }
  try {
    if (linked != null) {
      verifyLinked(
        value,
        linked.policy,
        namedKeys: linked.namedKeys,
        namedFiles: linked.namedFiles,
        declarations: linked.declarations,
        declarationScans: linked.declarationScans,
      );
    }
  } on FormatException catch (error) {
    return (stage: _Stage.linked, cause: error);
  }
  return null;
}

typedef _RejectFixture = _Rejection? Function(Map<String, Object?>);

// Qualify one fixture through stage, cause, original field, repair, and isolated
// witness checks together so an unrelated rejection cannot count as proof.
// Supplied occurrence-file metadata joins the existing staged admission oracle.
// ignore: halstead-volume, source-lines-of-code, cyclomatic-complexity
void _expectFixture(
  Map<String, Object?> row,
  Map<String, Object?> value,
  Map<String, ContractSchema> validators,
  Map<String, Object?>? policy,
) {
  final schema = row['schema'] as String;
  _Rejection? reject(Map<String, Object?> result) => _firstRejection(
    result,
    schema,
    validators,
    policy == null
        ? null
        : (
            policy: policy,
            namedKeys: (row['named_keys'] as Map<String, Object?>? ?? {})
                .cast<String, String>(),
            namedFiles: jsonObjects(row['named_files'] ?? <Object?>[]),
            declarationScans: jsonObjects(
              row['declaration_scans'] ?? <Object?>[],
            ),
            declarations: [
              for (final declaration in jsonObjects(
                row['declarations'] ?? <Object?>[],
              ))
                declaration.cast<String, String>(),
            ],
          ),
  );
  final actual = reject(value);
  if (row['valid'] as bool) {
    expect(row.containsKey('rejection'), isFalse);
    expect(actual, isNull, reason: 'positive fixture must pass every stage');
    return;
  }
  final rejection = jsonObject(row['rejection']);
  final stage = _Stage.values.byName(rejection['stage'] as String);
  final rule = rejection['rule'] as String;
  if (actual == null) fail('expected $stage for $rule, but no stage rejected');
  expect(actual.stage, stage, reason: 'expected $stage for $rule; got $actual');
  _expectRuleEvidence(rejection, actual.cause, rule);
  _expectOriginalField(rejection, value, rule);
  if (rejection.containsKey('changes')) {
    _expectFixtureRepair(value, rejection['changes'], reject, rule);
  }
  if (rejection['isolated'] case final Map<String, Object?> witness) {
    _expectIsolatedSchemaWitness(value, witness, reject, rule);
  }
}

void _expectOriginalField(
  Map<String, Object?> rejection,
  Map<String, Object?> value,
  String rule,
) {
  if (rejection['observed'] case final Map<String, Object?> observed) {
    final at = observed['at'] as List<Object?>;
    final (parent, key) = _fixtureLocation(value, at);
    expect(
      _fixtureChild(parent, key),
      observed['value'],
      reason: '$rule at $at',
    );
  }
}

// Some established fixtures violate adjacent cross-field conditions as well.
// Remove the competing reasons without fixing the target, then repair only it.
void _expectIsolatedSchemaWitness(
  Map<String, Object?> value,
  Map<String, Object?> witness,
  _RejectFixture reject,
  String rule,
) {
  final isolated = _afterFixtureChanges(value, witness['setup'], rule);
  expect(
    reject(isolated)?.stage,
    _Stage.schema,
    reason: '$rule must still reject without the competing defects',
  );
  _expectFixtureRepair(isolated, witness['changes'], reject, rule);
}

void _expectFixtureRepair(
  Map<String, Object?> value,
  Object? changes,
  _RejectFixture reject,
  String rule,
) {
  final corrected = _afterFixtureChanges(value, changes, rule);
  expect(
    reject(corrected),
    isNull,
    reason: 'correcting only $rule must pass every stage',
  );
}

Map<String, Object?> _afterFixtureChanges(
  Map<String, Object?> value,
  Object? edits,
  String rule,
) {
  final changed = jsonObject(jsonDecode(jsonEncode(value)));
  final changes = jsonObjects(edits);
  expect(changes, isNotEmpty, reason: rule);
  for (final change in changes) {
    _correctFixtureField(changed, change, rule);
  }
  return changed;
}

void _expectRuleEvidence(
  Map<String, Object?> rejection,
  Object cause,
  String rule,
) {
  if (rejection['schema_paths'] case final List<Object?> paths) {
    expect(paths, hasLength(2), reason: rule);
    expect(
      cause,
      contains((instancePath: paths[0], schemaPath: paths[1])),
      reason: rule,
    );
  } else if (rejection['own_invariant'] case final String invariant) {
    expect(
      cause,
      isA<ContractInvariantFailure>().having(
        (error) => error.invariant.name,
        'invariant',
        invariant,
      ),
      reason: rule,
    );
  } else if (rejection['entrypoint_rule'] case final String entrypointRule) {
    expect(
      cause,
      isA<EntrypointRuleFailure>().having(
        (error) => error.rule.name,
        'entrypoint rule',
        entrypointRule,
      ),
      reason: rule,
    );
  } else {
    expect(rejection['changes'], isA<List<Object?>>(), reason: rule);
  }
}

// A witness names only an existing fixture field (or an absent map key).
// Its exact old value must be present before the local fix can count as proof.
void _correctFixtureField(
  Map<String, Object?> corrected,
  Map<String, Object?> change,
  String rule,
) {
  final path = change['at'] as List<Object?>;
  final (parent, key) = _fixtureLocation(corrected, path);
  final reason = '$rule at $path';
  final old = _fixtureChild(parent, key);
  expect(old, change['before'], reason: reason);
  if (parent is Map<String, Object?> && key is String) {
    expect(
      parent.containsKey(key),
      change.containsKey('before'),
      reason: reason,
    );
    if (change.containsKey('after')) {
      parent[key] = change['after'];
    } else {
      parent.remove(key);
    }
  } else if (parent is List<Object?> && key is int) {
    expect(change.containsKey('before'), isTrue, reason: reason);
    if (change.containsKey('after')) {
      parent[key] = change['after'];
    } else {
      parent.removeAt(key);
    }
  } else {
    fail('unsupported fixture location: $path');
  }
}

(Object?, Object?) _fixtureLocation(
  Map<String, Object?> fixture,
  List<Object?> keys,
) {
  Object? parent = fixture;
  for (final segment in keys.take(keys.length - 1)) {
    parent = _fixtureChild(parent, segment);
  }
  return (parent, keys.last);
}

Object? _fixtureChild(Object? parent, Object? key) => switch ((parent, key)) {
  (final Map<String, Object?> map, final String name) => map[name],
  (final List<Object?> list, final int index) => list[index],
  _ => fail('invalid fixture witness position: $key'),
};

void _fixtureEvidenceControls(
  Directory directory,
  Iterable<Map<String, Object?>> index,
  Map<String, ContractSchema> validators,
) {
  group('Finite fixture evidence controls', () {
    _fixtureMembershipControls();
    _backingPolicyControls(validators);
    _fixtureRejectionControls(directory, index, validators);
  });
}

Matcher _fixtureFailure(String reason) => throwsA(
  isA<TestFailure>().having(
    (failure) => failure.message,
    'reason',
    contains(reason),
  ),
);

Directory _temporaryFixtures() {
  final root = Directory.systemTemp.createTempSync('archway-finite-fixtures-');
  addTearDown(() => root.deleteSync(recursive: true));
  Directory('${root.path}/fixtures/nested').createSync(recursive: true);
  return root;
}

void _fixtureMembershipControls() {
  test(
    'an unindexed nested JSON file is not hidden by a missing indexed file',
    () {
      final root = _temporaryFixtures();
      const actual = 'fixtures/nested/actual.json';
      const stale = 'fixtures/nested/stale.json';
      File('${root.path}/$actual').writeAsStringSync('{}');
      expect(
        () => _requireFixtureCoverage(root, []),
        _fixtureFailure('unindexed physical JSON fixtures'),
      );
      expect(
        () => _requireFixtureCoverage(root, [
          {'file': actual},
          {'file': stale},
        ]),
        _fixtureFailure('indexed fixture paths must name physical JSON files'),
      );
      expect(
        _requireFixtureCoverage(root, [
          {'file': actual},
        ]).keys,
        [actual],
      );
    },
  );

  test('duplicate rows cannot use up the space of an omitted fixture', () {
    final root = _temporaryFixtures();
    const file = 'fixtures/example.json';
    File('${root.path}/$file').writeAsStringSync('{}');
    File('${root.path}/fixtures/nested/omitted.json').writeAsStringSync('{}');
    expect(
      () => _requireFixtureCoverage(root, [
        {'file': file},
        {'file': file},
      ]),
      _fixtureFailure('duplicate fixture row'),
    );
  });
}

// Index qualification and actual schema/semantic bytes are separate negative
// controls for the same backing-policy admission boundary.
// ignore: source-lines-of-code, halstead-volume
void _backingPolicyControls(Map<String, ContractSchema> validators) {
  test(
    'linked context requires indexed positive policy, regardless of bytes',
    () {
      final root = _temporaryFixtures();
      const file = 'fixtures/policy.json';
      File('${root.path}/$file')
          .writeAsStringSync(jsonEncode(_backingPolicy()));
      for (final backing in <Map<String, Object?>?>[
        null,
        {'file': file, 'schema': 'public-result', 'valid': true},
        {'file': file, 'schema': 'policy', 'valid': false},
      ]) {
        expect(
          () => _qualifiedPolicy(
            {'policy': file},
            {file: ?backing},
            root,
            validators,
          ),
          _fixtureFailure('indexed positive policy'),
        );
      }
    },
  );

  test(
    'positive backing flag does not hide schema or semantic policy errors',
    () {
      final root = _temporaryFixtures();
      const file = 'fixtures/policy.json';
      final disk = File('${root.path}/$file');
      Map<String, Object?>? qualify() => _qualifiedPolicy(
        {'policy': file},
        {
          file: {'file': file, 'schema': 'policy', 'valid': true},
        },
        root,
        validators,
      );
      final good = _backingPolicy();
      disk.writeAsStringSync(jsonEncode(good));
      expect(qualify(), good);
      disk.writeAsStringSync(jsonEncode({...good, 'unknown_key': true}));
      expect(
        qualify,
        _fixtureFailure('independently pass schema and semantics'),
      );
      disk.writeAsStringSync(jsonEncode(_backingPolicy(public: ['src/'])));
      expect(
        qualify,
        _fixtureFailure('independently pass schema and semantics'),
      );
    },
  );
}

Map<String, Object?> _backingPolicy({
  List<String> public = const ['src/a.dart'],
}) => {
  'version': 1,
  'projects': <Object?>[],
  'scope': ['src/'],
  'exclude': <Object?>[],
  'nodes': [
    {
      'id': 'component',
      'responsibility': 'Example module',
      'owns': ['src/'],
      'allows': <Object?>[],
      'public': public,
    },
  ],
};

// Keep the independent wrong-stage, wrong-path, and insufficient-repair
// counterexamples visible beside their common fixture-qualification oracle.
// ignore: halstead-volume
void _fixtureRejectionControls(
  Directory directory,
  Iterable<Map<String, Object?>> index,
  Map<String, ContractSchema> validators,
) {
  Map<String, Object?> owner() =>
      _readFixture(directory, 'fixtures/owner-owned.json');

  test('a structural rejection cannot satisfy a later linked rejection', () {
    const file = 'fixtures/invalid-linked-layer-pointer.json';
    final rows = _requireFixtureCoverage(directory, index);
    final row = rows[file] ?? fail('stage control requires a linked fixture');
    final policy = _qualifiedPolicy(row, rows, directory, validators);
    final result = _readFixture(directory, file);
    _expectFixture(row, result, validators, policy);
    result.remove('command');
    expect(
      () => _expectFixture(row, result, validators, policy),
      _fixtureFailure('expected _Stage.linked'),
    );
  });

  test(
    'another invalid path cannot prove the specific absolute-path defect',
    () {
      final otherPath = owner();
      jsonObject(otherPath['payload'])['path'] = '../other.dart';
      expect(
        () => _expectFixture(_absolutePathCase, otherPath, validators, null),
        _fixtureFailure('relative path at [payload, path]'),
      );
    },
  );

  test(
    'fixing the exact field must restore validity, not merely change it',
    () {
      final result = owner();
      final payload = jsonObject(result['payload']);
      payload['path'] = '/abs.dart';
      _expectFixture(_absolutePathCase, result, validators, null);
      payload['owner_id'] = null;
      expect(
        () => _expectFixture(_absolutePathCase, result, validators, null),
        _fixtureFailure('correcting only relative path must pass every stage'),
      );
    },
  );
}

const _absolutePathCase = {
  'schema': 'public-result',
  'valid': false,
  'rejection': {
    'stage': 'schema',
    'rule': 'relative path',
    'changes': [
      {
        'at': ['payload', 'path'],
        'before': '/abs.dart',
        'after': 'src/a.dart',
      },
    ],
  },
};
