// Typed binding composition requires its direct owning import beside native/test boundaries.
// ignore_for_file: number-of-imports

import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../support/dart_fixture.dart' show dartFixture, dartPolicy;
import '../support/json_values.dart';

// Keep package discovery outcomes and controls for cancellation, unsupported
// native entries, and independent findings in the same suite.
// ignore: cyclomatic-complexity, halstead-volume, source-lines-of-code, maintainability-index
void main() {
  _testDiscoveryBasenameExclusions();
  _testExcludedDiscoveryRootsWithBlockedPrefixes();
  _testDiscoveryExcludedDirectory();
  _testCancelledExpectedDiscoveryRoot();

  test(
    'expected MAIN proof preserves explicit unsupported source warning',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-source-warning-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/lib').create();
      await File('${root.path}/pubspec.yaml').writeAsString('name: actual');
      for (final structural in [false, true]) {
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
            'scope': ['pubspec.yaml'],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            if (structural)
              'external_dependencies': {
                'packages': [
                  {'project': 'app', 'root': './'},
                ],
              },
            if (structural)
              'structure': {
                'discovery': {
                  'workspace': {
                    'project': 'app',
                    'bindings': ['./'],
                    'scope': <Object?>[],
                    'exclude': <Object?>[],
                    'source_roots': ['lib/'],
                  },
                },
              },
          }),
        );
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(
          jsonObjects(report.payload['warnings']).map(
            (row) => (
              row['code'],
              row['severity'],
              row['path'],
              row['project_id'],
              row['source_range'],
            ),
          ),
          [('UNSUPPORTED_SCOPE_FILE', 'warning', 'pubspec.yaml', null, null)],
          reason: 'structural=$structural',
        );
        expect(report.payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
        expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
      }
    },
  );

  test(
    'structural special roots preserve pending source failure and independent root findings',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-pending-special-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await File('${root.path}/pubspec.yaml').writeAsString('name: actual');
      expect((await Process.run('mkfifo', ['${root.path}/pipe'])).exitCode, 0);
      for (final structural in [false, true]) {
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
            'scope': ['pipe/child.dart'],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            if (structural)
              'external_dependencies': {
                'packages': [
                  {'project': 'app', 'root': './'},
                ],
              },
            if (structural)
              'structure': {
                'discovery': {
                  'workspace': {
                    'project': 'app',
                    'bindings': ['./'],
                    'scope': <Object?>[],
                    'exclude': <Object?>[],
                    'source_roots': ['pipe/root/'],
                  },
                },
              },
          }),
        );
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(
          jsonObjects(report.payload['unknowns'])
              .where((row) => row['code'] == 'CORPUS_ENUMERATION_FAILED')
              .map(
                (row) => (row['path'], row['project_id'], row['source_range']),
              ),
          [('pipe/child.dart', null, null)],
          reason: 'structural=$structural',
        );
        expect(
          jsonObjects(report.payload['violations'])
              .where((row) => row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID')
              .map(
                (row) => (
                  row['path'],
                  row['project_id'],
                  row['rule_pointer'],
                  row['source_range'],
                ),
              ),
          [
            if (structural)
              (
                'pipe',
                'app',
                '/structure/discovery/workspace/source_roots/0',
                null,
              ),
          ],
        );
        expect((report.payload['observed'] as Map)['files'], 0);
        expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
      }
    },
    skip: !(Platform.isLinux || Platform.isMacOS)
        ? 'Requires a supported native FIFO fixture.'
        : false,
  );

  test('declined native spelling cannot certify logical absence and preserves sibling negatives', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-spelling-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    const raw = 'cafe\u0301';
    await Directory('${root.path}/$raw/lib').create(recursive: true);
    await File('${root.path}/$raw/pubspec.yaml').writeAsString('name: actual');
    await File('${root.path}/$raw/lib/a.dart').writeAsString('class Actual {}');
    await Directory('${root.path}/empty').create();
    if (!root.listSync().any((entry) => p.basename(entry.path) == raw)) {
      markTestSkipped(
        'Host does not expose the planted decomposed native spelling.',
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
          for (final id in ['app', 'empty'])
            {
              'id': id,
              'responsibility': id,
              'owns': [id == 'app' ? 'café/lib/' : 'empty/'],
              'public': <Object?>[],
              'allows': <Object?>[],
            },
        ],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'café/'},
          ],
        },
        'structure': {
          'occupancy': {
            'nodes': ['app', 'empty'],
          },
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['café/'],
              'scope': ['./'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
        },
      }),
    );
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => (row['code'], row['rule_pointer'])),
      [('STRUCTURE_NODE_EMPTY', '/structure/occupancy/nodes/1')],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map((row) => row['rule_pointer']),
      containsAll([
        '/structure/occupancy/nodes/0',
        '/structure/discovery/workspace',
      ]),
    );
    expect((report.payload['observed'] as Map)['files'], 0);
    expect(
      jsonObjects(jsonObject(report.payload['input_identity'])['inputs'])
          .where((row) => row['kind'] == 'source'),
      isEmpty,
    );
  });

  test('completed discovery child retains missing package before an unfinished sibling', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-completion-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/a/lib').create(recursive: true);
    await Link('${root.path}/z').create('hidden');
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
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'a/'},
          ],
        },
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['a/'],
              'scope': ['./'],
              'exclude': ['hidden/'],
              'source_roots': ['lib/'],
            },
          },
        },
      }),
    );
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => (row['code'], row['path'])),
      [('STRUCTURE_PACKAGE_MISSING', 'a/')],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['path'],
              row['rule_pointer'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        ('a/', '/structure/discovery/workspace', 'app', null),
        ('a/pubspec.yaml', '/structure/discovery/workspace', 'app', null),
        ('z', '/structure/discovery/workspace', 'app', null),
      ],
    );
  });

  test('unrelated source content conflicts retain independently observed unexpected packages', () async {
    final root = await dartFixture(
      policy:
          '$dartPolicy\nstructure:\n  discovery:\n    workspace:\n      project: app\n      bindings: []\n      scope: [./]\n      exclude: []\n      source_roots: [lib/]\n',
    );
    final report = await runZoned(
      () =>
          Inspection(bindings: InspectionBindings([dartAdapterBinding]))
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeProjectInspection: (String project) {
          File('${root.path}/lib/app/main.dart')
              .writeAsStringSync('void main() {}\n');
        },
      },
    );
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations'])
          .where((row) => row['code'] == 'STRUCTURE_PACKAGE_UNEXPECTED')
          .map(
            (row) => (
              row['path'],
              row['project_id'],
              row['rule_pointer'],
              row['source_range'],
            ),
          ),
      [('./', 'app', '/structure/discovery/workspace', null)],
    );
    expect(
      jsonObjects(
        jsonObject(report.payload['input_identity'])['changed_inputs'],
      ),
      contains(containsPair('path', 'lib/app/main.dart')),
    );
  });

  test('expected endpoint proofs outside discovery never repair its set or hide links', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-expected-bounds-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await Directory('${root.path}/search').create();
    await Directory('${root.path}/package').create();
    await File('${root.path}/package/pubspec.yaml')
        .writeAsString('name: package');
    await Link('${root.path}/package/lib').create('../hidden');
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
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        'external_dependencies': {
          'packages': [
            {'project': 'app', 'root': 'package/'},
          ],
        },
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': ['package/'],
              'scope': ['search/'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
        },
      }),
    );
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => (row['code'], row['path'])),
      [
        ('STRUCTURE_PACKAGE_MISSING', 'package/'),
        ('STRUCTURE_SOURCE_ROOT_INVALID', 'package/lib/'),
      ],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['path'],
              row['project_id'],
              row['rule_pointer'],
              row['source_range'],
            ),
          ),
      [
        (
          'package/lib/',
          'app',
          '/structure/discovery/workspace/source_roots/0',
          null,
        ),
      ],
    );
    expect((report.payload['observed'] as Map)['files'], 0);
  });

  test(
    'unreadable root contents retain the observed unexpected package',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-discovery-root-kind-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      final lib = await Directory('${root.path}/pkg/lib')
          .create(recursive: true);
      addTearDown(() => Process.runSync('/bin/chmod', ['700', lib.path]));
      await File('${root.path}/pkg/pubspec.yaml').writeAsString('name: pkg');
      expect((await Process.run('/bin/chmod', ['100', lib.path])).exitCode, 0);
      expect(
        FileSystemEntity.typeSync(lib.path, followLinks: false),
        FileSystemEntityType.directory,
      );
      expect(lib.resolveSymbolicLinksSync(), lib.path);
      try {
        lib.listSync();
        markTestSkipped('Host identity can enumerate a mode-100 directory.');
        return;
      } on FileSystemException {
        /* The real directory is accessible by name but cannot be listed. */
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
          'scope': <Object?>[],
          'exclude': <Object?>[],
          'nodes': <Object?>[],
          'structure': {
            'discovery': {
              'workspace': {
                'project': 'app',
                'bindings': <Object?>[],
                'scope': ['./'],
                'exclude': <Object?>[],
                'source_roots': ['lib/'],
              },
            },
          },
        }),
      );

      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(
        jsonObjects(report.payload['violations']).map(
          (row) => (
            row['code'],
            row['path'],
            row['project_id'],
            row['rule_pointer'],
            row['source_range'],
          ),
        ),
        [
          (
            'STRUCTURE_PACKAGE_UNEXPECTED',
            'pkg/',
            'app',
            '/structure/discovery/workspace',
            null,
          ),
        ],
      );
      expect(
        jsonObjects(report.payload['unknowns']),
        contains(
          allOf(
            containsPair('code', 'STRUCTURE_UNAVAILABLE'),
            containsPair('rule_pointer', '/structure/discovery/workspace'),
          ),
        ),
      );
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(
        jsonObjects(identity['inputs']).where(
          (row) =>
              row['location'] is Map &&
              (row['location'] as Map)['path'] == 'pkg/lib',
        ),
        isEmpty,
      );
    },
    skip: Platform.isWindows
        ? 'Requires POSIX unreadable native directories.'
        : false,
  );

  test(
    'discovery distinguishes excluded empty bounds from unfinished relevant search',
    () async {
      final temporary = await Directory.systemTemp.createTemp(
        'archway-discovery-bounds-',
      );
      final root = Directory(await temporary.resolveSymbolicLinks());
      addTearDown(() => root.delete(recursive: true));
      await Directory('${root.path}/b/lib').create(recursive: true);
      await File('${root.path}/b/pubspec.yaml').writeAsString('name: b');
      final denied = await Directory('${root.path}/denied').create();
      addTearDown(() => Process.runSync('/bin/chmod', ['700', denied.path]));
      expect(
        (await Process.run('/bin/chmod', ['000', denied.path])).exitCode,
        0,
      );
      try {
        denied.listSync();
        markTestSkipped('Host identity can enumerate a mode-000 directory.');
        return;
      } on FileSystemException {
        /* Actual unreadable directory is required. */
      }
      for (final (scope, exclude, bindings, missing, extra, unknown) in [
        (['./'], ['denied/'], ['a/'], true, true, false),
        (['./'], <String>[], ['denied/a/'], false, true, true),
        (['denied/'], ['denied/'], ['a/'], true, false, false),
        (['./'], ['denied/'], ['b/'], false, false, false),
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
            'scope': <Object?>[],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'a/'},
                {'project': 'app', 'root': 'b/'},
                {'project': 'app', 'root': 'denied/a/'},
              ],
            },
            'structure': {
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': bindings,
                  'scope': scope,
                  'exclude': exclude,
                  'source_roots': ['lib/'],
                },
              },
            },
          }),
        );
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        final violations = jsonObjects(report.payload['violations'])
            .where((row) => row['code'] != 'STRUCTURE_SOURCE_ROOT_INVALID');
        expect(violations.map((row) => (row['code'], row['path'])), [
          if (missing) ('STRUCTURE_PACKAGE_MISSING', 'a/'),
          if (extra) ('STRUCTURE_PACKAGE_UNEXPECTED', 'b/'),
        ], reason: '$scope $exclude $bindings');
        final unavailable = jsonObjects(report.payload['unknowns']).where(
          (row) =>
              row['code'] == 'STRUCTURE_UNAVAILABLE' &&
              row['rule_pointer'] == '/structure/discovery/workspace',
        );
        expect(
          unavailable.map(
            (row) => (
              row['path'],
              row['project_id'],
              row['rule_pointer'],
              row['source_range'],
            ),
          ),
          [
            if (missing) ...[
              ('a/', 'app', '/structure/discovery/workspace', null),
              ('a/pubspec.yaml', 'app', '/structure/discovery/workspace', null),
            ],
            // Discovery and native root identity fail independently here.
            if (unknown)
              ('denied/a/', 'app', '/structure/discovery/workspace', null),
            if (unknown)
              ('denied/a/', 'app', '/structure/discovery/workspace', null),
            if (unknown)
              (
                'denied/a/pubspec.yaml',
                'app',
                '/structure/discovery/workspace',
                null,
              ),
          ],
        );
      }
    },
    skip: Platform.isWindows
        ? 'Requires POSIX unreadable native directories.'
        : false,
  );

  test('cancelled discovery retains independent negatives and starts no later visit', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-cancel-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    for (final package in ['a', 'b', 'c']) {
      await Directory('${root.path}/$package').create();
      await File('${root.path}/$package/pubspec.yaml')
          .writeAsString('name: $package');
      await File('${root.path}/$package/lib').writeAsString('wrong root kind');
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
        'scope': <Object?>[],
        'exclude': <Object?>[],
        'nodes': <Object?>[],
        'structure': {
          'discovery': {
            'workspace': {
              'project': 'app',
              'bindings': <Object?>[],
              'scope': ['./'],
              'exclude': <Object?>[],
              'source_roots': ['lib/'],
            },
          },
        },
      }),
    );
    final cancellation = Completer<void>();
    var replay = false;
    final nativeZone = Zone.current;
    final later = p.join(root.path, 'c');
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
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeObservationCanonical: (String path) {
            if (!replay && path == p.join(root.path, 'b')) {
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
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => (row['code'], row['path'])),
      [
        ('STRUCTURE_PACKAGE_UNEXPECTED', 'a/'),
        ('STRUCTURE_SOURCE_ROOT_INVALID', 'a/lib/'),
      ],
    );
    expect(
      jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
          .map(
            (row) => (
              row['path'],
              row['rule_pointer'],
              row['project_id'],
              row['source_range'],
            ),
          ),
      [
        ('./', '/structure/discovery/workspace', 'app', null),
        ('a/', '/structure/discovery/workspace', 'app', null),
        ('a/pubspec.yaml', '/structure/discovery/workspace', 'app', null),
      ],
    );
    expect(lateTraversal, isEmpty);
    expect(
      jsonObjects(report.payload['tool_errors']).map((row) => row['code']),
      contains('INSPECTION_CANCELLED'),
    );
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  test('discovery keeps candidate and required-root kinds independent of child order', () async {
    for (final name in ['aaa', 'zzz']) {
      for (final kind in [
        'directory',
        'file',
        'absent',
        'link',
        'prefix-file',
        if (Platform.isLinux || Platform.isMacOS) 'pipe',
      ]) {
        final temporary = await Directory.systemTemp.createTemp(
          'archway-root-kind-',
        );
        final root = Directory(await temporary.resolveSymbolicLinks());
        addTearDown(() => root.delete(recursive: true));
        await Directory('${root.path}/package').create();
        await File('${root.path}/package/pubspec.yaml')
            .writeAsString('name: package');
        final native = '${root.path}/package/$name';
        if (kind == 'directory') await Directory(native).create();
        if (kind == 'file' || kind == 'prefix-file') {
          await File(native).writeAsString('data');
        }
        if (kind == 'link') await Link(native).create('../hidden-target');
        if (kind == 'pipe') {
          expect((await Process.run('mkfifo', [native])).exitCode, 0);
        }
        final sourceRoot = kind == 'prefix-file' ? '$name/code/' : '$name/';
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
            'scope': <Object?>[],
            'exclude': <Object?>[],
            'nodes': <Object?>[],
            'external_dependencies': {
              'packages': [
                {'project': 'app', 'root': 'package/'},
              ],
            },
            'structure': {
              'discovery': {
                'workspace': {
                  'project': 'app',
                  'bindings': ['package/'],
                  'scope': ['./'],
                  'exclude': <Object?>[],
                  'source_roots': [sourceRoot],
                },
              },
            },
          }),
        );
        final report = await Inspection(
          startProcess:
              (
                command,
                arguments, {
                required workingDirectory,
                required environment,
              }) async =>
                  throw ProcessException(command, arguments, 'Unavailable SDK'),
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        final rows = jsonObjects(report.payload['violations']);
        expect(
          rows
              .where((row) => row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID')
              .map(
                (row) => (
                  row['path'],
                  row['rule_pointer'],
                  row['project_id'],
                  row['source_range'],
                ),
              ),
          kind == 'directory'
              ? <Object?>[]
              : [
                  (
                    'package/$name${kind == 'prefix-file' ? '' : '/'}',
                    '/structure/discovery/workspace/source_roots/0',
                    'app',
                    null,
                  ),
                ],
          reason: '$name $kind',
        );
        expect(
          rows
              .where((row) => row['code'] == 'STRUCTURE_PACKAGE_MISSING')
              .map((row) => row['path']),
          kind == 'absent' || kind == 'prefix-file'
              ? ['package/']
              : <Object?>[],
          reason: '$name $kind',
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE'),
          kind == 'link' ? isNotEmpty : isEmpty,
          reason: '$name $kind',
        );
      }
    }
  });

  test('bounded discovery compares exact native package sets independently of SDK failure', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    for (final path in ['packages', 'packages/b', 'vendor/hidden']) {
      await Directory('${root.path}/$path/lib').create(recursive: true);
      await File('${root.path}/$path/pubspec.yaml')
          .writeAsString('name: ${path.replaceAll('/', '_')}');
    }
    final policy = <String, Object?>{
      'version': 4,
      'subsystems': <Object?>[],
      'projects': [
        {
          'id': 'app',
          'adapter': 'dart',
          'package_roots': ['./'],
        },
      ],
      'scope': <Object?>[],
      'exclude': <Object?>[],
      'nodes': <Object?>[],
      'external_dependencies': {
        'packages': [
          {'project': 'app', 'root': 'packages/'},
          {'project': 'app', 'root': 'packages/a/'},
        ],
      },
      'structure': {
        'discovery': {
          'workspace': {
            'project': 'app',
            'bindings': ['packages/', 'packages/a/'],
            'scope': ['./'],
            'exclude': ['vendor/'],
            'source_roots': ['lib/'],
          },
        },
      },
    };
    await File('${root.path}/architecture.yaml')
        .writeAsString(jsonEncode(policy));
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final rows = jsonObjects(report.payload['violations']);
    expect(rows.map((row) => (row['code'], row['path'])), [
      ('STRUCTURE_SOURCE_ROOT_INVALID', 'packages/a'),
      ('STRUCTURE_PACKAGE_MISSING', 'packages/a/'),
      ('STRUCTURE_PACKAGE_UNEXPECTED', 'packages/b/'),
    ]);
    for (final row in rows) {
      expect(
        row['rule_pointer'],
        row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID'
            ? '/structure/discovery/workspace/source_roots/0'
            : '/structure/discovery/workspace',
      );
      expect(row['project_id'], 'app');
      expect(row['source_range'], isNull);
    }
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });
}

