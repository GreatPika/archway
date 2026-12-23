import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
// Explicit composition and direct owning seams require these imports; a barrel would obscure dependency direction.
// ignore_for_file: number-of-imports

import 'package:archway/src/adapters/dart/project_format.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/corpus.dart';
import 'package:archway/src/observations/observed_inputs.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/dart_fixture.dart' show dartFixture, dartPolicy;
import '../support/json_values.dart';
import '../support/physical_check.dart' show inertDartBindings;

// Compare on-disk source selections and aliases with the corresponding lexical
// Plan results and the resulting Inspection coverage.
// This owning suite compares filesystem selections, aliases and lexical Plan coverage as one fixture family.
// ignore: cyclomatic-complexity, halstead-volume, maintainability-index, source-lines-of-code
void main() {
  _testDirectoryBasenameExclusions();
  // The callback owns assertions across the real loader and corpus boundary.
  // ignore: missing-test-assertion
  test(
    'mixed package searches use only their own exact manifests',
    _mixedManifestSearches,
  );
  // The callback owns assertions on delivered format domains, including vacancy.
  // ignore: missing-test-assertion
  test(
    'mixed corpus requests retain only their complete format domain',
    _mixedRequestFiles,
  );

  test('a requested policy hop refusal preserves its acquired baseline and real alias', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-policy-hop-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/original.yaml').writeAsString(
      'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n',
    );
    final selected = p.join(root.path, 'architecture.yaml');
    await Link(selected).create('original.yaml');
    var attempts = 0;
    final report = await runZoned(
      () =>
          Inspection(bindings: inertDartBindings)
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeObservationCanonical: (String path) {
          if (path == selected && ++attempts == 2) {
            // The already requested standalone hop fails after the baseline exists.
            throw FileSystemException(
              'private hop diagnostic',
              path,
              const OSError('denied', 13),
            );
          }
        },
      },
    );
    final failure = jsonObjects(report.payload['tool_errors']).single;
    expect(failure['code'], 'INPUT_OBSERVATION_FAILED');
    expect(failure['path'], 'architecture.yaml');
    expect(failure['message'], contains('resolve canonical path'));
    expect(failure['message'], contains('architecture.yaml'));
    expect(failure['message'], isNot(contains('private hop')));
    expect(failure['recovery_hints'], [
      allOf(
        contains('Restore access'),
        contains('stable physical route'),
        contains('run check'),
      ),
    ]);
    expect(
      attempts,
      4,
      reason: 'Baseline, requested hop, and two unchanged original replays.',
    );
    final identity = jsonObject(report.payload['input_identity']);
    expect(identity['rechecked'], true);
    expect(identity['changed_inputs'], isEmpty);
    expect(identity['aliases'], [
      {
        'observed_file_uri': File(selected).uri.toString(),
        'canonical_file_uri': File('${root.path}/original.yaml').uri.toString(),
      },
    ]);
    expect(
      jsonObjects(identity['inputs']).map(
        (row) =>
            (row['kind'], jsonObject(row['location'])['path'], row['hash']),
      ),
      [('policy', 'original.yaml', report.policyHash)],
    );
  });

  test(
    'listed file kind change keeps both kinds before corpus visit',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-listed-kind-refusal-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/lib').create();
      final target = p.join(root.path, 'lib', 'changed.dart');
      await File(target).writeAsString('class Old {}');
      await File('${root.path}/lib/peer.dart').writeAsString('class Peer {}');
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [lib/]\nexclude: []\nnodes: []\n',
      );
      final outside = Zone.current;
      var changes = 0;
      final report = await IOOverrides.runZoned(
        () =>
            Inspection(bindings: inertDartBindings)
                .check(RepositorySelection(root.path)),
        fseGetType: (path, followLinks) async {
          final type = await outside.run(
            () => FileSystemEntity.type(path, followLinks: followLinks),
          );
          if (path == target && !followLinks && changes == 0) {
            expect(type, FileSystemEntityType.file);
            // Return the genuine listing sample, then visit the replacement.
            File(path).deleteSync();
            Directory(path).createSync();
            changes++;
          }
          return type;
        },
      );
      expect(changes, 1);
      expect(report.status, 'incomplete');
      final failure = jsonObjects(report.payload['unknowns'])
          .singleWhere((row) => row['path'] == 'lib/changed.dart');
      expect(failure['code'], 'CORPUS_ENUMERATION_FAILED');
      expect(failure['message'], contains('inspect kind'));
      expect(failure['message'], contains('lib/changed.dart'));
      expect(failure['message'], contains('changed from file to directory'));
      expect(failure['recovery_hints'], [
        allOf(contains('stable selected input kind'), contains('run check')),
      ]);
      final identity = jsonObject(report.payload['input_identity']);
      expect(
        jsonObjects(identity['inputs']).where(
          (row) => jsonObject(row['location'])['path'] == 'lib/changed.dart',
        ),
        isEmpty,
      );
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['files'])
            .map((row) => row['path']),
        ['lib/peer.dart'],
      );
    },
  );

  test(
    'kind refusal reports the actual handoff without reading its replacement',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-kind-refusal-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/lib').create();
      final target = p.join(root.path, 'lib', 'changed.dart');
      await File(target).writeAsString('class Old {}');
      await File('${root.path}/lib/peer.dart').writeAsString('class Peer {}');
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [lib/]\nexclude: []\nnodes: []\n',
      );
      var changes = 0;
      final report = await runZoned(
        () =>
            Inspection(bindings: inertDartBindings)
                .check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeObservationCanonical: (String path) {
            if (path == target) {
              changes++;
              File(path).deleteSync();
              Directory(path).createSync();
            }
          },
        },
      );
      final failure = jsonObjects(report.payload['unknowns'])
          .singleWhere((row) => row['path'] == 'lib/changed.dart');
      expect(failure['code'], 'CORPUS_ENUMERATION_FAILED');
      expect(failure['message'], contains('inspect kind'));
      expect(failure['message'], contains('lib/changed.dart'));
      expect(failure['message'], contains('changed from file to directory'));
      expect(failure['recovery_hints'], [
        allOf(contains('stable selected input kind'), contains('run check')),
      ]);
      expect(changes, 1);
      final identity = jsonObject(report.payload['input_identity']);
      expect(
        jsonObjects(identity['inputs']).where(
          (row) => jsonObject(row['location'])['path'] == 'lib/changed.dart',
        ),
        isEmpty,
      );
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['files'])
            .map((row) => row['path']),
        ['lib/peer.dart'],
      );
      expect(
        jsonObjects(report.payload['tool_errors'])
            .where((row) => row['code'] == 'INPUT_READ_FAILED'),
        isEmpty,
      );
    },
  );

  test('accepted policy bytes survive refused alias baselining without invented identity', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-policy-refusal-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    const policy =
        'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n';
    await File('${root.path}/original.yaml').writeAsString(policy);
    final selected = p.join(root.path, 'architecture.yaml');
    await Link(selected).create('original.yaml');
    var attempts = 0;
    final report = await runZoned(
      () =>
          Inspection(bindings: inertDartBindings)
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeObservationCanonical: (String path) {
          if (path == selected && ++attempts == 1) {
            // Bounded canonical-stage refusal on an otherwise stable native alias.
            throw FileSystemException(
              'private diagnostic text',
              path,
              const OSError('denied', 13),
            );
          }
        },
      },
    );
    expect(
      report.policyHash,
      'sha256:b62b533dee2aae494ac88e58eeb4778e44ac88b83d2e61851239af87aaf57582',
    );
    final identity = jsonObject(report.payload['input_identity']);
    expect(identity['changed_inputs'], isEmpty);
    expect(identity['inputs'], isEmpty);
    expect(identity['aliases'], isEmpty);
    expect(identity['rechecked'], true);
    expect(
      attempts,
      2,
      reason: 'Original baseline attempt and mandatory replay only.',
    );
    final failure = jsonObjects(report.payload['tool_errors']).single;
    expect(failure['code'], 'INPUT_OBSERVATION_FAILED');
    expect(failure['path'], 'architecture.yaml');
    expect(failure['message'], contains('resolve canonical path'));
    expect(failure['message'], contains('architecture.yaml'));
    expect(failure['message'], contains('permission denied'));
    expect(failure['message'], isNot(contains('private diagnostic')));
    expect(failure['recovery_hints'], [
      allOf(
        contains('Restore access'),
        contains('stable physical route'),
        contains('run check'),
      ),
    ]);
    expect(report.status, 'incomplete');
  });

  test('inventory metadata refusal names the actual child and preserves independent scopes', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-child-refusal-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/broken').create();
    await Directory('${root.path}/peer').create();
    final child = File(p.join(root.path, 'broken', 'child.dart'));
    await child.writeAsString('class Child {}');
    await File('${root.path}/peer/ok.dart').writeAsString('class Ok {}');
    await File('${root.path}/architecture.yaml').writeAsString(
      'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [broken/, peer/]\nexclude: []\nnodes: []\n',
    );
    final outside = Zone.current;
    final attempts = <String>[];
    final report = await IOOverrides.runZoned(
      () =>
          Inspection(bindings: inertDartBindings)
              .check(RepositorySelection(root.path)),
      fseGetType: (path, followLinks) async {
        if (path == child.path) {
          attempts.add(path);
          // Bounded issuing-stage refusal; every other operation remains native.
          if (attempts.length == 1) {
            throw FileSystemException(
              'private content must not leak',
              path,
              const OSError('denied', 13),
            );
          }
        }
        return outside.run(
          () => FileSystemEntity.type(path, followLinks: followLinks),
        );
      },
    );
    final failure = jsonObjects(report.payload['unknowns'])
        .singleWhere((row) => row['code'] == 'CORPUS_ENUMERATION_FAILED');
    expect(failure['path'], 'broken/');
    expect(failure['message'], contains('inspect kind'));
    expect(failure['message'], contains('broken/child.dart'));
    expect(failure['message'], contains('permission denied'));
    expect(failure['message'], isNot(contains('private content')));
    expect(failure['recovery_hints'], [
      allOf(
        contains('Restore access'),
        contains('stable physical route'),
        contains('run check'),
      ),
    ]);
    expect(attempts, [child.path]);
    expect(
      jsonObjects(jsonObject(report.payload['coverage'])['files'])
          .map((row) => row['path']),
      ['peer/ok.dart'],
    );
    final identity = jsonObject(report.payload['input_identity']);
    expect(identity['rechecked'], true);
    expect(identity['changed_inputs'], isEmpty);
    expect(
      jsonObjects(identity['inputs']).where(
        (row) => jsonObject(row['location'])['path'] == 'broken/child.dart',
      ),
      isEmpty,
    );
    expect(
      jsonObjects(identity['inputs'])
          .where((row) => jsonObject(row['location'])['path'] == 'broken'),
      isEmpty,
    );
  });

  for (final stage in ['before', 'after', 'absence']) {
    test('structural root kind change $stage bracket retains both kinds', () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-structural-kind-change-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/pkg').create();
      final target = p.join(root.path, 'pkg', 'lib');
      if (stage != 'absence') {
        await File(target).writeAsString('ordinary file');
      }
      await Directory('${root.path}/peer').create();
      await File('${root.path}/peer/ok.dart').writeAsString('class Peer {}');
      await File('${root.path}/architecture.yaml').writeAsString('''version: 4
subsystems: []
projects: [{id: app, adapter: dart, package_roots: [pkg/]}]
scope: [peer/]
exclude: []
nodes: []
external_dependencies:
  packages: [{project: app, root: pkg/}]
structure:
  discovery:
    selected:
      project: app
      bindings: [pkg/]
      scope: []
      exclude: []
      source_roots: [lib/]
''');
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      final plan =
          loaded.plan ?? fail('Expected valid structural kind fixture.');
      final inputs = ObservedInputs(root.path);
      final outside = Zone.current;
      var asyncSamples = 0;
      var followedSamples = 0;
      var syncSamples = 0;
      var changes = 0;
      final corpus = await IOOverrides.runZoned(
        () => enumerateCorpus(plan, inputs, [], [], isCancelled: () => false),
        fseGetType: (path, followLinks) async {
          final type = await outside.run(
            () => FileSystemEntity.type(path, followLinks: followLinks),
          );
          if (path != target) return type;
          if (followLinks) {
            followedSamples++;
            return type;
          }
          asyncSamples++;
          if (asyncSamples == 2 && stage != 'after') {
            expect(
              type,
              stage == 'absence'
                  ? FileSystemEntityType.notFound
                  : FileSystemEntityType.file,
            );
            // Preserve the genuine sample; the closing bracket sees the new kind.
            if (stage != 'absence') File(path).deleteSync();
            Directory(path).createSync();
            changes++;
          }
          return type;
        },
        fseGetTypeSync: (path, followLinks) {
          final type = outside.run(
            () => FileSystemEntity.typeSync(path, followLinks: followLinks),
          );
          if (path != target || followLinks) return type;
          syncSamples++;
          if (stage != 'after' || syncSamples != 1) return type;
          expect(type, FileSystemEntityType.file);
          // The first bracket sample is real; only the second sees a directory.
          File(path).deleteSync();
          Directory(path).createSync();
          changes++;
          return type;
        },
      );
      expect(changes, 1);
      final package = corpus.packageSearches['selected']?.packages['pkg/'];
      final refusal = package?.sourceRootRefusals['lib/'];
      expect(refusal?.operation, 'inspect kind');
      expect(refusal?.resource, 'pkg/lib');
      expect(
        refusal?.reason,
        stage == 'absence'
            ? 'the selected input kind changed from absent to directory'
            : 'the selected input kind changed from file to directory',
      );
      expect(
        refusal?.recoveryHint,
        'Restore a stable selected input kind and run check again.',
      );
      expect(package?.sourceRoots['lib/'], isNull);
      expect(corpus.files, ['peer/ok.dart']);
      expect(corpus.sourceGaps, isEmpty);
      expect(corpus.completedScopes, ['peer/']);
      expect(
        asyncSamples,
        2,
        reason: 'Only existing no-follow samples; no retry.',
      );
      expect(syncSamples, {'before': 1, 'after': 2, 'absence': 3}[stage]);
      expect(followedSamples, stage == 'absence' ? 1 : 0);
      final identity = inputs.toJson();
      expect(
        jsonObjects(identity['inputs'])
            .where((row) => jsonObject(row['location'])['path'] == 'pkg/lib'),
        isEmpty,
        reason:
            'A refused structural bracket cannot publish an input or absence.',
      );
    });
  }

  test('expected source-root refusal outside search retains its actual failed prefix', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-expected-root-refusal-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    for (final name in ['pkg', 'healthy', 'unrelated']) {
      await Directory('${root.path}/$name/lib').create(recursive: true);
      await File('${root.path}/$name/pubspec.yaml')
          .writeAsString('name: $name');
      await File('${root.path}/$name/lib/source.dart')
          .writeAsString('class Source {}');
      if (name == 'unrelated') continue;
      await Directory('${root.path}/$name/.dart_tool').create();
      await File('${root.path}/$name/.dart_tool/package_config.json')
          .writeAsString(
            jsonEncode({
              'configVersion': 2,
              'packages': [
                {
                  'name': name,
                  'rootUri': '../',
                  'packageUri': 'lib/',
                  'languageVersion': '3.13',
                },
              ],
            }),
          );
    }
    await File('${root.path}/architecture.yaml').writeAsString('''
version: 4
subsystems: []
projects:
  - id: app
    adapter: dart
    package_roots: [pkg/, healthy/]
scope: []
exclude: []
nodes: []
external_dependencies:
  packages:
    - {project: app, root: pkg/}
    - {project: app, root: healthy/}
structure:
  discovery:
    selected:
      project: app
      bindings: [pkg/, healthy/]
      scope: [healthy/]
      exclude: []
      source_roots: [lib/]
''');
    final outside = Zone.current;
    final prefix = p.join(root.path, 'pkg');
    final attempted = <String>[];
    var prefixAttempts = 0;
    var refusalInjected = false;
    final report = await IOOverrides.runZoned(
      () =>
          Inspection(bindings: InspectionBindings([dartAdapterBinding]))
              .check(RepositorySelection(root.path)),
      fseGetType: (path, followLinks) async {
        attempted.add(path);
        if (path == prefix && !followLinks && ++prefixAttempts == 2) {
          // The root inventory succeeds; the demanded prefix visit is refused.
          refusalInjected = true;
          throw FileSystemException(
            'private prefix content',
            path,
            const OSError('denied', 13),
          );
        }
        return outside.run(
          () => FileSystemEntity.type(path, followLinks: followLinks),
        );
      },
    );
    expect(
      refusalInjected,
      true,
      reason: 'The second no-follow sample must refuse the demanded prefix.',
    );
    final unknowns = jsonObjects(report.payload['unknowns']);
    expect(report.payload['tool_errors'], isEmpty);
    expect(report.payload['policy_valid'], true);
    final failure = unknowns.singleWhere(
      (row) =>
          row['rule_pointer'] == '/structure/discovery/selected/source_roots/0',
    );
    expect(failure['code'], 'STRUCTURE_UNAVAILABLE');
    expect(failure['path'], 'pkg/lib/');
    expect(failure['project_id'], 'app');
    expect(
      failure['message'],
      contains('Cannot inspect kind pkg: permission denied.'),
    );
    expect(failure['message'], isNot(contains('private prefix content')));
    expect(failure['recovery_hints'], [
      'Restore access and a stable physical route, then run check again.',
    ]);
    expect(
      unknowns.where(
        (row) => row['rule_pointer'] == '/structure/discovery/selected',
      ),
      isEmpty,
      reason: 'The independent healthy search remains complete.',
    );
    expect(
      jsonObjects(report.payload['violations']).where(
        (row) =>
            row['path'] == 'healthy/' ||
            row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID',
      ),
      isEmpty,
    );
    expect(
      jsonObjects(jsonObject(report.payload['coverage'])['files']),
      isEmpty,
    );
    final identity = jsonObject(report.payload['input_identity']);
    expect(identity['rechecked'], true);
    expect(identity['changed_inputs'], isEmpty);
    final inputs = jsonObjects(identity['inputs']);
    expect(
      inputs.where((row) => jsonObject(row['location'])['path'] == 'healthy'),
      isNotEmpty,
    );
    expect(
      inputs.where(
        (row) =>
            jsonObject(row['location'])['path'] == 'pkg/lib' &&
            row['presence'] == 'absent',
      ),
      isEmpty,
      reason: 'A refused probe cannot create source-root absence evidence.',
    );
    expect(
      attempted.where(
        (path) => p.isWithin(p.join(root.path, 'unrelated'), path),
      ),
      isEmpty,
      reason:
          'Exact probes add no recursive search or unrelated sibling visits.',
    );
  });

  test('listing refusal keeps source and search gaps separate with genuine directory proof', () async {
    for (final source in [true, false]) {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-list-refusal-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final blocked = await Directory('${root.path}/pkg/lib')
          .create(recursive: true);
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: actual');
      await File('${root.path}/pkg/peer.dart').writeAsString('class Peer {}');
      await Directory('${root.path}/other/lib').create(recursive: true);
      await File('${root.path}/other/pubspec.yaml')
          .writeAsString('name: other');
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
          'scope': source ? ['pkg/'] : <String>[],
          'exclude': <Object?>[],
          'nodes': <Object?>[],
          'external_dependencies': {
            'packages': [
              {'project': 'app', 'root': 'pkg/'},
              {'project': 'app', 'root': 'other/'},
            ],
          },
          'structure': {
            'discovery': {
              'independent': {
                'project': 'app',
                'bindings': ['other/'],
                'scope': ['other/'],
                'exclude': <Object?>[],
                'source_roots': ['lib/'],
              },
              'selected': {
                'project': 'app',
                'bindings': ['pkg/'],
                'scope': ['pkg/'],
                'exclude': <Object?>[],
                'source_roots': ['lib/'],
              },
            },
          },
        }),
      );
      final selection = RepositorySelection(root.path);
      final loaded = await loadPlan(
        selection,
        formats: ProjectFormats([dartProjectFormat]),
      );
      final plan = loaded.plan ?? fail('Expected valid listing fixture.');
      expect((await Process.run('chmod', ['000', blocked.path])).exitCode, 0);
      addTearDown(() => Process.run('chmod', ['700', blocked.path]));
      final inputs = ObservedInputs(root.path);
      final unknowns = <Map<String, Object?>>[];
      final corpus = await enumerateCorpus(
        plan,
        inputs,
        unknowns,
        [],
        isCancelled: () => false,
      );
      expect(corpus.sourceGaps, source ? ['pkg/lib/'] : isEmpty);
      expect(corpus.sourceRefusals.keys, source ? ['pkg/lib/'] : isEmpty);
      if (source) {
        expect(
          identical(
            corpus.sourceRefusals['pkg/lib/'],
            corpus.packageSearches['selected']?.refusals['pkg/lib/'],
          ),
          true,
        );
      }
      expect(corpus.packageSearches['independent']?.refusals, isEmpty);
      expect(corpus.packageSearches['selected']?.gaps, ['pkg/lib/']);
      expect(corpus.packageSearches['independent']?.gaps, isEmpty);
      expect(corpus.packageSearches['independent']?.completedScopes, [
        'other/',
      ]);
      expect(
        corpus.packageSearches['independent']?.packages['other/']?.isCandidate,
        true,
      );
      expect(
        corpus
            .packageSearches['selected']
            ?.packages['pkg/']
            ?.sourceRoots['lib/']
            ?.kind,
        'directory',
      );
      expect(corpus.files, source ? ['pkg/peer.dart'] : isEmpty);
      await inputs.recheck();
      final identity = inputs.toJson();
      expect(identity['rechecked'], true);
      expect(identity['changed_inputs'], isEmpty);
      expect(
        jsonObjects(identity['inputs'])
            .where((row) => jsonObject(row['location'])['path'] == 'pkg/lib'),
        isEmpty,
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(selection);
      final refusals = jsonObjects(report.payload['unknowns']);
      final sourceRows = refusals.where(
        (row) => row['code'] == 'CORPUS_ENUMERATION_FAILED',
      );
      expect(sourceRows.length, source ? 1 : 0);
      final discovery = refusals.singleWhere(
        (row) => row['rule_pointer'] == '/structure/discovery/selected',
      );
      expect(discovery['project_id'], 'app');
      expect(discovery['message'], contains('list directory'));
      expect(discovery['message'], contains('pkg/lib'));
      expect(discovery['message'], contains('permission denied'));
      expect(discovery['recovery_hints'], [
        allOf(
          contains('Restore access'),
          contains('stable physical route'),
          contains('run check'),
        ),
      ]);
      expect(
        refusals.where(
          (row) =>
              (row['rule_pointer'] as String?)?.startsWith(
                '/structure/discovery/independent',
              ) ==
              true,
        ),
        isEmpty,
      );
      if (source) {
        expect(sourceRows.single['message'], contains('list directory'));
        expect(sourceRows.single['path'], 'pkg/lib');
      }
      expect(
        refusals.where(
          (row) =>
              row['rule_pointer'] ==
              '/structure/discovery/selected/source_roots/0',
        ),
        isEmpty,
      );
    }
  }, skip: Platform.isWindows ? 'Native chmod refusal requires POSIX.' : false);

  test(
    'content refusal identifies the read without inventing an absent source',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-read-refusal-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/lib').create();
      final refused = File('${root.path}/lib/refused.dart');
      await refused.writeAsString('class Refused {}');
      await File('${root.path}/lib/peer.dart').writeAsString('class Peer {}');
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [lib/]\nexclude: []\nnodes: []\n',
      );
      expect((await Process.run('chmod', ['000', refused.path])).exitCode, 0);
      addTearDown(() => Process.run('chmod', ['600', refused.path]));
      final report = await Inspection(bindings: inertDartBindings)
          .check(RepositorySelection(root.path));
      final failure = jsonObjects(report.payload['unknowns'])
          .singleWhere((row) => row['path'] == 'lib/refused.dart');
      expect(failure['code'], 'INPUT_READ_FAILED');
      expect(failure['message'], contains('read file'));
      expect(failure['message'], contains('lib/refused.dart'));
      expect(failure['message'], contains('permission denied'));
      expect(failure['recovery_hints'], [
        allOf(
          contains('Restore read access'),
          contains('file'),
          contains('run check'),
        ),
      ]);
      expect(
        jsonObjects(jsonObject(report.payload['coverage'])['files'])
            .map((row) => row['path']),
        ['lib/peer.dart'],
      );
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(identity['aliases'], isEmpty);
      expect(identity['changed_inputs'], isEmpty);
      final inputs = jsonObjects(identity['inputs']);
      expect(
        inputs.where(
          (row) => jsonObject(row['location'])['path'] == 'lib/refused.dart',
        ),
        isEmpty,
      );
      expect(
        inputs
            .where((row) => row['kind'] == 'source')
            .map(
              (row) => (jsonObject(row['location'])['path'], row['presence']),
            ),
        [('lib/peer.dart', 'present')],
      );
    },
    skip: Platform.isWindows ? 'Native chmod refusal requires POSIX.' : false,
  );

  test(
    'control-only source spelling keeps the refused resource escaped',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-source-control-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      const name = 'bad\n.dart';
      final source = File('${root.path}/$name');
      await source.writeAsString('class Refused {}');
      await File('${root.path}/architecture.yaml').writeAsString(
        'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [./]\nexclude: []\nnodes: []\n',
      );
      final report = await Inspection(bindings: inertDartBindings)
          .check(RepositorySelection(root.path));
      final refusal = jsonObjects(report.payload['unknowns'])
          .singleWhere((row) => row['code'] == 'CORPUS_ENUMERATION_FAILED');
      expect(refusal['path'], isNull);
      expect(refusal['source_range'], isNull);
      expect(refusal['message'], contains('validate physical spelling'));
      expect(
        refusal['message'],
        contains('the physical spelling is not representable'),
      );
      expect(refusal['message'], isNot(contains('\n')));
      expect(refusal['message'], contains(source.uri.toString()));
      expect(refusal['message'], contains('bad%0A.dart'));
      expect(
        refusal['message'],
        contains(r'observed spelling: bad\u000a.dart'),
      );
      expect(refusal['recovery_hints'], [
        allOf(
          contains('portable'),
          contains('NFC'),
          contains('selected path'),
          contains('run check'),
        ),
      ]);
      expect(jsonObject(report.payload['observed'])['files'], 0);
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(identity['changed_inputs'], isEmpty);
      expect(identity['aliases'], isEmpty);
      expect(
        jsonObjects(identity['inputs']).where((row) => row['kind'] == 'source'),
        isEmpty,
      );
    },
    skip: Platform.isWindows
        ? 'Native control filename requires POSIX.'
        : false,
  );

  test(
    'search retains normalization-distinct native refusal resources',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-search-nfc-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      const names = ['cafe\u0301', 'cafe\u0341'];
      for (final name in names) {
        await Directory('${root.path}/$name').create();
      }
      final actualNames = root
          .listSync()
          .map((entry) => p.basename(entry.path))
          .toSet();
      if (!names.every(actualNames.contains)) {
        markTestSkipped(
          'Host does not expose both normalization-distinct native names.',
        );
        return;
      }
      await Directory('${root.path}/healthy/lib').create(recursive: true);
      await File('${root.path}/healthy/pubspec.yaml')
          .writeAsString('name: healthy');
      await File('${root.path}/architecture.yaml').writeAsString('''
version: 4
subsystems: []
projects:
  - {id: app, adapter: dart, package_roots: [./]}
scope: []
exclude: []
nodes: []
external_dependencies:
  packages:
    - {project: app, root: healthy/}
structure:
  discovery:
    workspace:
      project: app
      bindings: [healthy/]
      scope: [./]
      exclude: []
      source_roots: [lib/]
''');
      final loaded = await loadPlan(
        RepositorySelection(root.path),
        formats: ProjectFormats([dartProjectFormat]),
      );
      final plan = loaded.plan ?? fail('Expected valid normalization fixture.');
      final unknowns = <Map<String, Object?>>[];
      final corpus = await enumerateCorpus(
        plan,
        ObservedInputs(root.path),
        unknowns,
        [],
        isCancelled: () => false,
      );
      final search = corpus.packageSearches['workspace']!;
      expect(search.refusals.keys, unorderedEquals(names));
      expect(search.gaps, ['café']);
      for (final name in names) {
        final refusal = search.refusals[name]!;
        expect(refusal.operation, 'validate physical spelling');
        expect(
          refusal.resource,
          '${File('${root.path}/$name').uri} '
          '(observed spelling: $name)',
        );
        expect(refusal.reason, 'the physical spelling is not representable');
        expect(
          refusal.recoveryHint,
          'Use a portable NFC physical spelling for the selected path and run check again.',
        );
      }
      expect(search.packages.keys, ['healthy/']);
      expect(corpus.files, isEmpty);
      expect(corpus.sourceGaps, isEmpty);
      expect(unknowns, isEmpty);
    },
  );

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
          'version': 4,
          'subsystems': <Object?>[],
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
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
      final report = await Inspection(bindings: inertDartBindings)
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
      expect(refusal['message'], contains('validate physical spelling'));
      expect(
        refusal['message'],
        contains('the physical spelling is not representable'),
      );
      expect(refusal['recovery_hints'], [
        allOf(
          contains('portable'),
          contains('NFC'),
          contains('selected path'),
          contains('run check'),
        ),
      ]);
      expect(
        refusal['message'],
        contains(File('${root.path}/$raw').uri.toString()),
      );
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
          'version': 4,
          'subsystems': <Object?>[],
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': scope,
          'exclude': <Object?>[],
          'nodes': <Object?>[],
        }),
      );
      final report = await Inspection(bindings: inertDartBindings)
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
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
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
            'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [$scope]\nexclude: [$exclude]\nnodes: []\n',
      );
      await Directory('${root.path}/lib').delete(recursive: true);
      await Directory('${root.path}/lib').create();
      await File('${root.path}/lib/main.dart').writeAsString('class Main {}');
      final selection = RepositorySelection(root.path);
      final loaded = await loadPlan(
        selection,
        formats: ProjectFormats([dartProjectFormat]),
      );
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
      final report = await Inspection(bindings: inertDartBindings)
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
    final report = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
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
        policy: 'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: [lib]\nexclude: []\nnodes: []\n',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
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
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
    },
  );

  test('empty projects reject before scoped code can be inspected', () async {
    final root = await dartFixture(
      policy: 'version: 4\nsubsystems: []\nprojects: []\nscope: [lib/]\nexclude: []\nnodes: []\n',
    );
    var opens = 0;
    final refused = InspectionBindings([
      InspectionAdapterBinding(
        format: dartProjectFormat,
        adapterVersion: 'unopened-fixture',
        repeatedEvidenceCode: 'DART_ANALYSIS_FAILED',
        contextDescriptorRecovery: 'Repair the context roots, options, package configuration and SDK so repeated admissions of this context agree, then rerun check.',
        contextMembershipRecovery: 'Repair analyzer inclusion, exclusion and source inventory so repeated admissions of this context agree, then rerun check.',
        open: (_, _) {
          opens++;
          throw StateError('Invalid policy opened a binding.');
        },
      ),
    ]);
    final report = await Inspection(bindings: refused)
        .check(RepositorySelection(root.path));
    expect(report.status, 'invalid_policy');
    expect(report.diagnostics.single['rule_pointer'], '/projects');
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(report.projectVersions, isEmpty);
    expect(opens, 0);
  });
}

