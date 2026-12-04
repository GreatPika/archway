import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../contracts/json/entrypoint_oracle.dart';
import '../../contracts/json/validate_contract.dart';
import '../../tool/validation/json_schema.dart';

import 'contract_json.dart';

// Each finite declaration scenario keeps independent facts and their attribution controls together.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  final directory = Directory('contracts/json');
  final resultSchema = ContractSchema(
    readContractJson(directory, 'public-result.schema.json'),
  );

  test('finite path constraints reject missing principal verdicts and wrong stage attribution', () {
    final policy = readContractJson(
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
      final correct = readContractJson(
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
      expect(resultSchema.errors(correct), isEmpty);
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
      expect(resultSchema.errors(wrong), isEmpty);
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
        expect(resultSchema.errors(withNative), isEmpty);
        expect(() => invariants(withNative), returnsNormally);
        expect(
          () => verifyLinked(withNative, policy, declarations: facts),
          returnsNormally,
        );
        final omitted = jsonObject(jsonDecode(jsonEncode(withNative)));
        jsonObject(omitted['payload'])['unknowns'] = [nativeUnknown];
        expect(resultSchema.errors(omitted), isEmpty);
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
        expect(resultSchema.errors(wrong), isEmpty);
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
    final policy = readContractJson(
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
      final correct = readContractJson(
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
      expect(resultSchema.errors(correct), isEmpty);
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
      expect(resultSchema.errors(wrongVerdict), isEmpty);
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
        expect(resultSchema.errors(wrong), isEmpty);
        expect(() => invariants(wrong), returnsNormally);
        expect(
          () => verifyLinked(wrong, policy, declarations: rows),
          throwsFormatException,
        );
      }
    }
  });
  test('finite required presence rejects wrong verdicts and attribution from independent scan facts', () {
    final policy = readContractJson(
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
      final correct = readContractJson(
        directory,
        'fixtures/check-package-declarations.json',
      );
      correct['status'] = absent ? 'negative' : 'ok';
      correct['exit_code'] = absent ? 1 : 0;
      jsonObject(correct['payload'])['violations'] = [
        if (absent) {...missing},
      ];
      expect(resultSchema.errors(correct), isEmpty);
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
      expect(resultSchema.errors(wrong), isEmpty);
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
        expect(resultSchema.errors(changed), isEmpty);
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
    final policy = readContractJson(
      directory,
      'fixtures/policy-package-declarations.json',
    );
    final correct = readContractJson(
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
    expect(resultSchema.errors(wrongVerdict), isEmpty);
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
    expect(resultSchema.errors(erased), isEmpty);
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
}
