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
import 'package:archway/src/inspection/report.dart' show Report;
import 'package:test/test.dart';
import 'package:crypto/crypto.dart';

import '../tool/validation/json_schema.dart';
import '../contracts/json/entrypoint_oracle.dart' show verifyLinked;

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
    'empty direct rules preserve real query and check fields in JSON3',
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
          ['check'],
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
    final text = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'check',
        '--format=text',
      ], CliStreams(text, err)),
      1,
    );
    expect(text.toString(), contains('lib/app/future.dart'));
    expect(text.toString(), contains('/forbidden_dependencies/boundary'));
  });
  test('grouped check text expands to every finalized JSON diagnostic', () {
    final paths = [
      for (var index = 0; index < 200; index++)
        'lib/failed_${index.toString().padLeft(3, '0')}.dart',
    ];
    final assignments = [
      for (final path in paths)
        _textDiagnostic(
          'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
          'Source assignment is failed.',
          path: path,
        ),
      _textDiagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/hint.dart',
        hints: ['Repair A.', 'Repair B.'],
      ),
      _textDiagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/reversed.dart',
        hints: ['Repair B.', 'Repair A.'],
      ),
      _textDiagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/scope.dart',
      ),
    ];
    final independent = [
      _textDiagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/complete.dart',
      ),
      _textDiagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Project discovery failed.',
        project: 'alpha',
        hints: ['Prepare alpha outside check.'],
      ),
      _textDiagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Pruned directory "lib/pruned/".',
        path: 'lib/pruned',
      ),
      _textDiagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Source assignment is failed.',
        path: 'lib/anchored.dart',
        project: 'alpha',
      ),
      _textDiagnostic(
        'ANALYSIS_CONTEXT_DISCOVERY_FAILED',
        'Repeated context "one" disagrees.',
        project: 'alpha',
      ),
      _textDiagnostic(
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
        _textDiagnostic(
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
        _textDiagnostic(
          'POLICY_WARNING',
          'Independent warning.',
          pointer: '/nodes',
          hints: ['Review warning.'],
          severity: 'warning',
        ),
      ],
      'tool_errors': [
        _textDiagnostic(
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
      _textDiagnostic(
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
    for (final text in [false, true, false, true]) {
      final out = StringBuffer(), err = StringBuffer();
      expect(CliRenderer(CliStreams(out, err), text: text).write(outcome), 2);
      expect(err.toString(), '');
      captures.add(out.toString());
    }
    expect(captures[0], captures[2]);
    expect(captures[1], captures[3]);
    expect(jsonEncode(payload), before);
    final wire = jsonObject(jsonDecode(captures.first));
    expect(wire['payload'], payload);
    final text = captures[1];
    expect(text, startsWith('check: incomplete\nPolicy: chosen.yaml\n'));
    expect(text, contains('Files: 206; analyzed: 1; edges: 1'));
    expect(text, contains('Failed assignments: 204'));
    expect(
      text,
      contains(
        '    Files: 200\n${paths.map((path) => '    Path: $path\n').join()}',
      ),
    );
    const groupMarker = '    Files: 200\n    Path: lib/failed_000.dart\n';
    expect(RegExp(RegExp.escape(groupMarker)).allMatches(text), hasLength(1));
    final groupOffset = text.indexOf(groupMarker);
    for (final causeMarker in const [
      'DART_OPTIONS_INVALID: Invalid options.',
      'ANALYSIS_CONTEXT_DISCOVERY_FAILED: Source assignment is failed.\n'
          '    Path: lib/complete.dart\n',
      'ANALYSIS_CONTEXT_DISCOVERY_FAILED: Project discovery failed.',
      'ANALYSIS_CONTEXT_DISCOVERY_FAILED: Pruned directory "lib/pruned/".',
      'ANALYSIS_CONTEXT_DISCOVERY_FAILED: Source assignment is failed.\n'
          '    Path: lib/anchored.dart\n',
      'ANALYSIS_CONTEXT_DISCOVERY_FAILED: Repeated context "one" disagrees.',
      'UNRESOLVED_IMPORT: Unresolved URI "absent.dart".',
    ]) {
      expect(RegExp(RegExp.escape(causeMarker)).allMatches(text), hasLength(1));
      expect(
        text.indexOf(causeMarker),
        lessThan(groupOffset),
        reason: causeMarker,
      );
    }
    const violationMarker = 'DEPENDENCY_NOT_ALLOWED: Denied edge.';
    expect(
      RegExp(RegExp.escape(violationMarker)).allMatches(text),
      hasLength(1),
    );
    expect(groupOffset, lessThan(text.indexOf(violationMarker)));
    expect(
      RegExp('Source assignment is failed[.]').allMatches(text),
      hasLength(6),
    );
    final expected = <String>[
      for (final row in envelopeRows) jsonEncode(['diagnostics', row]),
      for (final MapEntry(key: channel, value: rows) in channels.entries)
        for (final row in rows) jsonEncode([channel, row]),
    ]..sort();
    expect(_expandedTextRows(text), expected);
  });
  test('examples report all original rows in both validating views and isolate queries', () async {
    final root = await Directory.systemTemp.createTemp('archway-cli-examples-');
    addTearDown(() => root.delete(recursive: true));
    const name = 'chosen.yaml';
    final policy = File('${root.path}/$name');
    const base = """
version: 3
projects: []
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
        for (final text in [false, true]) {
          final out = StringBuffer(), err = StringBuffer();
          expect(
            await CLI().run([
              '--root',
              root.path,
              command,
              '--policy',
              name,
              if (text) '--format=text',
            ], CliStreams(out, err)),
            failed ? 2 : 0,
            reason: '$command $text: $out',
          );
          expect(err.toString(), '');
          if (text) {
            expect(out.toString(), contains(name));
            expect(out.toString(), contains(failed ? 'invalid_policy' : 'ok'));
            if (failed) {
              for (final pointer in [
                '/examples/0',
                '/examples/2',
                '/examples/3',
              ]) {
                expect(out.toString(), contains(pointer));
              }
              expect(out.toString(), isNot(contains('/examples/1')));
              expect(out.toString(), contains('expected denied/not_allowed'));
              expect(
                out.toString(),
                contains('actual denied/target_not_public'),
              );
            }
          } else {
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
  test('explicit text is admitted only for validate and check before policy access', () async {
    final root = await Directory.systemTemp.createTemp('archway-text-format-');
    addTearDown(() => root.delete(recursive: true));
    const policyName = 'architecture.yaml';
    final policy = File('${root.path}/$policyName');
    await policy.writeAsString(
      'version: 3\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
    );
    var typeRequests = 0, fileRequests = 0;
    final outerZone = Zone.current;
    await IOOverrides.runZoned(
      () async {
        for (final command in ['validate', 'check']) {
          for (final format in [
            ['--format', 'text'],
            ['--format=text'],
          ]) {
            final out = StringBuffer(), err = StringBuffer();
            expect(
              await CLI().run([
                '--root',
                root.path,
                command,
                ...format,
              ], CliStreams(out, err)),
              0,
              reason: '$command $format: $out',
            );
            expect(err.toString(), '');
          }
          final help = StringBuffer();
          expect(
            await CLI().run([
              command,
              '--help',
            ], CliStreams(help, StringBuffer())),
            0,
          );
          expect(help.toString(), contains('[--format text]'));
        }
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
            '--format=text',
          ], CliStreams(missing, StringBuffer())),
          2,
        );
        expect(missing.toString(), contains('POLICY_READ_FAILED'));
        expect(typeRequests, greaterThan(0));
        typeRequests = 0;
        fileRequests = 0;
        for (final args in [
          ['validate', '--format=json'],
          ['check', '--format=mermaid'],
          ['validate', '--format=text', '--format', 'text'],
          ['check', '--format=text', '--out=report.txt'],
          ['validate', '--format=text', '--help'],
          ['owner', 'lib/a.dart', '--format=text'],
          ['node', '--format=text'],
          ['subsystem', '--format=text'],
          ['allows', 'a', 'b', '--format=text'],
          ['init', '--format=text'],
          ['export', '--format=text'],
        ]) {
          final out = StringBuffer(), err = StringBuffer();
          expect(
            await CLI().run([
              '--root',
              root.path,
              ...args,
            ], CliStreams(out, err)),
            64,
            reason: args.toString(),
          );
          final value = jsonObject(
            jsonDecode(
              args.first == 'export' ? err.toString() : out.toString(),
            ),
          );
          expect(value['status'], 'usage_error');
          expect(value['resolved_root'], isNull);
          expect(value['policy_hash'], isNull);
          expect(
            jsonObjects(value['diagnostics']).single['code'],
            'USAGE_ERROR',
          );
          expect(typeRequests, 0, reason: args.toString());
          expect(fileRequests, 0, reason: args.toString());
          expect(await root.list().toList(), isEmpty);
        }
      },
      fseGetType: (path, followLinks) {
        if (Uri.file(path).pathSegments.last == policyName) typeRequests++;
        return outerZone.run(
          () => FileSystemEntity.type(path, followLinks: followLinks),
        );
      },
      createFile: (path) {
        if (Uri.file(path).pathSegments.last == policyName) fileRequests++;
        return outerZone.run(() => File(path));
      },
    );
  });
  test('text results retain operational status, policy attribution and check channels', () async {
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
      '$dartPolicy\nforbidden_reachability:\n  unused:\n    from: [{path: lib/app/main.dart}]\n    to: [{path: lib/core/private.dart}]\n    ignore_edges: [{from: lib/app/main.dart, to: {path: lib/app/main.dart}}]\n',
    );
    final observedChannels = <String>{};
    // One matched JSON/text observation keeps status, summary and diagnostic
    // assertions together at CLI.run; splitting it would duplicate fixture
    // selection or obscure which completed outcome each assertion compares.
    // ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
    Future<void> compare(
      String command,
      String status,
      int expectedExit, {
      bool expectHostedProvenanceFailure = false,
    }) async {
      final args = ['--root', root.path, command, '--policy=selected.yaml'];
      final json = StringBuffer(), jsonErr = StringBuffer();
      expect(
        await CLI().run(args, CliStreams(json, jsonErr)),
        expectedExit,
        reason: json.toString(),
      );
      final value = jsonObject(jsonDecode(json.toString()));
      expect(schema.errors(value), isEmpty);
      expect(value['status'], status);
      final text = StringBuffer(), err = StringBuffer();
      expect(
        await CLI().run([...args, '--format=text'], CliStreams(text, err)),
        expectedExit,
      );
      expect(err.toString(), '');
      expect(jsonErr.toString(), '');
      expect(text.toString(), startsWith('$command: $status\n'));
      expect(text.toString(), contains('Policy: selected.yaml\n'));
      expect(text.toString(), endsWith('\n'));
      final payload = value['payload'];
      if (payload is Map<String, Object?>) {
        expect(
          text.toString(),
          contains(
            'Projects: ${payload['projects']}; nodes: ${payload['nodes']}',
          ),
        );
        if (command == 'check') {
          expect(
            text.toString(),
            contains('Analysis complete: ${payload['analysis_complete']}'),
          );
          final observed = jsonObject(payload['observed']);
          expect(
            text.toString(),
            contains(
              'Files: ${observed['files']}; analyzed: ${observed['analyzed_files']}; edges: ${observed['edges']}',
            ),
          );
          expect(text.toString(), contains('Coverage:'));
        }
      }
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
      if (expectHostedProvenanceFailure) {
        expect(jsonObject(jsonObject(payload)['observed'])['edges'], 3);
        final unresolved = jsonObjects(channels['unknowns'])
            .where((row) => row['code'] == 'UNRESOLVED_IMPORT')
            .toList();
        expect(unresolved.map((row) => row['recovery_hints']), [hints, hints]);
        final blocks = text.toString().split(
          RegExp(r'(?=  (?:error|warning|info) )'),
        );
        final gaps = blocks
            .where((block) => block.startsWith('  error UNRESOLVED_IMPORT:'))
            .toList();
        expect(gaps, hasLength(2));
        for (var index = 0; index < gaps.length; index++) {
          expect(gaps[index], contains('    Project: app\n'));
          expect(gaps[index], contains('    Path: lib/app/main.dart\n'));
          expect(
            gaps[index],
            contains(
              '    Source: lib/app/main.dart:${index + 1}:1-${index + 1}:45\n',
            ),
          );
          expect(
            gaps[index],
            contains(
              "Dart directive URI 'package:collection/collection.dart' at branch 0 has unproven target provenance: installed version conflicts with selected metadata; installed version conflicts with selected metadata.",
            ),
          );
          expect(
            gaps[index],
            contains('    Hint: ${hints[0]}\n    Hint: ${hints[1]}\n'),
          );
        }
        final denial = blocks.singleWhere(
          (block) => block.startsWith('  error DEPENDENCY_NOT_ALLOWED:'),
        );
        expect(denial, contains('    Project: app\n'));
        expect(denial, contains('    Policy: selected.yaml#/nodes/0/allows\n'));
        expect(denial, contains('    Source: lib/app/main.dart:3:1-3:31\n'));
        expect(denial, isNot(contains('    Hint:')));
      }
      for (final entry in channels.entries) {
        final rows = jsonObjects(entry.value);
        if (rows.isNotEmpty) {
          observedChannels.add(entry.key);
          expect(text.toString(), contains('${entry.key}:\n'));
        }
        for (final row in rows) {
          expect(
            text.toString(),
            contains('${row['severity']} ${row['code']}: ${row['message']}'),
          );
          if (row['path'] != null) {
            expect(text.toString(), contains(row['path']));
          }
          if (row['rule_pointer'] != null) {
            expect(
              text.toString(),
              contains('selected.yaml#${row['rule_pointer']}'),
            );
          }
          if (row['source_range'] case final Map<String, Object?> range) {
            final start = jsonObject(range['start']),
                end = jsonObject(range['end']);
            expect(
              text.toString(),
              contains(
                '${range['path']}:${start['line']}:${start['column']}-${end['line']}:${end['column']}',
              ),
            );
          }
        }
      }
    }

    await compare('validate', 'ok', 0);
    await compare(
      'check',
      'incomplete',
      2,
      expectHostedProvenanceFailure: true,
    );
    await File('${root.path}/lib/app/main.dart')
        .writeAsString("import '../core/private.dart';\n");
    await compare('check', 'negative', 1);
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
      final text = StringBuffer(), err = StringBuffer();
      expect(
        await CLI().run([
          'validate',
          '--root=${root.path}/cycle',
          '--format=text',
        ], CliStreams(text, err)),
        2,
      );
      expect(text.toString(), startsWith('validate: error\n'));
      expect(text.toString(), contains('error ROOT_ACCESS_FAILED:'));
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
      ], CliStreams(out, err));
      final expectedExit = incomplete ? 2 : (active && !warningOnly ? 1 : 0);
      expect(exit, expectedExit, reason: mode);
      expect(err.toString(), '');
      expect(out.toString().endsWith('\n'), true);
      expect(out.toString().split('\n'), hasLength(2));
      final value = jsonObject(jsonDecode(out.toString()));
      expect(schema.errors(value), isEmpty);
      expect(value['schema_version'], 3);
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
  test('CLI selected declarations retain JSON3 attribution with incomplete precedence', () async {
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
  test('CLI package deny preserves exact JSON3 attribution and incomplete precedence', () async {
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
      ], CliStreams(out, err));
      expect(exit, incomplete ? 2 : 1);
      expect(err.toString(), '');
      expect(out.toString().split('\n'), hasLength(2));
      final value = jsonObject(jsonDecode(out.toString()));
      expect(schema.errors(value), isEmpty);
      expect(value['schema_version'], 3);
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
      final root = await Directory.systemTemp.createTemp('archway-check-cli-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 3\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
      );
      final stdout = StringBuffer(), stderr = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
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
        ).single['kind'],
        'policy',
      );
    },
  );
  test(
    'CLI init emits one complete JSON result and creates its two files',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-cli-');
      addTearDown(() => root.delete(recursive: true));
      final out = StringBuffer();
      final err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'init',
        '--template',
        'dart',
      ], CliStreams(out, err));
      expect(exit, 0);
      expect(err.toString(), '');
      expect(out.toString().split('\n'), hasLength(2));
      final value = jsonObject(jsonDecode(out.toString()));
      expect(schema.errors(value), isEmpty);
      expect(value['command'], 'init');
      expect(value['schema_version'], 3);
      expect(value['resolved_root'], await root.resolveSymbolicLinks());
      expect(value['policy_path'], isNull);
      expect(value['policy_hash'], isNull);
      expect(value['status'], 'ok');
      expect(value['exit_code'], exit);
      expect(value['diagnostics'], isEmpty);
      expect(value['tool_versions'], {
        'archway': archwayVersion,
        'dart_adapter': null,
        'dart_sdk': null,
      });
      expect(value['payload'], {
        'template': 'dart',
        'dry_run': false,
        'outcome': 'created',
        'planned_paths': ['architecture.yaml', 'ARCHITECTURE.md'],
        'planned_files': <Object?>[],
        'created_paths': ['architecture.yaml', 'ARCHITECTURE.md'],
        'residual_paths': <Object?>[],
        'conflicting_paths': <Object?>[],
      });
      expect(await root.list().length, 2);
    },
  );
  test('CLI validates the exact init result with counts, hash and warning', () async {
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
      'sha256:2fa64aa88a8096e052a7ffd352ae4c62a259ca408be28af134d97d755ccb14b9',
    );
    expect(value['payload'], {'policy_valid': true, 'projects': 0, 'nodes': 0});
    expect(value['diagnostics'], [
      {
        'code': 'EMPTY_PLAN',
        'severity': 'warning',
        'message': 'The policy has no projects or nodes.',
        'rule_pointer': null,
        'source_range': null,
        'project_id': null,
        'path': null,
        'recovery_hints': <Object?>[],
      },
    ]);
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
        'version: 3\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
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
        'version: 3\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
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
        'version: 3\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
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
      'version: 3\nsubsystems: []\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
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
    expect(
      jsonObject(
        jsonObject(jsonDecode(exportErr.toString()))['payload'],
      )['out'],
      'café/Graph.mmd',
    );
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

  test(
    'diagnostics sort by path while init outcomes keep the fixed target order',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-cli-sort-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString('policy');
      await File('${root.path}/ARCHITECTURE.md').writeAsString('guide');
      final out = StringBuffer();
      expect(
        await CLI().run([
          'init',
          '--root',
          root.path,
          '--template',
          'dart',
        ], CliStreams(out, StringBuffer())),
        2,
      );
      final value = jsonObject(jsonDecode(out.toString()));
      expect(jsonObjects(value['diagnostics']).map((d) => d['path']), [
        'ARCHITECTURE.md',
        'architecture.yaml',
      ]);
      expect(jsonObject(value['payload'])['conflicting_paths'], [
        'architecture.yaml',
        'ARCHITECTURE.md',
      ]);
    },
  );

  test(
    'CLI retains full first and second write-failure outcomes and exit streams',
    () async {
      for (final target in ['architecture.yaml', 'ARCHITECTURE.md']) {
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
        final expected = target == 'architecture.yaml'
            ? ['architecture.yaml']
            : ['architecture.yaml', 'ARCHITECTURE.md'];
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
      }
    },
  );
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
Map<String, Object?> _textDiagnostic(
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

// Parse the public display grammar, expanding each complete path list back to
// wire rows. This independent decoder detects missing and misassociated fields.
// One streaming state machine must keep the current channel, row and full path
// list together to catch field misassociation; splitting states obscures the oracle.
// ignore: halstead-volume
List<String> _expandedTextRows(String text) {
  final rows = <String>[];
  String? channel;
  Map<String, Object?>? row;
  var paths = <String>[];
  void finish() {
    final current = row;
    if (current == null) return;
    for (final path in paths.isEmpty ? <String?>[null] : paths) {
      rows.add(
        jsonEncode([
          channel,
          {...current, 'path': path},
        ]),
      );
    }
  }

  for (final line in const LineSplitter().convert(text)) {
    final heading = RegExp(
      r'^(diagnostics|tool_errors|unknowns|violations|warnings):$',
    ).firstMatch(line);
    final diagnostic = RegExp(r'^  (\S+) (\S+): (.*)$').firstMatch(line);
    if (heading != null) {
      finish();
      row = null;
      channel = heading[1];
    } else if (diagnostic != null) {
      finish();
      paths = [];
      row = _textDiagnostic(
        diagnostic[2] as String,
        diagnostic[3] as String,
        severity: diagnostic[1] as String,
        hints: [],
      );
    } else if (row case final current?) {
      _readTextField(current, paths, line);
    }
  }
  finish();
  return rows..sort();
}

void _readTextField(Map<String, Object?> row, List<String> paths, String line) {
  final field = RegExp(r'^    (Path|Project|Policy|Hint|Source): (.*)$')
      .firstMatch(line);
  if (field == null) return;
  final value = field[2] as String;
  switch (field[1]) {
    case 'Path':
      paths.add(value);
    case 'Project':
      row['project_id'] = value;
    case 'Policy':
      row['rule_pointer'] = value.split('#').skip(1).join('#');
    case 'Hint':
      (row['recovery_hints'] as List<String>).add(value);
    case 'Source':
      row['source_range'] = _readTextRange(value);
  }
}

Map<String, Object?> _readTextRange(String value) {
  final span = RegExp(
    r'^(.*):(\d+):(\d+)-(\d+):(\d+)$',
  ).firstMatch(value) as RegExpMatch;
  return {
    'path': span[1],
    'start': {
      'line': int.parse(span[2] as String),
      'column': int.parse(span[3] as String),
    },
    'end': {
      'line': int.parse(span[4] as String),
      'column': int.parse(span[5] as String),
    },
  };
}