// The same filesystem fixture compares pruned routes with separately required endpoint proofs.
// ignore: halstead-volume
void _testDiscoveryBasenameExclusions() {
  test('discovery prunes only its selected routes and keeps expected endpoint proofs', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-discovery-basename-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    await _discoveryBasenamePackages(root);
    await File(p.join(root.path, 'architecture.yaml'))
        .writeAsString(_discoveryBasenamePolicy);
    final report = await Inspection(
      startProcess: (
        command,
        arguments, {
        required workingDirectory,
        required environment,
      }) async => throw ProcessException(command, arguments, 'Unavailable SDK'),
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(report.diagnostics, isEmpty);
    _expectDiscoveryBasenameFindings(report.payload);
    expect(
      jsonObjects(jsonObject(report.payload['coverage'])['files'])
          .map((row) => row['path']),
      ['skip/registered/current.dart', 'tree/skip/inside/current.dart'],
    );
  });
}

void _expectDiscoveryBasenameFindings(Map<String, Object?> payload) {
  const cut = '/structure/discovery/cut';
  const open = '/structure/discovery/open';
  expect(
    jsonObjects(payload['violations'])
        .where(
          (row) =>
              (row['rule_pointer'] as String?)?.startsWith(
                '/structure/discovery/',
              ) ??
              false,
        )
        .map((row) => (row['code'], row['path'], row['rule_pointer'])),
    unorderedEquals([
      ('STRUCTURE_PACKAGE_MISSING', 'skip/registered/', cut),
      (
        'STRUCTURE_SOURCE_ROOT_INVALID',
        'skip/registered/lib/',
        '$cut/source_roots/0',
      ),
      ('STRUCTURE_PACKAGE_UNEXPECTED', 'tree/deep/skip-copy/visible/', cut),
      ('STRUCTURE_PACKAGE_UNEXPECTED', 'tree/skip/inside/', open),
      ('STRUCTURE_PACKAGE_UNEXPECTED', 'tree/deep/skip/inside/', open),
      ('STRUCTURE_PACKAGE_UNEXPECTED', 'tree/deep/skip-copy/visible/', open),
    ]),
  );
  expect(
    jsonObjects(payload['unknowns']).where(
      (row) => (row['rule_pointer'] as String?)?.startsWith(cut) ?? false,
    ),
    isEmpty,
  );
}

