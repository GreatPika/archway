import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:test/test.dart';

import 'dart_inspection_test.dart' show dartFixture, dartPolicy, layeredPolicy;
import 'support/json_values.dart';

// Keep compiler-independent Inspection outcomes together at the report boundary.
// Branches register fixture variants and their report expectations in this owning
// suite; they do not represent production decision logic.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
  test('invalid policy stops inspection before compiler discovery', () async {
    final root = await Directory.systemTemp.createTemp('archway-inspection-');
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString(
      'version: 2\nprojects: []\nscope: []\nexclude: []\nnodes: []\nsubsystems: [{id: loop, responsibility: Loop, parent: loop}]\n',
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'invalid_policy');
    expect(report.diagnostics.single['code'], 'SUBSYSTEM_PARENT_CYCLE');
    expect(report.payload['policy_valid'], false);
    expect(report.payload['analysis_complete'], false);
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(report.payload['coverage'], {
      'files': <Object?>[],
      'projects': <Object?>[],
    });
    expect(report.toolVersions, {'dart_adapter': null, 'dart_sdk': null});
  });
  test(
    'CLI check emits its complete report and status on stdout only',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-check-cli-');
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 1\nprojects: []\nscope: []\nexclude: []\nnodes: []\n',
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
    'a known violation survives an unresolved import in an incomplete report',
    () async {
      final root = await dartFixture(
        main: "export '../core/private.dart';\nimport './missing.dart';\n",
        policy: layeredPolicy.replaceFirst(
          'owns: [lib/core/]\n    allows: []\n    public: []',
          'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]',
        ),
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 2,
      });
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'LAYER_DEPENDENCY_NOT_ALLOWED',
      );
      expect(
        jsonObjects(report.payload['violations']).single['rule_pointer'],
        '/subsystems/1/layers',
      );
      expect(
        jsonObjects(report.payload['unknowns']).map((d) => d['code']),
        contains('UNRESOLVED_IMPORT'),
      );
      final inputs = jsonObjects(
        jsonObject(report.payload['input_identity'])['inputs'],
      );
      expect(
        inputs.any(
          (i) =>
              i['presence'] == 'absent' &&
              jsonObject(i['location'])['path'] == 'lib/app/missing.dart',
        ),
        true,
      );
      expect(inputs.any((i) => i['kind'] == 'inventory'), true);
    },
  );

  test(
    'policy-excluded directory aliases do not create corpus failures',
    () async {
      final root = await dartFixture(
        policy: dartPolicy.replaceFirst(
          'exclude: []',
          'exclude: [lib/ignored/]',
        ),
      );
      await Link('${root.path}/lib/ignored').create('${root.path}/lib/core');
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(report.payload['unknowns'], isEmpty);
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
    },
  );

  for (final (scope, exclude, ownership, selected) in [
    ('lib/', 'lib', 'unowned', true),
    ('lib/', 'lib/main.dart/', 'unowned', true),
    ('lib/main.dart/', '', 'outside_scope', false),
  ]) {
    test('corpus agrees with lexical selection for scope $scope exclude $exclude', () async {
      final root = await dartFixture(
        policy:
            'version: 1\nprojects: []\nscope: [$scope]\nexclude: [$exclude]\nnodes: []\n',
      );
      await Directory('${root.path}/lib').delete(recursive: true);
      await Directory('${root.path}/lib').create();
      await File('${root.path}/lib/main.dart').writeAsString('class Main {}');
      final selection = RepositorySelection(root.path);
      final loaded = await loadPlan(selection);
      final plan = loaded.plan ?? fail('Expected a loaded Plan.');
      expect(plan.owner('lib/main.dart').ownership, ownership);
      expect(
        plan.allowsPaths('lib/main.dart', 'lib/main.dart').decision,
        'undetermined',
      );
      expect(
        plan.allowsPaths('lib/main.dart', 'lib/main.dart').reason,
        'ownership_unknown',
      );
      final report = await Inspection().check(selection);
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['files'])
            .map((f) => f['path']),
        selected ? ['lib/main.dart'] : <String>[],
      );
      expect(report.payload['observed'], {
        'files': selected ? 1 : 0,
        'analyzed_files': 0,
        'edges': 0,
      });
      expect(report.status, selected ? 'incomplete' : 'ok');
      expect(
        jsonObjects(report.payload['violations']).map((d) => d['code']),
        selected ? ['SOURCE_UNOWNED'] : <String>[],
      );
      expect(
        jsonObjects(report.payload['unknowns']).map((d) => d['code']),
        selected ? ['ANALYSIS_CONTEXT_MISSING'] : <String>[],
      );
    });
  }

  test('a declared Dart project can prove its empty policy corpus', () async {
    final root = await dartFixture(
      policy: dartPolicy
          .replaceFirst('scope: [lib/]', 'scope: []')
          .replaceFirst('owns: [lib/app/]', 'owns: []')
          .replaceFirst('owns: [lib/core/]', 'owns: []'),
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'ok');
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    final projects = jsonObjects(
      jsonObject(report.payload['coverage'])['projects'],
    );
    expect(projects, hasLength(1));
    expect(projects.single['project_id'], 'app');
    expect(projects.single['adapter'], 'dart');
    expect(projects.single['status'], 'complete');
    expect(projects.single['files'], 0);
    expect(projects.single['analyzed_files'], 0);
    expect(projects.single['contexts'], isNotEmpty);
  });

  test(
    'an exact-file scope operand does not become a directory prefix',
    () async {
      final root = await dartFixture(
        policy: 'version: 1\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [lib]\nexclude: []\nnodes: []\n',
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.payload['observed'], {
        'files': 0,
        'analyzed_files': 0,
        'edges': 0,
      });
    },
  );

  test(
    'an exact scope entry cannot hide a later directory-prefix entry',
    () async {
      final root = await dartFixture(
        policy: dartPolicy.replaceFirst('scope: [lib/]', 'scope: [lib, lib/]'),
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
    },
  );

  test('two compiler memberships remain ambiguous rather than choosing the first project', () async {
    final root = await dartFixture(
      policy: dartPolicy.replaceFirst(
        'scope:',
        '  - id: other\n    adapter: dart\n    package_roots: [./]\nscope:',
      ),
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final rows = jsonObjects(jsonObject(report.payload['coverage'])['files']);
    expect(
      rows.every(
        (f) =>
            f['assignment'] == 'ambiguous' &&
            f['project_id'] == null &&
            f['context_id'] == null,
      ),
      true,
    );
    expect(jsonObjects(rows.first['candidates']).map((c) => c['project_id']), [
      'app',
      'other',
    ]);
    expect(jsonObject(report.payload['facts'])['edges'], hasLength(2));
  });

  test('empty projects and nodes cannot hide existing scoped code', () async {
    final root = await dartFixture(
      policy:
          'version: 1\nprojects: []\nscope: [lib/]\nexclude: []\nnodes: []\n',
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    expect(report.payload['observed'], {
      'files': 2,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(jsonObjects(report.payload['violations']).map((d) => d['code']), [
      'SOURCE_UNOWNED',
      'SOURCE_UNOWNED',
    ]);
    expect(jsonObjects(report.payload['unknowns']).map((d) => d['code']), [
      'ANALYSIS_CONTEXT_MISSING',
      'ANALYSIS_CONTEXT_MISSING',
    ]);
  });

  test(
    'target exclusion precedes module permission even for an unowned source',
    () async {
      final policy = layeredPolicy
          .replaceFirst('exclude: []', 'exclude: [lib/ignored/]')
          .replaceFirst('owns: [lib/app/]', 'owns: [lib/app/known.dart]');
      final root = await dartFixture(
        policy: policy,
        main: "import '../ignored/target.dart';",
      );
      await Directory('${root.path}/lib/ignored').create();
      await File('${root.path}/lib/ignored/target.dart')
          .writeAsString('class Ignored {}');
      await File('${root.path}/lib/app/known.dart')
          .writeAsString("import '../core/private.dart';");
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(
        jsonObjects(report.payload['violations']).map((d) => d['code']).toSet(),
        {
          'SOURCE_UNOWNED',
          'LOCAL_TARGET_EXCLUDED',
          'LAYER_DEPENDENCY_NOT_ALLOWED',
        },
      );
      expect(jsonObject(report.payload['facts'])['edges'], hasLength(2));
    },
  );

  test(
    'a Dart directory alias retains canonical target boundary evidence',
    () async {
      final root = await dartFixture(
        main: "import '../alias/private.dart';\n",
        policy: dartPolicy.replaceFirst(
          'scope: [lib/]',
          'scope: [lib/app/, lib/core/]',
        ),
      );
      await Link('${root.path}/lib/alias').create('${root.path}/lib/core');
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(
        jsonObjects(report.payload['violations']).map((d) => d['code']),
        contains('DEPENDENCY_NOT_ALLOWED'),
      );
    },
  );

  test(
    'Inspection uses the same exact public-target predicate as Plan',
    () async {
      final privatePolicy = dartPolicy
          .replaceFirst('allows: []', 'allows: [core]')
          .replaceFirst('nodes:\n  - id: app', 'nodes:\n  - id: z_app');
      final root = await dartFixture(policy: privatePolicy);
      final denied = await Inspection().check(RepositorySelection(root.path));
      final violation = jsonObjects(denied.payload['violations']).single;
      expect(violation['code'], 'TARGET_NOT_PUBLIC');
      expect(violation['rule_pointer'], '/nodes/1/public');
      await File('${root.path}/architecture.yaml').writeAsString(
        privatePolicy.replaceFirst(
          'owns: [lib/core/]\n    allows: []\n    public: []',
          'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]',
        ),
      );
      final allowed = await Inspection().check(RepositorySelection(root.path));
      expect(allowed.status, 'ok');
      expect(allowed.payload['violations'], isEmpty);
    },
  );
}
