import 'dart:async';
import 'dart:io';

import 'package:archway/src/bootstrap/bootstrap.dart';
import 'package:test/test.dart';

// Independent native filesystem callbacks check preflight refusal, exclusive
// creation and preservation of existing or replaced paths. Partial-write cases
// assert exact created and residual outcomes at the same Bootstrap boundary.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  test(
    'TypeScript preview, creation and conflict preserve the starter',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-template-');
      addTearDown(() => root.delete(recursive: true));
      final policy = File('${root.path}/architecture.yaml');
      const content = '''# Archway: typescript template
version: 5
subsystems: []
projects:
  - id: app
    adapter: typescript
    package_roots: [./]
    tsconfig: tsconfig.json
scope: []
exclude: []
nodes: []
''';
      final bootstrap = Bootstrap();
      final preview = await bootstrap.initialize(root.path, 'typescript', true);
      expect(preview.plannedFiles.single.content, content);
      expect(await root.list().isEmpty, isTrue);
      final created = await bootstrap.initialize(
        root.path,
        'typescript',
        false,
      );
      expect(created.createdPaths, ['architecture.yaml']);
      expect(await policy.readAsString(), content);
      await policy.writeAsString('keep');
      final conflict = await bootstrap.initialize(
        root.path,
        'typescript',
        false,
      );
      expect(conflict.conflictingPaths, ['architecture.yaml']);
      expect(await policy.readAsString(), 'keep');
    },
  );

  test(
    'existing policy files, directories and dangling links prevent all writes',
    () async {
      for (final kind in ['file', 'directory', 'link']) {
        for (final dryRun in [true, false]) {
          final root = await Directory.systemTemp.createTemp('archway-policy-');
          addTearDown(() => root.delete(recursive: true));
          final target = '${root.path}/architecture.yaml';
          if (kind == 'file') await File(target).writeAsString('user policy');
          if (kind == 'directory') await Directory(target).create();
          if (kind == 'link') await Link(target).create('missing-policy');
          final before = await FileSystemEntity.type(
            target,
            followLinks: false,
          );
          final result = await Bootstrap().initialize(
            root.path,
            'dart',
            dryRun,
          );
          expect(result.outcome, 'conflict');
          expect(result.conflictingPaths, ['architecture.yaml']);
          expect(result.createdPaths, isEmpty);
          expect(result.residualPaths, isEmpty);
          expect(result.plannedFiles, hasLength(dryRun ? 1 : 0));
          expect(
            await FileSystemEntity.type(target, followLinks: false),
            before,
          );
          if (kind == 'file') {
            expect(await File(target).readAsString(), 'user policy');
          }
          if (kind == 'link') {
            expect(await Link(target).target(), 'missing-policy');
          }
          expect(await root.list().length, 1);
        }
      }
    },
  );

  test(
    'ASCII-case startup collisions are refused before any write on every OS',
    () async {
      for (final entry in {
        'ArChItEcTuRe.YaMl': 'architecture.yaml',
        'ARCHITECTURE.YAML': 'architecture.yaml',
      }.entries) {
        for (final dryRun in [true, false]) {
          final root = await Directory.systemTemp.createTemp('archway-case-');
          addTearDown(() => root.delete(recursive: true));
          final existing = File('${root.path}/${entry.key}');
          await existing.writeAsString('keep original');
          final result = await Bootstrap().initialize(
            root.path,
            'dart',
            dryRun,
          );
          expect(result.outcome, 'conflict');
          expect(result.conflictingPaths, [entry.value]);
          expect(result.createdPaths, isEmpty);
          expect(result.residualPaths, isEmpty);
          expect(result.plannedFiles, hasLength(dryRun ? 1 : 0));
          expect(result.diagnostics.single.path, entry.value);
          expect(result.diagnostics.single.message, contains(entry.key));
          expect(await existing.readAsString(), 'keep original');
          expect(await root.list().length, 1);
        }
      }
    },
  );

  test('init creates only the previewed policy beside an existing architecture guide', () async {
    final root = await Directory.systemTemp.createTemp('archway-create-');
    addTearDown(() => root.delete(recursive: true));
    final notes = File('${root.path}/ARCHITECTURE.md');
    await notes.writeAsString('project notes');
    final preview = await Bootstrap().initialize(root.path, 'dart', true);
    expect(preview.outcome, 'planned');
    expect(preview.plannedPaths, ['architecture.yaml']);
    expect(await root.list().length, 1);
    final result = await Bootstrap().initialize(root.path, 'dart', false);
    expect(result.outcome, 'created');
    expect(result.createdPaths, ['architecture.yaml']);
    expect(result.plannedFiles, isEmpty);
    expect(result.residualPaths, isEmpty);
    expect(await notes.readAsString(), 'project notes');
    expect(await root.list().length, 2);
    final file = preview.plannedFiles.single;
    expect(file.path, 'architecture.yaml');
    expect(
      file.content
          .split('\n')
          .where((line) => !line.startsWith('#'))
          .join('\n'),
      'version: 5\nsubsystems: []\nprojects:\n  - id: app\n    adapter: dart\n    package_roots: [./]\nscope: []\nexclude: []\nnodes: []\n',
    );
    expect(
      await File('${root.path}/architecture.yaml').readAsString(),
      file.content,
    );
  });

  test(
    'failure before exclusive create rolls back without residual files',
    () async {
      final root = await Directory.systemTemp.createTemp('archway-first-fail-');
      addTearDown(() => root.delete(recursive: true));
      final result = await runZoned(
        () => Bootstrap().initialize(root.path, 'dart', false),
        zoneValues: {
          #archwayBootstrapFault: (String stage, String path) {
            if (stage == 'beforeCreate') {
              throw FileSystemException('Injected create failure', path);
            }
          },
        },
      );
      expect(result.outcome, 'rolled_back');
      expect(result.createdPaths, isEmpty);
      expect(result.residualPaths, isEmpty);
      expect(result.diagnostics.single.code, 'INIT_WRITE_FAILED');
      expect(await root.list().toList(), isEmpty);
    },
  );

  test('write failure reports the created policy as a residual', () async {
    final root = await Directory.systemTemp.createTemp('archway-write-fail-');
    addTearDown(() => root.delete(recursive: true));
    final result = await runZoned(
      () => Bootstrap().initialize(root.path, 'dart', false),
      zoneValues: {
        #archwayBootstrapFault: (String stage, String path) {
          if (stage == 'beforeWrite' && path == 'architecture.yaml') {
            throw const FileSystemException('Injected write failure');
          }
        },
      },
    );
    expect(result.diagnostics.first.code, 'INIT_WRITE_FAILED');
    expect(result.diagnostics.first.path, 'architecture.yaml');
    expect(result.outcome, 'partial');
    expect(result.createdPaths, ['architecture.yaml']);
    expect(result.residualPaths, result.createdPaths);
    expect(
      result.diagnostics.map((d) => d.code),
      containsAll(['INIT_WRITE_FAILED', 'INIT_ROLLBACK_FAILED']),
    );
    expect(await File('${root.path}/architecture.yaml').length(), 0);
  });

  test('exclusive-create race keeps the other writer file and reports its conflict', () async {
    final root = await Directory.systemTemp.createTemp('archway-race-');
    addTearDown(() => root.delete(recursive: true));
    final result = await runZoned(
      () => Bootstrap().initialize(root.path, 'dart', false),
      zoneValues: {
        #archwayBootstrapFault: (String stage, String path) {
          if (stage == 'beforeCreate' && path == 'architecture.yaml') {
            File('${root.path}/$path').writeAsStringSync('other writer');
          }
        },
      },
    );
    expect(result.outcome, 'rolled_back');
    expect(result.createdPaths, isEmpty);
    expect(result.residualPaths, isEmpty);
    expect(result.conflictingPaths, ['architecture.yaml']);
    expect(
      await File('${root.path}/architecture.yaml').readAsString(),
      'other writer',
    );
  });

  test('replacement during failed init is never overwritten or deleted by rollback', () async {
    final root = await Directory.systemTemp.createTemp('archway-replacement-');
    addTearDown(() => root.delete(recursive: true));
    final result = await runZoned(
      () => Bootstrap().initialize(root.path, 'dart', false),
      zoneValues: {
        #archwayBootstrapFault: (String stage, String path) {
          if (stage == 'beforeWrite' && path == 'architecture.yaml') {
            final policy = File('${root.path}/architecture.yaml');
            policy.deleteSync();
            policy.writeAsStringSync('replacement belongs to someone else');
            throw FileSystemException('Injected write failure', path);
          }
        },
      },
    );
    expect(result.outcome, 'partial');
    expect(result.createdPaths, ['architecture.yaml']);
    expect(result.residualPaths, ['architecture.yaml']);
    expect(
      result.diagnostics.map((d) => d.code),
      contains('INIT_ROLLBACK_FAILED'),
    );
    expect(
      await File('${root.path}/architecture.yaml').readAsString(),
      'replacement belongs to someone else',
    );
  });

  test(
    'dangling replacement remains an explicit residual after init failure',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-dangling-residual-',
      );
      addTearDown(() => root.delete(recursive: true));
      final result = await runZoned(
        () => Bootstrap().initialize(root.path, 'dart', false),
        zoneValues: {
          #archwayBootstrapFault: (String stage, String path) {
            if (stage == 'beforeWrite' && path == 'architecture.yaml') {
              File('${root.path}/architecture.yaml').deleteSync();
              Link('${root.path}/architecture.yaml').createSync('missing');
              throw const FileSystemException('Injected write failure');
            }
          },
        },
      );
      expect(result.outcome, 'partial');
      expect(result.createdPaths, ['architecture.yaml']);
      expect(result.residualPaths, ['architecture.yaml']);
      expect(Link('${root.path}/architecture.yaml').targetSync(), 'missing');
    },
  );

  test(
    'dry-run cannot claim a plan for an inaccessible missing root',
    () async {
      final root = await Directory.systemTemp.createTemp(
        'archway-missing-root-',
      );
      addTearDown(() => root.delete(recursive: true));
      await expectLater(
        Bootstrap().initialize('${root.path}/missing', 'dart', true),
        throwsA(isA<FileSystemException>()),
      );
      expect(await root.list().toList(), isEmpty);
    },
  );

  test(
    'already removed created paths are not reported as residual files',
    () async {
      final runnerTemp = Platform.environment['RUNNER_TEMP'];
      final base = runnerTemp == null
          ? Directory.systemTemp
          : Directory(runnerTemp);
      final root = await base.createTemp('archway-disappeared-');
      print('BOOTSTRAP_RESIDUAL_TEST_ROOT=${root.path}');
      addTearDown(() => root.delete(recursive: true));
      final result = await runZoned(
        () => Bootstrap().initialize(root.path, 'dart', false),
        zoneValues: {
          #archwayBootstrapFault: (String stage, String path) {
            if (stage == 'beforeWrite' && path == 'architecture.yaml') {
              File('${root.path}/architecture.yaml').deleteSync();
              throw FileSystemException('Injected write failure', path);
            }
          },
        },
      );
      print(
        'BOOTSTRAP_RESIDUAL_COMPLETED outcome=${result.outcome} '
        'created=${result.createdPaths} residual=${result.residualPaths}',
      );
      expect(result.outcome, 'rolled_back');
      expect(result.createdPaths, ['architecture.yaml']);
      expect(result.residualPaths, isEmpty);
      expect(await root.list().toList(), isEmpty);
    },
  );
}