Future<void> _discoveryBasenamePackages(Directory root) async {
  for (final (path, name) in [
    ('tree/skip/inside', 'inner'),
    ('tree/deep/skip/inside', 'deep_inner'),
    ('tree/deep/skip-copy/visible', 'similar'),
    ('skip/registered', 'registered'),
  ]) {
    final segments = [root.path, ...path.split('/')];
    final main = await File(p.joinAll([...segments, 'pubspec.yaml']))
        .create(recursive: true);
    await main.writeAsString('name: $name\n');
    final lib = p.joinAll([...segments, 'lib']);
    if (name == 'registered') {
      await File(lib).writeAsString('wrong kind');
    } else {
      await Directory(lib).create();
    }
    await Directory(p.joinAll([...segments, 'drop'])).create();
    await File(p.joinAll([...segments, 'current.dart'])).create();
  }
}

const _discoveryBasenamePolicy = '''
version: 4
subsystems: []
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: [skip/registered/current.dart, tree/skip/inside/current.dart]
exclude: []
nodes: []
external_dependencies:
  packages: [{project: app, root: skip/registered/}]
structure:
  discovery:
    cut:
      project: app
      bindings: [skip/registered/]
      scope: [tree/, skip/registered/]
      exclude: []
      exclude_directory_basenames: [skip, drop]
      source_roots: [lib/, drop/]
    open:
      project: app
      bindings: []
      scope: [tree/]
      exclude: []
      source_roots: [lib/]
''';

