import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:test/test.dart';

import '../support/dart_fixture.dart' show dartFixture, dartPolicy;
import '../support/json_values.dart';

// Compare on-disk source selections and aliases with the corresponding lexical
// Plan results and the resulting Inspection coverage.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test('source failures retain original admission scopes and actual descendant paths', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-source-boundaries-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Link('${root.path}/linked').create('missing');
    await Directory('${root.path}/container').create();
    await Link('${root.path}/container/linked').create('missing');
    for (final (scope, paths) in [
      (['linked/'], ['linked/']),
      (['linked/nested.dart'], ['linked/nested.dart']),
      (['linked/', 'linked/nested.dart'], ['linked/', 'linked/nested.dart']),
      (['container/'], ['container/linked']),
      (['./'], ['container/linked', 'linked']),
    ]) {
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 1,
          'projects': <Object?>[],
          'scope': scope,
          'exclude': <Object?>[],
          'nodes': <Object?>[],
        }),
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(
        jsonObjects(report.payload['unknowns']).map(
          (row) => (
            row['code'],
            row['path'],
            row['project_id'],
            row['source_range'],
          ),
        ),
        [for (final path in paths) ('SOURCE_SYMLINK', path, null, null)],
        reason: '$scope',
      );
      expect((report.payload['observed'] as Map)['files'], 0);
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    }
  });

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
}
