import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../contracts/json/entrypoint_oracle.dart';
import '../../contracts/json/validate_contract.dart';
import '../../tool/validation/json_schema.dart';

// Fixture registration keeps structural and semantic acceptance checks together for each indexed contract case.
// ignore: source-lines-of-code, halstead-volume, maximum-nesting-level, maintainability-index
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
              validatePublic(value);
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