void _testExcludedDiscoveryRootsWithBlockedPrefixes() {
  test(
    'an excluded discovery root has no kind finding for a file prefix',
    () async {
      final payload = await _discoverWithExcludedSourceRoot(
        (middle) => File(middle).writeAsString('file prefix'),
      );
      expect(_violationCodesAndPaths(payload), [
        ('STRUCTURE_PACKAGE_UNEXPECTED', 'pkg/'),
      ]);
    },
  );

  test(
    'an excluded discovery root has no kind finding for a linked prefix',
    () async {
      final payload = await _discoverWithExcludedSourceRoot(
        (middle) => Link(middle).create('unseen'),
      );
      expect(_violationCodesAndPaths(payload), [
        ('STRUCTURE_PACKAGE_UNEXPECTED', 'pkg/'),
      ]);
      expect(
        jsonObjects(payload['unknowns'])
            .map((row) => (row['code'], row['path'], row['rule_pointer'])),
        contains((
          'STRUCTURE_UNAVAILABLE',
          'pkg/middle',
          '/structure/discovery/workspace',
        )),
      );
    },
  );
}

void _testDiscoveryExcludedDirectory() {
  test('an excluded discovery directory needs no source-root proof', () async {
    final payload = await _discoverWithExcludedSourceRoot(
      (middle) => Directory(p.join(middle, 'final')).create(recursive: true),
    );
    expect(
      jsonObjects(payload['unknowns'])
          .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE'),
      isEmpty,
    );
  });
}