// Keep both independently enumerated domains beside their common input setup.
// Splitting this admission experiment would separate its positive and vacant controls.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _mixedRequestFiles() async {
  for (final includeUnit in [true, false]) {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-mixed-request-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await File('${root.path}/architecture.yaml').writeAsString('''
version: 4
subsystems: []
projects:
  - {id: dart_app, adapter: dart, package_roots: [pkg/]}
  - {id: dart_peer, adapter: dart, package_roots: [pkg/lib/]}
  - {id: unit_app, adapter: fixture, package_roots: [pkg/]}
scope: [pkg/, outside/]
exclude: []
nodes: []
''');
    final paths = [
      'pkg/lib/z.dart',
      'outside/a.dart',
      if (includeUnit) ...['pkg/lib/b.unit', 'outside/z.unit'],
      'pkg/lib/ignored.DART',
      'pkg/lib/ignored.unit.txt',
    ];
    for (final path in paths) {
      final file = File(p.join(root.path, path));
      await file.parent.create(recursive: true);
      await file.writeAsString('source');
    }
    final selection = RepositorySelection(root.path);
    final loaded = await loadPlan(
      selection,
      formats: ProjectFormats([dartProjectFormat, _unitFormat]),
    );
    expect(loaded.status, 'ok');
    final plan = loaded.plan ?? fail('Expected mixed project policy.');
    final unknowns = <Map<String, Object?>>[];
    final warnings = <Map<String, Object?>>[];
    final corpus = await enumerateCorpus(
      plan,
      ObservedInputs(root.path),
      unknowns,
      warnings,
      isCancelled: () => false,
    );
    expect(unknowns, isEmpty);
    expect(warnings, isEmpty);
    expect(corpus.files, [
      'outside/a.dart',
      if (includeUnit) 'outside/z.unit',
      if (includeUnit) 'pkg/lib/b.unit',
      'pkg/lib/z.dart',
    ]);
    final sourceViews = corpus.sourceViews(plan.formatsByNamespace.values);
    for (final project in plan.projects) {
      final request = ProjectRequest(
        selection,
        project,
        sourceViews[project.format]!,
        adapterLabel: project.format.adapterLabel,
        repeatedEvidenceCode: 'FIXTURE_REPEAT',
        contextDescriptorRecovery:
            'Repair the fixture context descriptor, then rerun check.',
        contextMembershipRecovery:
            'Repair the fixture context membership, then rerun check.',
      );
      expect(
        request.expectedFiles,
        project.adapter == 'dart'
            ? ['outside/a.dart', 'pkg/lib/z.dart']
            : includeUnit
            ? ['outside/z.unit', 'pkg/lib/b.unit']
            : isEmpty,
        reason: '${project.id}: format domain precedes native root filtering',
      );
      expect(
        () => request.expectedFiles.add('injected.dart'),
        throwsUnsupportedError,
      );
    }
  }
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
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(selection),
        zoneValues: {#archwayBeforeObservationCanonical: visited.add},
      );
      expect(report.diagnostics, isEmpty);
      _expectSourceBasenameCoverage(report.payload);
      expect(visited, isNot(contains(p.join(root.path, 'tree', 'skip.dart'))));
      final loaded = await loadPlan(
        selection,
        formats: ProjectFormats([dartProjectFormat]),
      );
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
version: 4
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

