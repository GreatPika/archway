import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../contracts/json/entrypoint_oracle.dart';
import '../../contracts/json/validate_contract.dart';
import '../../tool/validation/json_schema.dart';

import 'contract_json.dart';

// Each finite dependency scenario keeps independent endpoint facts and their attribution controls together.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  final directory = Directory('contracts/json');
  final resultSchema = ContractSchema(
    readContractJson(directory, 'public-result.schema.json'),
  );
  final policySchema = ContractSchema(
    readContractJson(directory, 'policy.schema.json'),
  );

  test('finite SDK targets preserve SDK-root and embedder-lib operands and attribution', () {
    final policy = readContractJson(
      directory,
      'fixtures/policy-sdk-entry.json',
    );
    final correct = readContractJson(
      directory,
      'fixtures/check-sdk-entry.json',
    );
    const keys = {'dart:io/io.dart': 'dart:io', 'dart:ui': 'dart:ui'};
    final edges = jsonObjects(
      jsonObject(jsonObject(correct['payload'])['facts'])['edges'],
    );
    final files = [
      {'edge': edges[0], 'file': 'lib/io/io.dart'},
      {'edge': edges[1], 'file': 'ui/ui.dart'},
    ];
    expect(policySchema.errors(policy), isEmpty);
    expect(resultSchema.errors(correct), isEmpty);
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
        expect(resultSchema.errors(value), isEmpty);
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
      expect(resultSchema.errors(unknown), isEmpty);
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
    final policy = readContractJson(
      directory,
      'fixtures/policy-package-entry.json',
    );
    final correct = readContractJson(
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
    for (final (settled, excepted) in [
      (false, false),
      (true, false),
      (false, true),
    ]) {
      final directPolicy = {
        ...policy,
        'external_dependencies': <String, Object?>{},
        'forbidden_dependencies': {
          'entry': {
            'from': [
              {'module': 'app'},
            ],
            'to': [
              {'dependency': 'package:river', 'target_file': 'private.dart'},
              if (settled) {'dependency': 'package:river'},
            ],
            if (excepted)
              'except_from': [
                {'path': 'lib/app/main.dart'},
              ],
          },
        },
      };
      final pending = !settled && !excepted;
      final directResult = jsonObject(jsonDecode(jsonEncode(correct)));
      final directPayload = jsonObject(directResult['payload']);
      final issue = jsonObjects(directPayload['violations']).single;
      directResult['status'] = pending
          ? 'incomplete'
          : settled
          ? 'negative'
          : 'ok';
      directResult['exit_code'] = pending
          ? 2
          : settled
          ? 1
          : 0;
      directPayload['analysis_complete'] = !pending;
      jsonObjects(jsonObject(directPayload['coverage'])['projects'])
          .single['status'] = pending
          ? 'partial'
          : 'complete';
      jsonObjects(jsonObject(directPayload['coverage'])['files'])
          .single['analysis'] = pending
          ? 'partial'
          : 'complete';
      directPayload['violations'] = [
        if (settled)
          {
            ...issue,
            'code': 'DEPENDENCY_FORBIDDEN',
            'rule_pointer': '/forbidden_dependencies/entry',
          },
      ];
      directPayload['unknowns'] = [
        if (pending)
          {
            ...issue,
            'code': 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
            'rule_pointer': null,
          },
      ];
      expect(policySchema.errors(directPolicy), isEmpty);
      expect(resultSchema.errors(directResult), isEmpty);
      expect(() => invariants(directResult), returnsNormally);
      expect(
        () => verifyLinked(
          directResult,
          directPolicy,
          namedKeys: keys,
          namedFiles: unavailable,
        ),
        returnsNormally,
      );
      expect(
        () => verifyLinked(directResult, directPolicy, namedKeys: keys),
        pending ? throwsFormatException : returnsNormally,
      );
    }
    const prefix =
        '/external_dependencies/modules/app/entrypoints/package:river';
    expect(policySchema.errors(policy), isEmpty);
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
        expect(policySchema.errors(invalid), isEmpty);
        expect(
          () => validatePolicy(invalid),
          throwsFormatException,
          reason: '$role: $operand must be an exact file operand',
        );
      }
    }

    expect(resultSchema.errors(correct), isEmpty);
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
      expect(resultSchema.errors(value), isEmpty);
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
      expect(resultSchema.errors(value), isEmpty);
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
      final policy = readContractJson(
        directory,
        'fixtures/policy-literal-entry.json',
      );
      final correct = readContractJson(
        directory,
        'fixtures/check-literal-entry.json',
      );
      const keys = {
        'file:///installed/ordinary/lib/value.dart': 'package:river',
        'dart:io/io.dart': 'dart:io',
      };
      expect(resultSchema.errors(correct), isEmpty);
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
        expect(resultSchema.errors(value), isEmpty);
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
      expect(resultSchema.errors(omitted), isEmpty);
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
    final policy = readContractJson(
      directory,
      'fixtures/policy-package-deny.json',
    );
    final correct = readContractJson(
      directory,
      'fixtures/check-package-deny.json',
    );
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
      final policy = readContractJson(
        directory,
        'fixtures/policy-module-allow.json',
      );
      final correct = readContractJson(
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
      final policy = readContractJson(
        directory,
        'fixtures/policy-package-owner.json',
      );
      final correct = readContractJson(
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
          jsonObject(row['dependency'])['target_module_id'] = owner;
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
}