void _testCancelledExpectedDiscoveryRoot() {
  test(
    'cancellation retains the linked prefix finding for an expected root',
    () async {
      final root = await _prepareExcludedDiscoveryTree(
        (middle) => Link(middle).create('unseen'),
        _discoveryPathExclusionPolicy
            .replaceFirst('nodes: []', '''
nodes: []
external_dependencies:
  packages: [{project: app, root: pkg/}]''')
            .replaceFirst('bindings: []', 'bindings: [pkg/]'),
      );
      final (:payload, :linkSamples) = await _checkCancelledAtLinkedPrefix(
        root,
        p.join(root.path, 'pkg', 'middle'),
      );
      // The issued proof samples the link twice before publishing its result.
      expect(linkSamples, 2);
      expect(
        jsonObjects(payload['tool_errors']).map((row) => row['code']),
        contains('INSPECTION_CANCELLED'),
      );
      expect(
        jsonObjects(payload['violations'])
            .map((row) => (row['code'], row['path'], row['rule_pointer'])),
        contains((
          'STRUCTURE_SOURCE_ROOT_INVALID',
          'pkg/middle',
          '/structure/discovery/workspace/source_roots/1',
        )),
      );
    },
  );
}

// Cancellation delivery and no-follow linked-prefix sampling share one native override lifetime.
// ignore: halstead-volume
Future<({Map<String, Object?> payload, int linkSamples})>
_checkCancelledAtLinkedPrefix(Directory root, String link) async {
  final cancellation = Completer<void>();
  final nativeZone = Zone.current;
  var visitingLink = false;
  var replay = false;
  var linkSamples = 0;
  final report = await IOOverrides.runZoned(
    () => runZoned(
      () => Inspection(
        cancelled: cancellation.future,
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path)),
      zoneValues: {#archwayBeforeInputRecheck: () => replay = true},
    ),
    fseGetType: (path, followLinks) {
      if (path == link) visitingLink = true;
      return nativeZone.run(
        () => FileSystemEntity.type(path, followLinks: followLinks),
      );
    },
    fseGetTypeSync: (path, followLinks) {
      if (visitingLink && !replay && path == link && ++linkSamples == 1) {
        cancellation.complete();
      }
      return nativeZone.run(
        () => FileSystemEntity.typeSync(path, followLinks: followLinks),
      );
    },
  );
  return (payload: report.payload, linkSamples: linkSamples);
}

