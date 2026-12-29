// The finalized Report-to-CLI rendering seam needs direct outcome/report imports
// beside existing command, schema and prepared-fixture seams; no barrel hides them.
// Linked CLI evidence additionally parses YAML for the independent finite oracle.
// ignore_for_file: number-of-imports, number-of-external-imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/cli/cli_output.dart'
    show CliIdentity, CliOutcome, CliRenderer;
import 'package:archway/src/core/assessment/report.dart' show Report;
import 'package:test/test.dart';
import 'package:crypto/crypto.dart';

import '../tool/validation/json_schema.dart';
import '../contracts/json/entrypoint_oracle.dart' show verifyLinked;
import '../contracts/json/validate_contract.dart' show invariants;

import 'package:yaml/yaml.dart';

import 'support/json_values.dart';
import 'support/dart_fixture.dart';
import 'support/dart_package_fixtures.dart'
    show hostedFixture, readLockedPackage;

// Each disposable fixture owns its root, buffers and teardown. Direct CLI
// assertions cover public envelopes, streams and write effects, including usage
// refusal and partial init outcomes at the same command boundary. The matched
// diagnostic-channel loops remain within their disposable CLI fixture.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index, maximum-nesting-level
void main() {
  _failureVersions();
  test(
    'TypeScript init creates an immediately valid policy and skill',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-init-');
      addTearDown(() => root.delete(recursive: true));
      for (final args in [
        ['init', '--template', 'typescript'],
        ['validate'],
      ]) {
        final out = StringBuffer(), err = StringBuffer();
        final exit = await CLI().run([
          '--root',
          root.path,
          ...args,
        ], CliStreams(out, err));
        expect(exit, 0, reason: out.toString());
        expect(err.toString(), isEmpty);
        final result = jsonObject(jsonDecode(out.toString()));
        expect(result['schema_version'], 7);
        if (args.first == 'init') {
          expect(jsonObject(result['payload'])['created_paths'], [
            'architecture.yaml',
            '.agents/skills/archway/SKILL.md',
          ]);
        }
      }
      final skill = File('${root.path}/.agents/skills/archway/SKILL.md');
      expect(
        await skill.readAsString(),
        contains('setup typescript [--offline FILE]'),
      );
    },
  );

  test(
    'TypeScript setup reports missing offline archive without publication',
    () async {
      final home = await Directory.systemTemp.createTemp('archway-setup-');
      addTearDown(() => home.delete(recursive: true));
      final process = await Process.run(
        Platform.resolvedExecutable,
        [
          'bin/archway.dart',
          'setup',
          'typescript',
          '--offline',
          '${home.path}/missing.bin',
        ],
        environment: {'HOME': home.path, 'LOCALAPPDATA': home.path},
      );
      expect(process.exitCode, 2, reason: process.stdout.toString());
      expect(process.stderr, isEmpty);
      final result = jsonObject(jsonDecode(process.stdout as String));
      expect(result['schema_version'], 7);
      expect(result['command'], 'setup');
      expect(result['status'], 'error');
      expect(jsonObject(result['tool_versions'])['projects'], isEmpty);
      expect(result['payload'], isNull);
      expect(jsonObjects(result['diagnostics']).single['code'], 'SETUP_FAILED');
      expect(await Directory('${home.path}/.archway').exists(), isFalse);
    },
  );

  for (final full in [false, true]) {
    for (final denied in [false, true]) {
      test(
        'callback recheck preserves ${full ? 'full' : 'compact'} CLI completion denied=$denied',
        () async {
          final root = await dartFixture(main: denied ? null : '');
          final out = StringBuffer(), err = StringBuffer();
          late Future<bool> rechecking;
          var calls = 0;
          final exit =
              await CLI(
                onCheckedInputs: (recheck) {
                  calls++;
                  expect(out.toString(), isEmpty);
                  File('${root.path}/lib/app/main.dart')
                      .writeAsStringSync('const changed = true;\n');
                  rechecking = recheck();
                },
              ).run([
                '--root',
                root.path,
                'check',
                if (full) ...['--detail', 'full'],
              ], CliStreams(out, err));
          final published = out.toString();
          expect(await rechecking, false);
          expect(calls, 1);
          expect(exit, denied ? 1 : 0);
          expect(err.toString(), isEmpty);
          final value = jsonObject(jsonDecode(published));
          expect(value['status'], denied ? 'negative' : 'ok');
          final payload = jsonObject(value['payload']);
          expect(payload['analysis_complete'], true);
          expect(payload['unknowns'], isEmpty);
          expect(payload['tool_errors'], isEmpty);
          if (full) {
            expect(jsonObject(payload['input_identity'])['rechecked'], true);
          }
          expect(out.toString(), published);
        },
      );
    }
    test(
      'checked-input throw escapes CLI before ${full ? 'full' : 'compact'} rendering',
      () async {
        final root = await dartFixture(main: '');
        final out = StringBuffer(), err = StringBuffer();
        final failure = StateError('unique CLI checked-input failure');
        final stack = StackTrace.current;
        var calls = 0;
        var returned = false;
        Object? caught;
        StackTrace? caughtStack;
        try {
          await CLI(
            onCheckedInputs: (_) {
              calls++;
              expect(out.toString(), isEmpty);
              expect(err.toString(), isEmpty);
              Error.throwWithStackTrace(failure, stack);
            },
          ).run([
            '--root',
            root.path,
            'check',
            if (full) ...['--detail', 'full'],
          ], CliStreams(out, err));
          returned = true;
        } on Object catch (error, trace) {
          caught = error;
          caughtStack = trace;
        }
        expect(calls, 1);
        expect(returned, false);
        expect(caught, same(failure));
        expect(caughtStack?.toString(), stack.toString());
        expect(out.toString(), isEmpty);
        expect(err.toString(), isEmpty);
      },
    );
  }
  test(
    'compact check omits bulk evidence and full retains authored inventory',
    () async {
      final root = await dartFixture();
      final results = <Map<String, Object?>>[];
      for (final detail in [false, true]) {
        final out = StringBuffer(), err = StringBuffer();
        expect(
          await CLI().run([
            '--root',
            root.path,
            'check',
            if (detail) ...['--detail', 'full'],
          ], CliStreams(out, err)),
          1,
        );
        expect(err.toString(), '');
        results.add(jsonObject(jsonDecode(out.toString())));
      }
      final compact = jsonObject(results[0]['payload']);
      final full = jsonObject(results[1]['payload']);
      for (final key in ['coverage', 'facts', 'input_identity']) {
        expect(compact.containsKey(key), false, reason: key);
        expect(full.containsKey(key), true, reason: key);
      }
      expect(
        jsonObjects(jsonObject(full['coverage'])['files'])
            .map((row) => row['path']),
        ['lib/app/main.dart', 'lib/core/private.dart'],
      );
      final edge = jsonObjects(jsonObject(full['facts'])['edges']).single;
      expect(edge['source'], 'lib/app/main.dart');
      expect(jsonObject(edge['resolution'])['path'], 'lib/core/private.dart');
      expect(jsonObject(full['input_identity'])['rechecked'], true);
      expect(
        jsonObjects(jsonObject(full['input_identity'])['inputs']),
        isNotEmpty,
      );
      expect(
        {...full}
          ..remove('coverage')
          ..remove('facts')
          ..remove('input_identity'),
        compact,
      );
      expect(
        {...results[0]}..remove('payload'),
        {...results[1]}..remove('payload'),
      );
      final validator = ContractSchema(
        jsonObject(
          jsonDecode(
            File('contracts/json/public-result.schema.json').readAsStringSync(),
          ),
        ),
      );
      for (final result in results) {
        expect(validator.errors(result), isEmpty);
        expect(() => invariants(result), returnsNormally);
      }
      for (final key in ['coverage', 'facts', 'input_identity']) {
        expect(
          validator.errors({
            ...results[0],
            'payload': {...compact, key: full[key]},
          }),
          isNotEmpty,
        );
      }
    },
  );
  test('invalid direct exact-file rule gates real check before acquisition', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-direct-invalid-check-',
    );
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString(
      '$dartPolicy\nforbidden_dependencies:\n  boundary:\n    from: [{module: app}]\n    to: [{dependency: dart:io}]\n    except_from: [{path: lib/app/}]\n',
    );
    for (final command in ['validate', 'check']) {
      final out = StringBuffer(), err = StringBuffer();
      expect(
        await CLI().run(['--root', root.path, command], CliStreams(out, err)),
        2,
      );
      final result = jsonObject(jsonDecode(out.toString()));
      expect(result['status'], 'invalid_policy');
      expect(
        jsonObjects(result['diagnostics'])
            .map((row) => [row['code'], row['rule_pointer']]),
        [
          [
            'POLICY_PATH_INVALID',
            '/forbidden_dependencies/boundary/except_from/0/path',
          ],
        ],
      );
      if (command == 'check') {
        final payload = jsonObject(result['payload']);
        expect(payload['policy_valid'], false);
        expect(payload['analysis_complete'], false);
        expect(payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
        expect(payload['tool_errors'], isEmpty);
      }
    }
  });
  late final schema = ContractSchema(
    jsonObject(
      jsonDecode(
        File('contracts/json/public-result.schema.json').readAsStringSync(),
      ),
    ),
  );
  test(
    'empty direct rules preserve real query and check fields in JSON v7',
    () async {
      final root = await dartFixture();
      final policy = File('${root.path}/architecture.yaml');
      final original = await policy.readAsString();
      final observed = <List<Object?>>[];
      for (final suffix in ['', '\nforbidden_dependencies: {}\n']) {
        await policy.writeAsString('$original$suffix');
        final fields = <Object?>[];
        for (final operands in [
          ['allows', '--paths', 'lib/app/future.dart', 'lib/core/private.dart'],
          ['allows', 'app', 'core'],
          ['check', '--detail', 'full'],
        ]) {
          final out = StringBuffer(), err = StringBuffer();
          final exit = await CLI().run([
            '--root',
            root.path,
            ...operands,
          ], CliStreams(out, err));
          final result = jsonObject(jsonDecode(out.toString()));
          expect(schema.errors(result), isEmpty);
          expect(result['status'], 'negative');
          final payload = jsonObject(result['payload']);
          fields.add([
            exit,
            result['status'],
            for (final key
                in operands.first == 'check'
                    ? [
                        'policy_valid',
                        'analysis_complete',
                        'facts',
                        'coverage',
                        'violations',
                        'unknowns',
                        'warnings',
                        'tool_errors',
                      ]
                    : [
                        'mode',
                        'from',
                        'to',
                        'policy_decision',
                        'reason',
                        'rule_pointer',
                      ])
              payload[key],
          ]);
        }
        observed.add(fields);
      }
      expect(observed[1], observed[0]);
    },
  );
  test('direct path query agrees with independent linked contract', () async {
    final base = dartPolicy
        .replaceFirst('    allows: []', '    allows: [core]')
        .replaceFirst(
          '    owns: [lib/core/]\n    allows: []\n    public: []',
          '    owns: [lib/core/]\n    allows: []\n    public: [lib/core/future.dart]',
        );
    final policy =
        '$base\nforbidden_dependencies:\n  boundary:\n    from: [{path: lib/app/}]\n    to: [{path: lib/core/}]\n  sdk:\n    from: [{module: app}]\n    to: [{dependency: dart:io}]\nexamples:\n  - {from: lib/app/future.dart, to: {path: lib/core/future.dart}, expect: denied, reason: not_allowed}\n  - {from: lib/app/future.dart, to: {dependency: dart:io}, expect: denied, reason: not_allowed}\n';
    final root = await dartFixture(
      policy: base,
      main: "import '../core/private.dart';\nimport 'dart:io';\n",
    );
    expect(await File('${root.path}/lib/app/future.dart').exists(), false);
    expect(await File('${root.path}/lib/core/future.dart').exists(), false);
    final baseline = StringBuffer(), baselineErr = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'allows',
        '--paths',
        'lib/app/future.dart',
        'lib/core/future.dart',
      ], CliStreams(baseline, baselineErr)),
      0,
    );
    final before = jsonObject(jsonDecode(baseline.toString()));
    expect(schema.errors(before), isEmpty);
    expect(
      [
        jsonObject(before['payload'])['policy_decision'],
        jsonObject(before['payload'])['reason'],
        jsonObject(before['payload'])['rule_pointer'],
      ],
      ['allowed', 'declared_allow', null],
    );
    verifyLinked(before, jsonObject(jsonDecode(jsonEncode(loadYaml(base)))));
    await File('${root.path}/architecture.yaml').writeAsString(policy);
    final out = StringBuffer(), err = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'allows',
        '--paths',
        'lib/app/future.dart',
        'lib/core/future.dart',
      ], CliStreams(out, err)),
      1,
    );
    final result = jsonObject(jsonDecode(out.toString()));
    final decoded = jsonObject(jsonDecode(jsonEncode(loadYaml(policy))));
    verifyLinked(result, decoded);
    expect(schema.errors(result), isEmpty);
    expect(
      [
        jsonObject(result['payload'])['policy_decision'],
        jsonObject(result['payload'])['reason'],
        jsonObject(result['payload'])['rule_pointer'],
      ],
      ['denied', 'not_allowed', '/forbidden_dependencies/boundary'],
    );
    final idsOut = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'allows',
        'app',
        'core',
      ], CliStreams(idsOut, err)),
      0,
    );
    final ids = jsonObject(jsonDecode(idsOut.toString()));
    expect(schema.errors(ids), isEmpty);
    expect(
      [
        jsonObject(ids['payload'])['mode'],
        jsonObject(ids['payload'])['policy_decision'],
        jsonObject(ids['payload'])['reason'],
      ],
      ['ids', 'allowed', 'declared_allow'],
    );
    verifyLinked(ids, decoded);
    final validate = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'validate',
      ], CliStreams(validate, err)),
      0,
    );
    expect(jsonObject(jsonDecode(validate.toString()))['status'], 'ok');
    await File('${root.path}/lib/app/future.dart')
        .writeAsString("import '../core/future.dart';\n");
    await File('${root.path}/lib/core/future.dart')
        .writeAsString('class FutureValue {}\n');
    final checkOut = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(checkOut, err)),
      1,
    );
    verifyLinked(
      jsonObject(jsonDecode(checkOut.toString())),
      decoded,
      namedKeys: {'dart:io': 'dart:io'},
    );
    expect(schema.errors(jsonDecode(checkOut.toString())), isEmpty);
    final direct = jsonObjects(
      jsonObject(
        jsonObject(jsonDecode(checkOut.toString()))['payload'],
      )['violations'],
    ).where((row) => row['code'] == 'DEPENDENCY_FORBIDDEN');
    expect(
      direct.map(
        (row) => [row['path'], row['rule_pointer'], row['source_range']],
      ),
      unorderedEquals([
        for (final (path, rule, line, end) in [
          ('lib/app/future.dart', 'boundary', 1, 30),
          ('lib/app/main.dart', 'boundary', 1, 31),
          ('lib/app/main.dart', 'sdk', 2, 18),
        ])
          [
            path,
            '/forbidden_dependencies/$rule',
            {
              'path': path,
              'start': {'line': line, 'column': 1},
              'end': {'line': line, 'column': end},
            },
          ],
      ]),
    );
  });
  test('grouped compact check expands to every finalized full diagnostic', () {
    final paths = [
      for (var index = 0; index < 200; index++)
        'lib/failed_${index.toString().padLeft(3, '0')}.dart',
    ];
    final assignments = [
      for (final path in paths)
        _diagnostic(
          'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
          'Source assignment is failed.',
          path: path,
        ),
      _diagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/hint.dart',
        hints: ['Repair A.', 'Repair B.'],
      ),
      _diagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/reversed.dart',
        hints: ['Repair B.', 'Repair A.'],
      ),
      _diagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/scope.dart',
      ),
    ];
    final independent = [
      _diagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/complete.dart',
      ),
      _diagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Project discovery failed.',
        project: 'alpha',
        hints: ['Prepare alpha outside check.'],
      ),
      _diagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Pruned directory "lib/pruned/".',
        path: 'lib/pruned',
      ),
      _diagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/anchored.dart',
        project: 'alpha',
      ),
      _diagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Repeated context "one" disagrees.',
        project: 'alpha',
      ),
      _diagnostic(
        'UNRESOLVED_IMPORT',
        'Unresolved URI "absent.dart".',
        path: 'lib/source.dart',
        project: 'beta',
        pointer: '/projects/1',
        range: {
          'path': 'lib/source.dart',
          'start': {'line': 2, 'column': 3},
          'end': {'line': 2, 'column': 19},
        },
        hints: ['Repair URI.', 'Keep literal \$(echo never).'],
      ),
    ];
    final channels = <String, List<Map<String, Object?>>>{
      'unknowns': [...assignments, ...independent],
      'violations': [
        _diagnostic(
          'DEPENDENCY_NOT_ALLOWED',
          'Denied edge.',
          path: 'lib/good.dart',
          project: 'beta',
          pointer: '/nodes/0/allows',
          range: {
            'path': 'lib/good.dart',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 31},
          },
          hints: ['Review policy.'],
        ),
      ],
      'warnings': [
        _diagnostic(
          'POLICY_WARNING',
          'Independent warning.',
          pointer: '/nodes',
          hints: ['Review warning.'],
          severity: 'warning',
        ),
      ],
      'tool_errors': [
        _diagnostic(
          'DART_OPTIONS_INVALID',
          'Invalid options.',
          path: 'options/nested.yaml',
          project: 'alpha',
          hints: ['Repair nested YAML.', 'Rerun check.'],
        ),
      ],
    };
    final payload = <String, Object?>{
      'projects': 2,
      'nodes': 2,
      'policy_valid': true,
      'analysis_complete': false,
      'observed': {'files': 206, 'analyzed_files': 1, 'edges': 1},
      'coverage': {
        'projects': [
          {'project_id': 'alpha'},
          {'project_id': 'beta'},
        ],
        'files': [
          for (final path in [
            ...paths,
            'lib/hint.dart',
            'lib/reversed.dart',
            'lib/anchored.dart',
          ])
            {
              'path': path,
              'assignment': 'failed',
              'unresolved_project_ids': ['alpha', 'beta'],
            },
          {
            'path': 'lib/scope.dart',
            'assignment': 'failed',
            'unresolved_project_ids': ['beta'],
          },
          {
            'path': 'lib/complete.dart',
            'assignment': 'assigned',
            'unresolved_project_ids': <String>[],
          },
        ],
      },
      ...channels,
    };
    final envelopeRows = [
      _diagnostic(
        'POLICY_NOTE',
        'Original policy note.',
        pointer: '/projects',
        severity: 'warning',
        hints: ['Read policy note.'],
      ),
    ];
    final report = Report('incomplete', 'hash', payload, envelopeRows);
    final outcome = CliOutcome.inspection(
      const CliIdentity('check', '/repo', 'chosen.yaml', 'hash'),
      report,
    );
    final before = jsonEncode(payload);
    final captures = <String>[];
    for (final compact in [false, true, false, true]) {
      final out = StringBuffer(), err = StringBuffer();
      expect(
        CliRenderer(CliStreams(out, err), compact: compact).write(outcome),
        2,
      );
      expect(err.toString(), '');
      captures.add(out.toString());
    }
    expect(captures[0], captures[2]);
    expect(captures[1], captures[3]);
    expect(jsonEncode(payload), before);
    final wire = jsonObject(jsonDecode(captures.first));
    expect(wire['payload'], payload);
    final compact = jsonObject(jsonObject(jsonDecode(captures[1]))['payload']);
    final unknowns = jsonObjects(compact['unknowns']);
    expect(
      unknowns.first,
      {...assignments.first}
        ..remove('path')
        ..['paths'] = paths,
    );
    expect(unknowns.skip(1), [
      ...assignments.skip(paths.length),
      ...independent,
    ]);
    final expanded = <Object?>[];
    for (final channel in channels.keys) {
      for (final row in jsonObjects(compact[channel])) {
        final grouped = row['paths'];
        if (grouped is List<Object?>) {
          for (final path in grouped) {
            expanded.add([
              channel,
              {...row}
                ..remove('paths')
                ..['path'] = path,
            ]);
          }
        } else {
          expanded.add([channel, row]);
        }
      }
    }
    final expected = [
      for (final entry in channels.entries)
        for (final row in entry.value) [entry.key, row],
    ];
    expect(expanded, unorderedEquals(expected));
  });
  test('examples report all original rows in both validating views and isolate queries', () async {
    final root = await dartFixture();
    const name = 'chosen.yaml';
    final policy = File('${root.path}/$name');
    const base = """
version: 5
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [ui/, billing/]
exclude: []
subsystems: []
nodes:
  - {id: UI, responsibility: UI, owns: [ui/], allows: [Billing], public: []}
  - {id: Billing, responsibility: Billing, owns: [billing/], allows: [], public: [billing/api.dart]}
""";
    const passing =
        "examples: [{from: ui/a.dart, to: {path: billing/api.dart}, expect: allowed}]\n";
    const failing = """
examples:
  - {from: ui/a.dart, to: {path: billing/api.dart}, expect: denied}
  - {from: ui/a.dart, to: {path: ui/b.dart}, expect: allowed}
  - {from: ui/a.dart, to: {path: billing/private.dart}, expect: denied, reason: not_allowed}
  - {from: unowned/a.dart, to: {path: billing/private.dart}, expect: denied}
""";
    for (final suffix in [passing, failing]) {
      final bytes = utf8.encode('$base$suffix');
      await policy.writeAsBytes(bytes);
      final failed = suffix == failing;
      for (final command in ['validate', 'check']) {
        for (final full in [false, true]) {
          final out = StringBuffer(), err = StringBuffer();
          expect(
            await CLI().run([
              '--root',
              root.path,
              command,
              '--policy',
              name,
              if (full && command == 'check') ...['--detail', 'full'],
            ], CliStreams(out, err)),
            failed ? 2 : 0,
            reason: '$command $full: $out',
          );
          expect(err.toString(), '');
          {
            final value = jsonObject(jsonDecode(out.toString()));
            expect(schema.errors(value), isEmpty);
            expect(value['policy_path'], name);
            expect(value['policy_hash'], 'sha256:${sha256.convert(bytes)}');
            expect(value['status'], failed ? 'invalid_policy' : 'ok');
            final diagnostics = jsonObjects(value['diagnostics']);
            expect(
              diagnostics.map((d) => d['rule_pointer']),
              failed ? ['/examples/0', '/examples/2', '/examples/3'] : isEmpty,
            );
            if (failed) {
              expect(diagnostics.map((d) => d['code']), [
                'POLICY_EXAMPLE_MISMATCH',
                'POLICY_EXAMPLE_MISMATCH',
                'POLICY_EXAMPLE_UNEVALUABLE',
              ]);
              expect(diagnostics[1]['message'], contains('/nodes/1/public'));
              if (command == 'validate') {
                expect(value['payload'], isNull);
              } else {
                final payload = jsonObject(value['payload']);
                expect(payload['policy_valid'], false);
                expect(payload['analysis_complete'], false);
                expect(jsonObject(payload['observed']), {
                  'files': 0,
                  'analyzed_files': 0,
                  'edges': 0,
                });
              }
            }
          }
        }
      }
    }
    for (final malformed in [false, true]) {
      await policy.writeAsString(
        '$base${malformed ? "examples: [{from: ui/, to: {path: billing/api.dart}, expect: allowed}]\n" : failing}',
      );
      for (final args in [
        ['owner', 'ui/a.dart'],
        ['node', 'UI'],
        ['subsystem'],
        ['allows', 'UI', 'Billing'],
        ['export', '--format', 'mermaid'],
      ]) {
        final out = StringBuffer(), err = StringBuffer();
        expect(
          await CLI().run([
            '--root',
            root.path,
            ...args,
            '--policy',
            name,
          ], CliStreams(out, err)),
          malformed ? 2 : 0,
          reason: '$args $out $err',
        );
        if (malformed) {
          final value = jsonObject(
            jsonDecode(
              args.first == 'export' ? err.toString() : out.toString(),
            ),
          );
          expect(value['status'], 'invalid_policy');
          expect(
            jsonObjects(value['diagnostics']).single['rule_pointer'],
            '/examples/0/from',
          );
        } else if (args.first == 'export') {
          expect(out.toString(), contains('flowchart'));
          expect(err.toString(), '');
        } else {
          final value = jsonObject(jsonDecode(out.toString()));
          expect(value['status'], 'ok');
          expect(schema.errors(value), isEmpty);
          final payload = jsonObject(value['payload']);
          switch (args.first) {
            case 'owner':
              expect(payload['ownership'], 'owned');
              expect(payload['owner_id'], 'UI');
            case 'node':
              expect(jsonObject(payload['node'])['id'], 'UI');
            case 'subsystem':
              expect(payload['total'], 0);
              expect(payload['subsystems'], isEmpty);
            case 'allows':
              expect(payload['policy_decision'], 'allowed');
              expect(payload['reason'], 'declared_allow');
          }
        }
      }
    }
  });
  test('retired text and invalid detail fail before policy access', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-retired-format-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    final policy = File('${root.path}/architecture.yaml');
    final defaultPolicy = '${Directory.current.path}/architecture.yaml';
    await policy.writeAsString(
      'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
    );
    var typeRequests = 0, fileRequests = 0;
    final outerZone = Zone.current;
    await IOOverrides.runZoned(
      () async {
        final admitted = StringBuffer();
        expect(
          await CLI().run([
            '--root',
            root.path,
            'validate',
          ], CliStreams(admitted, StringBuffer())),
          0,
        );
        expect(typeRequests, greaterThan(0));
        expect(fileRequests, greaterThan(0));
        await policy.delete();
        typeRequests = 0;
        fileRequests = 0;
        final missing = StringBuffer();
        expect(
          await CLI().run([
            '--root',
            root.path,
            'validate',
          ], CliStreams(missing, StringBuffer())),
          2,
        );
        expect(missing.toString(), contains('POLICY_READ_FAILED'));
        expect(typeRequests, greaterThan(0));
        typeRequests = 0;
        fileRequests = 0;
        for (final args in [
          for (final command in ['validate', 'check']) ...[
            [command, '--format', 'text'],
            [command, '--format=text'],
          ],
          ['check', '--detail', 'compact'],
          ['check', '--detail=full', '--detail', 'full'],
          ['check', '--detail'],
          ['validate', '--detail=full'],
        ]) {
          final out = StringBuffer(), err = StringBuffer();
          expect(
            await CLI().run([
              '--root',
              root.path,
              ...args,
            ], CliStreams(out, err)),
            64,
          );
          final value = jsonObject(jsonDecode(out.toString()));
          expect(value['status'], 'usage_error');
          expect(value['resolved_root'], isNull);
          expect(
            jsonObjects(value['diagnostics']).single['code'],
            'USAGE_ERROR',
          );
          expect(err.toString(), '');
          expect(typeRequests, 0, reason: '$args');
          expect(fileRequests, 0, reason: '$args');
        }
        for (final args in [
          ['--help'],
          ['--version'],
          ['validate', '--help'],
          ['check', '--help'],
        ]) {
          final out = StringBuffer(), err = StringBuffer();
          expect(await CLI().run(args, CliStreams(out, err)), 0);
          expect(out.toString(), isNotEmpty);
          expect(err.toString(), '');
          expect(typeRequests, 0, reason: '$args');
          expect(fileRequests, 0, reason: '$args');
        }
      },
      fseGetType: (path, followLinks) {
        if (path == policy.path || path == defaultPolicy) typeRequests++;
        return outerZone.run(
          () => FileSystemEntity.type(path, followLinks: followLinks),
        );
      },
      createFile: (path) {
        if (path == policy.path || path == defaultPolicy) fileRequests++;
        return outerZone.run(() => File(path));
      },
    );
    expect(await root.list().toList(), isEmpty);
  });
  test('compact and full retain operational status, attribution and check channels', () async {
    final root = await hostedFixture();
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import 'package:collection/collection.dart';\n"
      "import 'package:collection/collection.dart';\n"
      "import '../core/private.dart';\n",
    );
    final locked = await readLockedPackage(root, 'collection');
    final lock = File('${root.path}/pubspec.lock');
    final originalLock = await lock.readAsString();
    final changedLock = originalLock.replaceFirst(
      'version: "${locked['version']}"',
      'version: "0.0.0"',
    );
    expect(changedLock, isNot(originalLock));
    await lock.writeAsString(changedLock);
    final packageConfig = File('${root.path}/.dart_tool/package_config.json');
    final collection = jsonObjects(
      jsonObject(jsonDecode(await packageConfig.readAsString()))['packages'],
    ).singleWhere((row) => row['name'] == 'collection');
    final manifest = Directory.fromUri(
      packageConfig.uri.resolve(collection['rootUri'] as String),
    ).uri.resolve('pubspec.yaml');
    final hints = [
      'Align the installed version and selected constraints for the installed target manifest at $manifest outside check, then rerun check.',
      'Align the installed version and selected constraints for the selected pub lock at pubspec.lock outside check, then rerun check.',
    ];
    final policy = File('${root.path}/selected.yaml');
    await policy.writeAsString(
      '$dartPolicy\nforbidden_dependencies:\n  direct:\n    from: [{module: app}]\n    to: [{module: core}]\nforbidden_reachability:\n  unused:\n    from: [{path: lib/app/main.dart}]\n    to: [{path: lib/core/private.dart}]\n    ignore_edges: [{from: lib/app/main.dart, to: {path: lib/app/main.dart}}]\n',
    );
    final observedChannels = <String>{};
    // One matched compact/full JSON observation keeps status, summary and diagnostic
    // assertions together at CLI.run; splitting it would duplicate fixture
    // selection or obscure which completed outcome each assertion compares.
    // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
    Future<void> compare(
      String command,
      String status,
      int expectedExit, {
      String? expectedGap,
    }) async {
      final args = ['--root', root.path, command, '--policy=selected.yaml'];
      final compactJson = StringBuffer(), compactErr = StringBuffer();
      expect(
        await CLI().run(args, CliStreams(compactJson, compactErr)),
        expectedExit,
        reason: compactJson.toString(),
      );
      final value = jsonObject(jsonDecode(compactJson.toString()));
      expect(schema.errors(value), isEmpty);
      expect(value['status'], status);
      final fullJson = StringBuffer(), err = StringBuffer();
      expect(
        await CLI().run([
          ...args,
          if (command == 'check') ...['--detail', 'full'],
        ], CliStreams(fullJson, err)),
        expectedExit,
      );
      expect(err.toString(), '');
      expect(compactErr.toString(), '');
      final fullValue = jsonObject(jsonDecode(fullJson.toString()));
      if (command == 'check') {
        final projected = jsonObject(fullValue['payload']);
        for (final key in ['coverage', 'facts', 'input_identity']) {
          projected.remove(key);
        }
      }
      if (command == 'check') {
        final fullPayload = jsonObject(fullValue['payload']);
        final compactPayload = jsonObject(value['payload']);
        final expanded = [
          for (final row in jsonObjects(compactPayload['unknowns']))
            if (row['paths'] case final List<Object?> paths) ...[
              for (final path in paths)
                {...row}
                  ..remove('paths')
                  ..['path'] = path,
            ] else
              row,
        ];
        expect(expanded, unorderedEquals(jsonObjects(fullPayload['unknowns'])));
        fullPayload['unknowns'] = compactPayload['unknowns'];
      }
      expect(fullValue, value);
      final payload = value['payload'];
      final channels = <String, Object?>{'diagnostics': value['diagnostics']};
      if (command == 'check' && payload is Map<String, Object?>) {
        for (final channel in [
          'violations',
          'unknowns',
          'warnings',
          'tool_errors',
        ]) {
          channels[channel] = payload[channel];
        }
      }
      if (expectedGap == 'missing') {
        final denial = jsonObjects(channels['violations'])
            .singleWhere((row) => row['code'] == 'DEPENDENCY_FORBIDDEN');
        expect(denial['code'], 'DEPENDENCY_FORBIDDEN');
        expect(denial['rule_pointer'], '/forbidden_dependencies/direct');
        expect(jsonObject(denial['source_range'])['start'], {
          'line': 1,
          'column': 1,
        });
        final gap = jsonObjects(channels['unknowns']).single;
        expect(gap['code'], 'UNRESOLVED_IMPORT');
        expect(jsonObject(gap['source_range'])['start'], {
          'line': 2,
          'column': 1,
        });
        expect(jsonObject(payload)['analysis_complete'], false);
      }
      if (expectedGap == 'hosted') {
        expect(jsonObject(jsonObject(payload)['observed'])['edges'], 3);
        final unresolved = jsonObjects(channels['unknowns'])
            .where((row) => row['code'] == 'UNRESOLVED_IMPORT')
            .toList();
        expect(unresolved.map((row) => row['recovery_hints']), [hints, hints]);
      }
      for (final entry in channels.entries) {
        if (jsonObjects(entry.value).isNotEmpty) {
          observedChannels.add(entry.key);
        }
      }
    }

    await compare('validate', 'ok', 0);
    await compare('check', 'incomplete', 2, expectedGap: 'hosted');
    await File('${root.path}/lib/app/main.dart')
        .writeAsString("import '../core/private.dart';\n");
    await compare('check', 'negative', 1);
    await File(
      '${root.path}/lib/app/main.dart',
    ).writeAsString("import '../core/private.dart';\nimport 'missing.dart';\n");
    await compare('check', 'incomplete', 2, expectedGap: 'missing');
    await File('${root.path}/lib/app/main.dart')
        .writeAsString('class Main {}\n');
    await compare('check', 'ok', 0);
    await File('${root.path}/.dart_tool/package_config.json')
        .writeAsString('{');
    await compare('check', 'incomplete', 2);
    await policy.writeAsString(
      dartPolicy.replaceFirst('public: []', 'public: invalid'),
    );
    await compare('validate', 'invalid_policy', 2);
    await compare('check', 'invalid_policy', 2);
    await policy.delete();
    await compare('validate', 'error', 2);
    await compare('check', 'error', 2);
    expect(
      observedChannels,
      containsAll([
        'diagnostics',
        'violations',
        'unknowns',
        'warnings',
        'tool_errors',
      ]),
    );
    if (!Platform.isWindows) {
      await Link('${root.path}/cycle').create('cycle');
      final errorJson = StringBuffer(), err = StringBuffer();
      expect(
        await CLI().run([
          'validate',
          '--root=${root.path}/cycle',
        ], CliStreams(errorJson, err)),
        2,
      );
      expect(jsonObject(jsonDecode(errorJson.toString()))['status'], 'error');
      expect(errorJson.toString(), contains('ROOT_ACCESS_FAILED'));
      expect(err.toString(), '');
    }
  });
  test('CLI reachability preserves proof, channels and final status', () async {
    final root = await dartFixture(main: "import 'bridge.dart';\n");
    await File('${root.path}/lib/app/end.dart').writeAsString('class End {}\n');
    final policy = File('${root.path}/architecture.yaml');
    final descriptor = {
      'excluded_paths': <String>[],
      'included_paths': ['./'],
      'options_paths': <String>[],
      'package_config_path': '.dart_tool/package_config.json',
      'root': './',
      'sdk_version': Platform.version.split(' ').first,
    };
    final context =
        'dart:app:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}';
    for (final mode in ['violation', 'warning', 'incomplete', 'inactive']) {
      final incomplete = mode == 'incomplete';
      final active = mode != 'inactive';
      final warningOnly = mode == 'warning';
      await policy.writeAsString(
        '$dartPolicy${active ? """
forbidden_reachability:
  boundary:
    from: [{path: lib/app/main.dart}]
    to: [{path: lib/app/end.dart}]
    ignore_edges:
      - {from: lib/app/main.dart, to: {path: lib/app/end.dart}}
      ${warningOnly ? '- {from: lib/app/main.dart, to: {path: lib/app/bridge.dart}}' : ''}
""" : ''}',
      );
      await File('${root.path}/lib/app/bridge.dart').writeAsString(
        "export 'end.dart';\n${incomplete ? "import 'missing.dart';\n" : ''}",
      );
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(out, err));
      final expectedExit = incomplete ? 2 : (active && !warningOnly ? 1 : 0);
      expect(exit, expectedExit, reason: mode);
      expect(err.toString(), '');
      expect(out.toString().endsWith('\n'), true);
      expect(out.toString().split('\n'), hasLength(2));
      final value = jsonObject(jsonDecode(out.toString()));
      expect(schema.errors(value), isEmpty);
      expect(value['schema_version'], 7);
      expect(value['exit_code'], expectedExit);
      expect(
        value['status'],
        incomplete ? 'incomplete' : (expectedExit == 1 ? 'negative' : 'ok'),
      );
      expect(value['diagnostics'], isEmpty);
      final payload = jsonObject(value['payload']);
      expect(payload['analysis_complete'], !incomplete);
      expect(payload['tool_errors'], isEmpty);
      expect(
        jsonObjects(payload['violations']),
        active && !warningOnly
            ? [
                {
                  'witness': [
                    for (final (source, target, kind, end) in [
                      (
                        'lib/app/main.dart',
                        'lib/app/bridge.dart',
                        'import',
                        22,
                      ),
                      ('lib/app/bridge.dart', 'lib/app/end.dart', 'export', 19),
                    ])
                      {
                        'dependency': {
                          'source': source,
                          'target': target,
                          'source_module_id': 'app',
                          'target_module_id': 'app',
                          'kind': kind,
                          'branch': 0,
                        },
                        'project_id': 'app',
                        'context_id': context,
                        'source_range': {
                          'path': source,
                          'start': {'line': 1, 'column': 1},
                          'end': {'line': 1, 'column': end},
                        },
                      },
                  ],
                  'code': 'REACHABILITY_FORBIDDEN',
                  'severity': 'error',
                  'message':
                      'Forbidden reachability rule "boundary": "lib/app/main.dart" → "lib/app/bridge.dart" → "lib/app/end.dart". Edges: "lib/app/main.dart":1:1-1:22 (project "app", context "$context"); "lib/app/bridge.dart":1:1-1:19 (project "app", context "$context").',
                  'rule_pointer': '/forbidden_reachability/boundary',
                  'path': 'lib/app/main.dart',
                  'project_id': 'app',
                  'source_range': {
                    'path': 'lib/app/main.dart',
                    'start': {'line': 1, 'column': 1},
                    'end': {'line': 1, 'column': 22},
                  },
                  'recovery_hints': <String>[],
                },
              ]
            : isEmpty,
      );
      expect(
        jsonObjects(payload['warnings']),
        active && !incomplete
            ? [
                {
                  'code': 'REACHABILITY_EXCEPTION_UNUSED',
                  'severity': 'warning',
                  'message': 'Unused reachability exception for rule "boundary": "lib/app/main.dart" → "lib/app/end.dart".',
                  'rule_pointer':
                      '/forbidden_reachability/boundary/ignore_edges/0',
                  'path': null,
                  'project_id': null,
                  'source_range': null,
                  'recovery_hints': <String>[],
                },
              ]
            : isEmpty,
      );
      expect(
        jsonObjects(payload['unknowns']).map((row) => row['code']),
        incomplete ? ['UNRESOLVED_IMPORT'] : isEmpty,
      );
    }
  });
  test('CLI selected declarations retain JSON v7 attribution with incomplete precedence', () async {
    final root = await hostedFixture();
    final policy = File('${root.path}/architecture.yaml');
    final original = await policy.readAsString();
    await Directory('${root.path}/selected').create();
    await Directory('${root.path}/missing').create();
    await File('${root.path}/selected/pubspec_overrides.yaml')
        .writeAsString('dependency_overrides: {unused: null}\n');
    await File('${root.path}/selected/pubspec.yaml')
        .writeAsString('dependencies: {unused: {path: ../elsewhere}}\n');
    for (final section in [
      'dependencies',
      'dev_dependencies',
      'dependency_overrides',
    ]) {
      await File('${root.path}/selected/pubspec.yaml').writeAsString(
        '$section: {unused: ${section == 'dependency_overrides' ? 'null' : '{path: ../elsewhere}'}}\n',
      );
      for (final unknown in [false, true]) {
        await policy.writeAsString(
          '$original\nexternal_dependencies:\n  packages:\n'
          '    - {project: app, root: selected/, owner: app, $section: {deny: [unused, unused]${section == 'dependency_overrides' ? '' : ', required: [needed, needed]'}}}\n'
          '    - {project: app, root: missing/, $section: ${unknown ? '{allow: []}' : '{deny: []}'}}\n',
        );
        final out = StringBuffer(), err = StringBuffer();
        final exit = await CLI().run([
          '--root',
          root.path,
          'check',
          '--detail',
          'full',
        ], CliStreams(out, err));
        final value = jsonObject(jsonDecode(out.toString()));
        expect(exit, unknown ? 2 : 1);
        expect(value['status'], unknown ? 'incomplete' : 'negative');
        expect(schema.errors(value), isEmpty);
        expect(err.toString(), '');
        expect(out.toString().split('\n'), hasLength(2));
        final payload = jsonObject(value['payload']);
        final violations = jsonObjects(payload['violations']);
        expect(
          violations.map((row) => row['path']),
          unorderedEquals([
            'selected/pubspec.yaml',
            if (section != 'dependency_overrides') 'selected/pubspec.yaml',
            if (section == 'dependency_overrides')
              'selected/pubspec_overrides.yaml',
          ]),
        );
        expect(
          violations.map((row) => row['code']),
          unorderedEquals([
            'PACKAGE_DEPENDENCY_NOT_ALLOWED',
            section == 'dependency_overrides'
                ? 'PACKAGE_DEPENDENCY_NOT_ALLOWED'
                : 'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
          ]),
        );
        for (final violation in violations) {
          final required =
              violation['code'] == 'PACKAGE_DEPENDENCY_REQUIRED_MISSING';
          expect(
            violation['code'],
            required
                ? 'PACKAGE_DEPENDENCY_REQUIRED_MISSING'
                : 'PACKAGE_DEPENDENCY_NOT_ALLOWED',
          );
          expect(
            violation['rule_pointer'],
            '/external_dependencies/packages/0/$section/${required ? 'required' : 'deny'}/0',
          );
          expect(violation['project_id'], 'app');
          expect(violation['source_range'], isNull);
          expect(
            violation['message'],
            allOf(contains(required ? 'needed' : 'unused'), contains(section)),
          );
        }
        final issues = jsonObjects(payload['unknowns']);
        expect(issues, hasLength(unknown ? 1 : 0));
        if (unknown) {
          expect(issues.single['code'], 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
          expect(
            issues.single['rule_pointer'],
            '/external_dependencies/packages/1/$section',
          );
          expect(issues.single['path'], 'missing/pubspec.yaml');
          expect(issues.single['project_id'], 'app');
          expect(issues.single['source_range'], isNull);
        }
        expect(payload['observed'], {
          'files': 2,
          'analyzed_files': 2,
          'edges': 1,
        });
        expect(jsonObject(payload['input_identity'])['rechecked'], true);
      }
    }
    for (final section in [
      'dependencies',
      'dev_dependencies',
      'dependency_overrides',
    ]) {
      await File('${root.path}/selected/pubspec.yaml')
          .writeAsString('$section: {unused: any}\n');
      await policy.writeAsString(
        '$original\nexternal_dependencies:\n  packages: [{project: app, root: selected/, owner: app, $section: {constraints: {unused: {source: path, roots: [{project: app, root: selected/}], entrypoint: lib/api.entry}}}}]\n',
      );
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(out, err));
      final value = jsonObject(jsonDecode(out.toString()));
      expect(exit, 1);
      expect(value['status'], 'negative');
      expect(schema.errors(value), isEmpty);
      expect(err.toString(), '');
      expect(out.toString().split('\n'), hasLength(2));
      final payload = jsonObject(value['payload']);
      expect(payload['unknowns'], isEmpty);
      final rows = jsonObjects(payload['violations']);
      expect(rows, hasLength(section == 'dependency_overrides' ? 2 : 1));
      for (final row in rows) {
        expect(row['code'], 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION');
        expect(
          row['rule_pointer'],
          '/external_dependencies/packages/0/$section/constraints/unused/source',
        );
        expect(row['project_id'], 'app');
        expect(row['source_range'], isNull);
      }
      expect(payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
    }
  });
  test('CLI package deny preserves exact JSON v7 attribution and incomplete precedence', () async {
    final root = await hostedFixture();
    final policy = File('${root.path}/architecture.yaml');
    final original = await policy.readAsString();
    const collection = 'package:collection';
    const deny = [collection, collection];
    final overlap =
        'external_dependencies: ${jsonEncode({
          'modules': {
            'app': {
              'allow': [collection],
              'deny': deny,
            },
          },
        })}\n';
    final externalDependencies = {
      'denied':
          'external_dependencies:\n  modules:\n    app:\n'
          '      deny: ${jsonEncode(deny)}\n',
      'empty-allow':
          'external_dependencies: ${jsonEncode({
            'modules': {
              'app': {'allow': <String>[]},
            },
          })}\n',
      'overlap': overlap,
      'incomplete': overlap,
      'unowned': overlap,
    };
    for (final MapEntry(key: outcome, value: section)
        in externalDependencies.entries) {
      final incomplete = outcome == 'incomplete';
      final content = '$original\n$section';
      await policy.writeAsString(
        outcome == 'unowned'
            ? content.replaceFirst('owns: [lib/app/]', 'owns: [lib/ordinary/]')
            : content,
      );
      await File('${root.path}/lib/app/main.dart').writeAsString(
        "import 'package:collection/collection.dart';\n"
        "export 'package:collection/collection.dart';\n"
        "${incomplete ? "import 'missing.dart';\n" : ''}",
      );
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(out, err));
      expect(exit, incomplete ? 2 : 1);
      expect(err.toString(), '');
      expect(out.toString().split('\n'), hasLength(2));
      final value = jsonObject(jsonDecode(out.toString()));
      expect(schema.errors(value), isEmpty);
      expect(value['schema_version'], 7);
      expect(value['status'], incomplete ? 'incomplete' : 'negative');
      final payload = jsonObject(value['payload']);
      expect(payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': incomplete ? 3 : 2,
      });
      final violations = jsonObjects(payload['violations']);
      if (outcome == 'unowned') {
        expect(violations.single['code'], 'SOURCE_UNOWNED');
        expect(violations.single['path'], 'lib/app/main.dart');
        continue;
      }
      expect(violations, hasLength(2));
      for (final (index, item) in violations.indexed) {
        expect(item['code'], 'EXTERNAL_DEPENDENCY_NOT_ALLOWED');
        expect(
          item['rule_pointer'],
          '/external_dependencies/modules/app/${outcome == 'empty-allow' ? 'allow' : 'deny/0'}',
        );
        expect(item['path'], 'lib/app/main.dart');
        expect(item['project_id'], 'app');
        expect(item['message'], contains('package:collection'));
        expect(item['source_range'], {
          'path': 'lib/app/main.dart',
          'start': {'line': index + 1, 'column': 1},
          'end': {'line': index + 1, 'column': 45},
        });
      }
      final edges = jsonObjects(jsonObject(payload['facts'])['edges']);
      expect(
        edges.take(2).map((edge) => edge['resolution']),
        everyElement({
          'kind': 'external',
          'identity': 'package:collection/collection.dart',
        }),
      );
      expect(payload['nodes'], 2);
      expect(payload['projects'], 1);
      expect(jsonObjects(payload['unknowns']).isNotEmpty, incomplete);
    }
  });
  test(
    'CLI check emits its complete report and status on stdout only',
    () async {
      final root = await dartFixture(
        policy: 'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
      );
      final stdout = StringBuffer(), stderr = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(stdout, stderr));
      expect(exit, 0);
      expect(stderr.toString(), '');
      expect(stdout.toString().split('\n'), hasLength(2));
      final output = jsonObject(jsonDecode(stdout.toString()));
      expect(output['command'], 'check');
      expect(output['status'], 'ok');
      expect(output['exit_code'], 0);
      expect(output['payload'], containsPair('analysis_complete', true));
      expect(
        jsonObjects(
          jsonObject(jsonObject(output['payload'])['input_identity'])['inputs'],
        ).where((row) => row['kind'] == 'policy').single['kind'],
        'policy',
      );
    },
  );
  test('CLI init --no-skill emits one complete JSON result and creates only the policy', () async {
    final root = await Directory.systemTemp.createTemp('archway-cli-');
    addTearDown(() => root.delete(recursive: true));
    final out = StringBuffer();
    final err = StringBuffer();
    final exit = await CLI().run([
      '--root',
      root.path,
      'init',
      '--no-skill',
      '--template',
      'dart',
    ], CliStreams(out, err));
    expect(exit, 0);
    expect(err.toString(), '');
    expect(out.toString().split('\n'), hasLength(2));
    final value = jsonObject(jsonDecode(out.toString()));
    expect(schema.errors(value), isEmpty);
    expect(value['command'], 'init');
    expect(value['schema_version'], 7);
    expect(value['resolved_root'], await root.resolveSymbolicLinks());
    expect(value['policy_path'], isNull);
    expect(value['policy_hash'], isNull);
    expect(value['status'], 'ok');
    expect(value['exit_code'], exit);
    expect(value['diagnostics'], isEmpty);
    expect(value['tool_versions'], {
      'archway': archwayVersion,
      'projects': <Object?>[],
    });
    expect(value['payload'], {
      'template': 'dart',
      'dry_run': false,
      'outcome': 'created',
      'planned_paths': ['architecture.yaml'],
      'planned_files': <Object?>[],
      'created_paths': ['architecture.yaml'],
      'residual_paths': <Object?>[],
      'conflicting_paths': <Object?>[],
    });
    expect(await root.list().length, 1);
  });
  test('CLI validates the exact init result with counts, hash and no warning', () async {
    final root = await Directory.systemTemp.createTemp('archway-cli-validate-');
    addTearDown(() => root.delete(recursive: true));
    await CLI().run([
      '--root',
      root.path,
      'init',
      '--template',
      'dart',
    ], CliStreams(StringBuffer(), StringBuffer()));
    final out = StringBuffer();
    final err = StringBuffer();
    final exit = await CLI().run([
      'validate',
      '--root',
      root.path,
    ], CliStreams(out, err));
    final value = jsonObject(jsonDecode(out.toString()));
    expect(exit, 0);
    expect(err.toString(), '');
    expect(value['command'], 'validate');
    expect(value['status'], 'ok');
    expect(value['policy_path'], 'architecture.yaml');
    expect(
      value['policy_hash'],
      'sha256:1794169dde66e0dbaaf35ad6a8e9c7e7cf9870d417bb170110c9de3454dc940b',
    );
    expect(value['payload'], {'policy_valid': true, 'projects': 1, 'nodes': 0});
    expect(value['diagnostics'], isEmpty);
  });

  test('init --policy is a usage error before any filesystem writes', () async {
    final root = await Directory.systemTemp.createTemp('archway-cli-usage-');
    addTearDown(() => root.delete(recursive: true));
    final out = StringBuffer();
    final exit = await CLI().run([
      'init',
      '--root',
      root.path,
      '--template',
      'dart',
      '--policy',
      'other.yaml',
    ], CliStreams(out, StringBuffer()));
    final value = jsonObject(jsonDecode(out.toString()));
    expect(exit, 64);
    expect(value['status'], 'usage_error');
    expect(value['command'], 'init');
    expect(value['payload'], isNull);
    expect(value['policy_path'], isNull);
    expect(value['policy_hash'], isNull);
    expect(jsonObjects(value['diagnostics']).single['code'], 'USAGE_ERROR');
    expect(await root.list().toList(), isEmpty);
  });

  test('unsupported repeated missing and incompatible arguments fail before writes', () async {
    final root = await Directory.systemTemp.createTemp('archway-cli-grammar-');
    addTearDown(() => root.delete(recursive: true));
    final cases = <List<String>>[
      [],
      ['unknown'],
      ['init', '--template'],
      ['init', '--template', 'rust'],
      ['init', '--template', 'dart', 'extra'],
      ['init', '--template', 'dart', '--force'],
      ['init', '--template', 'dart', '--template', 'dart'],
      ['init', '--template', 'dart', '--dry-run=false'],
      ['validate', '--json'],
      ['validate', 'extra'],
      ['validate', '--policy', 'a', '--policy', 'b'],
      ['validate', '--root', root.path],
      ['check', '--json'],
      ['owner'],
    ];
    for (final args in cases) {
      final out = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        ...args,
      ], CliStreams(out, StringBuffer()));
      expect(exit, 64, reason: args.toString());
      final result = jsonObject(jsonDecode(out.toString()));
      expect(result['status'], 'usage_error');
      expect(result['payload'], isNull);
      expect(
        result['command'],
        args.isEmpty || args.first == 'unknown' ? null : args.first,
      );
      expect(await root.list().toList(), isEmpty);
    }
  });

  test('missing or nondirectory selected roots are usage errors with complete JSON', () async {
    final temp = await Directory.systemTemp.createTemp('archway-root-');
    addTearDown(() => temp.delete(recursive: true));
    await File('${temp.path}/file').writeAsString('not root');
    for (final root in [
      '${temp.path}/missing',
      '${temp.path}/file',
      '${temp.path}/missing-parent/child',
      '${temp.path}/file/child',
    ]) {
      // Real filesystem fixtures: a load/setup failure cannot establish the
      // contractual result for an inaccessible selected root.
      print('ROOT_CLASSIFICATION_FIXTURE_READY: $root');
      final out = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root,
        'validate',
      ], CliStreams(out, StringBuffer()));
      final value = jsonObject(jsonDecode(out.toString()));
      expect(exit, 64, reason: '$root: ${out.toString()}');
      expect(value['exit_code'], 64, reason: root);
      expect(value['status'], 'usage_error', reason: root);
      expect(value['command'], 'validate', reason: root);
      expect(value['resolved_root'], isNull, reason: root);
      expect(value['payload'], isNull, reason: root);
    }
  });

  test(
    'selected root aliases preserve native usage and access classification',
    () async {
      final temp = await Directory.systemTemp.createTemp('archway-root-alias-');
      addTearDown(() => temp.delete(recursive: true));
      final selected = await Directory('${temp.path}/selected').create();
      await File('${selected.path}/architecture.yaml').writeAsString(
        'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
      );
      await File('${temp.path}/file').create();
      for (final (name, target) in [
        ('dangling', 'absent'),
        ('file-alias', 'file'),
        ('directory-alias', 'selected'),
        ('cycle', 'cycle'),
      ]) {
        await Link('${temp.path}/$name').create(target);
      }

      // Each selected alias has independent exit, status, root, and diagnostic
      // expectations; keep those envelope assertions explicit at this boundary.
      // ignore: number-of-parameters
      Future<void> expectRoot(
        String name,
        int expectedExit,
        String status,
        String? root, {
        String? diagnostic,
      }) async {
        final out = StringBuffer();
        final exit = await CLI().run([
          '--root',
          '${temp.path}/$name',
          'validate',
        ], CliStreams(out, StringBuffer()));
        final value = jsonObject(jsonDecode(out.toString()));
        expect(exit, expectedExit, reason: '$name: $out');
        expect(value['exit_code'], expectedExit, reason: name);
        expect(value['status'], status, reason: name);
        expect(value['command'], 'validate', reason: name);
        expect(value['resolved_root'], root, reason: name);
        if (diagnostic != null) {
          expect(value['payload'], isNull, reason: name);
          expect(
            jsonObjects(value['diagnostics']).single['code'],
            diagnostic,
            reason: name,
          );
        }
      }

      for (final name in ['dangling', 'file-alias']) {
        await expectRoot(
          name,
          64,
          'usage_error',
          null,
          diagnostic: 'USAGE_ERROR',
        );
      }
      await expectRoot(
        'directory-alias',
        0,
        'ok',
        await selected.resolveSymbolicLinks(),
      );
      await expectRoot(
        'cycle',
        2,
        'error',
        null,
        diagnostic: 'ROOT_ACCESS_FAILED',
      );

      final denied = await Directory('${temp.path}/denied').create();
      final child = await Directory('${denied.path}/child').create();
      await Link('${temp.path}/denied-alias').create('denied/child');
      Future<void> chmod(String mode) async {
        final result = await Process.run('chmod', [mode, denied.path]);
        expect(result.exitCode, 0, reason: result.stderr.toString());
      }

      await chmod('000');
      try {
        // Privileged runners may still resolve this route. Check the native
        // fixture separately so that success cannot count as denial evidence.
        try {
          await child.resolveSymbolicLinks();
        } on FileSystemException catch (error) {
          expect(error.osError?.errorCode, 13, reason: error.toString());
          await expectRoot(
            'denied-alias',
            2,
            'error',
            null,
            diagnostic: 'ROOT_ACCESS_FAILED',
          );
          return;
        }
        print('ROOT_DENIAL_CONTROL_SKIPPED: native traversal permitted');
      } finally {
        await chmod('700');
      }
    },
    skip: Platform.isWindows ? 'Requires POSIX link and chmod fixtures' : false,
  );

  test(
    'CLI dry-run conflict returns complete planned contents and error exit',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-cli-conflict-',
      );
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString('keep');
      final out = StringBuffer();
      final err = StringBuffer();
      final exit = await CLI().run([
        'init',
        '--template=dart',
        '--root=${root.path}',
        '--dry-run',
      ], CliStreams(out, err));
      final value = jsonObject(jsonDecode(out.toString()));
      expect(exit, 2);
      expect(value['status'], 'error');
      expect(jsonObject(value['payload'])['outcome'], 'conflict');
      expect(jsonObject(value['payload'])['planned_files'], hasLength(2));
      expect(jsonObject(value['payload'])['created_paths'], isEmpty);
      expect(jsonObject(value['payload'])['conflicting_paths'], [
        'architecture.yaml',
      ]);
      expect(
        jsonObjects(value['diagnostics'])[0]['code'],
        'INIT_TARGET_EXISTS',
      );
      expect(
        jsonObjects(value['diagnostics'])[0]['recovery_hints'],
        isNotEmpty,
      );
      expect(err.toString(), '');
      expect(
        await File('${root.path}/architecture.yaml').readAsString(),
        'keep',
      );
    },
  );

  test('standalone help version and command help are text-only without policy access', () async {
    for (final args in [
      ['--help'],
      ['--version'],
      ['init', '--help'],
      ['validate', '--help'],
    ]) {
      final out = StringBuffer();
      final err = StringBuffer();
      final exit = await CLI().run(args, CliStreams(out, err));
      expect(exit, 0, reason: args.toString());
      expect(out.toString(), startsWith('archway'));
      expect(out.toString(), endsWith('\n'));
      expect(err.toString(), '');
    }
  });

  test(
    'selected policy is normalized inside exactly the selected root',
    () async {
      final parent = await Directory.systemTemp.createTemp(
        'archway-selection-',
      );
      addTearDown(() => parent.delete(recursive: true));
      final root = await Directory('${parent.path}/child').create();
      await File('${parent.path}/architecture.yaml').writeAsString(
        'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
      );
      final missingOut = StringBuffer();
      expect(
        await CLI().run([
          'validate',
          '--root',
          root.path,
        ], CliStreams(missingOut, StringBuffer())),
        2,
      );
      expect(
        jsonObjects(
          jsonObject(jsonDecode(missingOut.toString()))['diagnostics'],
        )[0]['code'],
        'POLICY_READ_FAILED',
      );
      await File('${root.path}/chosen.yaml').writeAsString(
        'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
      );
      final out = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'validate',
        '--policy=./unused/../chosen.yaml',
      ], CliStreams(out, StringBuffer()));
      expect(exit, 0);
      expect(
        jsonObject(jsonDecode(out.toString()))['policy_path'],
        'chosen.yaml',
      );
    },
  );

  test(
    'invalid root and exact-file path syntax fails before repository access',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-invalid-selection-',
      );
      addTearDown(() => root.delete(recursive: true));
      for (final policy in [
        '/tmp/policy.yaml',
        'http:policy',
        'bad<name',
        'bad>name',
        'bad|name',
        'bad"name',
        'CON',
        'aux.yaml',
        'a/LPT9.txt',
        'trailing.',
        'trailing ',
        '../policy.yaml',
        'a/../../policy.yaml',
        'C:\\policy.yaml',
        'x*',
        'x?',
        'a[0]',
        'a{b}',
        'dir/',
        'dir/.',
        '.',
        'a\u0000b',
      ]) {
        for (final args in [
          ['validate', '--policy', policy],
          ['export', '--format', 'mermaid', '--out', policy],
          ['allows', '--paths', policy, 'target'],
        ]) {
          final out = StringBuffer(), err = StringBuffer();
          final exit = await CLI().run([
            '--root',
            root.path,
            ...args,
          ], CliStreams(out, err));
          expect(exit, 64, reason: args.toString());
          final isExport = args.first == 'export';
          final value = jsonObject(
            jsonDecode((isExport ? err : out).toString()),
          );
          expect((isExport ? out : err).toString(), '');
          expect(value['status'], 'usage_error');
          expect(
            jsonObjects(value['diagnostics']).single['code'],
            'USAGE_ERROR',
          );
          if (isExport) {
            expect(jsonObject(value['payload'])['out'], isNull);
          } else {
            expect(value['payload'], isNull);
          }
          if (args.first == 'validate') {
            expect(
              jsonObjects(value['diagnostics'])[0]['message'],
              '--policy must be a portable root-relative file path.',
            );
          }
        }
      }
      final out = StringBuffer();
      expect(
        await CLI().run([
          'validate',
          '--root',
          'bad\u0000root',
        ], CliStreams(out, StringBuffer())),
        64,
      );
    },
  );

  test('CLI exact-file paths normalize Unicode NFC and separators while preserving case', () async {
    final root = await Directory.systemTemp.createTemp('archway-unicode-');
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/café').create();
    await File('${root.path}/café/Policy.yaml').writeAsString(
      'version: 5\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
    );
    final out = StringBuffer();
    final exit = await CLI().run([
      'validate',
      '--root',
      root.path,
      '--policy',
      'cafe\u0301\\Policy.yaml',
    ], CliStreams(out, StringBuffer()));
    expect(exit, 0);
    expect(
      jsonObject(jsonDecode(out.toString()))['policy_path'],
      'café/Policy.yaml',
    );
    final exportOut = StringBuffer(), exportErr = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'export',
        '--policy',
        'cafe\u0301\\Policy.yaml',
        '--format',
        'mermaid',
        '--out',
        './unused/../cafe\u0301\\Graph.mmd',
      ], CliStreams(exportOut, exportErr)),
      0,
    );
    expect(exportOut.toString(), '');
    expect(exportErr.toString(), '');
    expect(await File('${root.path}/café/Graph.mmd').exists(), true);
    final allowsOut = StringBuffer(), allowsErr = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'allows',
        '--policy',
        'cafe\u0301\\Policy.yaml',
        '--paths',
        './unused/../cafe\u0301\\From',
        'cafe\u0301\\To',
      ], CliStreams(allowsOut, allowsErr)),
      1,
    );
    final allows = jsonObject(jsonDecode(allowsOut.toString()));
    expect(allowsErr.toString(), '');
    expect(
      jsonObject(jsonObject(allows['payload'])['from'])['path'],
      'café/From',
    );
    expect(jsonObject(jsonObject(allows['payload'])['to'])['path'], 'café/To');
  });

  test('preparation failure produces null init payload with complete error transport', () async {
    final root = await Directory.systemTemp.createTemp('archway-cli-prepare-');
    addTearDown(() => root.delete(recursive: true));
    final out = StringBuffer();
    final exit = await runZoned(
      () => CLI().run([
        'init',
        '--root',
        root.path,
        '--template',
        'dart',
      ], CliStreams(out, StringBuffer())),
      zoneValues: {
        #archwayBootstrapFault: (String stage, String path) {
          if (stage == 'beforePrepare') {
            throw FileSystemException(
              'Root access denied',
              path,
              const OSError('denied', 13),
            );
          }
        },
      },
    );
    final value = jsonObject(jsonDecode(out.toString()));
    expect(exit, 2);
    expect(value['status'], 'error');
    expect(value['payload'], isNull);
    expect(value['policy_path'], isNull);
    expect(value['policy_hash'], isNull);
    expect(value['diagnostics'], isNotEmpty);
    expect(await root.list().toList(), isEmpty);
  });

  test('CLI retains write-failure outcomes and exit streams', () async {
    const target = 'architecture.yaml';
    final root = await Directory.systemTemp.createTemp(
      'archway-cli-write-fail-',
    );
    addTearDown(() => root.delete(recursive: true));
    final out = StringBuffer();
    final err = StringBuffer();
    final exit = await runZoned(
      () => CLI().run([
        'init',
        '--root',
        root.path,
        '--template',
        'dart',
      ], CliStreams(out, err)),
      zoneValues: {
        #archwayBootstrapFault: (String stage, String path) {
          if (stage == 'beforeWrite' && path == target) {
            throw FileSystemException('Injected write failure', path);
          }
        },
      },
    );
    final value = jsonObject(jsonDecode(out.toString()));
    const expected = [target];
    expect(exit, 2);
    expect(value['exit_code'], exit);
    expect(value['status'], 'error');
    expect(jsonObject(value['payload'])['outcome'], 'partial');
    expect(jsonObject(value['payload'])['created_paths'], expected);
    expect(jsonObject(value['payload'])['residual_paths'], expected);
    expect(jsonObject(value['payload'])['planned_files'], isEmpty);
    expect(value['policy_hash'], isNull);
    expect(
      jsonObjects(value['diagnostics']).map((d) => d['code']),
      containsAll(['INIT_WRITE_FAILED', 'INIT_ROLLBACK_FAILED']),
    );
    expect(err.toString(), '');
    expect(out.toString().split('\n'), hasLength(2));
  });
  test(
    'global argument failures still identify the operational command',
    () async {
      for (final args in [
        ['--root', '--bad', 'init', '--template', 'dart'],
        ['--template', 'dart', 'init'],
        ['--unknown', 'validate'],
      ]) {
        final out = StringBuffer();
        expect(await CLI().run(args, CliStreams(out, StringBuffer())), 64);
        final value = jsonObject(jsonDecode(out.toString()));
        expect(value['command'], args.contains('init') ? 'init' : 'validate');
        expect(value['payload'], isNull);
      }
    },
  );
}

// Authored wire values deliberately do not call a production diagnostic factory.
// ignore: number-of-parameters
Map<String, Object?> _diagnostic(
  String code,
  String message, {
  String severity = 'error',
  String? path,
  String? project,
  String? pointer,
  Map<String, Object?>? range,
  List<String> hints = const [],
}) => {
  'code': code,
  'severity': severity,
  'message': message,
  'rule_pointer': pointer,
  'source_range': range,
  'project_id': project,
  'path': path,
  'recovery_hints': hints,
};

const _failureCases = [
  (['check', '--detail', 'invalid'], 'usage_error', 64),
  (['skill', 'sync', '--bad'], 'usage_error', 64),
  (['export', '--format', 'invalid'], 'usage_error', 64),
  (['validate', '--policy', 'missing.yaml'], 'error', 2),
  (['export', '--format', 'mermaid'], 'invalid_policy', 2),
  (['check'], 'invalid_policy', 2),
];
void _failureVersions() {
  for (final (args, status, exit) in _failureCases) {
    test('JSON v7 on $status for $args', () async {
      final (code, frame) = await _runRejectedCommand(args);
      expect(code, exit);
      expect(frame['status'], status);
      expect(frame['command'], args.first);
      expect(frame['schema_version'], 7);
      expect(jsonObject(frame['tool_versions'])['projects'], isEmpty);
      expect(frame['diagnostics'], isNotEmpty);
    });
  }
}

Future<(int, Map<String, Object?>)> _runRejectedCommand(
  List<String> args,
) async {
  final root = await Directory.systemTemp.createTemp('archway-error-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml').writeAsString(
    'version: 5\nprojects: [{id: app, adapter: unknown, package_roots: [./]}]\n'
    'subsystems: []\nscope: []\nexclude: []\nnodes: []\n',
  );
  final out = StringBuffer(), err = StringBuffer();
  final code = await CLI().run([
    '--root',
    root.path,
    ...args,
  ], CliStreams(out, err));
  final exporting = args.first == 'export';
  expect((exporting ? out : err).isEmpty, isTrue);
  final raw = (exporting ? err : out).toString();
  expect(raw.split('\n'), hasLength(2));
  final frame = jsonObject(jsonDecode(raw));
  return (code, frame);
}
