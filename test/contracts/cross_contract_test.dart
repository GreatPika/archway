import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../contracts/json/validate_contract.dart';
import '../../tool/validation/json_schema.dart';

Map<String, Object?> _read(String path) =>
    jsonObject(jsonDecode(File('contracts/$path').readAsStringSync()));
Map<String, Object?> _fixture(String name) => _read('json/fixtures/$name');
Map<String, Object?> _copy(Map<String, Object?> value) =>
    jsonObject(jsonDecode(jsonEncode(value)));

// Public result mutations compare structural admission with semantic invariants.
// Literal input-identity, assignment, init and filesystem-root counterexamples
// share that schema-plus-semantics boundary and its independent expected result.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void main() {
  final schema = ContractSchema(_read('json/public-result.schema.json'));
  void contractCase(
    String name,
    String fixture,
    void Function(Map<String, Object?>) edit, {
    bool valid = false,
  }) {
    test(name, () {
      final value = _fixture(fixture);
      edit(value);
      var accepted = schema.errors(value).isEmpty;
      if (accepted) {
        try {
          invariants(value);
        } on FormatException {
          accepted = false;
        }
      }
      expect(accepted, valid);
    });
  }

  const complete = 'check-complete-fact.json',
      incomplete = 'check-mixed-incomplete.json';
  contractCase(
    'absent-probe-with-present-hash',
    complete,
    (x) =>
        (jsonObject(jsonObject(x['payload'])['input_identity'])['inputs']
                as List<Object?>)
            .add({
              'kind': 'resolution',
              'location': {'kind': 'repository', 'path': 'src/absent.ts'},
              'presence': 'absent',
              'hash': 'sha256:${'a' * 64}',
            }),
  );
  contractCase(
    'assigned-incomplete-discovery',
    complete,
    (x) => jsonObjects(
      jsonObject(jsonObject(x['payload'])['coverage'])['files'],
    )[0]['discovery_complete'] = false,
  );
  for (final outcome in [
    'planned',
    'created',
    'conflict',
    'rolled_back',
    'partial',
  ]) {
    contractCase('init-$outcome-with-policy-identity', 'init-$outcome.json', (
      x,
    ) {
      x['policy_path'] = 'architecture.yaml';
      x['policy_hash'] = 'sha256:${'a' * 64}';
    });
  }
  contractCase('incomplete-evidence-negative-status', incomplete, (x) {
    x['status'] = 'negative';
    x['exit_code'] = 1;
  });
  test('missing policy baseline requires the selected diagnostic path', () {
    final value = _fixture(incomplete);
    final payload = jsonObject(value['payload']);
    jsonObject(payload['input_identity'])['inputs'] = <Object?>[];
    payload['tool_errors'] = [
      {
        'code': 'INPUT_OBSERVATION_FAILED',
        'severity': 'error',
        'message': 'Policy baseline could not be acquired',
        'rule_pointer': null,
        'source_range': null,
        'project_id': null,
        'path': value['policy_path'],
        'recovery_hints': <Object?>[],
      },
    ];
    expect(schema.errors(value), isEmpty);
    expect(() => invariants(value), returnsNormally);

    jsonObjects(payload['tool_errors']).single['path'] = 'unrelated.yaml';
    expect(schema.errors(value), isEmpty);
    expect(
      () => invariants(value),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          'valid policy evidence matches envelope hash or has qualified baseline refusal',
        ),
      ),
    );
  });
  contractCase(
    'policy-hash-disagrees-input-identity',
    complete,
    (x) => jsonObject(
      (jsonObject(jsonObject(x['payload'])['input_identity'])['inputs']
          as List<Object?>)[0],
    )['hash'] = 'sha256:${'f' * 64}',
  );
  contractCase(
    'assigned-with-unresolved-project',
    complete,
    (x) => jsonObjects(
      jsonObject(jsonObject(x['payload'])['coverage'])['files'],
    )[0]['unresolved_project_ids'] = ['other'],
  );
  contractCase(
    'complete-with-unfinished-recheck',
    complete,
    (x) => jsonObject(jsonObject(x['payload'])['input_identity'])['rechecked'] =
        false,
  );
  contractCase(
    'complete-with-changed-source',
    complete,
    (x) =>
        jsonObject(
          jsonObject(x['payload'])['input_identity'],
        )['changed_inputs'] = [
          {'kind': 'repository', 'path': 'src/app/main.ts'},
        ],
  );
  const rootLocation = {'kind': 'external', 'canonical_file_uri': 'file:///'};
  final rootInventory = {
    'kind': 'inventory',
    'location': rootLocation,
    'presence': 'present',
    'hash': 'sha256:${'e' * 64}',
  };
  contractCase(
    'public-external-filesystem-root-inventory',
    complete,
    (x) =>
        (jsonObject(jsonObject(x['payload'])['input_identity'])['inputs']
                as List<Object?>)
            .add(_copy(rootInventory)),
    valid: true,
  );
  contractCase(
    'public-changed-external-filesystem-root-inventory',
    incomplete,
    (x) {
      final identity = jsonObject(jsonObject(x['payload'])['input_identity']);
      (identity['inputs'] as List<Object?>).add(_copy(rootInventory));
      (identity['changed_inputs'] as List<Object?>).add(_copy(rootLocation));
      jsonObjects(jsonObject(x['payload'])['unknowns'])[0]['code'] =
          'INPUT_CHANGED';
      jsonObjects(jsonObject(x['payload'])['unknowns'])[0]['message'] =
          'Root inventory changed';
    },
    valid: true,
  );
  contractCase(
    'public-changed-root-without-inventory-evidence',
    incomplete,
    (x) => jsonObject(
      jsonObject(x['payload'])['input_identity'],
    )['changed_inputs'] = [_copy(rootLocation)],
  );
  for (final kind in [
    'policy',
    'source',
    'config',
    'manifest',
    'resolution',
    'sdk',
  ]) {
    contractCase(
      'public-filesystem-root-not-$kind',
      complete,
      (x) =>
          (jsonObject(jsonObject(x['payload'])['input_identity'])['inputs']
                  as List<Object?>)
              .add({...rootInventory, 'kind': kind}),
    );
  }
  for (final kind in ['inventory', 'resolution']) {
    contractCase('public-filesystem-root-not-absent-$kind', incomplete, (x) {
      final identity = jsonObject(jsonObject(x['payload'])['input_identity']);
      (identity['inputs'] as List<Object?>).add({
        ...rootInventory,
        'kind': kind,
        'presence': 'absent',
        'hash': null,
      });
    });
  }
  for (final field in ['canonical_file_uri', 'via_path']) {
    contractCase(
      'public-edge-root-not-$field',
      complete,
      (x) => jsonObject(
        jsonObjects(
          jsonObject(jsonObject(x['payload'])['facts'])['edges'],
        )[0]['resolution'],
      )[field] = 'file:///',
    );
  }
  for (final field in ['observed_file_uri', 'canonical_file_uri']) {
    contractCase('public-file-alias-root-not-$field', complete, (x) {
      final alias = {
        'observed_file_uri': 'file:///repo/a.ts',
        'canonical_file_uri': 'file:///repo/b.ts',
      };
      alias[field] = 'file:///';
      jsonObject(jsonObject(x['payload'])['input_identity'])['aliases'] = [
        alias,
      ];
    });
  }
  contractCase(
    'public-changed-root-requires-matching-inventory-location',
    incomplete,
    (x) {
      (jsonObject(jsonObject(x['payload'])['input_identity'])['inputs']
              as List<Object?>)
          .add({
            ...rootInventory,
            'location': {
              'kind': 'external',
              'canonical_file_uri': 'file:///other',
            },
          });
      jsonObject(jsonObject(x['payload'])['input_identity'])['changed_inputs'] =
          [_copy(rootLocation)];
    },
  );
}
