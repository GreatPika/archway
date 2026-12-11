// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'package:archway/src/inspection/dart_project_format.dart';
import 'package:archway/src/inspection/dart_adapter.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:archway/src/plan/policy_loader.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/dart_fixture.dart' show dartFixture, dartPolicy;
import '../support/json_values.dart';

// Compare on-disk source selections and aliases with the corresponding lexical
// Plan results and the resulting Inspection coverage.
// This owning suite compares filesystem selections, aliases and lexical Plan coverage as one fixture family.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
void main() {
  _testDirectoryBasenameExclusions();

  test(
    'a broad source refusal qualifies the normalized occupancy domain',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-source-nfc-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      const raw = 'cafe\u0301';
      await File('${root.path}/$raw/actual.dart').create(recursive: true);
      await Directory('${root.path}/empty').create();
      if (!root.listSync().any((entry) => p.basename(entry.path) == raw)) {
        markTestSkipped(
          'Host does not expose the planted decomposed spelling.',
        );
        return;
      }
      await File('${root.path}/architecture.yaml').writeAsString(
        jsonEncode({
          'version': 2,
          'subsystems': <Object?>[],
          'projects': <Object?>[],
          'scope': ['./'],
          'exclude': <Object?>[],
          'nodes': [
            for (final id in ['café', 'empty'])
              {
                'id': id == 'café' ? 'app' : id,
                'responsibility': id,
                'owns': ['$id/'],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
          ],
          'structure': {
            'occupancy': {
              'nodes': ['app', 'empty'],
              'owns': ['app', 'empty'],
            },
          },
        }),
      );
      final report = await Inspection(adapter: dartAdapterBinding)
          .check(RepositorySelection(root.path));
      expect(report.diagnostics, isEmpty);
      expect(
        jsonObjects(report.payload['violations'])
            .map((row) => (row['code'], row['rule_pointer'])),
        unorderedEquals([
          ('STRUCTURE_NODE_EMPTY', '/structure/occupancy/nodes/1'),
          ('STRUCTURE_OWNS_EMPTY', '/nodes/1/owns/0'),
        ]),
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
            .map((row) => row['rule_pointer']),
        unorderedEquals(['/structure/occupancy/nodes/0', '/nodes/0/owns/0']),
      );
      final refusal = jsonObjects(report.payload['unknowns'])
          .singleWhere((row) => row['code'] == 'CORPUS_ENUMERATION_FAILED');
      expect(refusal['path'], isNull);
      expect(refusal['message'], contains(raw));
      expect((report.payload['observed'] as Map)['files'], 0);
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    },
  );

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
          'version': 2,
          'subsystems': <Object?>[],
          'projects': <Object?>[],
          'scope': scope,
          'exclude': <Object?>[],
          'nodes': <Object?>[],
        }),
      );
      final report = await Inspection(adapter: dartAdapterBinding)
          .check(RepositorySelection(root.path));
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
      final report = await Inspection(adapter: dartAdapterBinding)
          .check(RepositorySelection(root.path));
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
            'version: 2\nsubsystems: []\nprojects: []\nscope: [$scope]\nexclude: [$exclude]\nnodes: []\n',
      );
      await Directory('${root.path}/lib').delete(recursive: true);
      await Directory('${root.path}/lib').create();
      await File('${root.path}/lib/main.dart').writeAsString('class Main {}');
      final selection = RepositorySelection(root.path);
      final loaded = await loadPlan(selection, format: dartProjectFormat);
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
      final report = await Inspection(adapter: dartAdapterBinding)
          .check(selection);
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
    final report = await Inspection(adapter: dartAdapterBinding)
        .check(RepositorySelection(root.path));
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
        policy: 'version: 2\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [lib]\nexclude: []\nnodes: []\n',
      );
      final report = await Inspection(adapter: dartAdapterBinding)
          .check(RepositorySelection(root.path));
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
      final report = await Inspection(adapter: dartAdapterBinding)
          .check(RepositorySelection(root.path));
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
    },
  );

  test('empty projects and nodes cannot hide existing scoped code', () async {
    final root = await dartFixture(
      policy: 'version: 2\nsubsystems: []\nprojects: []\nscope: [lib/]\nexclude: []\nnodes: []\n',
    );
    final report = await Inspection(adapter: dartAdapterBinding)
        .check(RepositorySelection(root.path));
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

void _testDirectoryBasenameExclusions() {
  test(
    'directory exclusions prune source routes while discovery can descend',
    () async {
      final root = await _sourceBasenameFixture();
      final selection = RepositorySelection(root.path);
      final visited = <String>[];
      final report = await runZoned(
        () => Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
          adapter: dartAdapterBinding,
        ).check(selection),
        zoneValues: {#archwayBeforeObservationCanonical: visited.add},
      );
      expect(report.diagnostics, isEmpty);
      _expectSourceBasenameCoverage(report.payload);
      expect(visited, isNot(contains(p.join(root.path, 'tree', 'skip.dart'))));
      final loaded = await loadPlan(selection, format: dartProjectFormat);
      expect(
        loaded.plan?.owner('tree/a/skip.dart/exact.dart').ownerId,
        'module',
      );
    },
  );
}

Future<Directory> _sourceBasenameFixture() async {
  final temporary = await Directory.systemTemp.createTemp(
    'archway-source-basename-',
  );
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  for (final path in [
    'tree/skip.dart/outer.dart',
    'tree/a/skip.dart/exact.dart',
    'tree/a/skip.dart/lib/hidden.dart',
    'tree/b/skip.dart',
    'tree/case/Skip.dart/case.dart',
    'tree/skip.dart-copy/similar.dart',
  ]) {
    await File(p.joinAll([root.path, ...path.split('/')]))
        .create(recursive: true);
  }
  if (!Platform.isWindows) {
    await Link(p.join(root.path, 'tree', 'links', 'skip.dart'))
        .create('absent', recursive: true);
  }
  await File(p.join(root.path, 'tree', 'a', 'skip.dart', 'pubspec.yaml'))
      .writeAsString('name: admitted_package');
  await File(p.join(root.path, 'architecture.yaml'))
      .writeAsString(_sourceBasenamePolicy);
  return root;
}

void _expectSourceBasenameCoverage(Map<String, Object?> payload) {
  expect(
    jsonObjects(jsonObject(payload['coverage'])['files'])
        .map((row) => row['path']),
    [
      'tree/b/skip.dart',
      'tree/case/Skip.dart/case.dart',
      'tree/skip.dart-copy/similar.dart',
    ],
  );
  expect(
    jsonObjects(payload['violations'])
        .where((row) => row['code'] == 'STRUCTURE_PACKAGE_UNEXPECTED')
        .map((row) => row['path']),
    ['tree/a/skip.dart/'],
  );
  expect(
    jsonObjects(payload['unknowns'])
        .where((row) => row['code'] == 'SOURCE_SYMLINK')
        .map((row) => row['path']),
    [if (!Platform.isWindows) 'tree/links/skip.dart'],
  );
}

const _sourceBasenamePolicy = '''
version: 2
subsystems: []
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [tree/, tree/a/skip.dart/exact.dart]
exclude: []
exclude_directory_basenames: [skip.dart]
nodes:
  - id: module
    responsibility: Test ownership
    owns: [tree/]
    public: []
    allows: []
structure:
  discovery:
    workspace:
      project: app
      bindings: []
      scope: [tree/a/skip.dart/]
      exclude: []
      source_roots: [lib/]
''';
