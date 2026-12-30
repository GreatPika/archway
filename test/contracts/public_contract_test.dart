// Real CLI frames and independent schema/linked fixtures meet at this public contract seam.
// ignore_for_file: number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';

import '../support/json_values.dart';

import '../../contracts/json/entrypoint_oracle.dart';
import '../../contracts/json/oracle/reachability.dart';
import '../../contracts/json/validate_contract.dart';
import '../../tool/validation/json_schema.dart';

import 'contract_json.dart';

// Table-driven fixture and exact-version cases keep structural and semantic acceptance at one conformance boundary.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  _versionedFixtures();
  final directory = Directory('contracts/json');
  final schemas = {
    for (final name in ['public-result', 'export-diagnostics', 'policy'])
      name: readContractJson(directory, '$name.schema.json'),
  };
  final validators = {
    for (final entry in schemas.entries) entry.key: ContractSchema(entry.value),
  };
  final index = readFixtureIndex(directory);
  for (final (name, sample, key, version, old) in [
    ('policy', 'policy-entrypoints', 'version', 5, 4),
    ('public-result', 'validate-ok', 'schema_version', 7, 6),
    ('export-diagnostics', 'export-error', 'schema_version', 7, 6),
  ]) {
    test('$name accepts only the current generation', () {
      final value = readContractJson(directory, 'fixtures/$sample.json');
      final schema = validators[name]!;
      expect(
        [
          for (final number in [version, old])
            schema.errors({...value, key: number}).isEmpty,
        ],
        [true, false],
      );
    });
  }
  test('semantic readers reject obsolete envelopes independently', () {
    final policy = readContractJson(
      directory,
      'fixtures/policy-entrypoints.json',
    );
    final frame = readContractJson(
      directory,
      'fixtures/allows-same-owner-private.json',
    );
    verifyLinked(frame, policy);
    final accepted = <int>[];
    for (final (index, verify) in [
      () => validatePolicy({...policy, 'version': 4}),
      () => verifyLinked({...frame, 'schema_version': 6}, policy),
      () => invariants({...frame, 'schema_version': 6}),
      () => invariants({
        ...readContractJson(directory, 'fixtures/export-error.json'),
        'schema_version': 6,
      }),
    ].indexed) {
      try {
        verify();
        accepted.add(index);
      } on FormatException {
        continue;
      }
    }
    expect(accepted, isEmpty);
  });
  test('parsed policy admits only closed local examples', () {
    final policy = _cyclePolicy();
    final row = <String, Object?>{
      'from': 'ui/future.dart',
      'to': {'path': 'billing/api/future.dart'},
      'expect': 'allowed',
    };
    expect(validators['policy']!.errors(policy), isEmpty);
    policy['examples'] = <Object?>[];
    expect(validators['policy']!.errors(policy), isEmpty);
    for (final value in <Object?>[
      [row],
      [
        {...row, 'expect': 'denied', 'reason': 'private_target'},
      ],
    ]) {
      policy['examples'] = value;
      expect(validators['policy']!.errors(policy), isEmpty);
    }
    for (final value in <Object?>[
      null,
      {},
      [null],
      [
        {...row, 'extra': true},
      ],
      [
        {...row}..remove('from'),
      ],
      [
        {...row, 'from': 3},
      ],
      [
        {...row, 'to': <String, Object?>{}},
      ],
      [
        {
          ...row,
          'to': {'path': 'billing/a.dart', 'extra': true},
        },
      ],
      [
        {
          ...row,
          'to': {'path': 'billing/a.dart', 'dependency': 'dart:io'},
        },
      ],
      [
        {...row, 'expect': 'unknown'},
      ],
      [
        {...row, 'reason': 'private_target'},
      ],
      [
        {...row, 'expect': 'denied', 'reason': ''},
      ],
      [
        {...row, 'expect': 'denied', 'reason': 3},
      ],
    ]) {
      policy['examples'] = value;
      expect(
        validators['policy']!.errors(policy),
        isNotEmpty,
        reason: '$value',
      );
      policy['examples'] = [row];
      expect(validators['policy']!.errors(policy), isEmpty);
    }
  });
  test('parsed named examples share the exact existing use-key domain', () {
    for (final key in [
      'package:collection',
      'dart:io',
      'package:_Name9',
      'dart:_Name9',
      'io',
      'other:io',
      'package:foo/bar.dart',
      'dart:',
      3,
    ]) {
      final valid = [
        'package:collection',
        'dart:io',
        'package:_Name9',
        'dart:_Name9',
      ].contains(key);
      final policy = _cyclePolicy();
      for (final target in <Map<String, Object?>>[
        {'dependency': key},
        {'dependency': key, 'specifier': 'exact decoded value'},
        {'dependency': key, 'target_file': 'src/entry.dart'},
        {'dependency': key, 'specifier': 'x', 'target_file': 'src/entry.dart'},
      ]) {
        policy['examples'] = [
          {'from': 'lib/a.dart', 'to': target, 'expect': 'allowed'},
        ];
        expect(
          validators['policy']!.errors(policy).isEmpty,
          valid,
          reason: '$target',
        );
      }
      policy.remove('examples');
      for (final rules in [
        {
          'allow': [key],
        },
        {
          'deny': [key],
        },
        {
          'entrypoints': {'$key': <String, Object?>{}},
        },
      ]) {
        policy['external_dependencies'] = {
          'modules': {'a': rules},
        };
        expect(
          validators['policy']!.errors(policy).isEmpty,
          valid,
          reason: '$rules',
        );
      }
      policy.remove('external_dependencies');
      for (final rule in [
        {
          'from': [
            {'path': 'lib/'},
          ],
          'to': [
            {'dependency': key},
          ],
        },
        {
          'from': [
            {'path': 'lib/'},
          ],
          'to': [
            {'path': 'lib/'},
          ],
          'ignore_edges': [
            {
              'from': 'lib/a.dart',
              'to': {'dependency': key, 'uri': 'dart:io'},
            },
          ],
        },
      ]) {
        policy['forbidden_reachability'] = {'ban': rule};
        expect(
          validators['policy']!.errors(policy).isEmpty,
          valid,
          reason: '$rule',
        );
      }
    }
    final policy = _cyclePolicy();
    for (final target in [
      {'dependency': 'dart:io', 'path': 'lib/a.dart'},
      {'dependency': 'dart:io', 'specifier': ''},
      {'dependency': 'dart:io', 'specifier': 3},
      {'dependency': 'dart:io', 'target_file': 3},
      {'dependency': 'dart:io', 'unknown': true},
      {'specifier': 'dart:io'},
    ]) {
      policy['examples'] = [
        {'from': 'lib/a.dart', 'to': target, 'expect': 'allowed'},
      ];
      expect(
        validators['policy']!.errors(policy),
        isNotEmpty,
        reason: '$target',
      );
    }
  });
  test(
    'parsed policy admits closed local reachability with literal old fields',
    () {
      final policy = _cyclePolicy();
      final rule = <String, Object?>{
        'from': [
          {'path': 'a/'},
        ],
        'to': [
          {'path': 'b/file.dart'},
        ],
      };
      rule['ignore_edges'] = [
        {
          'from': 'a/file.dart',
          'to': {'path': 'b/file.dart'},
        },
      ];
      policy['forbidden_reachability'] = {'ban': rule};
      expect(validators['policy']!.errors(policy), isEmpty);
      rule['to'] = [
        {'dependency': 'dart:io'},
        {'dependency': 'package:collection'},
      ];
      rule['ignore_edges'] = [
        {
          'from': 'a/file.dart',
          'to': {'dependency': 'dart:io', 'uri': 'dart:io/io.dart'},
        },
      ];
      expect(validators['policy']!.errors(policy), isEmpty);
      for (final endpoint in <Object?>[
        {'dependency': 'dart:io', 'uri': 'relative.dart'},
        {'dependency': 'dart:io', 'uri': 'dart:bad%Q0'},
        {'dependency': 'dart:io', 'uri': 'dart:has space'},
        {'dependency': 'dart:io', 'uri': 'dart:io', 'path': 'b/file.dart'},
        {'dependency': 'other:io', 'uri': 'dart:io'},
        {'dependency': 'dart:io'},
      ]) {
        rule['ignore_edges'] = [
          {'from': 'a/file.dart', 'to': endpoint},
        ];
        expect(
          validators['policy']!.errors(policy),
          isNotEmpty,
          reason: '$endpoint',
        );
      }
      rule['ignore_edges'] = <Object?>[];
      rule['from'] = [
        {'dependency': 'dart:io'},
      ];
      expect(validators['policy']!.errors(policy), isNotEmpty);

      rule['from'] = [
        {'module': 'a'},
        {'subsystem': 'outer'},
        {'path': 'a/'},
      ];
      rule['except_from'] = [
        {'module': 'b'},
        {'subsystem': 'inner'},
        {'path': 'a/**/dart_*'},
      ];
      rule['to'] = [
        {'subsystem': 'inner'},
        {'module': 'b'},
      ];
      expect(validators['policy']!.errors(policy), isEmpty);
      rule['except_from'] = [
        {'dependency': 'dart:io'},
      ];
      expect(validators['policy']!.errors(policy), isNotEmpty);
      rule.remove('except_from');
      for (final pattern in [
        r'café\**\*.unit',
        '**/a.unit',
        'lib/**/a.unit',
        'lib/**',
        'lib/a*b.unit',
        'a/[ab].unit',
        'a/[id]/*.unit',
      ]) {
        rule['to'] = [
          {'path': pattern},
        ];
        expect(validators['policy']!.errors(policy), isEmpty, reason: pattern);
      }
      for (final pattern in [
        'a/**b',
        'a/b**',
        'a/***',
        'a//*.unit',
        './*.unit',
        'a/../*.unit',
        '/**',
        'a/*/',
        'a/?.unit',
        'a/{b,c}.unit',
        'a/CON.*',
        'a/*.',
        'a/* ',
        'C:/*.unit',
      ]) {
        rule['to'] = [
          {'path': pattern},
        ];
        expect(
          validators['policy']!.errors(policy),
          isNotEmpty,
          reason: pattern,
        );
      }
      rule['to'] = [
        {'module': 'b'},
      ];

      for (final value in <Object?>[
        null,
        <Object?>[],
        {'1bad': rule},
        {
          'ban': {...rule, 'ignore_edges': null},
        },
        {
          'ban': {...rule, 'from': <Object?>[]},
        },
        {
          'ban': {
            ...rule,
            'to': [
              {'module': 3},
            ],
          },
        },
        {
          'ban': {
            ...rule,
            'to': [
              {'path': 'b/a**.dart'},
            ],
          },
        },
      ]) {
        policy['forbidden_reachability'] = value;
        expect(
          validators['policy']!.errors(policy),
          isNotEmpty,
          reason: '$value',
        );
      }
      for (final edge in <Object?>[
        null,
        {'from': 'a/file.dart'},
        {
          'from': 'a/file.dart',
          'to': {'path': 'b/file.dart'},
          'extra': true,
        },
        {
          'from': 'a/*.dart',
          'to': {'path': 'b/file.dart'},
        },
        {
          'from': 'a/file.dart',
          'to': {'dependency': 'dart', 'uri': 'dart:io'},
        },
      ]) {
        policy['forbidden_reachability'] = {
          'ban': {
            ...rule,
            'ignore_edges': [edge],
          },
        };
        expect(
          validators['policy']!.errors(policy),
          isNotEmpty,
          reason: '$edge',
        );
      }
      policy['forbidden_reachability'] = {};
      expect(validators['policy']!.errors(policy), isEmpty);
      for (final field in ['scope', 'exclude']) {
        final old = policy[field];
        policy[field] = ['lib/*.dart'];
        expect(validators['policy']!.errors(policy), isNotEmpty);
        policy[field] = old;
      }
      policy.remove('subsystems');
      expect(validators['policy']!.errors(policy), isNotEmpty);
    },
  );
  test(
    'parsed policy file cycle setting has the strict optional Boolean domain',
    () {
      final policy = _cyclePolicy();
      expect(validators['policy']!.errors(policy), isEmpty);
      for (final value in <Object?>[false, true, null, 'true', 1]) {
        policy['intra_module_file_cycles'] = value;
        expect(
          validators['policy']!.errors(policy),
          value is bool ? isEmpty : isNotEmpty,
          reason: '$value',
        );
      }
      policy.remove('intra_module_file_cycles');
      policy['file_cycles'] = true;
      expect(validators['policy']!.errors(policy), isNotEmpty);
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
  test(
    'JSON v7 requires exact query and export shapes and rejects old versions',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-wire-version-',
      );
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 5\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nsubsystems: []\nnodes: []\n',
      );
      expect(
        jsonObject(
          jsonObject(schemas['policy']!['properties'])['version'],
        )['const'],
        5,
      );
      for (final args in [
        ['validate'],
        ['owner', 'lib/a.dart'],
        ['check'],
        ['validate', '--policy', 'missing.yaml'],
        ['check', '--detail', 'bad'],
        ['export', '--format', 'mermaid', '--policy', 'missing.yaml'],
        ['export', '--format', 'text'],
      ]) {
        final out = StringBuffer(), err = StringBuffer();
        await CLI().run(['--root', root.path, ...args], CliStreams(out, err));
        final exporting = args.first == 'export';
        final frame = jsonObject(
          jsonDecode(exporting ? err.toString() : out.toString()),
        );
        expect(exporting ? out.toString() : err.toString(), '');
        final validator =
            validators[exporting ? 'export-diagnostics' : 'public-result']!;
        expect(frame['schema_version'], 7);
        expect(validator.errors(frame), isEmpty, reason: '$args');
        expect(
          validator.errors({...frame, 'schema_version': 3}),
          isNotEmpty,
          reason: '$args',
        );
      }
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
        for (final version in <Object>[2, 3, 4, '5', 5.5]) {
          value['schema_version'] = version;
          expect(validators[schema]!.errors(value), isNotEmpty, reason: name);
        }
      }
    },
  );
  test('finite file cycles require enabled rule independent facts and exact quoted evidence', () {
    final policy = _cyclePolicy();
    policy['nodes'] = [
      {
        'id': 'files',
        'responsibility': 'One owner',
        'owns': ['lib/'],
        'allows': <String>[],
        'public': <String>[],
      },
    ];
    final edges = jsonObjects(
      jsonDecode(
        jsonEncode(_cycleEdges()).replaceAll('lib/a.dart', 'lib/a → x.dart'),
      ),
    );
    final report = _cycleReport(directory, edges);
    final payload = jsonObject(report['payload']);
    payload['nodes'] = 1;
    final expected = <Map<String, Object?>>[
      {
        'witness': [
          _literalWitness((
            'lib/a → x.dart',
            'lib/c.dart',
            'import',
            2,
            3,
            19,
          ), sameOwner: 'files'),
          _literalWitness((
            'lib/c.dart',
            'lib/b.dart',
            'part',
            4,
            1,
            20,
          ), sameOwner: 'files'),
          _literalWitness((
            'lib/b.dart',
            'lib/a → x.dart',
            'export',
            3,
            1,
            18,
          ), sameOwner: 'files'),
        ],
        'code': 'INTRA_MODULE_FILE_CYCLE',
        'severity': 'error',
        'message': 'Intra-module file cycle: "lib/a → x.dart" → "lib/c.dart" → "lib/b.dart" → "lib/a → x.dart". Edges: "lib/a → x.dart":2:3-2:19; "lib/c.dart":4:1-4:20; "lib/b.dart":3:1-3:18.',
        'path': 'lib/a → x.dart',
        'source_range': _cycleSpan('lib/a → x.dart', 2, 3, 19),
        'project_id': 'web',
        'rule_pointer': '/intra_module_file_cycles',
        'recovery_hints': <String>[],
      },
      {
        'witness': [
          _literalWitness((
            'lib/d.dart',
            'lib/e.dart',
            'import',
            5,
            1,
            21,
          ), sameOwner: 'files'),
          _literalWitness((
            'lib/e.dart',
            'lib/d.dart',
            'export',
            6,
            1,
            22,
          ), sameOwner: 'files'),
        ],
        'code': 'INTRA_MODULE_FILE_CYCLE',
        'severity': 'error',
        'message': 'Intra-module file cycle: "lib/d.dart" → "lib/e.dart" → "lib/d.dart". Edges: "lib/d.dart":5:1-5:21; "lib/e.dart":6:1-6:22.',
        'path': 'lib/d.dart',
        'source_range': _cycleSpan('lib/d.dart', 5, 1, 21),
        'project_id': 'web',
        'rule_pointer': '/intra_module_file_cycles',
        'recovery_hints': <String>[],
      },
    ];
    payload['violations'] = expected;
    policy['intra_module_file_cycles'] = true;
    expect(validators['policy']!.errors(policy), isEmpty);
    expect(validators['public-result']!.errors(report), isEmpty);
    expect(() => invariants(report), returnsNormally);
    expect(
      () => verifyLinked(report, policy, expectedCycleEdges: edges),
      returnsNormally,
    );
    final first = expected.first;
    for (final (key, wrong) in <(String, Object?)>[
      (
        'message',
        'Intra-module file cycle: lib/a → x.dart → lib/c.dart → lib/b.dart → lib/a → x.dart.',
      ),
      (
        'message',
        'Intra-module file cycle: "lib/a → x.dart" → "lib/b.dart" → "lib/c.dart" → "lib/a → x.dart". Edges: "lib/a → x.dart":2:3-2:19; "lib/c.dart":4:1-4:20; "lib/b.dart":3:1-3:18.',
      ),
      (
        'message',
        'Intra-module file cycle: "lib/a → x.dart" → "lib/c.dart" → "lib/b.dart" → "lib/a → x.dart". Edges: "lib/a → x.dart":2:3-2:20; "lib/c.dart":4:1-4:20; "lib/b.dart":3:1-3:18.',
      ),
      ('source_range', _cycleSpan('lib/a → x.dart', 2, 4, 19)),
      ('path', 'lib/b.dart'),
      ('project_id', 'wrong'),
      ('rule_pointer', null),
    ]) {
      final saved = first[key];
      first[key] = wrong;
      expect(
        () => verifyLinked(report, policy, expectedCycleEdges: edges),
        throwsFormatException,
        reason: key,
      );
      first[key] = saved;
    }
    for (final setting in [null, false]) {
      policy.remove('intra_module_file_cycles');
      if (setting != null) policy['intra_module_file_cycles'] = setting;
      expect(
        () => verifyLinked(report, policy, expectedCycleEdges: edges),
        throwsFormatException,
      );
      payload['violations'] = <Object?>[];
      report['status'] = 'ok';
      report['exit_code'] = 0;
      expect(validators['public-result']!.errors(report), isEmpty);
      expect(() => invariants(report), returnsNormally);
      expect(
        () => verifyLinked(report, policy, expectedCycleEdges: edges),
        returnsNormally,
      );
      payload['violations'] = expected;
      report['status'] = 'negative';
      report['exit_code'] = 1;
    }
    policy['intra_module_file_cycles'] = true;
    final supplied = jsonObjects(jsonObject(payload['facts'])['edges']);
    final removed = supplied.removeAt(2);
    payload['violations'] = [expected.last];
    jsonObject(payload['observed'])['edges'] = supplied.length;
    expect(validators['public-result']!.errors(report), isEmpty);
    expect(() => invariants(report), returnsNormally);
    expect(
      () => verifyLinked(report, policy, expectedCycleEdges: edges),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'reason',
          contains('cycle fact inventory'),
        ),
      ),
    );
    supplied.insert(2, removed);
    jsonObject(payload['observed'])['edges'] = supplied.length;
    payload['violations'] = expected;
    for (final edge in supplied) {
      final span = jsonObject(edge['source_range']);
      for (final endpoint in ['start', 'end']) {
        final position = jsonObject(span[endpoint]);
        position['line'] = (position['line'] as num).toDouble();
        position['column'] = (position['column'] as num).toDouble();
      }
    }
    expect(
      () => verifyLinked(report, policy, expectedCycleEdges: supplied),
      returnsNormally,
    );
  });
  test('linked reachability requires inventory even without findings', () {
    final policy = _cyclePolicy()
      ..['forbidden_reachability'] = {
        'ban': {
          'from': [
            {'path': 'lib/a.dart'},
          ],
          'to': [
            {'path': 'lib/b.dart'},
          ],
        },
      };
    final report = readContractJson(directory, 'fixtures/check-empty.json');
    expect(validators['policy']!.errors(policy), isEmpty);
    expect(validators['public-result']!.errors(report), isEmpty);
    expect(() => invariants(report), returnsNormally);
    expect(
      () => verifyLinked(report, policy),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'reason',
          contains('reachability inventory'),
        ),
      ),
    );
  });
  test('linked reachability compares authored facts rules and channels', () {
    final policy = _cyclePolicy()
      ..['forbidden_reachability'] = {
        'ban': {
          'from': [
            {'path': 'lib/a.dart'},
          ],
          'to': [
            {'path': 'lib/c.dart'},
          ],
          'ignore_edges': [
            {
              'from': 'lib/c.dart',
              'to': {'path': 'lib/a.dart'},
            },
          ],
        },
      };
    const context =
        'dart:web:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e';
    final facts = [
      for (final (source, target, line) in [('a', 'b', 1), ('b', 'c', 2)])
        ReachabilityFact(
          {
            'project_id': 'web',
            'context_id': context,
            'source': 'lib/$source.dart',
            'source_range': _cycleSpan('lib/$source.dart', line, 1, 20),
            'kind': 'import',
            'specifier': './$target.dart',
            'type_only': false,
            'resolution': {
              'kind': 'local',
              'path': 'lib/$target.dart',
              'canonical_file_uri': 'file:///repo/lib/$target.dart',
              'via_path': null,
            },
          },
          sourceOwner: source,
          targetOwner: target,
        ),
    ];
    const rule = ReachabilityRule(
      id: 'ban',
      pointer: '/forbidden_reachability/ban',
      sources: {(path: 'lib/a.dart', key: null, uri: null)},
      targets: {(path: 'lib/c.dart', key: null, uri: null)},
      exceptions: [
        ReachabilityException(
          (path: 'lib/c.dart', key: null, uri: null),
          (path: 'lib/a.dart', key: null, uri: null),
          '/forbidden_reachability/ban/ignore_edges/0',
        ),
      ],
    );
    final inventory = ReachabilityInventory(
      facts: facts,
      rules: [rule],
      complete: true,
    );
    final report = _cycleReport(
      directory,
      facts.map((fact) => fact.wire).toList(),
    );
    final payload = jsonObject(report['payload']);
    payload['violations'] = [
      {
        'witness': [
          _literalWitness(('lib/a.dart', 'lib/b.dart', 'import', 1, 1, 20)),
          _literalWitness(('lib/b.dart', 'lib/c.dart', 'import', 2, 1, 20)),
        ],
        'code': 'REACHABILITY_FORBIDDEN',
        'severity': 'error',
        'message':
            'Forbidden reachability rule "ban": "lib/a.dart" → "lib/b.dart" → "lib/c.dart". Edges: "lib/a.dart":1:1-1:20 (project "web", context "$context"); "lib/b.dart":2:1-2:20 (project "web", context "$context").',
        'path': 'lib/a.dart',
        'source_range': _cycleSpan('lib/a.dart', 1, 1, 20),
        'project_id': 'web',
        'rule_pointer': '/forbidden_reachability/ban',
        'recovery_hints': <String>[],
      },
    ];
    payload['warnings'] = [
      {
        'code': 'REACHABILITY_EXCEPTION_UNUSED',
        'severity': 'warning',
        'message': 'Unused reachability exception for rule "ban": "lib/c.dart" → "lib/a.dart".',
        'path': null,
        'source_range': null,
        'project_id': null,
        'rule_pointer': '/forbidden_reachability/ban/ignore_edges/0',
        'recovery_hints': <String>[],
      },
    ];
    expect(validators['policy']!.errors(policy), isEmpty);
    expect(validators['public-result']!.errors(report), isEmpty);
    expect(() => invariants(report), returnsNormally);
    expect(() => verifyReachability(report, inventory), returnsNormally);
    expect(
      () => verifyLinked(report, policy, reachabilityInventory: inventory),
      returnsNormally,
    );
    final omitted = jsonObject(jsonDecode(jsonEncode(report)));
    final omittedPayload = jsonObject(omitted['payload']);
    jsonObjects(jsonObject(omittedPayload['facts'])['edges']).removeLast();
    jsonObject(omittedPayload['observed'])['edges'] = 1;
    omittedPayload['violations'] = <Object?>[];
    omitted['status'] = 'ok';
    omitted['exit_code'] = 0;
    expect(validators['public-result']!.errors(omitted), isEmpty);
    expect(() => invariants(omitted), returnsNormally);
    expect(
      () => verifyLinked(omitted, policy, reachabilityInventory: inventory),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'reason',
          contains('independently authored facts'),
        ),
      ),
    );
    for (final original in ['violations', 'warnings']) {
      for (final channel in [
        'violations',
        'warnings',
        'unknowns',
        'tool_errors',
        'diagnostics',
      ]) {
        if (original == channel) continue;
        final corrupt = jsonObject(jsonDecode(jsonEncode(report)));
        final corruptPayload = jsonObject(corrupt['payload']);
        final row = jsonObjects(corruptPayload[original]).single;
        (channel == 'diagnostics' ? corrupt : corruptPayload)[channel] = [
          ...jsonObjects(
            (channel == 'diagnostics' ? corrupt : corruptPayload)[channel],
          ),
          row,
        ];
        expect(
          () => verifyLinked(corrupt, policy, reachabilityInventory: inventory),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'reason',
              contains('wrong channel'),
            ),
          ),
          reason: '$original retained with extra $channel',
        );
      }
    }
    for (final rules in [
      <ReachabilityRule>[],
      [rule, rule],
      [
        const ReachabilityRule(
          id: 'other',
          pointer: '/forbidden_reachability/ban',
          sources: {},
          targets: {},
        ),
      ],
      [
        const ReachabilityRule(
          id: 'ban',
          pointer: '/forbidden_reachability/0',
          sources: {},
          targets: {},
        ),
      ],
    ]) {
      expect(
        () => verifyLinked(
          report,
          policy,
          reachabilityInventory: ReachabilityInventory(
            facts: facts,
            rules: rules,
            complete: true,
          ),
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'reason',
            contains('authored rule'),
          ),
        ),
      );
    }
    jsonObjects(policy['nodes']).removeWhere((node) => node['id'] == 'b');
    for (final node in jsonObjects(policy['nodes'])) {
      (node['allows'] as List<Object?>).remove('b');
    }
    expect(validators['policy']!.errors(policy), isEmpty);
    expect(() => verifyReachability(report, inventory), returnsNormally);
    expect(
      () => verifyLinked(report, policy, reachabilityInventory: inventory),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'reason',
          'linked fixture requires owned sources',
        ),
      ),
    );
  });
  test(
    'linked inactive reachability rejects unauthorized rows in every channel',
    () {
      final policy = _cyclePolicy();
      for (final setting in [null, <String, Object?>{}]) {
        policy.remove('forbidden_reachability');
        if (setting != null) policy['forbidden_reachability'] = setting;
        final clean = readContractJson(directory, 'fixtures/check-empty.json');
        expect(() => verifyLinked(clean, policy), returnsNormally);
        for (final code in [
          'REACHABILITY_FORBIDDEN',
          'REACHABILITY_EXCEPTION_UNUSED',
        ]) {
          for (final channel in [
            'violations',
            'warnings',
            'unknowns',
            'tool_errors',
            'diagnostics',
          ]) {
            final report = jsonObject(jsonDecode(jsonEncode(clean)));
            final payload = jsonObject(report['payload']);
            final incomplete =
                channel == 'unknowns' || channel == 'tool_errors';
            final violation = channel == 'violations';
            report['status'] = incomplete
                ? 'incomplete'
                : violation
                ? 'negative'
                : 'ok';
            report['exit_code'] = incomplete
                ? 2
                : violation
                ? 1
                : 0;
            payload['analysis_complete'] = !incomplete;
            (channel == 'diagnostics' ? report : payload)[channel] = [
              {
                'message': 'Fabricated diagnostic.',
                'rule_pointer': null,
                'source_range': null,
                'project_id': null,
                'path': null,
                'recovery_hints': <Object?>[],
                'code': code,
                'severity': incomplete || violation ? 'error' : 'warning',
              },
            ];
            expect(validators['public-result']!.errors(report), isEmpty);
            expect(() => invariants(report), returnsNormally);
            expect(
              () => verifyLinked(report, policy),
              throwsA(
                isA<FormatException>().having(
                  (error) => error.message,
                  'reason',
                  contains('unauthorized reachability'),
                ),
              ),
              reason: '$code in $channel with setting $setting',
            );
          }
        }
      }
    },
  );
  test('linked check rejects code cycle diagnostics outside violations', () {
    final policy = _cyclePolicy()
      ..['nodes'] = <Object?>[]
      ..['scope'] = <Object?>[]
      ..['intra_module_file_cycles'] = false;
    for (final code in ['MODULE_DEPENDENCY_CYCLE', 'INTRA_MODULE_FILE_CYCLE']) {
      for (final channel in [
        'warnings',
        'unknowns',
        'tool_errors',
        'diagnostics',
      ]) {
        final report = readContractJson(directory, 'fixtures/check-empty.json');
        final payload = jsonObject(report['payload']);
        final incomplete = channel == 'unknowns' || channel == 'tool_errors';
        if (incomplete) {
          report['status'] = 'incomplete';
          report['exit_code'] = 2;
          payload['analysis_complete'] = false;
        }
        final misplaced = {
          'rule_pointer': null,
          'source_range': null,
          'project_id': null,
          'path': null,
          'recovery_hints': <Object?>[],
          'code': code,
          'severity': incomplete ? 'error' : 'warning',
          'message': 'Fabricated code cycle.',
        };
        (channel == 'diagnostics' ? report : payload)[channel] = [misplaced];
        final reason = '$code in $channel';
        expect(
          validators['public-result']!.errors(report),
          isEmpty,
          reason: reason,
        );
        expect(() => invariants(report), returnsNormally, reason: reason);
        expect(
          () => verifyLinked(report, policy, expectedCycleEdges: const []),
          throwsFormatException,
          reason: reason,
        );
        expect(
          () => verifyLinked(report, policy),
          throwsFormatException,
          reason: '$reason without an explicit inventory',
        );
      }
    }
  });
  test(
    'finite module cycles require exact independent witnesses and anchors',
    () {
      final policy = _cyclePolicy();
      final edges = _cycleEdges();
      final correct = _cycleReport(directory, edges);
      void admitted(Map<String, Object?> value) {
        expect(validators['public-result']!.errors(value), isEmpty);
        expect(() => invariants(value), returnsNormally);
      }

      admitted(correct);
      expect(validators['policy']!.errors(policy), isEmpty);
      expect(
        () => verifyLinked(correct, policy, expectedCycleEdges: edges),
        returnsNormally,
      );
      // JSON v7 integer-valued decimals retain the same independently authored
      // witness, including numeric representative ranking over parallel facts.
      for (final keepParallel in [true, false]) {
        final decimals = jsonObjects(jsonDecode(jsonEncode(_cycleEdges())));
        if (!keepParallel) decimals.removeAt(0);
        for (final edge in decimals) {
          final range = jsonObject(edge['source_range']);
          for (final endpoint in ['start', 'end']) {
            final position = jsonObject(range[endpoint]);
            position['line'] = (position['line'] as num).toDouble();
            position['column'] = (position['column'] as num).toDouble();
          }
        }
        final value = _cycleReport(directory, decimals);
        admitted(value);
        expect(
          () => verifyLinked(value, policy, expectedCycleEdges: decimals),
          returnsNormally,
          reason: 'integral decimals with parallel facts: $keepParallel',
        );
      }
      // The historical scope still rejects extra cycle findings without facts.
      expect(() => verifyLinked(correct, policy), throwsFormatException);
      final first = jsonObjects(jsonObject(correct['payload'])['violations'])
          .first;
      for (final (field, wrong) in <(String, Object?)>[
        (
          'message',
          'Module dependency cycle: a → c → b. Edges: "lib/a.dart":2:3-2:19; "lib/c.dart":4:1-4:20; "lib/b.dart":3:1-3:18.',
        ),
        (
          'message',
          'Module dependency cycle: a → c → b → a. Edges: "lib/a.dart":2:3-2:19; "lib/b.dart":3:1-3:18.',
        ),
        (
          'message',
          'Module dependency cycle: a → b → c → a. Edges: "lib/a.dart":2:3-2:19; "lib/c.dart":4:1-4:20; "lib/b.dart":3:1-3:18.',
        ),
        (
          'message',
          'Module dependency cycle: a → c → b → a. Edges: "lib/a.dart":10:3-10:19; "lib/c.dart":4:1-4:20; "lib/b.dart":3:1-3:18.',
        ),
        ('message', (first['message'] as String).replaceFirst('2:19', '2:18')),
        ('path', 'lib/b.dart'),
        ('project_id', 'other'),
        ('rule_pointer', '/nodes/0/allows'),
        ('severity', 'warning'),
        ('source_range', _cycleSpan('lib/a.dart', 2, 4, 19)),
      ]) {
        final value = jsonObject(jsonDecode(jsonEncode(correct)));
        jsonObjects(jsonObject(value['payload'])['violations']).first[field] =
            wrong;
        if (field != 'severity') admitted(value);
        expect(
          () => verifyLinked(value, policy, expectedCycleEdges: edges),
          throwsFormatException,
          reason: '$field: $wrong',
        );
      }
      for (final duplicate in [false, true]) {
        final value = jsonObject(jsonDecode(jsonEncode(correct)));
        final findings =
            jsonObject(value['payload'])['violations'] as List<Object?>;
        if (duplicate) {
          findings.add(jsonDecode(jsonEncode(first)));
        } else {
          findings.removeAt(0);
        }
        admitted(value);
        expect(
          () => verifyLinked(value, policy, expectedCycleEdges: edges),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'finite cycle inventory rejects coherent edge and finding omissions',
    () {
      final policy = _cyclePolicy();
      final edges = _cycleEdges();
      for (final change in [
        'parallel',
        'closing-and-finding',
        'fabricated',
        'coordinate',
        'duplicate',
      ]) {
        final value = _cycleReport(directory, edges);
        final payload = jsonObject(value['payload']);
        final reported = jsonObject(payload['facts'])['edges'] as List<Object?>;
        switch (change) {
          case 'parallel':
            reported.removeAt(0);
          case 'closing-and-finding':
            reported.removeAt(3);
            (payload['violations'] as List<Object?>).removeAt(0);
          case 'fabricated':
            jsonObject(reported.first)['specifier'] = './fabricated.dart';
          case 'coordinate':
            jsonObject(
              jsonObject(jsonObject(reported.first)['source_range'])['end'],
            )['column'] = 18;
          case 'duplicate':
            reported.add(jsonDecode(jsonEncode(reported.first)));
        }
        jsonObject(payload['observed'])['edges'] = reported.length;
        // A duplicate fact has its own uniqueness gate; every other corruption
        // remains a valid standalone JSON v7 report and reaches linked comparison.
        expect(validators['public-result']!.errors(value), isEmpty);
        if (change != 'duplicate') {
          expect(() => invariants(value), returnsNormally);
        }
        expect(
          () => verifyLinked(value, policy, expectedCycleEdges: edges),
          throwsA(
            isA<FormatException>().having(
              (error) => error.message,
              'inventory guard',
              contains('cycle fact inventory'),
            ),
          ),
          reason: change,
        );
      }
      final reordered = _cycleReport(directory, edges.reversed.toList());
      expect(
        () => verifyLinked(reordered, policy, expectedCycleEdges: edges),
        returnsNormally,
      );
    },
  );
  test('JSON v7 linked allows provenance follows original policy order', () {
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
      value['schema_version'] = 7;
      payload['rule_pointer'] = pointer;
      expect(validators['public-result']!.errors(value), isEmpty);
      expect(() => verifyLinked(value, policy), returnsNormally);
      value['schema_version'] = 7.0;
      expect(validators['public-result']!.errors(value), isEmpty);
      expect(() => verifyLinked(value, policy), returnsNormally);
      payload['rule_pointer'] = '/nodes/1/allows';
      expect(() => verifyLinked(value, policy), throwsFormatException);
    }
  });
  test('linked node details follow the selected policy forest', () {
    for (final hierarchical in [false, true]) {
      final policy = jsonObject(
        jsonDecode(
          File('${directory.path}/fixtures/policy-entrypoints.json')
              .readAsStringSync(),
        ),
      );

      if (hierarchical) {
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
          'parent_id': hierarchical ? 'inner' : null,
          'ancestor_ids': hierarchical ? ['outer', 'inner'] : <String>[],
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
        _expectFixture(row, readFixture(directory, row), validators, policy);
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
        'root layers',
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
          case 'root layers':
            payload['root_layers'] = null;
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
        'root layers',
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
  final indexed = _physicalFixtureNames(rows);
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

Set<String> _physicalFixtureNames(Map<String, Map<String, Object?>> rows) {
  final indexed = <String>{};
  for (final entry in rows.entries) {
    final row = entry.value;
    if (row['base'] case final String base) {
      expect(row['valid'], isFalse);
      expect(rows[base]?['valid'], isTrue, reason: base);
      expect(rows[base]?['schema'], row['schema'], reason: base);
    } else {
      indexed.add(entry.key);
    }
  }
  return indexed;
}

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
  final policy = readContractJson(directory, file);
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
  return (fixtureParent(fixture, keys), keys.last);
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
  'version': 5,
  'subsystems': <Object?>[],
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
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
      readContractJson(directory, 'fixtures/owner-owned.json');

  test('a structural rejection cannot satisfy a later linked rejection', () {
    const file = 'fixtures/invalid-linked-allows-pointer.json';
    final rows = _requireFixtureCoverage(directory, index);
    final row = rows[file] ?? fail('stage control requires a linked fixture');
    final policy = _qualifiedPolicy(row, rows, directory, validators);
    final result = readContractJson(directory, file);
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

Map<String, Object?> _cyclePolicy() => {
  'version': 5,
  'subsystems': <Object?>[],
  'projects': [
    {
      'id': 'app',
      'adapter': 'dart',
      'package_roots': ['./'],
    },
  ],
  'scope': ['lib/'],
  'exclude': <Object?>[],
  'nodes': [
    for (final id in ['a', 'b', 'c', 'd', 'e', 'f', 'g'])
      {
        'id': id,
        'responsibility': 'Finite module $id',
        'owns': ['lib/$id.dart'],
        'public': ['lib/$id.dart'],
        'allows': [
          'a',
          'b',
          'c',
          'd',
          'e',
          'f',
          'g',
        ].where((x) => x != id).toList(),
      },
  ],
};

Map<String, Object?> _cycleSpan(String source, int line, int column, int end) =>
    {
      'path': source,
      'start': {'line': line, 'column': column},
      'end': {'line': line, 'column': end},
    };

// Keep the independently authored edge table visible as one finite inventory.
// ignore: halstead-volume
List<Map<String, Object?>> _cycleEdges() {
  const context =
      'dart:web:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e';
  return [
    for (final (source, target, kind, line, column, end) in [
      ('a', 'c', 'import', 10, 3, 19),
      ('a', 'c', 'import', 2, 3, 19),
      ('b', 'a', 'export', 3, 1, 18),
      ('c', 'b', 'part', 4, 1, 20),
      ('d', 'e', 'import', 5, 1, 21),
      ('e', 'd', 'export', 6, 1, 22),
      ('f', 'g', 'import', 7, 1, 23),
      ('g', 'f', 'part_of', 8, 1, 24),
      ('g', 'g', 'import', 9, 1, 25),
    ])
      {
        'project_id': 'web',
        'context_id': context,
        'source': 'lib/$source.dart',
        'source_range': _cycleSpan('lib/$source.dart', line, column, end),
        'kind': kind,
        'specifier': './$target.dart',
        'type_only': source == 'a',
        'resolution': {
          'kind': 'local',
          'path': 'lib/$target.dart',
          'canonical_file_uri': 'file:///repo/lib/$target.dart',
          'via_path': null,
        },
      },
  ];
}

// Keep the literal expected messages beside the complete authored JSON v7 frame.
// Generating expected messages would remove their independent proof value.
// ignore: source-lines-of-code, halstead-volume
Map<String, Object?> _cycleReport(
  Directory directory,
  List<Map<String, Object?>> edges,
) {
  final result = readContractJson(
    directory,
    'fixtures/check-complete-fact.json',
  );
  result['status'] = 'negative';
  result['exit_code'] = 1;
  final payload = jsonObject(result['payload']);
  payload['scope'] = ['lib/'];
  payload['nodes'] = 7;
  payload['facts'] = {'edges': jsonDecode(jsonEncode(edges))};
  final coverage = jsonObject(payload['coverage']);
  final template = jsonObjects(coverage['files']).single;
  final sources = edges.map((edge) => edge['source'] as String).toSet().toList()
    ..sort();
  coverage['files'] = [
    for (final source in sources) {...template, 'path': source},
  ];
  final project = jsonObjects(coverage['projects']).single;
  project['files'] = sources.length;
  project['analyzed_files'] = sources.length;
  payload['observed'] = {
    'files': sources.length,
    'analyzed_files': sources.length,
    'edges': edges.length,
  };
  payload['violations'] = [
    {
      'witness': [
        _literalWitness(('lib/a.dart', 'lib/c.dart', 'import', 2, 3, 19)),
        _literalWitness(('lib/c.dart', 'lib/b.dart', 'part', 4, 1, 20)),
        _literalWitness(('lib/b.dart', 'lib/a.dart', 'export', 3, 1, 18)),
      ],
      'code': 'MODULE_DEPENDENCY_CYCLE',
      'severity': 'error',
      'message': 'Module dependency cycle: a → c → b → a. Edges: "lib/a.dart":2:3-2:19; "lib/c.dart":4:1-4:20; "lib/b.dart":3:1-3:18.',
      'path': 'lib/a.dart',
      'source_range': _cycleSpan('lib/a.dart', 2, 3, 19),
      'project_id': 'web',
      'rule_pointer': null,
      'recovery_hints': <String>[],
    },
    {
      'witness': [
        _literalWitness(('lib/d.dart', 'lib/e.dart', 'import', 5, 1, 21)),
        _literalWitness(('lib/e.dart', 'lib/d.dart', 'export', 6, 1, 22)),
      ],
      'code': 'MODULE_DEPENDENCY_CYCLE',
      'severity': 'error',
      'message': 'Module dependency cycle: d → e → d. Edges: "lib/d.dart":5:1-5:21; "lib/e.dart":6:1-6:22.',
      'path': 'lib/d.dart',
      'source_range': _cycleSpan('lib/d.dart', 5, 1, 21),
      'project_id': 'web',
      'rule_pointer': null,
      'recovery_hints': <String>[],
    },
  ];
  return result;
}

Map<String, Object?> _literalWitness(
  (String, String, String, int, int, int) edge, {
  String? sameOwner,
}) {
  final (source, target, kind, line, column, end) = edge;
  return {
    'dependency': {
      'source': source,
      'target': target,
      'source_module_id': sameOwner ?? source.split('/').last.split('.').first,
      'target_module_id': sameOwner ?? target.split('/').last.split('.').first,
      'kind': kind,
      'branch': kind == 'part' ? null : 0,
    },
    'project_id': 'web',
    'context_id': 'dart:web:86599d4922183a854d817fda3ff6e3cc01e14b2449d41582d64018ac0f22318e',
    'source_range': _cycleSpan(source, line, column, end),
  };
}

// This contract matrix reuses the frozen frames and the same readers
// for positive and isolated malformed controls without shared mutable fixtures.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void _versionedFixtures() {
  final directory = Directory('contracts/json');
  Map<String, Object?> read(String name) =>
      readContractJson(directory, '$name.json');
  final fixtures = read('fixtures-v7');
  final policy = ContractSchema(read('policy.schema'));
  final result = ContractSchema(read('public-result.schema'));
  final export = ContractSchema(read('export-diagnostics.schema'));
  for (final kind in ['import', 'require', 'dynamic_import', 'import_type']) {
    for (final cycle in [false, true]) {
      test('versioned $kind needs a graph witness cycle=$cycle', () {
        final (frame, edges) = _graphFixture(directory, kind, cycle);
        void verify() => _verifyGraph(cycle, frame, edges, read('fixtures-v7'));
        expect(result.errors(frame), isEmpty);
        invariants(frame);
        verify();
        frame.addAll({'status': 'ok', 'exit_code': 0});
        jsonObject(frame['payload'])['violations'] = <Object?>[];
        expect(result.errors(frame), isEmpty);
        expect(verify, throwsFormatException);
      });
    }
  }
  test('versioned config accepts internal line separators', () {
    final value = jsonObject(fixtures['policy']);
    final project = jsonObjects(value['projects']).single;
    for (final path in ['a\u2028b.json', 'a\u2029b.json']) {
      expect(
        policy.errors({
          ...value,
          'projects': [
            {...project, 'tsconfig': path},
          ],
        }),
        isEmpty,
      );
    }
  });
  test('versioned TypeScript package binding is a known project', () {
    final value = {
      ...jsonObject(fixtures['policy']),
      'external_dependencies': {
        'packages': [
          {'project': 'web', 'root': './'},
        ],
      },
    };
    expect(policy.errors(value), isEmpty);
    validatePolicy(value);
  });
  test('versioned projects and use kind require the selected dialect', () {
    final value = jsonObject(fixtures['policy']);
    final project = jsonObjects(value['projects']).single;
    final rule = jsonObject(
      jsonObject(value['forbidden_dependencies'])['types'],
    );
    expect(policy.errors(value), isEmpty);
    for (final invalid in [
      {...project}..remove('tsconfig'),
      {...project, 'adapter': 'dart'},
      {...project, 'adapter': 'other'},
      {...project, 'package_roots': <String>[]},
    ]) {
      expect(
        policy.errors({
          ...value,
          'projects': [invalid],
        }),
        isNotEmpty,
      );
    }
    expect(
      policy.errors({
        ...value,
        'forbidden_dependencies': {
          'types': {...rule, 'type_only': 1},
        },
      }),
      isNotEmpty,
    );
  });
  for (final mode in ['paths', 'dependency']) {
    test('versioned $mode uncertainty links to both possible kinds', () {
      final value = read('fixtures/allows-paths-denied');
      final payload = jsonObject(value['payload'])
        ..addAll({
          'mode': mode,
          'policy_decision': 'undetermined',
          'reason': 'use_kind_unknown',
          'rule_pointer': null,
          'priority_unknown': false,
          if (mode == 'dependency') 'to': {'dependency': 'npm:@org/1-lib.js'},
        });
      verifyLinked(value, jsonObject(fixtures['policy']));
      expect(result.errors(value), isEmpty);
      final mixed = read('fixtures-v7');
      final mixedPolicy = jsonObject(mixed['policy']);
      jsonObjects(mixedPolicy['projects']).add({
        'id': 'other',
        'adapter': 'dart',
        'package_roots': ['./'],
      });
      jsonObject(payload['from'])['path'] = 'src/app/.dart';
      verifyLinked(value, mixedPolicy);
      payload['priority_unknown'] = true;
      expect(result.errors(value), isNotEmpty);
      payload.addAll({'policy_decision': 'denied', 'reason': 'not_allowed'});
      expect(result.errors(value), isEmpty);
      final denied = jsonObject(read('fixtures-v7')['policy']);
      if (mode == 'paths') {
        jsonObjects(denied['nodes']).last['public'] = <String>[];
      } else {
        denied['external_dependencies'] = {
          'modules': {
            'app': {
              'deny': ['npm:@org/1-lib.js'],
            },
          },
        };
      }
      verifyLinked(value, denied);
      payload['priority_unknown'] = false;
      expect(() => verifyLinked(value, denied), throwsFormatException);
      final rules = jsonObject(denied['forbidden_dependencies']);
      rules['runtime'] = {...jsonObject(rules['types']), 'type_only': false};
      verifyLinked(value, denied);
      payload['rule_pointer'] = '/forbidden_dependencies/runtime';
      expect(() => verifyLinked(value, denied), throwsFormatException);
      payload['rule_pointer'] = null;
      payload.remove('priority_unknown');
      expect(result.errors(value), isNotEmpty);
    });
  }
  test(
    'versioned plural coverage retains context identities and edge spans',
    () {
      final value = read('fixtures/check-complete-fact');
      final payload = jsonObject(value['payload']);
      final coverage = jsonObject(payload['coverage']);
      jsonObjects(coverage['projects']).single
          .addAll({'adapter': 'typescript', 'contexts': fixtures['contexts']});
      final file = jsonObjects(coverage['files']).single
        ..addAll({
          'context_id': null,
          'candidates': [
            for (final id in ['a', 'b'])
              {'project_id': 'web', 'context_id': id},
          ],
        });
      final edge = jsonObjects(jsonObject(payload['facts'])['edges']).single
        ..['context_id'] = 'b';
      expect(result.errors(value), isEmpty);
      invariants(value);
      verifyReachability(
        value,
        ReachabilityInventory(
          facts: [ReachabilityFact(edge)],
          rules: const [],
          complete: true,
        ),
      );
      file['context_id'] = 'a';
      expect(result.errors(value), isNotEmpty);
      file['context_id'] = null;
      file['candidates'] = jsonObjects(file['candidates']).reversed.toList();
      expect(() => invariants(value), throwsFormatException);
      file['candidates'] = jsonObjects(file['candidates']).reversed.toList();
      final span = jsonObject(edge['source_range']);
      span['end'] = span['start'];
      expect(() => invariants(value), throwsFormatException);
    },
  );
  test('versioned diagnostic and witness retain a null TypeScript branch', () {
    final frame = read('fixtures/check-violations');
    final payload = jsonObject(frame['payload']);
    final violation = jsonObjects(payload['violations']).single;
    final dependency = <String, Object?>{
      'source': 'src/a.ts',
      'target': 'src/b.ts',
      'source_module_id': 'app',
      'target_module_id': 'web',
      'kind': 'import',
      'branch': null,
    };
    violation['dependency'] = dependency;
    violation['witness'] = [
      {
        'dependency': dependency,
        'project_id': 'app',
        'context_id': 'a',
        'source_range': _cycleSpan('src/a.ts', 1, 1, 5),
      },
    ];
    jsonObjects(jsonObject(payload['coverage'])['projects']).single['adapter'] =
        'typescript';
    expect(result.errors(frame), isEmpty);
  });
  test('versioned component failure identifies the affected project', () {
    final frame = read('fixtures/check-tool-error');
    final payload = jsonObject(frame['payload']);
    jsonObjects(jsonObject(payload['coverage'])['projects']).single['adapter'] =
        'typescript';
    jsonObjects(payload['tool_errors']).single.addAll({
      'project_id': 'app',
      'code': 'TYPESCRIPT_COMPONENT_UNAVAILABLE',
      'recovery_hints': ['Run archway setup typescript.'],
    });
    expect(result.errors(frame), isEmpty);
    invariants(frame);
  });
  test('versioned setup and example errors use the admitted envelope', () {
    final value = read('fixtures/validate-ok')
      ..addAll({
        'command': 'setup',
        'policy_hash': null,
        'policy_path': null,
        'payload': fixtures['setup'],
      });
    expect(result.errors(value), isEmpty);
    final failure = read('fixtures/validate-invalid-policy');
    jsonObjects(failure['diagnostics']).single.addAll({
      'code': 'POLICY_EXAMPLE_UNEVALUABLE',
      'rule_pointer': '/examples/0',
    });
    expect(result.errors(failure), isEmpty);
    failure.addAll({
      'command': 'setup',
      'status': 'error',
      'policy_hash': null,
      'policy_path': null,
    });
    expect(result.errors(failure), isEmpty);
    expect(
      result.errors({...failure, 'status': 'usage_error', 'exit_code': 64}),
      isNotEmpty,
    );
    final known = read('fixtures/check-complete-fact');
    expect(
      result.errors({...value, 'tool_versions': known['tool_versions']}),
      isNotEmpty,
    );
    failure['status'] = 'invalid_policy';
    expect(result.errors(failure), isNotEmpty);
  });
  for (final row
      in (fixtures['exports'] as List<Object?>).cast<List<Object?>>()) {
    test(
      'versioned actual export ${row.first} needs diagnostics and exact exit',
      () {
        final frame = read('fixtures/export-error')
          ..addAll({'status': row.first, 'exit_code': row.last});
        expect(export.errors(frame), isEmpty);
        expect(
          export.errors({...frame, 'diagnostics': <Object?>[]}),
          isNotEmpty,
        );
        expect(export.errors({...frame, 'exit_code': 0}), isNotEmpty);
      },
    );
  }
}

// Use one two-file graph with independently authored witnesses so the same
// omission tests both finite readers and each eligible TypeScript relation.
// ignore: source-lines-of-code, halstead-volume
(Map<String, Object?>, List<Map<String, Object?>>) _graphFixture(
  Directory directory,
  String kind,
  bool cycle,
) {
  final fixtures = readContractJson(directory, 'fixtures-v7.json');
  const a = 'src/app/a.ts', b = 'src/app/b.ts';
  final edges = [
    for (final (source, target) in [(a, b), (b, a)])
      {
        'project_id': 'web',
        'context_id': 'a',
        'source': source,
        'kind': kind,
        'source_range': _cycleSpan(source, 1, 1, 6),
        'specifier': './${target.split('/').last}',
        'type_only': kind == 'import_type',
        'resolution': {
          'kind': 'local',
          'path': target,
          'canonical_file_uri': 'file:///repo/$target',
          'via_path': null,
        },
      },
  ];
  final frame = _cycleReport(directory, edges);
  final payload = jsonObject(frame['payload']);
  final coverage = jsonObject(payload['coverage']);
  jsonObjects(coverage['projects']).single
      .addAll({'adapter': 'typescript', 'contexts': fixtures['contexts']});
  for (final file in jsonObjects(coverage['files'])) {
    file['context_id'] = 'a';
    file['candidates'] = [
      {'project_id': 'web', 'context_id': 'a'},
    ];
  }
  payload['violations'] = [
    {
      'code': cycle ? 'INTRA_MODULE_FILE_CYCLE' : 'REACHABILITY_FORBIDDEN',
      'severity': 'error',
      'path': a,
      'project_id': 'web',
      'source_range': _cycleSpan(a, 1, 1, 6),
      'message': cycle
          ? 'Intra-module file cycle: "$a" → "$b" → "$a". Edges: "$a":1:1-1:6; "$b":1:1-1:6.'
          : 'Forbidden reachability rule "ban": "$a" → "$b". Edges: "$a":1:1-1:6 (project "web", context "a").',
      'rule_pointer': cycle
          ? '/intra_module_file_cycles'
          : '/forbidden_reachability/ban',
      'recovery_hints': <String>[],
      'witness': [
        for (final (source, target) in [(a, b), if (cycle) (b, a)])
          {
            'project_id': 'web',
            'context_id': 'a',
            'source_range': _cycleSpan(source, 1, 1, 6),
            'dependency': {
              'source': source,
              'target': target,
              'source_module_id': 'app',
              'target_module_id': 'app',
              'kind': kind,
              'branch': null,
            },
          },
      ],
    },
  ];
  return (frame, edges);
}

void _verifyGraph(
  bool cycle,
  Map<String, Object?> frame,
  List<Map<String, Object?>> edges,
  Map<String, Object?> fixtures,
) {
  final policy = jsonObject(fixtures['policy'])
    ..['intra_module_file_cycles'] = true;

  if (cycle) {
    verifyLinked(frame, policy, expectedCycleEdges: edges);
  } else {
    verifyReachability(
      frame,
      ReachabilityInventory(
        facts: [
          for (final edge in edges)
            ReachabilityFact(
              edge,
              branch: null,
              sourceOwner: 'app',
              targetOwner: 'app',
            ),
        ],
        rules: const [
          ReachabilityRule(
            id: 'ban',
            pointer: '/forbidden_reachability/ban',
            sources: {(path: 'src/app/a.ts', key: null, uri: null)},
            targets: {(path: 'src/app/b.ts', key: null, uri: null)},
          ),
        ],
        complete: true,
      ),
    );
  }
}
