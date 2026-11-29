import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../contracts/json/entrypoint_oracle.dart';
import '../../contracts/json/validate_contract.dart';
import '../../tool/validation/json_schema.dart';

// Table-driven fixture and exact-version cases keep structural and semantic acceptance at one conformance boundary.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, maintainability-index, cyclomatic-complexity
void main() {
  final directory = Directory('contracts/json');
  final validators = {
    for (final name in ['public-result', 'export-diagnostics', 'policy'])
      name: ContractSchema(
        jsonObject(
          jsonDecode(
            File('${directory.path}/$name.schema.json').readAsStringSync(),
          ),
        ),
      ),
  };
  final index = jsonObjects(
    jsonDecode(File('${directory.path}/fixture-index.json').readAsStringSync()),
  );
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
  group('JSON contract fixtures', () {
    for (final row in index) {
      test(row['file'] as String, () {
        final value = jsonObject(
          jsonDecode(
            File('${directory.path}/${row['file']}').readAsStringSync(),
          ),
        );
        final errors = validators[row['schema']]!.errors(value);
        Object? semantic;
        if (errors.isEmpty) {
          try {
            if (row['schema'] == 'policy') {
              validatePolicy(value);
            } else {
              invariants(value);
            }
            if (row.containsKey('policy')) {
              verifyLinked(
                value,
                jsonObject(
                  jsonDecode(
                    File('${directory.path}/${row['policy']}')
                        .readAsStringSync(),
                  ),
                ),
              );
            }
          } on FormatException catch (error) {
            semantic = error;
          }
        }
        expect(
          errors.isEmpty && semantic == null,
          row['valid'],
          reason: 'schema errors: $errors; semantics: $semantic',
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