Future<Map<String, Object?>> _discoverWithExcludedSourceRoot(
  Future<void> Function(String middle) preparePrefix,
) async {
  final root = await _prepareExcludedDiscoveryTree(
    preparePrefix,
    _discoveryPathExclusionPolicy,
  );
  final report = await Inspection(
    bindings: InspectionBindings([dartAdapterBinding]),
  ).check(RepositorySelection(root.path));
  expect(report.diagnostics, isEmpty);
  return report.payload;
}

Future<Directory> _prepareExcludedDiscoveryTree(
  Future<void> Function(String middle) preparePrefix,
  String policy,
) async {
  final temporary = await Directory.systemTemp.createTemp(
    'archway-discovery-excluded-root-',
  );
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  await Directory(p.join(root.path, 'pkg', 'lib')).create(recursive: true);
  await File(p.join(root.path, 'pkg', 'pubspec.yaml'))
      .writeAsString('name: pkg');
  await preparePrefix(p.join(root.path, 'pkg', 'middle'));
  await File(p.join(root.path, 'architecture.yaml')).writeAsString(policy);
  return root;
}

Iterable<(Object?, Object?)> _violationCodesAndPaths(
  Map<String, Object?> payload,
) =>
    jsonObjects(payload['violations']).map((row) => (row['code'], row['path']));

const _discoveryPathExclusionPolicy = '''
version: 4
subsystems: []
projects: [{id: app, adapter: dart, package_roots: [./]}]
scope: []
exclude: []
nodes: []
structure:
  discovery:
    workspace:
      project: app
      bindings: []
      scope: [./]
      exclude: [pkg/middle/final/]
      source_roots: [lib/, middle/final/]
''';
