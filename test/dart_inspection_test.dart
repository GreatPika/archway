import 'package:archway/src/inspection/inspection_adapter_binding.dart';
// Explicit composition, native capability bounds and scoped async observation
// require these direct imports at the owning Inspection seam.
// ignore_for_file: number-of-imports, number-of-external-imports

import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/adapters/dart/directives.dart';
import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/dart/resources.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/inspection/ranked_reads.dart';
import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
// Observe original branch getters at the pinned analyzer boundary.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/driver_based_analysis_context.dart';
// Observe original branch getters at the pinned analyzer boundary.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/file_state.dart' as state;
// The direct acquisition seam uses the real prepared SDK.
// ignore: implementation_imports
import 'package:analyzer/src/dart/sdk/sdk.dart';

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import '../contracts/json/entrypoint_oracle.dart' show verifyLinked;

// Capability inputs come from the locked dependency, not production admission.
// ignore: implementation_imports
import 'package:analyzer/src/dart/analysis/experiments.dart';

import 'support/dart_context_trace.dart';
import 'support/dart_fixture.dart';
import 'support/dart_package_fixtures.dart' show hostedFixture;
import 'support/json_values.dart';

// Actual analyzer contexts retain exact directive spans and known violations
// through sibling failure, conditionals and part-owner gaps. Prepared mapping,
// language and SDK controls forbid unsupported evidence from becoming clean.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  test(
    'serial conditional imports stop before the next branch on cancellation',
    () async {
      final acquired = await _conditionalImportAcquisition();
      await acquired.directives.collect(
        acquired.parsed,
        acquired.context,
        acquired.recorder,
        (
          observe: null,
          cancelled: () => acquired.evidence.facts.isNotEmpty,
          scheduleNamespace: null,
        ),
      );
      expect(acquired.directives.complete, false);
      expect(acquired.reads, [0]);
      expect(acquired.evidence.facts.map((fact) => fact.branch), [0]);
      expect(acquired.evidence.facts.single.specifier, 'branch0.dart');
      expect(acquired.evidence.unknowns, isEmpty);
      expect(acquired.evidence.toolErrors, isEmpty);
    },
  );

  test(
    'conditional imports honour cancellation after the first branch getter',
    () async {
      var cancelled = false;
      final acquired = await _conditionalImportAcquisition(
        onRead: (_) => cancelled = true,
      );
      await acquired.directives.collect(
        acquired.parsed,
        acquired.context,
        acquired.recorder,
        (
          observe: null,
          cancelled: () => cancelled,
          scheduleNamespace: (run) => run(),
        ),
      );
      expect(acquired.directives.complete, false);
      expect(acquired.reads, [0]);
      expect(acquired.evidence.facts, isEmpty);
      expect(acquired.evidence.unknowns, isEmpty);
      expect(acquired.evidence.toolErrors, isEmpty);
    },
  );

  for (final cancelAtBarrier in [true, false]) {
    test(
      cancelAtBarrier
          ? 'conditional imports stop reading at the cancelled batch barrier'
          : 'conditional imports resume in source order after the batch barrier',
      () async {
        final acquired = await _conditionalImportAcquisition();
        final barrier = Completer<void>();
        final release = Completer<void>();
        var cancelled = false;
        final collection = acquired.directives.collect(
          acquired.parsed,
          acquired.context,
          acquired.recorder,
          (
            observe: null,
            cancelled: () => cancelled,
            scheduleNamespace: (run) async {
              final complete = await run();
              if (!barrier.isCompleted) {
                barrier.complete();
                await release.future;
              }
              return complete;
            },
          ),
        );
        await barrier.future;
        try {
          expect(acquired.reads, List.generate(24, (branch) => branch));
          expect(
            acquired.evidence.facts.map((fact) => fact.branch),
            List.generate(24, (branch) => branch),
          );
        } finally {
          cancelled = cancelAtBarrier;
          release.complete();
          await collection;
        }
        expect(acquired.directives.complete, !cancelAtBarrier);
        final expected = List.generate(
          cancelAtBarrier ? 24 : 25,
          (branch) => branch,
        );
        expect(acquired.evidence.facts.map((fact) => fact.branch), expected);
        expect(
          acquired.evidence.facts.map((fact) => fact.specifier),
          expected.map((branch) => 'branch$branch.dart'),
        );
        expect(acquired.reads, expected);
        expect(acquired.evidence.unknowns, isEmpty);
        expect(acquired.evidence.toolErrors, isEmpty);
      },
    );
  }

  test(
    'wide imports retain distinct sibling targets across a missing branch',
    () async {
      final names = [for (var i = 0; i < 32; i++) 'item$i.dart'];
      final root = await dartFixture(
        main: [
          for (final name in names.take(23)) "import '$name';",
          "import 'dart:io' if (dart.library.html) 'missing.dart';",
          for (final name in names.skip(23)) "export '$name';",
        ].join('\n'),
      );
      for (final name in names) {
        await File('${root.path}/lib/app/$name').create();
      }
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['tool_errors'], isEmpty);
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(
        edges.map((edge) {
          final target = jsonObject(edge['resolution']);
          return (edge['specifier'], target['kind'], target['path']);
        }),
        [
          for (final name in names.take(23)) (name, 'local', 'lib/app/$name'),
          ('dart:io', 'builtin', null),
          ('missing.dart', 'unresolved', null),
          for (final name in names.skip(23)) (name, 'local', 'lib/app/$name'),
        ],
      );
      expect(
        jsonObjects(report.payload['unknowns']).single['code'],
        'UNRESOLVED_IMPORT',
      );
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    },
  );

  test(
    'repeat checks detect same-size edits and newly added sources',
    () async {
      final root = await dartFixture(main: 'class A {}\n');
      final file = File('${root.path}/lib/app/main.dart');
      final stamp = file.lastModifiedSync();
      Future<bool> Function()? replay;
      Future<void> run() async {
        replay = null;
        final cli = CLI(onCheckedInputs: (check) => replay = check);
        final result = await cli.run([
          '--root',
          root.path,
          'check',
          '--detail',
          'full',
        ], CliStreams(StringBuffer(), StringBuffer()));
        expect(result, 0);
      }

      await run();
      expect(await replay?.call(), isTrue);
      file.writeAsStringSync('class B {}\n');
      file.setLastModifiedSync(stamp);
      expect(await replay?.call(), isFalse);
      await run();
      expect(await replay?.call(), isTrue);
      File('${root.path}/lib/app/more.dart').createSync();
      expect(await replay?.call(), isFalse);
    },
  );

  test(
    'ordered edges survive a window refill and a later parse error',
    () async {
      final root = await dartFixture(main: '');
      final app = Directory('${root.path}/lib/app');
      for (var i = 0; i < 132; i++) {
        final name = i.toString().padLeft(3, '0');
        final content = switch (i) {
          0 => "import 'f005.dart';\n",
          120 => "import 'f000.dart';\nexport 'f001.dart';\n",
          129 => "import 'f002.dart';\n",
          130 => "import 'f003.dart';\nclass Broken {\n",
          131 => "import 'f004.dart';\n",
          _ => '',
        };
        await File('${app.path}/f$name.dart').writeAsString(content);
      }
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.payload['tool_errors'], isEmpty);
      final errors = jsonObjects(report.payload['unknowns']);
      expect(errors.map((row) => (row['path'], row['code'])), [
        ('lib/app/f130.dart', 'DART_PARSE_ERROR'),
      ]);
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(edges.map((edge) => (edge['source'], edge['specifier'])), [
        ('lib/app/f000.dart', 'f005.dart'),
        ('lib/app/f120.dart', 'f000.dart'),
        ('lib/app/f120.dart', 'f001.dart'),
        ('lib/app/f129.dart', 'f002.dart'),
        ('lib/app/f130.dart', 'f003.dart'),
        ('lib/app/f131.dart', 'f004.dart'),
      ]);
    },
  );

  test('path-only direct ban survives confirmed unowned target', () async {
    final root = await dartFixture(
      main: "import '../orphan.dart';\n",
      policy:
          '$dartPolicy\nforbidden_dependencies:\n  orphan:\n    from: [{path: lib/app/}]\n    to: [{path: lib/orphan.dart}]\n',
    );
    final out = StringBuffer(), err = StringBuffer();
    expect(
      await CLI().run([
        '--root',
        root.path,
        'allows',
        '--paths',
        'lib/app/main.dart',
        'lib/orphan.dart',
      ], CliStreams(out, err)),
      1,
    );
    final payload = jsonObject(
      jsonObject(jsonDecode(out.toString()))['payload'],
    );
    expect(
      [payload['policy_decision'], payload['reason'], payload['rule_pointer']],
      ['undetermined', 'ownership_unknown', null],
    );
    await File('${root.path}/lib/orphan.dart')
        .writeAsString('class Orphan {}\n');
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => [row['code'], row['rule_pointer']]),
      unorderedEquals([
        ['DEPENDENCY_FORBIDDEN', '/forbidden_dependencies/orphan'],
        ['LOCAL_TARGET_UNOWNED', null],
        ['SOURCE_UNOWNED', null],
      ]),
    );
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'DEPENDENCY_FORBIDDEN')
          .single['source_range'],
      {
        'path': 'lib/app/main.dart',
        'start': {'line': 1, 'column': 1},
        'end': {'line': 1, 'column': 25},
      },
    );
  });
  test('direct rules attribute conditional arms and both part directions', () async {
    final root = await dartFixture(
      main:
          "import '../core/private.dart' if (dart.library.io) '../core/other.dart';\n"
          "import 'missing.dart';\nexport '../core/private.dart';\npart 'piece.dart';\n",
      policy:
          '$dartPolicy\nforbidden_dependencies:\n  all_local:\n    from: [{path: lib/}]\n    to: [{path: lib/}]\n  indirect:\n    from: [{path: lib/app/a.dart}]\n    to: [{path: lib/app/c.dart}]\nforbidden_reachability:\n  indirect:\n    from: [{path: lib/app/a.dart}]\n    to: [{path: lib/app/c.dart}]\n',
    );
    await File('${root.path}/lib/core/other.dart')
        .writeAsString('class Other {}\n');
    await File('${root.path}/lib/app/piece.dart')
        .writeAsString("part of 'main.dart';\n");
    await File('${root.path}/lib/app/a.dart')
        .writeAsString("import 'b.dart';\n");
    await File('${root.path}/lib/app/b.dart')
        .writeAsString("import 'c.dart';\n");
    await File('${root.path}/lib/app/c.dart').writeAsString('class C {}\n');
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final direct = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'DEPENDENCY_FORBIDDEN');
    expect(
      direct.map(
        (row) => [row['path'], row['rule_pointer'], row['source_range']],
      ),
      [
        for (final (source, line, end) in [
          ('lib/app/a.dart', 1, 17),
          ('lib/app/b.dart', 1, 17),
          ('lib/app/main.dart', 1, 73),
          ('lib/app/main.dart', 1, 73),
          ('lib/app/main.dart', 3, 31),
          ('lib/app/main.dart', 4, 19),
          ('lib/app/piece.dart', 1, 21),
        ])
          [
            source,
            '/forbidden_dependencies/all_local',
            {
              'path': source,
              'start': {'line': line, 'column': 1},
              'end': {'line': line, 'column': end},
            },
          ],
      ],
    );
    expect(direct.map((row) => row['dependency']), [
      for (final (source, target, owner, kind, branch) in [
        ('lib/app/a.dart', 'lib/app/b.dart', 'app', 'import', 0),
        ('lib/app/b.dart', 'lib/app/c.dart', 'app', 'import', 0),
        ('lib/app/main.dart', 'lib/core/other.dart', 'core', 'import', 1),
        ('lib/app/main.dart', 'lib/core/private.dart', 'core', 'import', 0),
        ('lib/app/main.dart', 'lib/core/private.dart', 'core', 'export', 0),
        ('lib/app/main.dart', 'lib/app/piece.dart', 'app', 'part', null),
        ('lib/app/piece.dart', 'lib/app/main.dart', 'app', 'part_of', null),
      ])
        {
          'source': source,
          'target': target,
          'source_module_id': 'app',
          'target_module_id': owner,
          'kind': kind,
          'branch': branch,
        },
    ]);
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
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN'),
      [
        {
          'witness': [
            for (final (source, target) in [
              ('lib/app/a.dart', 'lib/app/b.dart'),
              ('lib/app/b.dart', 'lib/app/c.dart'),
            ])
              {
                'dependency': {
                  'source': source,
                  'target': target,
                  'source_module_id': 'app',
                  'target_module_id': 'app',
                  'kind': 'import',
                  'branch': 0,
                },
                'project_id': 'app',
                'context_id': context,
                'source_range': {
                  'path': source,
                  'start': {'line': 1, 'column': 1},
                  'end': {'line': 1, 'column': 17},
                },
              },
          ],
          'code': 'REACHABILITY_FORBIDDEN',
          'severity': 'error',
          'message':
              'Forbidden reachability rule "indirect": "lib/app/a.dart" → "lib/app/b.dart" → "lib/app/c.dart". Edges: "lib/app/a.dart":1:1-1:17 (project "app", context "$context"); "lib/app/b.dart":1:1-1:17 (project "app", context "$context").',
          'rule_pointer': '/forbidden_reachability/indirect',
          'path': 'lib/app/a.dart',
          'project_id': 'app',
          'source_range': {
            'path': 'lib/app/a.dart',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 17},
          },
          'recovery_hints': <String>[],
        },
      ],
    );
    expect(
      direct.map((row) => row['message']),
      containsAll([
        contains('lib/core/private.dart'),
        contains('lib/core/other.dart'),
        contains('lib/app/piece.dart'),
        contains('lib/app/main.dart'),
      ]),
    );
  });
  test('structural direct findings distinguish identical self arms and parts', () async {
    final root = await dartFixture(
      main: "import './main.dart' if (dart.library.io) './main.dart';\npart 'piece.dart';\n",
      policy:
          '$dartPolicy\nstructure: {strict_libraries: true, forbid_self_dependencies: true}\n',
    );
    await File('${root.path}/lib/app/piece.dart')
        .writeAsString("part of 'main.dart';\n");
    for (final detail in [
      <String>[],
      ['--detail', 'full'],
    ]) {
      final output = StringBuffer();
      expect(
        await CLI().run([
          '--root',
          root.path,
          'check',
          ...detail,
        ], CliStreams(output, StringBuffer())),
        1,
        reason: output.toString(),
      );
      final payload = jsonObject(
        jsonObject(jsonDecode(output.toString()))['payload'],
      );
      expect(
        jsonObjects(payload['violations'])
            .map((row) => [row['code'], row['dependency']]),
        [
          for (final code in ['SELF_DEPENDENCY'])
            for (final branch in [0, 1])
              [
                code,
                {
                  'source': 'lib/app/main.dart',
                  'target': 'lib/app/main.dart',
                  'source_module_id': 'app',
                  'target_module_id': 'app',
                  'kind': 'import',
                  'branch': branch,
                },
              ],
          [
            'LIBRARY_PART_FORBIDDEN',
            {
              'source': 'lib/app/main.dart',
              'target': 'lib/app/piece.dart',
              'source_module_id': 'app',
              'target_module_id': 'app',
              'kind': 'part',
              'branch': null,
            },
          ],
          [
            'LIBRARY_PART_FORBIDDEN',
            {
              'source': 'lib/app/piece.dart',
              'target': 'lib/app/main.dart',
              'source_module_id': 'app',
              'target_module_id': 'app',
              'kind': 'part_of',
              'branch': null,
            },
          ],
        ],
      );
      expect(jsonObject(payload['observed'])['edges'], 3);
    }
  });
  test(
    'named forbidden operands retain safe identities in both views',
    () async {
      final root = await hostedFixture();
      await File('${root.path}/lib/app/main.dart').writeAsString(
        "import 'dart:io' if (dart.library.html) 'dart:async';\n"
        "export 'package:collection/collection.dart' if (dart.library.io) 'package:collection/src/priority_queue.dart';\n"
        "import 'https://user:secret@example.invalid/a.dart?token=PRIVATE_SENTINEL#fragment';\n",
      );
      final policy = File('${root.path}/architecture.yaml');
      await policy.writeAsString(
        '${await policy.readAsString()}\n'
        'external_dependencies: {owners: {package:collection: core}, modules: {app: {deny: [dart:io]}}}\n'
        'forbidden_dependencies: {named: {from: [{module: app}], to: [{dependency: dart:io}, {dependency: package:collection}]}}\n',
      );
      for (final detail in [
        <String>[],
        ['--detail', 'full'],
      ]) {
        final output = StringBuffer(), error = StringBuffer();
        final exit = await CLI().run([
          '--root',
          root.path,
          'check',
          ...detail,
        ], CliStreams(output, error));
        expect(exit, 2);
        expect(error.toString(), isEmpty);
        final result = jsonObject(jsonDecode(output.toString()));
        final payload = jsonObject(result['payload']);
        expect(payload['policy_valid'], true, reason: output.toString());
        expect(payload['analysis_complete'], false);
        final unknowns = jsonObjects(payload['unknowns']);
        expect(unknowns, [
          {
            'code': 'UNRESOLVED_IMPORT',
            'severity': 'error',
            'message': "Dart directive URI 'https://example.invalid/a.dart' at branch 0 has unproven target provenance: compiler target is unavailable.",
            'rule_pointer': null,
            'project_id': 'app',
            'path': 'lib/app/main.dart',
            'source_range': {
              'path': 'lib/app/main.dart',
              'start': {'line': 3, 'column': 1},
              'end': {'line': 3, 'column': 85},
            },
            'recovery_hints': [
              'Verify the directive URI and the prepared compiler target, then rerun check.',
            ],
          },
        ]);
        expect(unknowns.single.containsKey('dependency'), false);
        expect(unknowns.single.containsKey('witness'), false);
        final rows = jsonObjects(payload['violations']);
        expect(
          rows.map((row) => [row['code'], row['dependency']]),
          unorderedEquals([
            for (final (key, kind, branch) in [
              ('dart:io', 'import', 0),
              ('package:collection', 'export', 0),
              ('package:collection', 'export', 1),
            ])
              for (final code in [
                'DEPENDENCY_FORBIDDEN',
                key == 'dart:io'
                    ? 'EXTERNAL_DEPENDENCY_NOT_ALLOWED'
                    : 'EXTERNAL_DEPENDENCY_OWNED_BY_OTHER',
              ])
                [
                  code,
                  {
                    'source': 'lib/app/main.dart',
                    'target': key,
                    'source_module_id': 'app',
                    'target_module_id': key == 'dart:io' ? null : 'core',
                    'kind': kind,
                    'branch': branch,
                  },
                ],
          ]),
        );
        final findings = jsonEncode([
          result['diagnostics'],
          for (final channel in [
            'violations',
            'unknowns',
            'warnings',
            'tool_errors',
          ])
            payload[channel],
        ]);
        for (final sentinel in [
          'user:secret',
          'PRIVATE_SENTINEL',
          '#fragment',
        ]) {
          expect(findings, isNot(contains(sentinel)));
        }
      }
    },
  );
  test('direct SDK ban follows the proved named target', () async {
    final root = await dartFixture(
      main: "import 'dart:io';\n",
      policy:
          '$dartPolicy\nforbidden_dependencies:\n  platform:\n    from: [{module: app}]\n    to: [{dependency: dart:io}]\n',
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final direct = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'DEPENDENCY_FORBIDDEN')
        .toList();
    expect(direct, hasLength(1));
    expect(direct.single['rule_pointer'], '/forbidden_dependencies/platform');
    expect(direct.single['message'], contains('dart:io'));
    expect(direct.single['source_range'], {
      'path': 'lib/app/main.dart',
      'start': {'line': 1, 'column': 1},
      'end': {'line': 1, 'column': 18},
    });
  });
  test('direct bans and module denials both apply to import and export', () async {
    final root = await dartFixture(
      main: "import '../core/private.dart';\nexport '../core/private.dart';\n",
      policy:
          '$dartPolicy\nforbidden_dependencies:\n  boundary:\n    from: [{path: lib/app/}]\n    to: [{path: lib/core/}]\n',
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final direct = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'DEPENDENCY_FORBIDDEN')
        .toList();
    expect(
      direct.map(
        (row) => [row['path'], row['rule_pointer'], row['source_range']],
      ),
      [
        for (final (line, end) in [(1, 31), (2, 31)])
          [
            'lib/app/main.dart',
            '/forbidden_dependencies/boundary',
            {
              'path': 'lib/app/main.dart',
              'start': {'line': line, 'column': 1},
              'end': {'line': line, 'column': end},
            },
          ],
      ],
    );
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED'),
      hasLength(2),
    );
  });
  test(
    'extraction failure retains earlier edges and visits later cells',
    () async {
      final root = await dartFixture();
      await File('${root.path}/lib/app/mid.dart')
          .writeAsString('class Mid {}\n');
      await File('${root.path}/lib/app/z.dart')
          .writeAsString("import '../core/private.dart';\n");
      final attempts = <String>[];
      final report = await runZoned(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayDartContextUse:
              (
                String project,
                String file,
                Object context,
                Object parsedContext,
              ) {
                attempts.add(file);
                if (file == 'lib/app/mid.dart') throw StateError('opaque body');
              },
        },
      );
      expect(attempts, [
        'lib/app/main.dart',
        'lib/app/mid.dart',
        'lib/app/z.dart',
        'lib/core/private.dart',
      ]);
      expect(report.payload['unknowns'], isEmpty);
      expect(report.payload['tool_errors'], [
        {
          'code': 'DART_ANALYSIS_FAILED',
          'severity': 'error',
          'message': 'Dart source acquisition failed (StateError).',
          'path': null,
          'source_range': null,
          'project_id': 'app',
          'rule_pointer': null,
          'recovery_hints': [
            'Repair the source acquisition prerequisites and retry check with stable readable inputs.',
          ],
        },
      ]);
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .map((edge) => (edge['source'], edge['specifier'])),
        [
          ('lib/app/main.dart', '../core/private.dart'),
          ('lib/app/z.dart', '../core/private.dart'),
        ],
      );
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['files'])
            .map((row) => (row['path'], row['assignment'], row['analysis'])),
        [
          ('lib/app/main.dart', 'assigned', 'complete'),
          ('lib/app/mid.dart', 'assigned', 'failed'),
          ('lib/app/z.dart', 'assigned', 'complete'),
          ('lib/core/private.dart', 'assigned', 'complete'),
        ],
      );
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['projects'])
            .single['status'],
        'partial',
      );
    },
  );
  test(
    'native syntax diagnostics retain each code and UTF-16 source range',
    () async {
      final root = await dartFixture(
        main:
            "import '../core/private.dart';\r\n// 😀\r\nvoid broken() {\r\n"
            '  var first = ;\r\n  var second = ;\r\n}\r\nclass',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.payload['tool_errors'], isEmpty);
      expect(jsonObjects(report.payload['unknowns']), [
        for (final (code, line, column, length) in [
          ('missing_identifier', 4, 15, 1),
          ('missing_identifier', 5, 16, 1),
          ('expected_body', 7, 6, 0),
          ('missing_identifier', 7, 6, 0),
        ])
          {
            'code': 'DART_PARSE_ERROR',
            'severity': 'error',
            'message': 'Dart source parsing reported $code.',
            'path': 'lib/app/main.dart',
            'source_range': {
              'path': 'lib/app/main.dart',
              'start': {'line': line, 'column': column},
              'end': {'line': line, 'column': column + length},
            },
            'project_id': 'app',
            'rule_pointer': null,
            'recovery_hints': [
              'Repair the reported syntax diagnostic in this source file, then rerun check.',
            ],
          },
      ]);
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(edges.map((edge) => (edge['source'], edge['specifier'])), [
        ('lib/app/main.dart', '../core/private.dart'),
      ]);
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['files'])
            .map((row) => (row['path'], row['assignment'], row['analysis'])),
        [
          ('lib/app/main.dart', 'assigned', 'partial'),
          ('lib/core/private.dart', 'assigned', 'complete'),
        ],
      );
    },
  );
  test(
    'unexpected SDK provider failure keeps generic preparation fallback',
    () async {
      final root = await dartFixture();
      final metadata = File(Platform.resolvedExecutable).parent.parent.uri
          .resolve('version')
          .toFilePath();
      final native = _NativeFiles();
      var launches = 0;
      var attempts = 0;
      final report = await IOOverrides.runZoned(
        () => Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
          startProcess:
              (
                executable,
                arguments, {
                required workingDirectory,
                required environment,
              }) {
                launches++;
                return Process.start(
                  executable,
                  arguments,
                  workingDirectory: workingDirectory,
                  environment: environment,
                  includeParentEnvironment: false,
                );
              },
        ).check(RepositorySelection(root.path)),
        createFile: (path) {
          final file = native.createFile(path);
          return path == metadata
              ? _SdkMetadataFault(file, () => attempts++)
              : file;
        },
      );
      expect(attempts, 1);
      expect(launches, 0);
      expect(report.projectVersions.single['runtime_version'], isNull);
      expect(report.payload['tool_errors'], [
        {
          'code': 'DART_SDK_UNAVAILABLE',
          'severity': 'error',
          'message': 'Dart runtime preparation failed (StateError).',
          'path': null,
          'source_range': null,
          'project_id': 'app',
          'rule_pointer': null,
          'recovery_hints': <String>[],
        },
      ]);
    },
  );

  group('Dart SDK preparation', () {
    Directory? probeDirectory;
    late File probe;
    setUpAll(() async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-sdk-check-',
      );
      probeDirectory = temporary;
      probe = await _compileSdkProbe(temporary);
    });
    tearDownAll(() async {
      final temporary = probeDirectory;
      if (temporary != null) await temporary.delete(recursive: true);
    });

    test(
      'selected real Flutter metadata failures preserve preparation guidance and valid source control',
      () async {
        final root = await dartFixture(main: 'class Main {}');
        final actual = File(Platform.resolvedExecutable).parent.parent;
        final flutter = actual.parent.parent.parent;
        final version = File('${actual.path}/version')
            .readAsStringSync()
            .trim();
        for (final state in [
          'malformed',
          'contradictory',
          'incomplete',
          'engine-disagreement',
          'missing-library',
          'valid',
        ]) {
          final installation = await _controlledSdk('unused launcher metadata');
          final sdk = Directory('${installation.path}/bin/cache/dart-sdk');
          await Directory('${sdk.path}/bin').create(recursive: true);
          final binary = File(
            '${sdk.path}/bin/${Platform.isWindows ? 'dart.exe' : 'dart'}',
          );
          await File(
            '${actual.path}/bin/${Platform.isWindows ? 'dart.exe' : 'dart'}',
          ).copy(binary.path);
          await File('${actual.path}/version').copy('${sdk.path}/version');
          if (state != 'missing-library') {
            await Link('${sdk.path}/lib').create('${actual.path}/lib');
          }
          final manifest = File(
            '${installation.path}/bin/cache/flutter.version.json',
          );
          await File('${flutter.path}/bin/cache/flutter.version.json')
              .copy(manifest.path);
          if (state == 'contradictory') {
            final value = jsonObject(jsonDecode(await manifest.readAsString()));
            value['channel'] = 'dev';
            await manifest.writeAsString(jsonEncode(value));
          }
          if (state == 'malformed') {
            await manifest.writeAsString('PASSWORD_SENTINEL {bad json');
          }
          if (state != 'incomplete') {
            await File('${flutter.path}/bin/cache/engine.stamp')
                .copy('${installation.path}/bin/cache/engine.stamp');
          }
          if (state == 'engine-disagreement') {
            await File('${installation.path}/bin/cache/engine.stamp')
                .writeAsString('wrong engine');
          }
          final witness = await _sdkCheck(
            probe,
            root,
            '${installation.path}/bin',
          );
          expect(witness['launches'], [
            {
              'executable': binary.uri.toFilePath(),
              'arguments': ['--suppress-analytics', '--version'],
            },
          ]);
          final payload = jsonObject(witness['payload']);
          final errors = jsonObjects(payload['tool_errors']);
          if (state == 'valid') {
            expect(witness['sdk_version'], version);
            expect(errors, isEmpty);
            expect(payload['analysis_complete'], true);
          } else {
            expect(witness['sdk_version'], isNull);
            expect(errors.map((row) => row['code']), [
              'DART_SDK_METADATA_INVALID',
              'DART_SDK_UNAVAILABLE',
            ]);
            expect(
              errors.first['message'],
              contains(
                ['malformed', 'contradictory'].contains(state)
                    ? manifest.uri.toString()
                    : state == 'missing-library'
                    ? 'libraries.json'
                    : 'engine.stamp',
              ),
            );
            expect(errors.first['recovery_hints'], [
              'Repair or prepare the selected stable Flutter SDK cache outside check before running check; check never runs Flutter launchers or preparation.',
            ]);
            expect(errors.first['message'], contains(version));
            expect(jsonEncode(witness), isNot(contains('PASSWORD_SENTINEL')));
          }
        }
        final genuine = await _sdkCheck(probe, root, '${actual.path}/bin');
        expect(genuine['sdk_version'], version);
        expect(jsonObject(genuine['payload'])['tool_errors'], isEmpty);
        expect(jsonObject(genuine['payload'])['analysis_complete'], true);
      },
      timeout: const Timeout(Duration(minutes: 2)),
      skip: Platform.environment['ARCHWAY_FLUTTER_FIXTURE'] == null
          ? 'Requires the prepared Flutter fixture and its embedded Dart test driver.'
          : false,
    );

    test('selected SDK library metadata and real binary disagreement retain safe version with valid control', () async {
      final root = await dartFixture();
      final actual = File(Platform.resolvedExecutable).parent.parent;
      final version = File('${actual.path}/version').readAsStringSync().trim();
      for (final state in ['missing-library', 'mismatch', 'valid']) {
        final sdk = await _controlledSdk(
          state == 'mismatch' ? '3.0.0' : version,
          executable: File.fromUri(
            actual.uri.resolve(
              'bin/${Platform.isWindows ? 'dart.exe' : 'dart'}',
            ),
          ),
        );
        final binary = File.fromUri(
          sdk.uri.resolve('bin/${Platform.isWindows ? 'dart.exe' : 'dart'}'),
        );
        if (state != 'missing-library') {
          await Link('${sdk.path}/lib').create('${actual.path}/lib');
        }
        final witness = await _sdkCheck(probe, root, '${sdk.path}/bin');
        expect(witness['launches'], [
          {
            'executable': binary.uri.toFilePath(),
            'arguments': ['--suppress-analytics', '--version'],
          },
        ]);
        final payload = jsonObject(witness['payload']);
        final errors = jsonObjects(payload['tool_errors']);
        if (state == 'valid') {
          expect(witness['sdk_version'], version);
          expect(errors, isEmpty);
          expect(payload['analysis_complete'], true);
        } else {
          expect(witness['sdk_version'], isNull);
          expect(errors.map((row) => row['code']), [
            'DART_SDK_METADATA_INVALID',
            'DART_SDK_UNAVAILABLE',
          ]);
          expect(
            errors.first['message'],
            contains(
              state == 'mismatch'
                  ? 'metadata version 3.0.0 disagree'
                  : sdk.uri.resolve('lib/libraries.json').toString(),
            ),
          );
          expect(errors.first['message'], contains('version $version'));
          expect(errors.first['recovery_hints'], isNotEmpty);
        }
      }
    });

    test('malformed and absent SDK version metadata retain the actual resource without leaking bodies', () async {
      final root = await dartFixture();
      for (final present in [true, false]) {
        final sdk = await _controlledSdk(
          'PASSWORD_SENTINEL [invalid metadata]',
        );
        final metadata = File('${sdk.path}/version');
        if (!present) await metadata.delete();
        final witness = await _sdkCheck(probe, root, '${sdk.path}/bin');
        final errors = jsonObjects(
          jsonObject(witness['payload'])['tool_errors'],
        );
        expect(errors.map((row) => row['code']), [
          'DART_SDK_METADATA_INVALID',
          'DART_SDK_UNAVAILABLE',
        ]);
        expect(errors.first['message'], contains(metadata.uri.toString()));
        expect(errors.first['recovery_hints'], [
          'Repair or reinstall the selected external Dart SDK before running check; check does not prepare SDK files.',
        ]);
        expect(jsonEncode(witness), isNot(contains('PASSWORD_SENTINEL')));
        expect(witness['sdk_version'], isNull);
        expect(witness['launches'], isEmpty);
      }
    });

    test('unsupported stable and prerelease SDK metadata report actual bounds without launching', () async {
      final root = await dartFixture();
      final maximum = ExperimentStatus.currentVersion;
      for (final version in [
        '${maximum.major}.${maximum.minor + 1}.0',
        '3.13.0-dev.1',
        '2.11.0',
        '3.13.0+build.1',
      ]) {
        final sdk = await _controlledSdk(version);
        final witness = await _sdkCheck(probe, root, '${sdk.path}/bin');
        expect(witness['sdk_version'], isNull);
        expect(witness['launches'], isEmpty);
        final errors = jsonObjects(
          jsonObject(witness['payload'])['tool_errors'],
        );
        expect(errors.map((row) => row['code']), [
          'DART_SDK_UNAVAILABLE',
          'DART_SDK_VERSION_UNSUPPORTED',
        ]);
        expect(
          errors.last['message'],
          'Dart runtime preparation: SDK version $version is unsupported. '
          'Supported: stable Dart 2.12–2.19 or Dart 3 with language at most $maximum. '
          'Resource: ${File('${sdk.path}/version').uri}.',
        );
        expect(errors.last['recovery_hints'], [
          'Select a supported stable Dart SDK outside the project on PATH before running check.',
        ]);
        for (final error in errors) {
          expect(error['project_id'], 'app');
          expect(error['path'], isNull);
          expect(error['source_range'], isNull);
        }
      }
    });

    test(
      'missing external SDK reports its prerequisite without launching',
      () async {
        final root = await dartFixture();
        final witness = await _sdkCheck(probe, root, '');
        expect(witness['sdk_version'], isNull);
        expect(witness['launches'], isEmpty);
        final payload = jsonObject(witness['payload']);
        expect(payload['tool_errors'], [
          {
            'code': 'DART_SDK_NOT_FOUND',
            'severity': 'error',
            'message':
                'Dart runtime preparation: no external Dart SDK on PATH.',
            'path': null,
            'source_range': null,
            'project_id': 'app',
            'rule_pointer': null,
            'recovery_hints': [
              'Install a supported stable Dart SDK outside the project and add its bin directory to PATH before running check.',
            ],
          },
          {
            'code': 'DART_SDK_UNAVAILABLE',
            'severity': 'error',
            'message': 'Dart runtime preparation failed; see the specific operational causes. Failed source assignments for this project: 2.',
            'path': null,
            'source_range': null,
            'project_id': 'app',
            'rule_pointer': null,
            'recovery_hints': <String>[],
          },
        ]);
        expect(payload['analysis_complete'], false);
      },
    );
  });

  test(
    'passing file examples preserve real clean and violating check facts',
    () async {
      final root = await dartFixture();
      final file = File('${root.path}/architecture.yaml');
      for (final clean in [false, true]) {
        final policy = clean
            ? dartPolicy
                  .replaceFirst('allows: []', 'allows: [core]')
                  .replaceFirst(
                    'owns: [lib/core/]\n    allows: []\n    public: []',
                    'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]',
                  )
            : dartPolicy;
        final reports = <Report>[];
        for (final examples in [
          '',
          'examples: [{from: lib/app/future.dart, to: {path: lib/app/other.dart}, expect: allowed}]\n',
        ]) {
          await file.writeAsString('$policy$examples');
          final report = await Inspection(
            bindings: InspectionBindings([dartAdapterBinding]),
          ).check(RepositorySelection(root.path));
          reports.add(report);
          expect(report.status, clean ? 'ok' : 'negative');
          expect(report.payload['policy_valid'], true);
          expect(report.payload['analysis_complete'], true);
          expect(report.diagnostics, isEmpty);
          expect(report.payload['tool_errors'], isEmpty);
          expect(report.payload['unknowns'], isEmpty);
          expect(jsonObject(report.payload['observed']), {
            'files': 2,
            'analyzed_files': 2,
            'edges': 1,
          });
          final edge = jsonObjects(jsonObject(report.payload['facts'])['edges'])
              .single;
          expect(edge['source'], 'lib/app/main.dart');
          expect(edge['specifier'], '../core/private.dart');
          expect(edge['kind'], 'import');
          expect(jsonObject(edge['resolution'])['kind'], 'local');
          expect(
            jsonObject(edge['resolution'])['path'],
            'lib/core/private.dart',
          );
          final violations = jsonObjects(report.payload['violations']);
          if (clean) {
            expect(violations, isEmpty);
          } else {
            expect(violations.single['code'], 'DEPENDENCY_NOT_ALLOWED');
            expect(violations.single['rule_pointer'], '/nodes/0/allows');
          }
        }
        for (final key in [
          'facts',
          'coverage',
          'observed',
          'violations',
          'warnings',
        ]) {
          expect(reports[1].payload[key], reports[0].payload[key], reason: key);
        }
        expect(await File('${root.path}/lib/app/future.dart').exists(), false);
        expect(await File('${root.path}/lib/app/other.dart').exists(), false);
      }
    },
  );

  test('ordinary SDK reachability uses proved prefixes and exact compiler locations', () async {
    final root = await dartFixture(main: "import 'bridge.dart';\n");
    await File('${root.path}/lib/app/bridge.dart').writeAsString(
      "import 'dart:io';\nimport 'dart:io/io.dart';\nimport 'dart:async';\nimport 'package:fixture/core/private.dart';\nimport 'dart:ordinary_missing';\n",
    );
    final original = dartPolicy;
    final rules = <String, Object?>{
      'io': {
        'from': [
          {'path': 'lib/app/main.dart'},
        ],
        'to': [
          {'dependency': 'dart:io'},
        ],
        'ignore_edges': [
          {
            'from': 'lib/app/bridge.dart',
            'to': {'dependency': 'dart:io', 'uri': 'dart:io'},
          },
        ],
      },
      'async': {
        'from': [
          {'path': 'lib/app/main.dart'},
        ],
        'to': [
          {'dependency': 'dart:async'},
        ],
      },
      'local': {
        'from': [
          {'path': 'lib/app/main.dart'},
        ],
        'to': [
          {'dependency': 'package:fixture'},
        ],
      },
      'missing': {
        'from': [
          {'path': 'lib/app/main.dart'},
        ],
        'to': [
          {'dependency': 'dart:ordinary_missing'},
        ],
      },
      'other_prefix': {
        'from': [
          {'path': 'lib/app/main.dart'},
        ],
        'to': [
          {'dependency': 'dart:io_other'},
        ],
      },
    };
    await File('${root.path}/architecture.yaml').writeAsString(
      '$original\nforbidden_reachability: ${jsonEncode(rules)}\n',
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final originalFacts = jsonObjects(
      jsonObject(report.payload['facts'])['edges'],
    );
    expect(
      originalFacts.singleWhere(
        (row) =>
            row['source'] == 'lib/app/bridge.dart' &&
            row['specifier'] == 'package:fixture/core/private.dart',
      )['resolution'],
      {
        'kind': 'local',
        'path': 'lib/core/private.dart',
        'canonical_file_uri': File('${root.path}/lib/core/private.dart').uri
            .toString(),
        'via_path': null,
      },
    );
    expect(
      originalFacts.singleWhere(
        (row) =>
            row['source'] == 'lib/app/bridge.dart' &&
            row['specifier'] == 'dart:ordinary_missing',
      )['resolution'],
      {'kind': 'unresolved'},
    );
    final findings = jsonObjects(report.payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN')
        .toList();
    expect(
      findings.map((row) => row['rule_pointer']),
      unorderedEquals([
        '/forbidden_reachability/io',
        '/forbidden_reachability/async',
      ]),
    );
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
    for (final (id, key, uri, line, end)
        in <(String, String, String, int, int)>[
          ('io', 'dart:io', 'dart:io/io.dart', 2, 26),
          ('async', 'dart:async', 'dart:async', 3, 21),
        ]) {
      final finding = findings.singleWhere(
        (row) => row['rule_pointer'] == '/forbidden_reachability/$id',
      );
      expect(finding, {
        'witness': [
          for (final (source, target, targetOwner, edgeLine, edgeEnd) in [
            ('lib/app/main.dart', 'lib/app/bridge.dart', 'app', 1, 22),
            ('lib/app/bridge.dart', key, null, line, end),
          ])
            {
              'dependency': {
                'source': source,
                'target': target,
                'source_module_id': 'app',
                'target_module_id': targetOwner,
                'kind': 'import',
                'branch': 0,
              },
              'project_id': 'app',
              'context_id': context,
              'source_range': {
                'path': source,
                'start': {'line': edgeLine, 'column': 1},
                'end': {'line': edgeLine, 'column': edgeEnd},
              },
            },
        ],
        'code': 'REACHABILITY_FORBIDDEN',
        'severity': 'error',
        'message':
            'Forbidden reachability rule "$id": "lib/app/main.dart" → "lib/app/bridge.dart" → dependency("$key", ${jsonEncode(uri)}). Edges: "lib/app/main.dart":1:1-1:22 (project "app", context "$context"); "lib/app/bridge.dart":$line:1-$line:$end (project "app", context "$context").',
        'rule_pointer': '/forbidden_reachability/$id',
        'path': 'lib/app/main.dart',
        'project_id': 'app',
        'source_range': {
          'path': 'lib/app/main.dart',
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': 22},
        },
        'recovery_hints': <String>[],
      });
    }
  });

  test('rejected first descriptor retains the healthy sibling and independent denial', () async {
    final root = await siblingContextFixture();
    for (final rejected in [null, 'a', 'z']) {
      for (final name in ['a', 'z']) {
        await File('${root.path}/$name/analysis_options.yaml').writeAsString(
          name == rejected
              ? 'plugins:\n  custom_analyzer:\n    path: tools/custom_analyzer\n'
              : 'analyzer:\n  language:\n    strict-casts: true\n',
        );
      }
      final trace = DartContextTrace(root.path);
      final report = await trace.observe(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
      );
      trace.expectContexts({
        for (final name in ['a', 'z', 'm'])
          (name == 'm' ? 'independent' : 'combined', name): name == rejected
              ? null
              : [
                  '$name/lib/entry.dart',
                  '$name/lib/helper.dart',
                  '$name/lib/value.dart',
                ],
      });
      final paths = jsonObjects(report.payload['violations'])
          .map((v) => v['path'])
          .toSet();
      expect(paths, contains('m/lib/entry.dart'));
      for (final name in ['a', 'z']) {
        expect(paths.contains('$name/lib/entry.dart'), name != rejected);
      }
      final projects = jsonObjects(
        jsonObject(report.payload['coverage'])['projects'],
      );
      expect(
        jsonObjects(projects.first['contexts']),
        hasLength(rejected == null ? 2 : 1),
      );
      expect(
        jsonObjects(projects.first['contexts'])
            .map((context) => jsonObject(context['descriptor'])['root'])
            .toSet(),
        {
          for (final name in ['a', 'z'])
            if (name != rejected) name,
        },
      );
      if (rejected != null) {
        final rows = jsonObjects(
          jsonObject(report.payload['coverage'])['files'],
        );
        final rejectedRows = rows
            .where((row) => (row['path'] as String).startsWith('$rejected/'))
            .toList();
        expect(
          rejectedRows.map((row) => row['path']),
          unorderedEquals([
            '$rejected/lib/entry.dart',
            '$rejected/lib/helper.dart',
            '$rejected/lib/value.dart',
          ]),
        );
        expect(
          rejectedRows.every((row) => jsonObjects(row['candidates']).isEmpty),
          true,
        );
      }

      expect(report.status, rejected == null ? 'negative' : 'incomplete');
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    }
  });
  test(
    'prepared Dart import checks its physical boundary and CLI envelope',
    () async {
      final languageVersion = Platform.version.split('.').take(2).join('.');
      final root = await dartFixture(
        policy: layeredPolicy,
        languageVersion: languageVersion,
        main:
            "// @dart=$languageVersion\nimport '../core/private.dart' "
            "if (dart.library.io) '../core/private.dart';\n",
      );
      final prepared = await Process.run(Platform.resolvedExecutable, [
        '--suppress-analytics',
        'pub',
        'get',
        '--offline',
      ], workingDirectory: root.path);
      expect(
        prepared.exitCode,
        0,
        reason: '${prepared.stdout}\n${prepared.stderr}',
      );
      final out = StringBuffer(), err = StringBuffer();
      final exit = await CLI().run([
        '--root',
        root.path,
        'check',
        '--detail',
        'full',
      ], CliStreams(out, err));
      final report = jsonObject(jsonDecode(out.toString()));
      expect(exit, 1, reason: jsonEncode(report));
      expect(err.toString(), '');
      expect(out.toString().split('\n'), hasLength(2));
      expect(report['status'], 'negative');
      expect(report['exit_code'], 1);
      expect(jsonObject(report['payload'])['analysis_complete'], true);
      expect(jsonObject(report['payload'])['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
      final edge = jsonObjects(
        jsonObject(jsonObject(report['payload'])['facts'])['edges'],
      ).single;
      expect(edge['source'], 'lib/app/main.dart');
      expect(edge['source_range'], {
        'path': 'lib/app/main.dart',
        'start': {'line': 2, 'column': 1},
        'end': {'line': 2, 'column': 75},
      });
      expect(edge['kind'], 'import');
      expect(edge['specifier'], '../core/private.dart');
      expect(edge['resolution'], {
        'kind': 'local',
        'path': 'lib/core/private.dart',
        'canonical_file_uri': File('${root.path}/lib/core/private.dart').uri
            .toString(),
        'via_path': null,
      });
      expect(
        jsonObjects(jsonObject(report['payload'])['violations'])
            .map((row) => row['code']),
        ['DEPENDENCY_NOT_ALLOWED', 'DEPENDENCY_NOT_ALLOWED'],
      );
      expect(
        jsonObjects(jsonObject(report['payload'])['violations'])
            .map((row) => row['rule_pointer']),
        ['/nodes/0/allows', '/nodes/0/allows'],
      );
      expect(jsonObject(report['payload'])['unknowns'], isEmpty);
      expect(jsonObject(report['payload'])['tool_errors'], isEmpty);
      expect(
        jsonObject(
          jsonObject(report['payload'])['input_identity'],
        )['rechecked'],
        true,
      );
      expect(
        jsonObjects(jsonObject(report['tool_versions'])['projects'])
            .single['runtime_version'],
        Platform.version.split(' ').first,
      );
      final sdkMetadata = File.fromUri(
        File(Platform.resolvedExecutable).uri.resolve('../version'),
      );
      expect(
        await sdkMetadata.readAsString().then((value) => value.trim()),
        Platform.version.split(' ').first,
      );
      expect(
        jsonObject(jsonObject(report['payload'])['input_identity'])['inputs'],
        contains(
          allOf(
            containsPair('location', {
              'kind': 'external',
              'canonical_file_uri': File(
                await sdkMetadata.resolveSymbolicLinks(),
              ).uri.toString(),
            }),
            containsPair(
              'hash',
              'sha256:${sha256.convert(await sdkMetadata.readAsBytes())}',
            ),
          ),
        ),
      );
    },
  );
  test('compiler file cycles require opt in and quote every original edge', () async {
    final root = await dartFixture(
      main: "import 'left%20%E2%86%92%20right.dart';\npart 'piece.dart';\n",
    );
    await File('${root.path}/lib/app/left → right.dart')
        .writeAsString("export 'main.dart';\n");
    await File('${root.path}/lib/app/piece.dart')
        .writeAsString("part of 'main.dart';\n");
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
    for (final setting in ['', 'false', 'true']) {
      await File('${root.path}/architecture.yaml').writeAsString(
        '$dartPolicy${setting.isEmpty ? '' : 'intra_module_file_cycles: $setting\n'}',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(
        report.payload['analysis_complete'],
        true,
        reason: jsonEncode(report.payload),
      );
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(edges, hasLength(4));
      expect(edges.where((edge) => edge['kind'] == 'part_of'), hasLength(1));
      final findings = jsonObjects(report.payload['violations']);
      if (setting != 'true') {
        expect(report.status, 'ok');
        expect(findings, isEmpty);
      } else {
        expect(report.status, 'negative');
        final expected = [
          {
            'witness': [
              for (final (source, target, kind, end) in [
                (
                  'lib/app/left → right.dart',
                  'lib/app/main.dart',
                  'export',
                  20,
                ),
                (
                  'lib/app/main.dart',
                  'lib/app/left → right.dart',
                  'import',
                  40,
                ),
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
            'code': 'INTRA_MODULE_FILE_CYCLE',
            'recovery_hints': <String>[],
            'severity': 'error',
            'message': 'Intra-module file cycle: "lib/app/left → right.dart" → "lib/app/main.dart" → "lib/app/left → right.dart". Edges: "lib/app/left → right.dart":1:1-1:20; "lib/app/main.dart":1:1-1:40.',
            'rule_pointer': '/intra_module_file_cycles',
            'path': 'lib/app/left → right.dart',
            'project_id': 'app',
            'source_range': {
              'path': 'lib/app/left → right.dart',
              'start': {'line': 1, 'column': 1},
              'end': {'line': 1, 'column': 20},
            },
          },
        ];
        expect(findings, expected);
        for (final detail in [
          <String>[],
          ['--detail', 'full'],
        ]) {
          final output = StringBuffer();
          expect(
            await CLI().run([
              '--root',
              root.path,
              'check',
              ...detail,
            ], CliStreams(output, StringBuffer())),
            1,
          );
          expect(
            jsonObject(
              jsonObject(jsonDecode(output.toString()))['payload'],
            )['violations'],
            expected,
          );
        }
      }
    }
    // The real loop is now open, so reverse membership cannot hide inside it.
    await File('${root.path}/lib/app/left → right.dart')
        .writeAsString('class Leaf {}\n');
    final open = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(open.payload['analysis_complete'], true);
    final membership = jsonObjects(jsonObject(open.payload['facts'])['edges'])
        .where((edge) => ['part', 'part_of'].contains(edge['kind']));
    expect(
      membership.map(
        (edge) => {
          'kind': edge['kind'],
          'source': edge['source'],
          'target': jsonObject(edge['resolution'])['path'],
          'range': edge['source_range'],
        },
      ),
      [
        {
          'kind': 'part',
          'source': 'lib/app/main.dart',
          'target': 'lib/app/piece.dart',
          'range': {
            'path': 'lib/app/main.dart',
            'start': {'line': 2, 'column': 1},
            'end': {'line': 2, 'column': 19},
          },
        },
        {
          'kind': 'part_of',
          'source': 'lib/app/piece.dart',
          'target': 'lib/app/main.dart',
          'range': {
            'path': 'lib/app/piece.dart',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': 21},
          },
        },
      ],
    );
    expect(open.status, 'ok');
    expect(open.payload['violations'], isEmpty);
  });
  test('compiler module cycles preserve aliases conditional spans and forward part evidence', () async {
    for (final mode in ['conditional', 'part', 'open']) {
      final main = mode == 'conditional'
          ? "import '../alias.dart' if (dart.library.html) '../core/other.dart';\npart 'piece.dart';\n"
          : "part '../core/private.dart';\n";
      final root = await dartFixture(
        main: main,
        policy: dartPolicy.replaceFirst(
          'scope: [lib/]',
          'scope: [lib/app/, lib/core/]\nforbidden_reachability:\n  alias: {from: [{path: lib/app/main.dart}], to: [{path: lib/core/private.dart}]}\n  alternate: {from: [{path: lib/app/main.dart}], to: [{path: lib/core/other.dart}]}\n  export: {from: [{path: lib/core/private.dart}], to: [{path: lib/app/main.dart}]}',
        ),
      );
      if (mode == 'conditional') {
        await Link.fromUri(root.uri.resolve('lib/alias.dart'))
            .create('core${Platform.pathSeparator}private.dart');
        await File('${root.path}/lib/core/private.dart')
            .writeAsString("export '../app/main.dart';\n");
        await File('${root.path}/lib/core/other.dart')
            .writeAsString('class Other {}\n');
        await File('${root.path}/lib/app/piece.dart')
            .writeAsString("part of 'main.dart';\n");
      } else {
        await File('${root.path}/lib/core/private.dart')
            .writeAsString("part of '../app/main.dart';\n");
        if (mode == 'part') {
          await File('${root.path}/lib/core/return.dart')
              .writeAsString("import '../app/main.dart';\n");
        }
      }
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
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(
        report.payload['analysis_complete'],
        true,
        reason: jsonEncode(report.payload),
      );
      final cycles = jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'MODULE_DEPENDENCY_CYCLE');
      if (mode == 'open') {
        expect(cycles, isEmpty);
      } else {
        final finding = cycles.single;
        expect(
          finding['message'],
          mode == 'conditional'
              ? 'Module dependency cycle: app → core → app. Edges: "lib/app/main.dart":1:1-1:68; "lib/core/private.dart":1:1-1:27.'
              : 'Module dependency cycle: app → core → app. Edges: "lib/app/main.dart":1:1-1:29; "lib/core/return.dart":1:1-1:27.',
        );
        expect(finding['path'], 'lib/app/main.dart');
        expect(finding['project_id'], 'app');
        expect(finding['rule_pointer'], isNull);
        final expectedWitness = [
          for (final (
                source,
                target,
                sourceOwner,
                targetOwner,
                kind,
                branch,
                end,
              )
              in [
                (
                  'lib/app/main.dart',
                  'lib/core/private.dart',
                  'app',
                  'core',
                  mode == 'conditional' ? 'import' : 'part',
                  mode == 'conditional' ? 0 : null,
                  mode == 'conditional' ? 68 : 29,
                ),
                (
                  mode == 'conditional'
                      ? 'lib/core/private.dart'
                      : 'lib/core/return.dart',
                  'lib/app/main.dart',
                  'core',
                  'app',
                  mode == 'conditional' ? 'export' : 'import',
                  0,
                  27,
                ),
              ])
            {
              'dependency': {
                'source': source,
                'target': target,
                'source_module_id': sourceOwner,
                'target_module_id': targetOwner,
                'kind': kind,
                'branch': branch,
              },
              'project_id': 'app',
              'context_id': context,
              'source_range': {
                'path': source,
                'start': {'line': 1, 'column': 1},
                'end': {'line': 1, 'column': end},
              },
            },
        ];
        expect(finding['witness'], expectedWitness);
        for (final detail in [
          <String>[],
          ['--detail', 'full'],
        ]) {
          final output = StringBuffer();
          expect(
            await CLI().run([
              '--root',
              root.path,
              'check',
              ...detail,
            ], CliStreams(output, StringBuffer())),
            1,
          );
          final payload = jsonObject(
            jsonObject(jsonDecode(output.toString()))['payload'],
          );
          final cycle = jsonObjects(payload['violations'])
              .singleWhere((row) => row['code'] == 'MODULE_DEPENDENCY_CYCLE');
          expect(cycle['witness'], expectedWitness);
          expect(cycle['message'], finding['message']);
          expect(cycle['source_range'], {
            'path': 'lib/app/main.dart',
            'start': {'line': 1, 'column': 1},
            'end': {'line': 1, 'column': mode == 'conditional' ? 68 : 29},
          });
        }
      }
      final reach = jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN')
          .toList();
      expect(reach.map((row) => row['rule_pointer']).toSet(), {
        '/forbidden_reachability/alias',
        if (mode == 'conditional') ...[
          '/forbidden_reachability/alternate',
          '/forbidden_reachability/export',
        ],
      });
      for (final finding in reach) {
        final export =
            finding['rule_pointer'] == '/forbidden_reachability/export';
        final path = export ? 'lib/core/private.dart' : 'lib/app/main.dart';
        final end = export
            ? 27
            : mode == 'conditional'
            ? 68
            : 29;
        expect(finding['path'], path);
        expect(finding['project_id'], 'app');
        expect(finding['source_range'], {
          'path': path,
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': end},
        });
        final rule = export
            ? 'export'
            : finding['rule_pointer'] == '/forbidden_reachability/alternate'
            ? 'alternate'
            : 'alias';
        final target = export
            ? 'lib/app/main.dart'
            : rule == 'alternate'
            ? 'lib/core/other.dart'
            : 'lib/core/private.dart';
        expect(
          finding['message'],
          startsWith(
            'Forbidden reachability rule "$rule": "$path" → "$target". Edges: "$path":1:1-1:$end (project "app", context ',
          ),
        );
      }
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(edges.where((row) => row['kind'] == 'part_of'), hasLength(1));
      if (mode == 'conditional') {
        expect(
          edges
              .where((row) => row['kind'] == 'import')
              .map((row) => jsonObject(row['resolution'])['path'])
              .toSet(),
          {'lib/core/private.dart', 'lib/core/other.dart'},
        );
        expect(
          edges.any(
            (row) =>
                jsonObject(row['resolution'])['via_path'] ==
                File('${root.path}/lib/alias.dart').uri.toString(),
          ),
          true,
        );
      }
    }
  });

  test('URI display failure retains unresolved and later forbidden imports', () async {
    const operand =
        'https://example.invalid:999999999999999999999999/entry.dart?token=QUERY_SECRET#FRAGMENT_SECRET';
    final root = await dartFixture(
      main: "import '$operand';\nimport '../core/private.dart';\n",
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(report.payload['analysis_complete'], false);
    expect(report.payload['observed'], {
      'files': 2,
      'analyzed_files': 2,
      'edges': 2,
    });
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(
      edges.map(
        (edge) => [edge['specifier'], jsonObject(edge['resolution'])['kind']],
      ),
      [
        [operand, 'unresolved'],
        ['../core/private.dart', 'local'],
      ],
    );
    final violation = jsonObjects(report.payload['violations']).single;
    expect(violation['code'], 'DEPENDENCY_NOT_ALLOWED');
    expect(violation['path'], 'lib/app/main.dart');
    expect(violation['source_range'], {
      'path': 'lib/app/main.dart',
      'start': {'line': 2, 'column': 1},
      'end': {'line': 2, 'column': 31},
    });
    final unknown = jsonObjects(report.payload['unknowns']).single;
    expect(unknown['code'], 'UNRESOLVED_IMPORT');
    expect(
      unknown['message'],
      "Dart directive URI '(unavailable URI)' at branch 0 has unproven target provenance: compiler target is unavailable.",
    );
    expect(unknown['path'], 'lib/app/main.dart');
    expect(unknown['project_id'], 'app');
    expect(unknown['source_range'], {
      'path': 'lib/app/main.dart',
      'start': {'line': 1, 'column': 1},
      'end': {'line': 1, 'column': 105},
    });
    expect(unknown['recovery_hints'], [
      'Verify the directive URI and the prepared compiler target, then rerun check.',
    ]);
    final display = jsonEncode(report.diagnostics);
    expect(display, isNot(contains('QUERY_SECRET')));
    expect(display, isNot(contains('FRAGMENT_SECRET')));
    expect(display, isNot(contains('FormatException')));
    expect(report.payload['tool_errors'], isEmpty);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  test('conditional branches retain unique facts and diagnostics at distinct spans', () async {
    final root = await dartFixture(
      main:
          "import '../core/private.dart' if (dart.library.io) '../core/private.dart';\n"
          "import '../core/private.dart';\n"
          "export '../core/private.dart' if (dart.library.html) '../core/other.dart';\n"
          "export '../core/missing.dart' if (dart.library.io) '../core/missing.dart';\n"
          "export '../core/missing.dart';\n"
          "import 'https://user:secret@example.invalid/entry.dart?token=PRIVATE_SENTINEL#fragment';\n",
    );
    await File('${root.path}/lib/core/other.dart')
        .writeAsString('class Other {}\n');
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(report.payload['analysis_complete'], false);
    expect(report.payload['observed'], {
      'files': 3,
      'analyzed_files': 3,
      'edges': 7,
    });
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(
      edges.map(
        (e) => [
          jsonObject(jsonObject(e['source_range'])['start'])['line'],
          e['kind'],
          e['specifier'],
          jsonObject(e['resolution'])['kind'],
        ],
      ),
      [
        [1, 'import', '../core/private.dart', 'local'],
        [2, 'import', '../core/private.dart', 'local'],
        [3, 'export', '../core/other.dart', 'local'],
        [3, 'export', '../core/private.dart', 'local'],
        [4, 'export', '../core/missing.dart', 'unresolved'],
        [5, 'export', '../core/missing.dart', 'unresolved'],
        [
          6,
          'import',
          'https://user:secret@example.invalid/entry.dart?token=PRIVATE_SENTINEL#fragment',
          'unresolved',
        ],
      ],
    );
    expect(
      jsonObjects(report.payload['violations']).map(
        (d) => [
          jsonObject(jsonObject(d['source_range'])['start'])['line'],
          d['code'],
          d['dependency'],
        ],
      ),
      [
        for (final (line, kind, branch, target) in [
          (1, 'import', 0, 'lib/core/private.dart'),
          (1, 'import', 1, 'lib/core/private.dart'),
          (2, 'import', 0, 'lib/core/private.dart'),
          (3, 'export', 0, 'lib/core/private.dart'),
          (3, 'export', 1, 'lib/core/other.dart'),
        ])
          [
            line,
            'DEPENDENCY_NOT_ALLOWED',
            {
              'source': 'lib/app/main.dart',
              'target': target,
              'source_module_id': 'app',
              'target_module_id': 'core',
              'kind': kind,
              'branch': branch,
            },
          ],
      ],
    );
    expect(
      jsonObjects(report.payload['unknowns']).map(
        (d) => [
          jsonObject(jsonObject(d['source_range'])['start'])['line'],
          d['code'],
          d['message'],
          d['path'],
          d['project_id'],
          d['source_range'],
          d['recovery_hints'],
        ],
      ),
      [
        for (final (line, ordinal, end, uri, location) in [
          (4, 0, 75, '../core/missing.dart', ' at lib/core/missing.dart'),
          (4, 1, 75, '../core/missing.dart', ' at lib/core/missing.dart'),
          (5, 0, 31, '../core/missing.dart', ' at lib/core/missing.dart'),
          (6, 0, 89, 'https://example.invalid/entry.dart', ''),
        ])
          [
            line,
            'UNRESOLVED_IMPORT',
            "Dart directive URI '$uri' at branch $ordinal has unproven target provenance: compiler target is unavailable.",
            'lib/app/main.dart',
            'app',
            {
              'path': 'lib/app/main.dart',
              'start': {'line': line, 'column': 1},
              'end': {'line': line, 'column': end},
            },
            [
              'Verify the directive URI and the prepared compiler target$location, then rerun check.',
            ],
          ],
      ],
    );
    final display = jsonEncode(report.diagnostics);
    expect(display, isNot(contains('user:secret')));
    expect(display, isNot(contains('PRIVATE_SENTINEL')));
    expect(display, isNot(contains('fragment')));
    expect(report.payload['tool_errors'], isEmpty);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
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
    final policy = dartPolicy
        .replaceFirst('allows: []', 'allows: [core]')
        .replaceFirst(
          'owns: [lib/core/]\n    allows: []\n    public: []',
          'owns: [lib/core/]\n    allows: []\n    public: [lib/core/other.dart]',
        );
    await File('${root.path}/architecture.yaml').writeAsString(policy);
    for (final bannedFirst in [true, false]) {
      final primary = bannedFirst
          ? '../core/private.dart'
          : '../core/other.dart';
      final alternate = bannedFirst
          ? '../core/other.dart'
          : '../core/private.dart';
      await File('${root.path}/lib/app/main.dart').writeAsString(
        "import '$primary' if (dart.library.io) '$alternate';\n"
        "export '$primary' if (dart.library.io) '$alternate';\n"
        "export '../core/private.dart' if (dart.library.io) '../core/private.dart';\n",
      );
      final expected = [
        for (final (line, kind, branch, end) in [
          (1, 'import', bannedFirst ? 0 : 1, 73),
          (2, 'export', bannedFirst ? 0 : 1, 73),
          (3, 'export', 0, 75),
          (3, 'export', 1, 75),
        ])
          {
            'code': 'TARGET_NOT_PUBLIC',
            'severity': 'error',
            'message': 'Local dependency violates the declared boundary.',
            'rule_pointer': '/nodes/1/public',
            'project_id': 'app',
            'path': 'lib/app/main.dart',
            'recovery_hints': <String>[],
            'source_range': {
              'path': 'lib/app/main.dart',
              'start': {'line': line, 'column': 1},
              'end': {'line': line, 'column': end},
            },
            'dependency': {
              'source': 'lib/app/main.dart',
              'target': 'lib/core/private.dart',
              'source_module_id': 'app',
              'target_module_id': 'core',
              'kind': kind,
              'branch': branch,
            },
          },
      ];
      for (final detail in [
        <String>[],
        ['--detail', 'full'],
      ]) {
        final output = StringBuffer(), error = StringBuffer();
        expect(
          await CLI().run([
            '--root',
            root.path,
            'check',
            ...detail,
          ], CliStreams(output, error)),
          1,
          reason: output.toString(),
        );
        expect(error.toString(), isEmpty);
        final payload = jsonObject(
          jsonObject(jsonDecode(output.toString()))['payload'],
        );
        expect(payload['violations'], expected);
        expect(jsonObject(payload['observed'])['edges'], 5);
        if (detail.isNotEmpty) {
          final operands = [
            for (final (line, kind, targets, end) in [
              (1, 'import', [primary, alternate], 73),
              (2, 'export', [primary, alternate], 73),
              (
                3,
                'export',
                ['../core/private.dart', '../core/private.dart'],
                75,
              ),
            ])
              for (var branch = 0; branch < targets.length; branch++)
                {
                  'branch': branch,
                  'project_id': 'app',
                  'context_id': context,
                  'source': 'lib/app/main.dart',
                  'kind': kind,
                  'type_only': false,
                  'specifier': targets[branch],
                  'source_range': {
                    'path': 'lib/app/main.dart',
                    'start': {'line': line, 'column': 1},
                    'end': {'line': line, 'column': end},
                  },
                  'resolution': {
                    'kind': 'local',
                    'path': 'lib/core/${targets[branch].split('/').last}',
                    'canonical_file_uri': File(
                      '${root.path}/lib/core/${targets[branch].split('/').last}',
                    ).uri.toString(),
                    'via_path': null,
                  },
                },
          ];
          verifyLinked(
            jsonObject(jsonDecode(output.toString())),
            jsonObject(jsonDecode(jsonEncode(loadYaml(policy)))),
            operands: operands,
          );
        }
      }
    }
  });

  test('every conditional export branch keeps known violations beside missing targets', () async {
    final root = await dartFixture(
      main: "export '../core/private.dart' if (dart.library.html) '../core/missing.dart';\n",
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.map((e) => e['specifier']), [
      '../core/missing.dart',
      '../core/private.dart',
    ]);
    expect(edges.map((e) => jsonObject(e['resolution'])['kind']), [
      'unresolved',
      'local',
    ]);
    expect(
      jsonObjects(report.payload['unknowns']).map((e) => e['code']),
      contains('UNRESOLVED_IMPORT'),
    );
    final inputs = jsonObjects(
      jsonObject(report.payload['input_identity'])['inputs'],
    );
    expect(
      inputs.any(
        (i) =>
            jsonObject(i['location'])['path'] == 'lib/core/missing.dart' &&
            i['presence'] == 'absent',
      ),
      true,
    );
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  test('multiple actual Dart contexts carry independently hashed option descriptors', () async {
    final root = await dartFixture(
      main: 'class App {}',
      policy: dartPolicy.replaceFirst(
        'package_roots: [./]',
        'package_roots: [lib/app, lib/core]',
      ),
    );
    await File('${root.path}/shared.yaml')
        .writeAsString('analyzer:\n  language:\n    strict-casts: true\n');
    for (final name in ['app', 'core']) {
      await Directory('${root.path}/lib/$name/.dart_tool').create();
      await File('${root.path}/lib/$name/.dart_tool/package_config.json')
          .writeAsString(
            jsonEncode({
              'configVersion': 2,
              'packages': [
                {
                  'name': name,
                  'rootUri': '../',
                  'packageUri': './',
                  'languageVersion': '3.13',
                },
              ],
            }),
          );
      await File('${root.path}/lib/$name/analysis_options.yaml')
          .writeAsString('include: ../../shared.yaml\n');
    }
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'ok', reason: jsonEncode(report.payload));
    final coverage = jsonObject(report.payload['coverage']);
    final contexts = jsonObjects(
      jsonObjects(coverage['projects']).single['contexts'],
    );
    expect(contexts, hasLength(2));
    for (final name in ['app', 'core']) {
      final descriptor = {
        'excluded_paths': <String>[],
        'included_paths': ['lib/$name'],
        'options_paths': ['lib/$name/analysis_options.yaml', 'shared.yaml'],
        'package_config_path': 'lib/$name/.dart_tool/package_config.json',
        'root': 'lib/$name',
        'sdk_version': Platform.version.split(' ').first,
      };
      final context = contexts.singleWhere(
        (c) => jsonObject(c['descriptor'])['root'] == 'lib/$name',
      );
      expect(context['descriptor'], descriptor);
      expect(
        context['context_id'],
        'dart:app:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}',
      );
    }
    final rows = jsonObjects(coverage['files']);
    expect(rows.every((f) => f['assignment'] == 'assigned'), true);
    expect(
      rows.map((f) => f['context_id']).toSet(),
      contexts.map((c) => c['context_id']).toSet(),
    );
  });

  for (final direction in ['direct', 'part', 'part_of']) {
    test(
      'named parts retain physical source owners and directed public policy: $direction',
      () async {
        final policy = layeredPolicy
            .replaceFirst('public: []', 'public: [lib/app/main.dart]')
            .replaceFirst(
              'owns: [lib/core/]\n    allows: []\n    public: []',
              'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]',
            );
        final permitted = switch (direction) {
          'part' => policy.replaceFirst(
            'owns: [lib/core/]\n    allows: []',
            'owns: [lib/core/]\n    allows: [app]',
          ),
          'part_of' =>
            policy
                .replaceFirst(
                  'first, members: [core]',
                  'first, members: [inner]',
                )
                .replaceFirst('last, members: [inner]', 'last, members: [core]')
                .replaceFirst('allows: []', 'allows: [core]'),
          _ => dartPolicy,
        };
        final root = await dartFixture(
          policy: permitted,
          main: "library named_app; part '../core/private.dart';\n",
        );
        await File('${root.path}/lib/core/private.dart')
            .writeAsString('part of named_app; class Thing {}\n');
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(
          report.status,
          'negative',
          reason: jsonEncode(report.payload['tool_errors']),
        );
        expect(report.payload['analysis_complete'], true);
        final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
        expect(
          edges.map(
            (e) => [
              e['source'],
              e['kind'],
              jsonObject(e['resolution'])['path'],
            ],
          ),
          [
            ['lib/app/main.dart', 'part', 'lib/core/private.dart'],
            ['lib/core/private.dart', 'part_of', 'lib/app/main.dart'],
          ],
        );
        expect(
          jsonObjects(report.payload['violations'])
              .map((d) => [d['path'], d['code']]),
          [
            if (direction != 'part_of')
              ['lib/app/main.dart', 'DEPENDENCY_NOT_ALLOWED'],
            if (direction != 'part')
              ['lib/core/private.dart', 'DEPENDENCY_NOT_ALLOWED'],
          ],
        );
      },
    );
  }
  test('an unimported prepared dependency prevents a false unique part owner', () async {
    final root = await dartFixture(
      main: "library named_app; part '../core/private.dart';\n",
      policy: dartPolicy.replaceFirst('exclude: []', 'exclude: [lib/core/]'),
    );
    await File('${root.path}/lib/core/private.dart')
        .writeAsString('part of named_app;');
    final dependency = await Directory.systemTemp.createTemp(
      'archway-dart-dependency-',
    );
    addTearDown(() => dependency.delete(recursive: true));
    await File('${dependency.path}/other.dart').writeAsString(
      "library named_app; part '${File('${root.path}/lib/core/private.dart').uri}';",
    );
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await configFile.readAsString()));
    jsonObjects(config['packages']).add({
      'name': 'other',
      'rootUri': dependency.uri.toString(),
      'packageUri': './',
      'languageVersion': '3.13',
    });
    await configFile.writeAsString(jsonEncode(config));
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'LOCAL_TARGET_EXCLUDED',
    );
    expect(
      jsonObjects(report.payload['unknowns']).map((d) => d['code']),
      contains('DART_PART_OWNER_UNPROVEN'),
    );
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  test(
    'a physical part cannot masquerade as a standalone imported library',
    () async {
      final root = await dartFixture();
      await File('${root.path}/lib/core/api.dart')
          .writeAsString("part 'private.dart';");
      await File('${root.path}/lib/core/private.dart')
          .writeAsString("part of 'api.dart'; class Thing {}");
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['unknowns']).map((d) => d['code']),
        contains('UNRESOLVED_IMPORT'),
      );
      final import = jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .first;
      expect(import['resolution'], {'kind': 'unresolved'});
    },
  );

  test(
    'an empty prepared package map cannot certify a declared Dart package',
    () async {
      final root = await dartFixture();
      await File('${root.path}/.dart_tool/package_config.json')
          .writeAsString('{"configVersion":2,"packages":[]}');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['tool_errors']).map((d) => d['code']),
        contains('DART_ANALYSIS_FAILED'),
      );
      expect(
        jsonObject(report.payload['coverage'])['files'],
        everyElement(containsPair('assignment', 'failed')),
      );
    },
  );

  final capability = ExperimentStatus.currentVersion;
  final selected = Platform.version.split('.');
  for (final version in {
    '${capability.major}.${capability.minor + 1}',
    '${selected[0]}.${int.parse(selected[1]) + 1}',
  }) {
    test(
      'unsupported package language $version cannot silently use the pinned parser',
      () async {
        final root = await dartFixture();
        final configFile = File('${root.path}/.dart_tool/package_config.json');
        final config = jsonObject(jsonDecode(await configFile.readAsString()));
        jsonObjects(config['packages'])[0]['languageVersion'] = version;
        await configFile.writeAsString(jsonEncode(config));
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        expect(report.payload['analysis_complete'], false);
        expect(
          jsonObjects(report.payload['tool_errors'])
              .map((error) => error['code']),
          contains('DART_ANALYSIS_FAILED'),
        );
        expect(
          report.projectVersions.single['runtime_version'],
          Platform.version.split(' ').first,
        );
      },
    );
  }

  test('a per-file language override cannot exceed its prepared package version', () async {
    final root = await dartFixture(
      policy: layeredPolicy,
      main: "// @dart=3.13\nimport '../core/private.dart';\n",
    );
    final configFile = File('${root.path}/.dart_tool/package_config.json');
    final config = jsonObject(jsonDecode(await configFile.readAsString()));
    jsonObjects(config['packages'])[0]['languageVersion'] = '3.12';
    await configFile.writeAsString(jsonEncode(config));
    await File('${root.path}/lib/app/unsupported.dart').writeAsString(
      '// @dart=${capability.major}.${capability.minor + 1}\n'
      'class FutureLanguage {}',
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
    expect(
      jsonObjects(report.payload['unknowns']).where(
        (d) =>
            d['code'] == 'UNSUPPORTED_ANALYSIS_CONFIGURATION' &&
            d['path'] == 'lib/app/main.dart',
      ),
      [
        {
          'code': 'UNSUPPORTED_ANALYSIS_CONFIGURATION',
          'severity': 'error',
          'message':
              'Dart source language effective 3.13.0, override 3.13.0, package 3.12.0; '
              'supported: stable Dart 2.12–2.19 or Dart 3 with language at most $capability; '
              'selected SDK ${Platform.version.split(' ').first}.',
          'path': 'lib/app/main.dart',
          'source_range': null,
          'project_id': 'app',
          'rule_pointer': null,
          'recovery_hints': [
            'Use a source language override within the prepared package, SDK and analyzer bounds, then rerun check.',
          ],
        },
      ],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .any((d) => d['path'] == 'lib/app/unsupported.dart'),
      true,
    );
  });
  test('explicit SDK imports use verified physical SDK provenance without synthetic edges', () async {
    final root = await dartFixture(
      main: "import 'dart:io';\nimport 'dart:io/io.dart';\nimport 'dart:async';\n",
    );
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.status, 'ok');
    final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
    expect(edges.map((edge) => edge['resolution']), [
      {'kind': 'builtin', 'identity': 'dart:io'},
      {'kind': 'builtin', 'identity': 'dart:io/io.dart'},
      {'kind': 'builtin', 'identity': 'dart:async'},
    ]);
    expect(report.payload['observed'], {
      'files': 2,
      'analyzed_files': 2,
      'edges': 3,
    });
    for (final (targets, lines, pointer) in <(String, List<int>, String?)>[
      ('{deny: [lib/io/../io/io.dart, lib/io/io.dart]}', [1, 2], 'deny/0'),
      ('{allow: [lib/io/io.dart]}', [], null),
      ('{allow: [io.dart]}', [1, 2], 'allow'),
      ('{allow: []}', [1, 2], 'allow'),
    ]) {
      await File('${root.path}/architecture.yaml').writeAsString(
        '$dartPolicy\nexternal_dependencies: {modules: {app: {entrypoints: {dart:io: {targets: $targets}}}}}\n',
      );
      final selected = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(selected.status, lines.isEmpty ? 'ok' : 'negative');
      expect(selected.payload['analysis_complete'], true);
      expect(jsonObject(selected.payload['facts'])['edges'], edges);
      expect(selected.payload['observed'], report.payload['observed']);
      expect(
        jsonObjects(jsonObject(selected.payload['input_identity'])['inputs'])
            .where((input) => input['kind'] != 'policy'),
        jsonObjects(jsonObject(report.payload['input_identity'])['inputs'])
            .where((input) => input['kind'] != 'policy'),
      );
      expect(jsonObject(selected.payload['input_identity'])['rechecked'], true);
      expect(
        jsonObject(selected.payload['input_identity'])['changed_inputs'],
        isEmpty,
      );
      expect(selected.payload['unknowns'], isEmpty);
      expect(selected.payload['tool_errors'], isEmpty);
      final findings = jsonObjects(selected.payload['violations']);
      expect(findings.map((v) => v['rule_pointer']), [
        for (final _ in lines)
          '/external_dependencies/modules/app/entrypoints/dart:io/targets/$pointer',
      ]);
      expect(findings.map((v) => v['source_range']), [
        for (final line in lines)
          {
            'path': 'lib/app/main.dart',
            'start': {'line': line, 'column': 1},
            'end': {'line': line, 'column': line == 1 ? 18 : 26},
          },
      ]);
      expect(findings.map((v) => v['project_id']), everyElement('app'));
      expect(findings.map((v) => v['path']), everyElement('lib/app/main.dart'));
      expect(
        findings.map((v) => v['code']),
        everyElement('EXTERNAL_DEPENDENCY_NOT_ALLOWED'),
      );
    }
    await File('${root.path}/architecture.yaml').writeAsString(
      '$dartPolicy\nexternal_dependencies:\n  modules:\n    app:\n'
      '      deny: [dart:io, dart:io]\n',
    );
    final denied = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(denied.status, 'negative');
    expect(denied.payload['analysis_complete'], true);
    expect(jsonObject(denied.payload['facts'])['edges'], edges);
    expect(
      jsonObjects(denied.payload['violations']).map(
        (issue) => [
          issue['code'],
          issue['rule_pointer'],
          jsonObject(jsonObject(issue['source_range'])['start'])['line'],
        ],
      ),
      [
        [
          'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          '/external_dependencies/modules/app/deny/0',
          1,
        ],
        [
          'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          '/external_dependencies/modules/app/deny/0',
          2,
        ],
      ],
    );
    expect(denied.payload['unknowns'], isEmpty);
    expect(denied.payload['tool_errors'], isEmpty);
    await File('${root.path}/architecture.yaml').writeAsString(
      '$dartPolicy\nexternal_dependencies: {modules: {app: {entrypoints: {dart:io: {targets: {deny: [lib/io/io.dart]}}}}}}\n',
    );
    await File('${root.path}/lib/app/main.dart').writeAsString(
      "import 'dart:io';\nimport 'dart:io/io.dart';\nimport 'dart:async';\n"
      "import 'dart:ordinary_missing';\nimport 'dart:io/ordinary_missing.dart';\n",
    );
    final missing = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(missing.status, 'incomplete');
    expect(jsonObjects(missing.payload['violations']), hasLength(2));
    expect(
      jsonObjects(jsonObject(missing.payload['facts'])['edges'])
          .skip(3)
          .map((edge) => edge['resolution']),
      [
        {'kind': 'unresolved'},
        {'kind': 'unresolved'},
      ],
    );
    expect(jsonObjects(missing.payload['unknowns']), hasLength(2));
  });
}

// Isolated PATH controls genuine external selection. The runner uses the real
// binding and records only physical starts at Inspection's existing OS boundary.
Future<File> _compileSdkProbe(Directory temporary) async {
  final runner = File.fromUri(temporary.uri.resolve('check.dart'));
  await runner.writeAsString(r"""
import 'dart:convert';
import 'dart:io';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
Future<void> main(List<String> args) async {
  final launches = <Map<String, Object?>>[];
  final report = await Inspection(
    bindings: InspectionBindings([dartAdapterBinding]),
    startProcess: (executable, arguments, {required workingDirectory, required environment}) {
      launches.add({'executable': executable, 'arguments': arguments});
      return Process.start(executable, arguments, workingDirectory: workingDirectory,
        environment: environment, includeParentEnvironment: false);
    },
  ).check(RepositorySelection(args.single));
  stdout.writeln(jsonEncode({'status': report.status, 'payload': report.payload,
    'sdk_version': report.projectVersions.single['runtime_version'], 'launches': launches}));
}
""");
  final kernel = File.fromUri(temporary.uri.resolve('check.dill'));
  final result = await Process.run(
    File(Platform.resolvedExecutable).uri
        .resolve(Platform.isWindows ? 'dart.exe' : 'dart')
        .toFilePath(),
    [
      '--suppress-analytics',
      'compile',
      'kernel',
      '--packages=${File('.dart_tool/package_config.json').absolute.path}',
      runner.path,
      '-o',
      kernel.path,
    ],
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
  expect(await kernel.exists(), true);
  return kernel;
}

Future<Map<String, Object?>> _sdkCheck(
  File probe,
  Directory root,
  String path,
) async {
  final result = await Process.run(
    File(Platform.resolvedExecutable).uri
        .resolve(Platform.isWindows ? 'dart.exe' : 'dart')
        .toFilePath(),
    [probe.path, root.path],
    environment: {...Platform.environment, 'PATH': path},
    includeParentEnvironment: false,
    stdoutEncoding: utf8,
    stderrEncoding: utf8,
  );
  expect(result.exitCode, 0, reason: '${result.stderr}');
  expect(result.stderr, '');
  return jsonObject(jsonDecode(result.stdout as String));
}

Future<Directory> _controlledSdk(String version, {File? executable}) async {
  final temporary = await Directory.systemTemp.createTemp(
    'archway-sdk-metadata-',
  );
  final sdk = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => sdk.delete(recursive: true));
  await Directory('${sdk.path}/bin').create();
  final binary = File.fromUri(
    sdk.uri.resolve('bin/${Platform.isWindows ? 'dart.exe' : 'dart'}'),
  );
  if (executable == null) {
    await binary.writeAsString('Rejected candidates must never execute.');
  } else {
    await executable.copy(binary.path);
  }
  await File('${sdk.path}/version').writeAsString(version);
  return sdk;
}

class _SdkMetadataFault implements File {
  final File _file;
  final void Function() _onRead;
  _SdkMetadataFault(this._file, this._onRead);
  @override
  String get path => _file.path;
  @override
  Uri get uri => _file.uri;
  @override
  String resolveSymbolicLinksSync() => _file.resolveSymbolicLinksSync();
  @override
  Never readAsBytesSync() {
    _onRead();
    throw StateError('PASSWORD_SENTINEL unexpected provider error');
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _NativeFiles extends IOOverrides {}

// Preserve the real parsed unit, compiler branches and acquisition. Only getter
// observation is added at the external analyzer boundary. Keep this fixture's
// parsed unit, compiler branches and native resolver bound to the same context.
// splitting setup would hide the identity relationship these tests exercise.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
Future<
  ({
    DartDirectives directives,
    ParsedUnitResult parsed,
    DriverBasedAnalysisContext context,
    CellRecorder recorder,
    ProjectEvidence evidence,
    List<int> reads,
  })
>
_conditionalImportAcquisition({void Function(int)? onRead}) async {
  final root = await dartFixture(
    main: [
      "import 'branch0.dart'",
      for (var branch = 1; branch < 25; branch++)
        "if (dart.library.branch$branch) 'branch$branch.dart'",
      ';',
    ].join(' '),
  );
  for (var branch = 0; branch < 25; branch++) {
    await File('${root.path}/lib/app/branch$branch.dart').create();
  }
  final resources = DartResources('app');
  final sdkPath = File(Platform.resolvedExecutable).parent.parent.path;
  final collection = AnalysisContextCollection(
    includedPaths: [root.path],
    resourceProvider: resources,
    sdkPath: sdkPath,
  );
  addTearDown(collection.dispose);
  final context = collection.contexts.single as DriverBasedAnalysisContext;
  final absolute = resources.pathContext.join(
    root.path,
    'lib',
    'app',
    'main.dart',
  );
  final parsed =
      context.currentSession.getParsedUnit(absolute) as ParsedUnitResult;
  expect(parsed.diagnostics, isEmpty);
  final imports = context.driver.fsState
      .getFileForPath(absolute)
      .kind
      .libraryImports;
  final original = imports.first as state.LibraryImportWithFile;
  final reads = <int>[];
  imports[0] = state.LibraryImportWithFile(
    container: original.container,
    unlinked: original.unlinked,
    selectedUri: original.selectedUri,
    uris: _ObservedDirectiveUris(original.uris, (branch) {
      reads.add(branch);
      onRead?.call(branch);
    }),
  );
  final request = ProjectRequest(
    RepositorySelection(root.path),
    PlanProject('app', dartProjectFormat, ['./'], 0),
    CanonicalCorpus.fromAdmitted({'lib/app/main.dart'})
        .sourceViews([dartProjectFormat])[dartProjectFormat]!,
    adapterLabel: dartProjectFormat.adapterLabel,
    repeatedEvidenceCode: dartAdapterBinding.repeatedEvidenceCode,
    contextDescriptorRecovery: dartAdapterBinding.contextDescriptorRecovery,
    contextMembershipRecovery: dartAdapterBinding.contextMembershipRecovery,
  );
  final evidence = ProjectEvidence(
    request,
    [],
    [],
    [],
    discoveryComplete: true,
  );
  return (
    directives: DartDirectives(
      request,
      resources,
      sdkPath,
      FolderBasedDartSdk(resources, resources.getFolder(sdkPath)),
      null,
      collection,
      scheduleFolderRead: RankedReads<DartResourceAdmission?>().schedule,
    ),
    parsed: parsed,
    context: context,
    recorder: CellRecorder(
      evidence,
      SourceCell('lib/app/main.dart', 'context'),
    ),
    evidence: evidence,
    reads: reads,
  );
}

class _ObservedDirectiveUris extends state.DirectiveUris {
  final void Function(int) _read;

  _ObservedDirectiveUris(state.DirectiveUris original, this._read)
    : super(
        primary: original.primary,
        configurations: _ObservedConfigurations(original.configurations, _read),
        selected: original.selected,
      );

  @override
  state.DirectiveUri get primary {
    _read(0);
    return super.primary;
  }
}

class _ObservedConfigurations extends ListBase<state.DirectiveUri> {
  final List<state.DirectiveUri> _branches;
  final void Function(int) _read;

  _ObservedConfigurations(this._branches, this._read);

  @override
  int get length => _branches.length;

  @override
  state.DirectiveUri operator [](int index) {
    _read(index + 1);
    return _branches[index];
  }

  @override
  set length(int value) =>
      throw UnsupportedError('Read-only compiler branches');

  @override
  void operator []=(int index, state.DirectiveUri value) =>
      throw UnsupportedError('Read-only compiler branches');
}