final _unitFormat = ProjectFormat(
  specifierComparison: SpecifierComparison.uriHead,
  adapterId: 'fixture',
  adapterLabel: 'Fixture',
  sourceExtensions: {'.unit'},
  mainManifestBasename: 'unit.meta',
  declarationSections: {'imports': true},
  nativeNames: dartProjectFormat.nativeNames,
  packageNamespace: 'unit',
  additionalUseNamespaces: const {},
);

// One inventory experiment compares both search domains and their negative controls.
// Keep literal fixtures, exact probes and pre-descent witnesses together.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
Future<void> _mixedManifestSearches() async {
  final temporary = await Directory.systemTemp.createTemp(
    'archway-mixed-manifest-',
  );
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/architecture.yaml').writeAsString('''version: 4
subsystems: []
projects:
  - {id: dart_app, adapter: dart, package_roots: [packages/]}
  - {id: unit_app, adapter: fixture, package_roots: [packages/]}
scope: [packages/, explicit.txt]
exclude: [packages/drop/]
exclude_directory_basenames: [cache]
nodes: []
external_dependencies:
  packages:
    - {project: dart_app, root: packages/expected_dart/}
    - {project: unit_app, root: packages/expected_unit/}
structure:
  discovery:
    dart_packages:
      project: dart_app
      bindings: [packages/expected_dart/]
      scope: [packages/]
      exclude: [packages/drop/]
      exclude_directory_basenames: [cache]
      source_roots: [aaa/]
    unit_packages:
      project: unit_app
      bindings: [packages/expected_unit/]
      scope: [packages/]
      exclude: [packages/drop/]
      exclude_directory_basenames: [cache]
      source_roots: [aaa/]
''');
  for (final path in [
    'packages/dart_only/pubspec.yaml',
    'packages/dart_only/aaa/a.dart',
    'packages/unit_only/unit.meta',
    'packages/unit_only/aaa/b.unit',
    'packages/both/pubspec.yaml',
    'packages/both/unit.meta',
    'packages/both/aaa/c.dart',
    'packages/both/aaa/d.unit',
    'packages/drop/unit.meta',
    'packages/drop/aaa/hidden.unit',
    'packages/cache/pubspec.yaml',
    'packages/cache/aaa/hidden.dart',
    'explicit.txt',
  ]) {
    final file = File(p.join(root.path, path));
    await file.parent.create(recursive: true);
    await file.writeAsString('fixture');
  }
  for (final path in ['expected_dart', 'expected_unit']) {
    await Directory('${root.path}/packages/$path/aaa').create(recursive: true);
  }
  final selection = RepositorySelection(root.path);
  final loaded = await loadPlan(
    selection,
    formats: ProjectFormats([dartProjectFormat, _unitFormat]),
  );
  expect(
    loaded.status,
    'ok',
    reason:
        '${loaded.diagnostics.map((d) => (d.code, d.rulePointer, d.message))}',
  );
  final plan = loaded.plan ?? fail('Expected mixed manifest policy.');
  final inputs = ObservedInputs(root.path);
  final unknowns = <Map<String, Object?>>[];
  final warnings = <Map<String, Object?>>[];
  final corpus = await enumerateCorpus(
    plan,
    inputs,
    unknowns,
    warnings,
    isCancelled: () => false,
  );
  expect(unknowns, isEmpty);
  expect(warnings.map((row) => (row['code'], row['path'])), [
    ('UNSUPPORTED_SCOPE_FILE', 'explicit.txt'),
  ]);
  expect(corpus.files, [
    'packages/both/aaa/c.dart',
    'packages/both/aaa/d.unit',
    'packages/dart_only/aaa/a.dart',
    'packages/unit_only/aaa/b.unit',
  ]);
  for (final name in ['dart_packages', 'unit_packages']) {
    final search = corpus.packageSearches[name]!;
    final dart = name == 'dart_packages';
    final expected = dart
        ? 'packages/expected_dart/'
        : 'packages/expected_unit/';
    expect(search.gaps, isEmpty);
    expect(search.refusals, isEmpty);
    expect(search.completedScopes, ['packages/']);
    expect(
      search.packages.keys,
      unorderedEquals([
        expected,
        'packages/both/',
        dart ? 'packages/dart_only/' : 'packages/unit_only/',
      ]),
    );
    expect(search.packages[expected]!.mainFile, false);
    expect(search.packages[expected]!.mainPath, isNull);
    for (final path in [
      'packages/both/',
      dart ? 'packages/dart_only/' : 'packages/unit_only/',
    ]) {
      final package = search.packages[path]!;
      expect(package.isCandidate, true);
      expect(package.mainPath, '$path${dart ? 'pubspec.yaml' : 'unit.meta'}');
      expect(package.sourceRoots['aaa/']!.kind, 'directory');
      expect(
        package.sourceRoots['aaa/']!.inSearch,
        true,
        reason: 'Parent inventory must register own manifest before the earlier aaa child visit.',
      );
    }
  }
  final observations = jsonObjects(inputs.toJson()['inputs']);
  expect(
    observations
        .where((row) => row['kind'] == 'resolution')
        .map((row) => jsonObject(row['location'])['path']),
    containsAll([
      'packages/expected_dart/pubspec.yaml',
      'packages/expected_unit/unit.meta',
    ]),
  );
  expect(
    observations.map((row) => jsonObject(row['location'])['path']),
    isNot(contains('packages/expected_dart/unit.meta')),
  );
  expect(
    observations.map((row) => jsonObject(row['location'])['path']),
    isNot(contains('packages/expected_unit/pubspec.yaml')),
  );
}
