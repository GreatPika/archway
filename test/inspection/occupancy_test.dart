import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/json_values.dart';
import '../support/physical_check.dart' show inertDartBindings;

// Keep the original owns, empty selection, and cancellation cases beside
// their independently observed occupancy outcomes.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test('original owns occupancy retains duplicates and only dependent absence is unknown', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-original-owns-',
    );
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/a/b').create(recursive: true);
    await File('${root.path}/a/x.dart').writeAsString('class X {}');
    final occupancy = <String, Object?>{
      'owns': ['app', 'app'],
    };
    final policy = {
      'version': 4,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': ['a/'],
      'exclude': <Object?>[],
      'nodes': [
        {
          'id': 'app',
          'responsibility': 'App',
          'owns': ['a/', 'a/b/', 'a/b/', 'a/exact.dart'],
          'public': <Object?>[],
          'allows': <Object?>[],
        },
      ],
      'structure': {'occupancy': occupancy},
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
    for (final state in [
      'owns-only',
      'empty',
      'nested',
      'full',
      'unavailable',
    ]) {
      if (state == 'empty') {
        occupancy['nodes'] = ['app'];
        await File('${root.path}/architecture.yaml')
            .writeAsString(jsonEncode(policy));
      }
      if (state == 'nested') {
        await File('${root.path}/a/b/y.dart').writeAsString('class Y {}');
      }
      if (state == 'full') {
        await File('${root.path}/a/exact.dart').writeAsString('class Exact {}');
      }
      if (state == 'unavailable') {
        await Directory('${root.path}/a/b').delete(recursive: true);
        await Link('${root.path}/a/b').create('../missing');
      }
      final report = await Inspection(bindings: inertDartBindings)
          .check(RepositorySelection(root.path));
      final empty = jsonObjects(report.payload['violations'])
          .where((row) => (row['code'] as String).startsWith('STRUCTURE_'));
      expect(
        empty.map((row) => (row['code'], row['path'], row['rule_pointer'])),
        [
          if (state == 'owns-only' || state == 'empty') ...[
            ('STRUCTURE_OWNS_EMPTY', 'a/b/', '/nodes/0/owns/1'),
            ('STRUCTURE_OWNS_EMPTY', 'a/b/', '/nodes/0/owns/2'),
          ],
          if (state == 'owns-only' || state == 'empty' || state == 'nested')
            ('STRUCTURE_OWNS_EMPTY', 'a/exact.dart', '/nodes/0/owns/3'),
        ],
        reason: state,
      );
      final unavailable = jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE');
      expect(unavailable.map((row) => (row['path'], row['rule_pointer'])), [
        if (state == 'unavailable') ...[
          ('a/b/', '/nodes/0/owns/1'),
          ('a/b/', '/nodes/0/owns/2'),
        ],
      ], reason: state);
      for (final row in [...empty, ...unavailable]) {
        expect(row['project_id'], null);
        expect(row['source_range'], null);
      }
      expect(
        (report.payload['observed'] as Map)['files'],
        {
          'owns-only': 1,
          'empty': 1,
          'nested': 2,
          'full': 3,
          'unavailable': 2,
        }[state],
      );
    }
  });

  test(
    'confirmed unread directory cannot occupy an exact file at its stem',
    () async {
      final temp = await Directory.systemTemp.createTemp('archway-typed-gap-');
      final root = Directory(await temp.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final entry = File(p.join(root.path, 'lib', 'a.dart', 'entry.txt'));
      await entry.create(recursive: true);
      await Link(p.join(root.path, 'lib', 'b.dart')).create('missing');
      await File(p.join(root.path, 'architecture.yaml')).writeAsString(
        jsonEncode({
          'version': 4,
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
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': [
                'lib/a.dart',
                'lib/a.dart/',
                'lib/b.dart',
                'lib/a.dart/descendant.dart',
              ],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
          ],
          'structure': {
            'occupancy': {
              'owns': ['app'],
            },
          },
        }),
      );
      final refused = <String>{};
      final report = await runZoned(
        () =>
            Inspection(bindings: inertDartBindings)
                .check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeInventoryEntryStat: (String path) {
            if (path == entry.path) {
              refused.add(path);
              throw FileSystemException('Cannot inspect test entry', path);
            }
          },
        },
      );
      expect(refused, {entry.path});
      expect(report.diagnostics, isEmpty);
      expect(report.status, 'incomplete');
      expect(jsonObject(report.payload['observed'])['files'], 0);
      final violations = jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_OWNS_EMPTY')
          .map(
            (row) => (
              row['path'],
              row['rule_pointer'],
              row['project_id'],
              row['source_range'],
            ),
          );
      final unknowns = jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['path'],
              row['rule_pointer'],
              row['project_id'],
              row['source_range'],
            ),
          );
      expect(
        violations,
        unorderedEquals([('lib/a.dart', '/nodes/0/owns/0', null, null)]),
      );
      expect(
        unknowns,
        unorderedEquals([
          ('lib/a.dart/', '/nodes/0/owns/1', null, null),
          ('lib/b.dart', '/nodes/0/owns/2', null, null),
          ('lib/a.dart/descendant.dart', '/nodes/0/owns/3', null, null),
        ]),
      );
    },
  );

  test('selected node occupancy distinguishes complete empty data and other owners', () async {
    final root = await Directory.systemTemp.createTemp('archway-occupancy-');
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/lib/a').create(recursive: true);
    await File('${root.path}/lib/a/data.txt').writeAsString('data');
    await File('${root.path}/lib/b.dart').writeAsString('void main() {}');
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 4,
        'subsystems': <Object?>[],
        'projects': [
          {
            'id': 'app',
            'adapter': 'dart',
            'package_roots': ['./'],
          },
        ],
        'scope': ['lib/'],
        'exclude': ['lib/a'],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['lib/a/'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
          {
            'id': 'b',
            'responsibility': 'B',
            'owns': ['lib/b.dart'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
          {
            'id': 'empty',
            'responsibility': 'Empty',
            'owns': ['lib/empty/'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
        ],
        'structure': {
          'occupancy': {
            'nodes': ['a', 'b', 'empty'],
            'owns': ['a'],
          },
        },
      }),
    );
    final report = await Inspection(bindings: inertDartBindings)
        .check(RepositorySelection(root.path));
    final structural = jsonObjects(report.payload['violations'])
        .where((d) => d['code'] == 'STRUCTURE_NODE_EMPTY')
        .toList();
    expect(structural.map((d) => d['rule_pointer']), [
      '/structure/occupancy/nodes/0',
      '/structure/occupancy/nodes/2',
    ]);
    expect(
      jsonObjects(report.payload['violations'])
          .where((d) => d['code'] == 'STRUCTURE_OWNS_EMPTY')
          .map(
            (d) => (
              d['path'],
              d['rule_pointer'],
              d['project_id'],
              d['source_range'],
            ),
          ),
      [('lib/a/', '/nodes/0/owns/0', null, null)],
    );
    for (final diagnostic in structural) {
      expect(diagnostic['path'], null);
      expect(diagnostic['project_id'], null);
      expect(diagnostic['source_range'], null);
    }
    expect(jsonObjects(report.payload['unknowns']).map((d) => d['code']), [
      'ANALYSIS_CONTEXT_MISSING',
    ]);
    expect(report.payload['observed'], {
      'files': 1,
      'analyzed_files': 0,
      'edges': 0,
    });
  });

  test('node occupancy retains completed negatives before a cancelled sibling domain', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-occupancy-cancel-',
    );
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/lib/a').create(recursive: true);
    await Directory('${root.path}/lib/b').create();
    await Directory('${root.path}/lib/c').create();
    await File('${root.path}/lib/a.dart/inner.dart').create(recursive: true);
    await File('${root.path}/architecture.yaml').writeAsString(
      jsonEncode({
        'version': 4,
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
        'exclude_directory_basenames': ['a.dart'],
        'nodes': [
          {
            'id': 'a',
            'responsibility': 'A',
            'owns': ['lib/a/'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
          {
            'id': 'b',
            'responsibility': 'B',
            'owns': ['lib/b/'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
          {
            'id': 'pruned',
            'responsibility': 'Pruned directory',
            'owns': ['lib/a.dart', 'lib/a.dart/', 'lib/a.dart/inner.dart'],
            'allows': <Object?>[],
            'public': <Object?>[],
          },
        ],
        'structure': {
          'occupancy': {
            'nodes': ['a', 'b'],
            'owns': ['pruned'],
          },
        },
      }),
    );
    final cancellation = Completer<void>();
    var replay = false;
    final nativeZone = Zone.current;
    final later = p.join(root.path, 'lib', 'c');
    final lateTraversal = <String>[];
    void recordType(String path) {
      if (cancellation.isCompleted &&
          !replay &&
          (path == later || p.isWithin(later, path))) {
        lateTraversal.add(path);
      }
    }

    final report = await IOOverrides.runZoned(
      () => runZoned(
        () => Inspection(
          cancelled: cancellation.future,
          bindings: inertDartBindings,
        ).check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeObservationCanonical: (String path) {
            if (!replay && path == p.join(root.path, 'lib', 'b')) {
              cancellation.complete();
            }
          },
          #archwayBeforeInputRecheck: () => replay = true,
        },
      ),
      fseGetType: (path, followLinks) {
        recordType(path);
        return nativeZone.run(
          () => FileSystemEntity.type(path, followLinks: followLinks),
        );
      },
      fseGetTypeSync: (path, followLinks) {
        recordType(path);
        return nativeZone.run(
          () => FileSystemEntity.typeSync(path, followLinks: followLinks),
        );
      },
    );
    expect(cancellation.isCompleted, true);
    expect(lateTraversal, isEmpty);
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['unknowns'])
          .map((d) => (d['code'], d['path'], d['rule_pointer'])),
      unorderedEquals([
        ('STRUCTURE_UNAVAILABLE', null, '/structure/occupancy/nodes/1'),
        ('STRUCTURE_UNAVAILABLE', 'lib/a.dart/', '/nodes/2/owns/1'),
        ('STRUCTURE_UNAVAILABLE', 'lib/a.dart/inner.dart', '/nodes/2/owns/2'),
      ]),
    );
    expect(
      jsonObjects(report.payload['violations'])
          .map((d) => (d['code'], d['path'], d['rule_pointer'])),
      unorderedEquals([
        ('STRUCTURE_NODE_EMPTY', null, '/structure/occupancy/nodes/0'),
        ('STRUCTURE_OWNS_EMPTY', 'lib/a.dart', '/nodes/2/owns/0'),
      ]),
    );
    expect(jsonObjects(report.payload['tool_errors']).map((d) => d['code']), [
      'INSPECTION_CANCELLED',
    ]);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });
}
