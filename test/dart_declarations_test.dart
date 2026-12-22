import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';
// CLI envelopes, native read faults and portable path tracing share this
// integration boundary with prepared Inspection fixtures and JSON assertions.
// ignore_for_file: number-of-imports, number-of-external-imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/adapters/dart/resources.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:test/test.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';

import 'support/dart_fixture.dart' show dartFixture, dartPolicy;
import 'support/dart_package_fixtures.dart' show hostedFixture, copyTree;
import 'support/json_values.dart';
import 'support/process_support.dart';

// Real selected files are independent of the genuinely prepared outer package.
// Fault injection changes native acquisition, never supplies declaration evidence.
// Native stage tables keep complete independent setup, faults and public results
// in their existing owning family instead of mirroring private helper structure.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity, maximum-nesting-level
void main() {
  test(
    'selected MAIN directory identifies the required file kind and recovery',
    () async {
      final root = await _prepared(sources: false);
      final broken = p.join(root.path, 'broken', 'pubspec.yaml');
      await Directory(broken).create(recursive: true);
      await _manifest(root, 'good', 'dependencies: {kept: any}\n');
      await _manifest(root, 'inactive', 'dependencies: [\n');
      await _policy(root, '''  packages:
    - {project: app, root: broken/, owner: app, dependencies: {required: [missing]}}
    - {project: app, root: good/, dependencies: {deny: [kept]}}
''');
      final inactive = p.join(root.path, 'inactive', 'pubspec.yaml');
      final events = <String>[];
      final report = await _FileTrace({broken, inactive}, events).run(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
      );
      expect(report.diagnostics, isEmpty);
      final issue = jsonObjects(report.payload['unknowns']).single;
      expect(issue['code'], 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
      expect(issue['project_id'], 'app');
      expect(issue['path'], 'broken/pubspec.yaml');
      expect(
        issue['rule_pointer'],
        '/external_dependencies/packages/0/dependencies',
      );
      expect(issue['source_range'], isNull);
      expect(
        issue['message'],
        'Cannot analyze dependencies in broken/pubspec.yaml (/external_dependencies/packages/0/dependencies): readInput: Expected file at broken/pubspec.yaml; observed directory.',
      );
      expect(issue['recovery_hints'], [
        'Replace directory at broken/pubspec.yaml with a file and rerun check.',
      ]);
      expect(
        jsonObjects(report.payload['violations']).map((row) => row['code']),
        ['PACKAGE_DEPENDENCY_NOT_ALLOWED'],
      );
      expect(events.where((event) => event.startsWith('sync:')), isEmpty);
      expect(events, isNot(contains('sync:$inactive')));
      expect(events, isNot(contains('async:$inactive')));
      expect(report.status, 'incomplete');
    },
  );

  test('selected MAIN native probe failure retains the OS code without private text', () async {
    final root = await _prepared(sources: false);
    await _manifest(root, 'physical', 'dependencies: {unreadable: any}\n');
    await Link(p.join(root.path, 'broken')).create('physical');
    await _manifest(root, 'good', 'dependencies: {kept: any}\n');
    await _manifest(root, 'inactive', 'dependencies: [\n');
    await _policy(root, '''  packages:
    - {project: app, root: broken/, owner: app, dependencies: {required: [missing]}}
    - {project: app, root: good/, dependencies: {deny: [kept]}}
''');
    final broken = p.join(root.path, 'broken', 'pubspec.yaml');
    final inactive = p.join(root.path, 'inactive', 'pubspec.yaml');
    final events = <String>[];
    final report = await _FileTrace({broken, inactive}, events).run(
      () => IOOverrides.runZoned(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
        fseGetTypeSync: (path, followLinks) {
          if (p.normalize(path) == broken) {
            events.add('probe:$path');
            throw FileSystemException(
              'PRIVATE_PROVIDER_MESSAGE_SENTINEL',
              path,
              const OSError('PRIVATE_OS_MESSAGE_SENTINEL', 13),
            );
          }
          return Zone.root.run(
            () => FileSystemEntity.typeSync(path, followLinks: followLinks),
          );
        },
      ),
    );
    expect(report.diagnostics, isEmpty);
    final issue = jsonObjects(report.payload['unknowns']).single;
    expect(issue['code'], 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
    expect(issue['project_id'], 'app');
    expect(issue['path'], 'broken/pubspec.yaml');
    expect(
      issue['rule_pointer'],
      '/external_dependencies/packages/0/dependencies',
    );
    expect(issue['source_range'], isNull);
    expect(
      issue['message'],
      'Cannot analyze dependencies in broken/pubspec.yaml (/external_dependencies/packages/0/dependencies): readInput: Input read failed (OS code 13).',
    );
    expect(issue['recovery_hints'], [
      'Check access to broken/pubspec.yaml and rerun check against stable inputs.',
    ]);
    expect(jsonEncode(report.payload), isNot(contains('PRIVATE_')));
    expect(
      jsonObjects(report.payload['violations']).map((row) => row['code']),
      ['PACKAGE_DEPENDENCY_NOT_ALLOWED'],
    );
    expect(events, contains('probe:$broken'));
    expect(events, isNot(contains('sync:$broken')));
    expect(events, isNot(contains('sync:$inactive')));
    expect(events, isNot(contains('async:$inactive')));
    expect(report.status, 'incomplete');
  });

  test(
    'selected MAIN string provider failure stays generic beside invalid names',
    () async {
      final root = await _prepared(sources: false);
      await _manifest(root, 'broken', 'dependencies: {unreadable: any}\n');
      await _manifest(
        root,
        'good',
        'dependencies: {kept: any, bad-name: any}\n',
      );
      await _manifest(root, 'inactive', 'dependencies: [\n');
      await _policy(root, '''  packages:
    - {project: app, root: broken/, owner: app, dependencies: {required: [missing]}}
    - {project: app, root: good/, dependencies: {deny: [kept]}}
''');
      final broken = p.join(root.path, 'broken', 'pubspec.yaml');
      final inactive = p.join(root.path, 'inactive', 'pubspec.yaml');
      final events = <String>[];
      var refused = false;
      final report =
          await _FileTrace(
            {broken, inactive},
            events,
            onRead: (path, phase) {
              if (p.normalize(path) == broken &&
                  phase == 'before' &&
                  !refused) {
                refused = true;
                Error.throwWithStackTrace(
                  'PRIVATE_PROVIDER_STRING_SENTINEL',
                  StackTrace.current,
                );
              }
            },
          ).run(
            () =>
                Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                    .check(RepositorySelection(root.path)),
          );
      expect(report.diagnostics, isEmpty);
      final issues = jsonObjects(report.payload['unknowns']);
      expect(issues, hasLength(2));
      final nameIssue = issues.singleWhere(
        (row) => row['path'] == 'good/pubspec.yaml',
      );
      expect(
        nameIssue['message'],
        contains(
          'section entry admission: Invalid dependencies name at entry 2.',
        ),
      );
      expect(nameIssue['recovery_hints'], [
        'Repair the invalid dependency name in good/pubspec.yaml and rerun check.',
      ]);
      final issue = issues.singleWhere(
        (row) => row['path'] == 'broken/pubspec.yaml',
      );
      expect(issue['code'], 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
      expect(issue['project_id'], 'app');
      expect(
        issue['rule_pointer'],
        '/external_dependencies/packages/0/dependencies',
      );
      expect(issue['source_range'], isNull);
      expect(
        {
          'message': issue['message'],
          'recovery_hints': issue['recovery_hints'],
        },
        {
          'message': 'Cannot analyze dependencies in broken/pubspec.yaml (/external_dependencies/packages/0/dependencies): readInput: Declaration acquisition failed (String).',
          'recovery_hints': [
            'Rerun check against stable selected declaration inputs; inspect the reported operation if the failure persists.',
          ],
        },
      );
      expect(
        jsonEncode(report.payload),
        isNot(contains('PRIVATE_PROVIDER_STRING_SENTINEL')),
      );
      expect(
        jsonObjects(report.payload['violations']).map((row) => row['code']),
        ['PACKAGE_DEPENDENCY_NOT_ALLOWED'],
      );
      expect(events, contains('sync:$broken'));
      expect(events, isNot(contains('sync:$inactive')));
      expect(events, isNot(contains('async:$inactive')));
      expect(report.status, 'incomplete');
    },
  );

  test(
    'malformed selected MAIN identifies original YAML range and recovery',
    () async {
      final root = await _prepared(sources: false);
      await _manifest(root, 'broken', 'name: broken\ndependencies: [\n');
      await _manifest(root, 'good', 'dependencies: {kept: any}\n');
      await _manifest(root, 'inactive', 'dependencies: [\n');
      await _policy(root, '''  packages:
    - {project: app, root: broken/, owner: app, dependencies: {required: [missing]}}
    - {project: app, root: good/, dependencies: {deny: [kept]}}
''');
      final broken = p.join(root.path, 'broken', 'pubspec.yaml');
      final inactive = p.join(root.path, 'inactive', 'pubspec.yaml');
      final events = <String>[];
      final report = await _FileTrace({broken, inactive}, events).run(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
      );
      expect(report.diagnostics, isEmpty);
      final issue = jsonObjects(report.payload['unknowns']).single;
      expect(issue['code'], 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
      expect(issue['project_id'], 'app');
      expect(issue['path'], 'broken/pubspec.yaml');
      expect(
        issue['rule_pointer'],
        '/external_dependencies/packages/0/dependencies',
      );
      expect(issue['source_range'], {
        'path': 'broken/pubspec.yaml',
        'start': {'line': 3, 'column': 1},
        'end': {'line': 3, 'column': 1},
      });
      expect(
        issue['message'],
        'Cannot analyze dependencies in broken/pubspec.yaml (/external_dependencies/packages/0/dependencies): loadYaml: Expected node content.',
      );
      expect(issue['recovery_hints'], [
        'Repair YAML syntax in broken/pubspec.yaml and rerun check.',
      ]);
      expect(
        jsonObjects(report.payload['violations']).map((row) => row['code']),
        ['PACKAGE_DEPENDENCY_NOT_ALLOWED'],
      );
      expect(events, isNot(contains('sync:$inactive')));
      expect(events.where((event) => event == 'sync:$broken'), hasLength(1));
      expect(report.status, 'incomplete');
    },
  );

  test(
    'selected MAIN facts use the native endpoint of a parent traversal',
    () async {
      final temp = await Directory.systemTemp.createTemp('archway-main-route-');
      addTearDown(() => temp.delete(recursive: true));
      final directory = await temp.resolveSymbolicLinks();
      final root = p.join(directory, 'repository');
      final album = p.join(root, 'gallery', 'album');
      await Directory(p.join(album, 'entry')).create(recursive: true);
      final route = '$root/gallery/view/../pubspec.yaml';
      await Link(p.join(root, 'gallery', 'view'))
          .create(p.join(album, 'entry'));
      final main = File(p.join(album, 'pubspec.yaml'));

      void expectSelectedMain(
        DartResources resources,
        String original,
        String kind,
        String logicalRoot,
      ) {
        final selected = resources.selectedMains.single;
        expect(
          (
            selected.path,
            selected.root,
            selected.original.native,
            selected.original.kind,
          ),
          ('$logicalRoot/pubspec.yaml', '$logicalRoot/', original, kind),
        );
        expect(
          resources.observations.where((item) => item.native == original),
          [same(selected.original)],
        );
      }

      await main.writeAsString('name: album\n');
      final current = DartResources('app', repositoryRoot: root);
      final read = current.captureReadAttempts(
        () => current.readInput(route, packageMain: true),
      );
      expect(read.paths, [route]);
      expect(utf8.decode(read.value.bytes), 'name: album\n');
      expect(read.value.canonicalPath, main.path);
      expectSelectedMain(current, route, 'file', 'gallery/album');

      await Link(p.join(root, 'gallery', 'catalog')).create(album);
      final catalogRoute = '$root/gallery/album/../catalog/pubspec.yaml';
      final alias = DartResources('app', repositoryRoot: root);
      alias.readInput(catalogRoute, packageMain: true);
      expectSelectedMain(alias, catalogRoute, 'file', 'gallery/catalog');

      await main.delete();
      final absent = DartResources('app', repositoryRoot: root);
      expect(
        () => absent.readInput(route, packageMain: true),
        throwsA(isA<ConfirmedAbsentInput>()),
      );
      expectSelectedMain(absent, route, 'absent', 'gallery/album');

      await Directory(main.path).create();
      final mismatch = DartResources('app', repositoryRoot: root);
      expect(
        () => mismatch.readInput(route, packageMain: true),
        throwsA(isA<NativeInputKindMismatch>()),
      );
      expectSelectedMain(mismatch, route, 'directory', 'gallery/album');

      await Directory(main.path).delete();
      final document = File(p.join(album, 'album.yaml'));
      await document.writeAsString('name: album\n');
      await Link(main.path).create('album.yaml');
      final terminalAlias = DartResources('app', repositoryRoot: root);
      final aliasRead = terminalAlias.readInput(route, packageMain: true);
      expect(utf8.decode(aliasRead.bytes), 'name: album\n');
      expect(aliasRead.canonicalPath, document.path);
      expectSelectedMain(terminalAlias, route, 'file', 'gallery/album');
    },
    skip: Platform.isWindows
        ? 'POSIX follows a directory alias before its parent component'
        : false,
  );

  test('conditional MAIN facts retain native failures without creating declaration rules', () async {
    final root = await _prepared();
    for (final mode in ['cancelled', 'nonmap', 'positive', 'unreadable']) {
      final policy = File(p.join(root.path, 'architecture.yaml'));
      await policy.writeAsString('''$dartPolicy
external_dependencies:
  packages:
    - {project: app, root: ./, owner: app${mode == 'cancelled' ? '' : ', dependencies: {deny: [forbidden]}, dev_dependencies: {deny: [lint]}'}}
structure:
  discovery:
    selected:
      project: app
      bindings: [./]
      scope: [./]
      exclude: []
      source_roots: [lib/]
      membership:
        declaration_presence:
          - {root: ./, owner: app, main_required: [needed]}
''');
      final manifest = p.join(root.path, 'pubspec.yaml');
      await File(manifest).writeAsString(
        'name: fixture\ndependencies: {forbidden: any}\ndev_dependencies: [lint]\n${mode == 'positive' ? 'dependency_overrides: {needed: any}\n' : ''}',
      );
      final signal = Completer<void>.sync();
      final report =
          await _FileTrace(
            {manifest},
            [],
            refused: mode == 'unreadable' ? manifest : null,
          ).run(
            () => runZoned(
              () => Inspection(
                cancelled: signal.future,
                startProcess:
                    (
                      command,
                      arguments, {
                      required workingDirectory,
                      required environment,
                    }) async => throw ProcessException(
                      command,
                      arguments,
                      'Unavailable SDK',
                    ),
                bindings: InspectionBindings([dartAdapterBinding]),
              ).check(RepositorySelection(root.path)),
              zoneValues: {
                #archwayBeforeProjectInspection: (String id) {
                  if (mode == 'cancelled') signal.complete();
                },
              },
            ),
          );
      expect(report.diagnostics, isEmpty, reason: mode);
      const pointer =
          '/structure/discovery/selected/membership/declaration_presence/0/main_required/0';
      final native = jsonObjects(report.payload['unknowns'])
          .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
      expect(
        native.map(
          (row) => (row['rule_pointer'], row['path'], row['project_id']),
        ),
        unorderedEquals([
          if (mode == 'nonmap' || mode == 'positive' || mode == 'unreadable')
            (
              '/external_dependencies/packages/0/dev_dependencies',
              'pubspec.yaml',
              'app',
            ),
          if (mode == 'unreadable')
            (
              '/external_dependencies/packages/0/dependencies',
              'pubspec.yaml',
              'app',
            ),
        ]),
        reason: mode,
      );
      for (final row in native) {
        expect(
          row['source_range'],
          mode == 'unreadable'
              ? null
              : {
                  'path': 'pubspec.yaml',
                  'start': {'line': 3, 'column': 19},
                  'end': {'line': 3, 'column': 25},
                },
        );
      }
      expect(
        jsonObjects(report.payload['violations'])
            .where((row) => row['rule_pointer'] == pointer)
            .map(
              (row) => (
                row['code'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          if (mode == 'nonmap')
            (
              'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
              'pubspec.yaml',
              'app',
              null,
            ),
        ],
        reason: mode,
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['rule_pointer'] == pointer)
            .map(
              (row) => (
                row['code'],
                row['path'],
                row['project_id'],
                row['source_range'],
              ),
            ),
        [
          if (mode == 'cancelled' || mode == 'unreadable')
            ('STRUCTURE_UNAVAILABLE', 'pubspec.yaml', 'app', null),
        ],
        reason: mode,
      );
      expect(
        jsonObjects(report.payload['violations']).any(
          (row) =>
              row['rule_pointer'] ==
              '/external_dependencies/packages/0/dependencies/deny/0',
        ),
        mode == 'nonmap' || mode == 'positive',
        reason: mode,
      );
      expect(report.status, 'incomplete');
    }
  });
  test('discovery validates actual native package documents and name namespaces', () async {
    final root = await _prepared(sources: false);
    await Directory(p.join(root.path, 'packages')).create();
    for (final name in ['first', 'second']) {
      await _manifest(root, 'packages/$name', 'name: $name\n');
      await Directory(p.join(root.path, 'packages', name, 'lib')).create();
    }
    await _policy(root, '''  packages:
    - {project: app, root: packages/first/}
    - {project: app, root: packages/second/}
''');
    final policy = File(p.join(root.path, 'architecture.yaml'));
    await policy.writeAsString(
      '${await policy.readAsString()}\nstructure:\n  discovery:\n    manifests: {project: app, bindings: [packages/first/, packages/second/], scope: [packages/], exclude: [], source_roots: [lib/]}\n',
    );
    final main = File(p.join(root.path, 'packages', 'second', 'pubspec.yaml'));
    for (final (text, code) in <(String, String?)>[
      ('name: second\n', null),
      ('name: a_\n', null),
      ('name: a__b\n', null),
      ('broken: [\n', 'STRUCTURE_PACKAGE_DOCUMENT_INVALID'),
      ('[second]\n', 'STRUCTURE_PACKAGE_DOCUMENT_INVALID'),
      ('{}\n', 'STRUCTURE_PACKAGE_NAME_INVALID'),
      ('name: 42\n', 'STRUCTURE_PACKAGE_NAME_INVALID'),
      ('name: invalid-name\n', 'STRUCTURE_PACKAGE_NAME_INVALID'),
      ('name: first\n', 'STRUCTURE_PACKAGE_NAME_DUPLICATE'),
    ]) {
      await main.writeAsString(text);
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, code == null ? 'ok' : 'negative', reason: text);
      expect(jsonObjects(report.payload['unknowns']), isEmpty, reason: text);
      final rows = jsonObjects(report.payload['violations']);
      expect(rows, hasLength(code == null ? 0 : 1), reason: text);
      if (code != null) {
        expect(rows.single['code'], code);
        expect(rows.single['path'], 'packages/second/pubspec.yaml');
        expect(rows.single['project_id'], 'app');
        expect(rows.single['rule_pointer'], '/structure/discovery/manifests');
        expect(rows.single['source_range'], isNull);
      }
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    }
  });
  test('discovery name vocabulary is finite and local to each selected profile', () async {
    final root = await _prepared(sources: false);
    await _manifest(root, 'selected', 'name: alpha\n');
    await Directory(p.join(root.path, 'selected', 'lib')).create();
    await _policy(root, '  packages: [{project: app, root: selected/}]\n');
    final policy = File(p.join(root.path, 'architecture.yaml'));
    final base = await policy.readAsString();
    const format =
        "{first: [a-z], rest: [a-z, 0-9, _], segments: {separator: _, first: [a-z], rest: [a-z, 0-9]}}";
    await policy.writeAsString('''$base
structure:
  discovery:
    manifests: {project: app, bindings: [selected/], scope: [selected/], exclude: [], source_roots: [lib/]}
    routes: {project: app, bindings: [selected/], scope: [selected/], exclude: [], source_roots: [lib/], name_format: $format, forbidden_names: [reserved, reserved]}
''');
    final main = File(p.join(root.path, 'selected', 'pubspec.yaml'));
    for (final (name, code, pointer) in <(String, String?, String?)>[
      ('alpha', null, null),
      ('a_b2', null, null),
      (
        'a_',
        'STRUCTURE_PACKAGE_NAME_FORMAT',
        '/structure/discovery/routes/name_format',
      ),
      (
        'a__b',
        'STRUCTURE_PACKAGE_NAME_FORMAT',
        '/structure/discovery/routes/name_format',
      ),
      (
        'reserved',
        'STRUCTURE_PACKAGE_NAME_FORBIDDEN',
        '/structure/discovery/routes/forbidden_names/0',
      ),
    ]) {
      await main.writeAsString('name: $name\n');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, code == null ? 'ok' : 'negative', reason: name);
      expect(jsonObjects(report.payload['unknowns']), isEmpty);
      final rows = jsonObjects(report.payload['violations']);
      expect(rows, hasLength(code == null ? 0 : 1), reason: name);
      if (code != null) {
        expect(rows.single['code'], code);
        expect(rows.single['rule_pointer'], pointer);
        expect(rows.single['path'], 'selected/pubspec.yaml');
        expect(rows.single['project_id'], 'app');
        expect(rows.single['source_range'], isNull);
      }
    }
    for (final (configuration, pointer) in [
      ('{first: [], rest: [a-z]}', '/first'),
      ('{first: [z-a], rest: [a-z]}', '/first/0'),
      ('{first: [ab], rest: [a-z]}', '/first/0'),
      (
        '{first: [a-z], rest: [a-z], segments: {separator: "__", first: [a], rest: [a]}}',
        '/segments/separator',
      ),
      ('{first: [a-z], rest: [a-z], extra: []}', '/extra'),
    ]) {
      await policy.writeAsString('''$base
structure:
  discovery:
    invalid: {project: app, bindings: [selected/], scope: [], exclude: [], source_roots: [lib/], name_format: $configuration}
''');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'invalid_policy');
      expect(
        report.diagnostics.single['rule_pointer'],
        '/structure/discovery/invalid/name_format$pointer',
      );
    }
  });
  test('discovery physical identity uses the actual directory and MAIN pair without merging permissions', () async {
    final root = await _prepared(sources: false);
    await Directory(p.join(root.path, 'packages')).create();
    for (final name in ['first', 'second']) {
      await _manifest(
        root,
        'packages/$name',
        'name: shared\ndependencies: {blocked: any}\n',
      );
      await Directory(p.join(root.path, 'packages', name, 'lib')).create();
    }
    await _policy(root, '''  packages:
    - {project: app, root: packages/first/, dependencies: {deny: [blocked]}}
    - {project: app, root: packages/second/}
''');
    final policy = File(p.join(root.path, 'architecture.yaml'));
    await policy.writeAsString('''${await policy.readAsString()}
structure:
  discovery:
    manifests: {project: app, bindings: [packages/first/, packages/second/], scope: [packages/], exclude: [], source_roots: [lib/]}
''');
    final first = p.join(root.path, 'packages', 'first');
    final second = p.join(root.path, 'packages', 'second');
    for (final mode in [
      'equal-bytes',
      if (!Platform.isWindows) 'hardlink',
      'main-alias',
      'root-alias',
    ]) {
      if (mode == 'hardlink') {
        await File(p.join(second, 'pubspec.yaml')).delete();
        final linked = await Process.run('ln', [
          p.join(first, 'pubspec.yaml'),
          p.join(second, 'pubspec.yaml'),
        ]);
        expect(linked.exitCode, 0, reason: '${linked.stdout} ${linked.stderr}');
      }
      if (mode == 'main-alias') {
        await File(p.join(second, 'pubspec.yaml')).delete();
        await Link(p.join(second, 'pubspec.yaml'))
            .create(p.join(first, 'pubspec.yaml'));
      }
      if (mode == 'root-alias') {
        await Directory(second).delete(recursive: true);
        await Link(second).create(first);
      }
      // Exercise the Windows directory-alias restriction on every host.
      // The actual link, its target and all other probes still use dart:io.
      final report = await IOOverrides.runZoned(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
        fseGetTypeSync: (path, followLinks) {
          if (mode == 'root-alias' &&
              p.normalize(path) == second &&
              (path.endsWith('/') || path.endsWith(p.separator))) {
            return FileSystemEntityType.notFound;
          }
          return Zone.root.run(
            () => FileSystemEntity.typeSync(path, followLinks: followLinks),
          );
        },
      );
      final violations = jsonObjects(report.payload['violations']);
      final identities = violations
          .where((row) => row['code'] == 'STRUCTURE_PACKAGE_IDENTITY_DUPLICATE')
          .toList();
      expect(identities, hasLength(mode == 'root-alias' ? 1 : 0), reason: mode);
      if (identities.isNotEmpty) {
        expect(identities.single['path'], 'packages/second/');
        expect(identities.single['project_id'], 'app');
        expect(
          identities.single['rule_pointer'],
          '/structure/discovery/manifests',
        );
        expect(identities.single['source_range'], isNull);
      }
      final denials = violations
          .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED')
          .toList();
      expect(denials, hasLength(1), reason: '$mode ${report.payload}');
      expect(denials.single['path'], 'packages/first/pubspec.yaml');
      expect(
        denials.single['rule_pointer'],
        '/external_dependencies/packages/0/dependencies/deny/0',
      );
      if (mode == 'root-alias') {
        expect(
          violations.any(
            (row) => row['code'] == 'STRUCTURE_SOURCE_ROOT_INVALID',
          ),
          true,
        );
      }
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      final paths = jsonObjects(identity['inputs'])
          .map((row) => jsonObject(row['location'])['path'])
          .toSet();
      paths.addAll(
        jsonObjects(identity['aliases']).map(
          (row) => p
              .relative(
                Uri.parse(row['observed_file_uri'] as String).toFilePath(),
                from: root.path,
              )
              .replaceAll(p.separator, '/'),
        ),
      );
      expect(
        paths,
        containsAll([
          'packages/first/pubspec.yaml',
          'packages/second/pubspec.yaml',
        ]),
      );
    }
  });
  test('projects sharing one MAIN keep separate permissions and reject unavailable or changed evidence', () async {
    final root = await _prepared(sources: false);
    await Directory(p.join(root.path, 'packages')).create();
    await _manifest(
      root,
      'packages/first',
      'name: shared\ndependencies: {blocked: any}\n',
    );
    final first = p.join(root.path, 'packages', 'first');
    await Directory(p.join(first, 'lib')).create();
    await _policy(root, '''  packages:
    - {project: app, root: packages/first/, dependencies: {deny: [blocked]}}
    - {project: overlapping, root: packages/first/, dependencies: {allow: [blocked]}}
''', overlapping: true);
    final policy = File(p.join(root.path, 'architecture.yaml'));
    await policy.writeAsString('''${await policy.readAsString()}
structure:
  discovery:
    one: {project: app, bindings: [packages/first/], scope: [packages/first/], exclude: [], source_roots: [lib/]}
    two: {project: overlapping, bindings: [packages/first/], scope: [packages/first/], exclude: [], source_roots: [lib/]}
''');
    final compatible = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final compatibleRows = jsonObjects(compatible.payload['violations']);
    expect(compatibleRows, hasLength(1));
    expect(compatibleRows.single['code'], 'PACKAGE_DEPENDENCY_NOT_ALLOWED');
    expect(compatibleRows.single['project_id'], 'app');
    expect(jsonObjects(compatible.payload['unknowns']), isEmpty);
    final unavailable =
        await _FileTrace(
          {p.join(first, 'pubspec.yaml')},
          [],
          refused: p.join(first, 'pubspec.yaml'),
        ).run(
          () =>
              Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                  .check(RepositorySelection(root.path)),
        );
    expect(unavailable.status, 'incomplete');
    expect(jsonObjects(unavailable.payload['violations']), isEmpty);
    final gaps = jsonObjects(unavailable.payload['unknowns'])
        .where((row) => row['code'] == 'STRUCTURE_UNAVAILABLE')
        .toList();
    expect(gaps.map((row) => row['project_id']).toSet(), {
      'app',
      'overlapping',
    });
    expect(gaps.every((row) => row['source_range'] == null), true);
    expect(
      jsonObject(unavailable.payload['input_identity'])['rechecked'],
      true,
    );
    final changed = await runZoned(
      () =>
          Inspection(bindings: InspectionBindings([dartAdapterBinding]))
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeProjectInspection: (String id) {
          if (id == 'overlapping') {
            File(p.join(first, 'pubspec.yaml')).writeAsStringSync(
              'name: changed\ndependencies: {blocked: any}\n',
            );
          }
        },
      },
    );
    expect(changed.status, 'incomplete');
    expect(jsonObjects(changed.payload['violations']), isEmpty);
    expect(
      jsonObjects(changed.payload['unknowns'])
          .any((row) => row['code'] == 'STRUCTURE_UNAVAILABLE'),
      true,
    );
    expect(jsonObject(changed.payload['input_identity'])['rechecked'], true);
  });
  test('path declarations use their own grants when discovery selects a root alias', () async {
    final root = await _prepared(sources: false);
    await _manifest(
      root,
      'selected',
      'name: selected\ndependencies: {target: {path: ../packages/first}}\n',
    );
    await Directory(p.join(root.path, 'packages')).create();
    await _manifest(root, 'packages/first', 'name: target\n');
    final first = p.join(root.path, 'packages', 'first');
    await Directory(p.join(first, 'lib')).create();
    await File(p.join(first, 'lib', 'core.api')).writeAsString('');
    await Link(p.join(root.path, 'packages', 'second')).create(first);
    await _policy(root, '''  packages:
    - {project: app, root: selected/, owner: core, dependencies: {constraints: {target: {source: path, roots: [{project: app, root: packages/first/}], entrypoint: lib/core.api}}}}
    - {project: app, root: packages/first/, owner: core}
    - {project: app, root: packages/second/, owner: app}
''');
    final policy = File(p.join(root.path, 'architecture.yaml'));
    await policy.writeAsString(
      '''${(await policy.readAsString()).replaceFirst('scope: [lib/]', 'scope: [lib/, packages/first/lib/]').replaceFirst('owns: [lib/core/]', 'owns: [lib/core/, packages/first/lib/]')}
structure:
  discovery:
    manifests: {project: app, bindings: [packages/second/], scope: [], exclude: [], source_roots: [lib/]}
''',
    );
    final factualOnly = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(factualOnly.payload['unknowns'])
          .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED'),
      isEmpty,
    );
    expect(
      jsonObjects(factualOnly.payload['violations'])
          .where((row) => row['path'] == 'selected/pubspec.yaml'),
      isEmpty,
    );
    expect(
      jsonObject(factualOnly.payload['input_identity'])['rechecked'],
      true,
    );
  });
  test('path declarations require the closed native source form at its source pointer', () async {
    final root = await _prepared(sources: false);
    await _manifest(root, 'selected', 'dependencies: {core: any}\n');
    await _manifest(root, 'target', 'name: core\n');
    await _policy(root, """  packages:
    - {project: app, root: selected/, owner: app, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: target/}], entrypoint: lib/core.dart}}}}
    - {project: app, root: target/, owner: core}
""");
    for (final form in [
      'any',
      'null',
      '{}',
      '{git: ../target}',
      '{path: " "}',
      '{path: ../target, git: null}',
      '{path: ../target, version: 4}',
      '{path: "bad\\u0000path"}',
      '{path: "bad\\u0080path"}',
    ]) {
      await File(p.join(root.path, 'selected', 'pubspec.yaml'))
          .writeAsString('dependencies: {core: $form}\n');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative', reason: form);
      expect(jsonObjects(report.payload['unknowns']), isEmpty, reason: form);
      final row = jsonObjects(report.payload['violations']).single;
      expect(
        row['code'],
        'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
        reason: form,
      );
      expect(row['path'], 'selected/pubspec.yaml');
      expect(
        row['rule_pointer'],
        '/external_dependencies/packages/0/dependencies/constraints/core/source',
      );
      expect(row['message'], contains('core in dependencies'));
    }
  });
  test('path target root and strict manifest name have ordered typed validity', () async {
    final root = await _prepared(sources: false);
    await _manifest(root, 'selected', '{}\n');
    await _manifest(root, 'target', 'name: core\n');
    await _manifest(root, 'other', 'name: core\n');
    await _manifest(root, 'good', 'dependencies: {kept: any}\n');
    await _policy(root, """  packages:
    - {project: app, root: selected/, owner: app, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: target/}], entrypoint: lib/core.dart}}}}
    - {project: app, root: target/, owner: core}
    - {project: app, root: good/, dependencies: {deny: [kept]}}
""");
    for (final (path, text, stage) in [
      ('../other', 'name: wrong\n', 'roots'),
      ('../missing', 'name: core\n', 'roots'),
      (
        Platform.isWindows
            ? '../target/pubspec.yaml/child'
            : '../target/pubspec.yaml/..',
        'name: core\n',
        'roots',
      ),
      (p.join(root.path, 'target'), 'name: wrong\n', ''),
      ('../target', '!absent', ''),
      ('../target', '!directory', ''),
      ('../target', '!utf8', ''),
      ('../target', 'name: wrong\n', ''),
      ('../target', '{}\n', ''),
      ('../target', 'name: 3\n', ''),
      ('../target', '[core]\n', ''),
      ('../target', 'name: core\nname: core\n', ''),
      ('../target', 'name: core\nbroken: [\n', ''),
    ]) {
      final manifest = p.join(root.path, 'target', 'pubspec.yaml');
      if (await Directory(manifest).exists()) {
        await Directory(manifest).delete();
      }
      if (text == '!absent' || text == '!directory') {
        if (await File(manifest).exists()) await File(manifest).delete();
        if (text == '!directory') await Directory(manifest).create();
      } else if (text == '!utf8') {
        await File(manifest).writeAsBytes([0xff]);
      } else {
        await File(manifest).writeAsString(text);
      }
      await File(
        p.join(root.path, 'selected', 'pubspec.yaml'),
      ).writeAsString('dependencies: {core: {path: $path, version: null}}\n');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative', reason: '$path $text');
      expect(jsonObjects(report.payload['unknowns']), isEmpty);
      final violations = jsonObjects(report.payload['violations']);
      expect(violations, hasLength(2));
      final peer = violations.singleWhere(
        (row) => row['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED',
      );
      expect(
        (peer['path'], peer['project_id'], peer['rule_pointer']),
        (
          'good/pubspec.yaml',
          'app',
          '/external_dependencies/packages/2/dependencies/deny/0',
        ),
      );
      final row = violations.singleWhere(
        (row) => row['code'] == 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
      );
      expect(row['path'], 'selected/pubspec.yaml');
      expect(row['project_id'], 'app');
      expect(row['source_range'], isNull);
      expect(row['code'], 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION');
      expect(
        row['rule_pointer'],
        '/external_dependencies/packages/0/dependencies/constraints/core${stage.isEmpty ? '' : '/$stage'}',
      );
      if (path.startsWith('../target/pubspec.yaml/')) {
        expect(
          row['message'],
          'Dependency core in dependencies at selected/ cannot satisfy roots. canonicalPath(directory) at target/pubspec.yaml: Invalid intermediate filesystem component (file) blocks prefix traversal.',
        );
        expect(row['recovery_hints'], [
          'Restore a traversable directory or valid alias at target/pubspec.yaml and rerun check.',
        ]);
        expect(row['message'], isNot(contains(path)));
      }
    }
  });
  test('path entry proof requires a regular portable file inside the proved package', () async {
    final root = await _prepared(sources: false);
    await _manifest(
      root,
      'selected',
      'dependencies: {core: {path: ../target}}\n',
    );
    await _manifest(root, 'target', 'name: core\n');
    await Directory(p.join(root.path, 'target', 'lib')).create();
    await File(p.join(root.path, 'outside.api')).writeAsString('');
    await _policy(root, """  packages:
    - {project: app, root: selected/, owner: core, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: target/}], entrypoint: lib/core.api}}}}
    - {project: app, root: target/, owner: core}
""");
    final policy = File(p.join(root.path, 'architecture.yaml'));
    final policyText = (await policy.readAsString()).replaceFirst(
      'owns: [lib/core/]',
      'owns: [lib/core/, target/lib/]',
    );
    final entry = p.join(root.path, 'target', 'lib', 'core.api');
    for (final state in [
      'missing',
      'directory',
      'escape',
      if (!Platform.isWindows) 'backslash',
      'regular',
    ]) {
      await policy.writeAsString(
        state == 'regular'
            ? policyText.replaceFirst(
                'scope: [lib/]',
                'scope: [lib/, target/lib/]',
              )
            : policyText,
      );
      if (state == 'directory') await Directory(entry).create();
      if (state == 'escape') {
        await Directory(entry).delete();
        await Link(entry).create(p.join(root.path, 'outside.api'));
      }
      if (state == 'backslash') {
        await Link(entry).delete();
        final odd = p.join(root.path, 'target', 'lib', r'physical\name.api');
        await File(odd).writeAsString('');
        await Link(entry).create(odd);
      }
      if (state == 'regular') {
        if (await Link(entry).exists()) await Link(entry).delete();
        final odd = File(
          p.join(root.path, 'target', 'lib', r'physical\name.api'),
        );
        if (await odd.exists()) await odd.delete();
        await File(entry).writeAsString('');
      }
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(
        report.status,
        state == 'regular' ? 'ok' : 'negative',
        reason:
            '$state ${report.payload['unknowns']} ${report.payload['tool_errors']}',
      );
      expect(jsonObjects(report.payload['unknowns']), isEmpty, reason: state);
      final rows = jsonObjects(report.payload['violations']);
      expect(rows, hasLength(state == 'regular' ? 0 : 1), reason: state);
      if (rows.isNotEmpty) {
        expect(rows.single['code'], 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION');
        expect(
          rows.single['rule_pointer'],
          '/external_dependencies/packages/0/dependencies/constraints/core/entrypoint',
        );
      }
    }
  });
  test('declaration access follows local file permission order', () async {
    final root = await _prepared(sources: false);
    await _manifest(
      root,
      'selected',
      'dependencies: {core: {path: ../target, version: ">=1.0.0"}}\n',
    );
    await _manifest(root, 'target', 'name: core\n');
    await Directory(p.join(root.path, 'target', 'lib')).create();
    await File(p.join(root.path, 'target', 'lib', 'core.api'))
        .writeAsString('');
    for (final (state, code, pointer) in <(String, String?, String?)>[
      ('direct', 'DEPENDENCY_NOT_ALLOWED', '/nodes/0/allows'),
      ('public', 'TARGET_NOT_PUBLIC', '/nodes/1/public'),
      ('outside', 'LOCAL_TARGET_OUTSIDE_SCOPE', null),
      ('excluded', 'LOCAL_TARGET_EXCLUDED', null),
      ('unowned', 'LOCAL_TARGET_UNOWNED', null),
      (
        'role',
        'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
        '/external_dependencies/packages/0/dependencies/constraints/core/entrypoint',
      ),
      ('same', null, null),
      ('allowed', null, null),
    ]) {
      await File(p.join(root.path, 'architecture.yaml')).writeAsString(
        jsonEncode({
          'version': 4,
          'projects': [
            {
              'id': 'app',
              'adapter': 'dart',
              'package_roots': ['./'],
            },
          ],
          'scope': ['lib/', if (state != 'outside') 'target/lib/'],
          'exclude': [if (state == 'excluded') 'target/lib/'],
          'nodes': [
            {
              'id': 'app',
              'responsibility': 'App',
              'owns': ['lib/app/', if (state == 'role') 'target/lib/'],
              'allows': [if (state != 'direct') 'core'],
              'public': <String>[],
            },
            {
              'id': 'core',
              'responsibility': 'Core',
              'owns': [
                'lib/core/',
                if (state != 'role' && state != 'unowned') 'target/lib/',
              ],
              'allows': <String>[],
              'public': [
                if (state != 'public' &&
                    state != 'outside' &&
                    state != 'excluded' &&
                    state != 'unowned' &&
                    state != 'role')
                  'target/lib/core.api',
              ],
            },
          ],
          'subsystems': <Object?>[],
          'external_dependencies': {
            'packages': [
              {
                'project': 'app',
                'root': 'selected/',
                'owner': state == 'same' ? 'core' : 'app',
                'dependencies': {
                  'constraints': {
                    'core': {
                      'source': 'path',
                      'roots': [
                        {'project': 'app', 'root': 'target/'},
                      ],
                      'entrypoint': 'lib/core.api',
                    },
                  },
                },
              },
              {'project': 'app', 'root': 'target/', 'owner': 'core'},
            ],
          },
        }),
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(
        report.status,
        code == null ? 'ok' : 'negative',
        reason: '$state ${report.payload}',
      );
      expect(report.payload['unknowns'], isEmpty, reason: state);
      final rows = jsonObjects(report.payload['violations']);
      expect(rows, hasLength(code == null ? 0 : 1), reason: state);
      if (code != null) {
        expect(rows.single['code'], code, reason: state);
        expect(rows.single['rule_pointer'], pointer, reason: state);
        expect(rows.single['path'], 'selected/pubspec.yaml');
      }
    }
  });
  test('demanded target operational uncertainty is conditional and downgrades coverage', () async {
    final root = await _prepared(sources: false);
    await _manifest(
      root,
      'selected',
      'dependencies: {core: {path: ../target}}\n',
    );
    await _manifest(root, 'target', 'name: core\n');
    await Directory(p.join(root.path, 'target', 'lib')).create();
    await File(p.join(root.path, 'target', 'lib', 'core.api'))
        .writeAsString('');
    await _policy(root, """  packages:
    - {project: app, root: selected/, owner: app, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: target/}], entrypoint: lib/core.api}}}}
    - {project: app, root: target/, owner: core}
""");
    final policy = File(p.join(root.path, 'architecture.yaml'));
    final original = await policy.readAsString();
    final target = p.join(root.path, 'target', 'pubspec.yaml');
    for (final stage in ['needed', 'placement', 'name', 'source', 'absent']) {
      await policy.writeAsString(
        stage == 'placement'
            ? original.replaceFirst(
                '  packages:',
                '  declarations: {package:core: []}\n  packages:',
              )
            : stage == 'name'
            ? original.replaceFirst(
                'dependencies: {constraints:',
                'dependencies: {deny: [core], constraints:',
              )
            : original,
      );
      await File(p.join(root.path, 'selected', 'pubspec.yaml')).writeAsString(
        stage == 'absent'
            ? 'dependencies: {}\n'
            : stage == 'source'
            ? 'dependencies: {core: any}\n'
            : 'dependencies: {core: {path: ../target}}\n',
      );
      final events = <String>[];
      final report = await _FileTrace({target}, events, refused: target).run(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
      );
      final dependent = jsonObjects(report.payload['unknowns']).where(
        (row) =>
            row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED' &&
            row['path'] == 'selected/pubspec.yaml',
      );
      if (stage == 'needed') {
        expect(report.status, 'incomplete');
        expect(
          dependent.single['rule_pointer'],
          '/external_dependencies/packages/0/dependencies/constraints/core',
        );
        expect(
          dependent.single['message'],
          allOf(
            contains('readInput'),
            contains('target/pubspec.yaml'),
            contains('Input read failed.'),
          ),
        );
        expect(dependent.single['source_range'], isNull);
        expect(dependent.single['project_id'], 'app');
        expect(dependent.single['recovery_hints'], [
          'Check access to ${Directory(root.path).uri}selected/../target/pubspec.yaml and rerun check against stable inputs.',
        ]);
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['projects'])
              .single['status'],
          'partial',
        );
        expect(report.payload['violations'], isEmpty);
      } else if (stage == 'absent') {
        expect(report.status, 'ok');
        expect(report.payload['unknowns'], isEmpty);
        expect(report.payload['violations'], isEmpty);
      } else {
        expect(dependent, isEmpty, reason: stage);
        expect(
          jsonObjects(report.payload['violations']).single['code'],
          switch (stage) {
            'placement' => 'PACKAGE_DEPENDENCY_WRONG_ROOT',
            'name' => 'PACKAGE_DEPENDENCY_NOT_ALLOWED',
            _ => 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
          },
        );
      }
      if (stage == 'source' || stage == 'absent') {
        expect(
          events.where(
            (event) => event.startsWith('sync:') || event.startsWith('async:'),
          ),
          isEmpty,
        );
      }
    }
    final uncertain = p.join(root.path, 'uncertain');
    await Directory(uncertain).create();
    final candidatePolicy = original
        .replaceFirst(
          'roots: [{project: app, root: target/}]',
          'roots: [{project: app, root: target/}, {project: app, root: uncertain/}]',
        )
        .replaceFirst('scope: [lib/]', 'scope: [lib/, target/lib/]')
        .replaceFirst('allows: []', 'allows: [core]')
        .replaceFirst('owns: [lib/core/]', 'owns: [lib/core/, target/lib/]')
        .replaceFirst(
          'public: []\n\nexternal_dependencies:',
          'public: [target/lib/core.api]\n\nexternal_dependencies:',
        );
    await policy.writeAsString(
      '$candidatePolicy    - {project: app, root: uncertain/, owner: app}\n',
    );
    await File(p.join(root.path, 'selected', 'pubspec.yaml'))
        .writeAsString('dependencies: {core: {path: ../target}}\n');
    for (final name in ['wrong', 'core']) {
      await File(target).writeAsString('name: $name\n');
      final events = <String>[];
      final report =
          await _FileTrace(
            {target, uncertain},
            events,
            refusedType: uncertain,
          ).run(
            () =>
                Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                    .check(RepositorySelection(root.path)),
          );
      final findings = jsonObjects(report.payload['violations'])
          .where((row) => row['path'] == 'selected/pubspec.yaml');
      final unknowns = jsonObjects(report.payload['unknowns'])
          .where((row) => row['path'] == 'selected/pubspec.yaml');
      if (name == 'wrong') {
        expect(findings, hasLength(1));
        expect(
          findings.single['code'],
          'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
        );
        expect(
          findings.single['rule_pointer'],
          '/external_dependencies/packages/0/dependencies/constraints/core',
        );
        expect(unknowns, isEmpty);
      } else {
        expect(findings, isEmpty);
        expect(
          unknowns.single['rule_pointer'],
          '/external_dependencies/packages/0/dependencies/constraints/core/entrypoint',
        );
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['projects'])
              .single['status'],
          'partial',
        );
      }
      expect(
        events.any(
          (event) =>
              event.startsWith('sync:') &&
              p.normalize(event.replaceFirst('sync:', '')) == target,
        ),
        true,
      );
    }
  });
  test('target name reuse keeps decoded names independent of selected section faults', () async {
    final root = await _prepared(sources: false);
    await _manifest(
      root,
      'selected',
      'dependencies: {core: {path: ../target}}\n',
    );
    await _manifest(
      root,
      'target',
      'name: core\ndev_dependencies: [invalid]\n',
    );
    await Directory(p.join(root.path, 'target', 'lib')).create();
    await File(p.join(root.path, 'target', 'lib', 'core.api'))
        .writeAsString('');
    await _policy(root, """  packages:
    - {project: app, root: selected/, owner: app, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: target/}], entrypoint: lib/core.api}}}}
    - {project: app, root: target/, owner: core, dev_dependencies: {deny: [unused]}}
""");
    for (final (text, expected) in [
      (
        'name: core\ndev_dependencies: [invalid]\n',
        'LOCAL_TARGET_OUTSIDE_SCOPE',
      ),
      ('[core]\n', 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION'),
      ('name: core\nname: core\n', 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION'),
    ]) {
      await File(p.join(root.path, 'target', 'pubspec.yaml'))
          .writeAsString(text);
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      final constraints = jsonObjects(report.payload['violations']);
      expect(constraints, hasLength(1), reason: text);
      expect(constraints.single['code'], expected, reason: text);
      expect(
        jsonObjects(report.payload['unknowns']).single['path'],
        'target/pubspec.yaml',
      );
    }
  });
  test('demanded aliases associate all physical roles across requesting projects', () async {
    final root = await _prepared(sources: false);
    await _manifest(root, 'selected', '{}\n');
    await _manifest(root, 'physical', 'name: core\n');
    await Directory(p.join(root.path, 'physical', 'lib')).create();
    await File(p.join(root.path, 'physical', 'lib', 'core.api'))
        .writeAsString('');
    await Link(p.join(root.path, 'alias'))
        .create(p.join(root.path, 'physical'));
    for (final (source, aliasRole, expected) in [
      ('any', 'app', 'negative'),
      ('{path: ../alias}', 'app', 'incomplete'),
      ('{path: ../alias}', 'core', 'ok'),
    ]) {
      await File(p.join(root.path, 'selected', 'pubspec.yaml'))
          .writeAsString('dependencies: {core: $source}\n');
      await _policy(root, """  packages:
    - {project: app, root: selected/, owner: app, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: physical/}, {project: peer, root: alias/}], entrypoint: lib/core.api}}}}
    - {project: app, root: physical/, owner: core}
    - {project: peer, root: alias/, owner: $aliasRole}
""");
      final policy = File(p.join(root.path, 'architecture.yaml'));
      await policy.writeAsString(
        (await policy.readAsString())
            .replaceFirst(
              'scope:',
              '  - {id: peer, adapter: dart, package_roots: [./]}\nscope:',
            )
            .replaceFirst('scope: [lib/]', 'scope: [lib/, physical/lib/]')
            .replaceFirst('allows: []', 'allows: [core]')
            .replaceFirst(
              'owns: [lib/core/]',
              'owns: [lib/core/, physical/lib/]',
            )
            .replaceFirst(
              'public: []\n\nexternal_dependencies:',
              'public: [physical/lib/core.api]\n\nexternal_dependencies:',
            ),
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(
        report.status,
        expected,
        reason:
            '$source $aliasRole ${report.payload['unknowns']} ${report.payload['violations']}',
      );
      final unknowns = jsonObjects(report.payload['unknowns']);
      if (expected == 'incomplete') {
        expect(
          unknowns.single['rule_pointer'],
          '/external_dependencies/packages/0/dependencies/constraints/core/entrypoint',
        );
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['projects'])
              .singleWhere((row) => row['project_id'] == 'app')['status'],
          'partial',
        );
        expect(report.payload['violations'], isEmpty);
      } else {
        expect(unknowns, isEmpty);
      }
    }
  });
  test('raw demanded routes replay actual manifest and entry baselines including safe absence', () async {
    for (final mutation in ['content', 'appearance', 'alias']) {
      final root = await _prepared(sources: false);
      final rawRoot = Platform.isWindows
          ? 'alias/hop/../target'
          : 'alias/../target';
      await _manifest(
        root,
        'selected',
        'dependencies: {core: {path: $rawRoot}}\n',
      );
      await Directory(p.join(root.path, 'actual', 'hop'))
          .create(recursive: true);
      await Directory(p.join(root.path, 'actual', 'target', 'lib'))
          .create(recursive: true);
      await File(p.join(root.path, 'actual', 'target', 'pubspec.yaml'))
          .writeAsString('name: core\n');
      await Directory(p.join(root.path, 'other', 'hop'))
          .create(recursive: true);
      await Directory(p.join(root.path, 'other', 'target', 'lib'))
          .create(recursive: true);
      await File(p.join(root.path, 'other', 'target', 'pubspec.yaml'))
          .writeAsString('name: core\n');
      await File(p.join(root.path, 'other', 'target', 'lib', 'a%#b.api'))
          .writeAsString('new');
      final link = Link(p.join(root.path, 'selected', 'alias'));
      await link.create(
        p.join(root.path, 'actual', Platform.isWindows ? '' : 'hop'),
      );
      final entry = File(
        p.join(root.path, 'actual', 'target', 'lib', 'a%#b.api'),
      );
      if (mutation != 'appearance') await entry.writeAsString('old');
      await _policy(root, """  packages:
    - {project: app, root: selected/, owner: app, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: actual/target/}], entrypoint: lib/a%#b.api}}}}
    - {project: app, root: actual/target/, owner: core}
""");
      var changed = false;
      final report = await Inspection(
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              if (!changed) {
                changed = true;
                if (mutation == 'alias') {
                  await link.delete();
                  await link.create(
                    p.join(root.path, 'other', Platform.isWindows ? '' : 'hop'),
                  );
                } else {
                  await entry.writeAsString('new');
                }
              }
              return Process.start(
                executable,
                arguments,
                workingDirectory: workingDirectory,
                environment: environment,
              );
            },
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(changed, true);
      expect(report.status, 'incomplete', reason: mutation);
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(
        jsonObjects(identity['changed_inputs']).map((row) => row['path']),
        contains('actual/target/lib/a%#b.api'),
        reason: mutation,
      );
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['code'] == 'INPUT_CHANGED')
            .map((row) => row['path']),
        contains('actual/target/lib/a%#b.api'),
      );
      final retained = jsonObjects(report.payload['violations']);
      expect(
        retained,
        hasLength(mutation == 'alias' ? 0 : 1),
        reason: '$mutation ${report.payload['unknowns']}',
      );
      if (retained.isNotEmpty) {
        expect(
          retained.single['code'],
          mutation == 'appearance'
              ? 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION'
              : 'LOCAL_TARGET_OUTSIDE_SCOPE',
        );
      }
      expect(
        jsonObjects(identity['aliases']).any(
          (row) =>
              (row['observed_file_uri'] as String).contains(
                '/selected/$rawRoot/pubspec.yaml',
              ) &&
              (row['canonical_file_uri'] as String).endsWith(
                '/actual/target/pubspec.yaml',
              ),
        ),
        true,
      );
    }
  });
  test('raw routes outside the corpus retain and recheck their failed prefix', () async {
    for (final mutation in [
      'none',
      'directory',
      'appearance',
      // Only POSIX way/.. can change parents while the failed prefix stays put.
      if (!Platform.isWindows) 'old-hop',
      if (!Platform.isWindows) 'new-hop',
    ]) {
      final root = await _prepared(sources: false);
      final hidden = p.join(root.path, 'hidden');
      await Directory(p.join(hidden, 'way')).create(recursive: true);
      await Directory(p.join(hidden, 'blocked', 'inner'))
          .create(recursive: true);
      await Directory(p.join(hidden, 'clear', 'inner')).create(recursive: true);
      await Directory(p.join(hidden, 'clear', 'guard')).create();
      await _manifest(root, 'hidden/target', 'name: core\n');
      final prefix = mutation == 'old-hop'
          ? p.join(hidden, 'blocked', 'guard')
          : p.join(hidden, 'guard');
      if (mutation != 'appearance') {
        await File(prefix).writeAsString('not a directory');
      }
      final way = p.join(hidden, 'way');
      if (mutation == 'old-hop') {
        await Directory(way).delete();
        await Link(way).create(p.join(hidden, 'blocked', 'inner'));
      }
      final raw = Platform.isWindows
          ? '../hidden/guard/target'
          : mutation == 'old-hop' || mutation == 'new-hop'
          ? '../hidden/way/../guard/../target'
          : '../hidden/guard/../target';
      await _manifest(
        root,
        'selected',
        'dependencies: {blocked: any, core: {path: $raw}}\n',
      );
      await _policy(root, """  packages:
    - {project: app, root: selected/, owner: app, dependencies: {deny: [blocked], constraints: {core: {source: path, roots: [{project: app, root: hidden/target/}], entrypoint: lib/core.api}}}}
    - {project: app, root: hidden/target/, owner: core}
""");
      final report = await runZoned(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeInputRecheck: () {
            if (mutation == 'none') return;
            if (mutation == 'old-hop' || mutation == 'new-hop') {
              if (mutation == 'old-hop') {
                Link(way).deleteSync();
              } else {
                Directory(way).deleteSync();
              }
              Link(way).createSync(p.join(hidden, 'clear', 'inner'));
            } else {
              if (mutation == 'directory') File(prefix).deleteSync();
              Directory(prefix).createSync();
            }
          },
        },
      );
      expect(
        report.status,
        mutation == 'none' ? 'negative' : 'incomplete',
        reason: mutation,
      );
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true, reason: mutation);
      final prefixPath = mutation == 'old-hop'
          ? 'hidden/blocked/guard'
          : 'hidden/guard';
      final inputs = jsonObjects(identity['inputs']);
      expect(
        inputs,
        contains(
          allOf(
            containsPair('location', {
              'kind': 'repository',
              'path': prefixPath,
            }),
            containsPair(
              'presence',
              mutation == 'appearance' ? 'absent' : 'present',
            ),
          ),
        ),
        reason: mutation,
      );
      expect(
        inputs.any((row) => jsonObject(row['location'])['path'] == raw),
        false,
      );
      expect(
        jsonObjects(identity['aliases']).any(
          (row) =>
              (row['observed_file_uri'] as String).contains('/selected/$raw'),
        ),
        false,
      );
      if (mutation == 'none') {
        expect(identity['changed_inputs'], isEmpty);
        expect(report.payload['unknowns'], isEmpty);
      } else {
        expect(
          jsonObjects(identity['changed_inputs']),
          contains(equals({'kind': 'repository', 'path': prefixPath})),
          reason: mutation,
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .where((row) => row['code'] == 'INPUT_CHANGED')
              .map((row) => row['path']),
          contains(prefixPath),
          reason: mutation,
        );
      }
      // The independently completed section denial survives input mutation.
      expect(
        jsonObjects(report.payload['violations']).map((row) => row['code']),
        contains('PACKAGE_DEPENDENCY_NOT_ALLOWED'),
        reason: mutation,
      );
      if (mutation == 'new-hop' || mutation == 'old-hop') {
        expect(await File(prefix).readAsString(), 'not a directory');
      }
    }
  });
  test(
    'file-only MAIN aliases preserve the base of relative path declarations',
    () async {
      final root = await _prepared(sources: false);
      await Directory(p.join(root.path, 'shared')).create();
      await _manifest(
        root,
        'shared/metadata',
        'name: consumer\ndependencies: {core: {path: ../target}}\n',
      );
      await Directory(p.join(root.path, 'logical', 'src'))
          .create(recursive: true);
      await Link(p.join(root.path, 'logical', 'src', 'pubspec.yaml'))
          .create(p.join(root.path, 'shared', 'metadata', 'pubspec.yaml'));
      await _manifest(root, 'logical/target', 'name: core\n');
      await _manifest(root, 'shared/target', 'name: decoy\n');
      await Directory(p.join(root.path, 'logical', 'target', 'lib')).create();
      await File(p.join(root.path, 'logical', 'target', 'lib', 'core.api'))
          .writeAsString('entry');
      await _policy(root, """  packages:
    - {project: app, root: logical/src/, owner: app, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: logical/target/}], entrypoint: lib/core.api}}}}
    - {project: app, root: logical/target/, owner: core}
""");
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(report.payload['unknowns'], isEmpty);
      expect(
        jsonObjects(report.payload['violations']).single['code'],
        'LOCAL_TARGET_OUTSIDE_SCOPE',
      );
      expect(
        jsonObjects(report.payload['violations']).single['path'],
        'logical/src/pubspec.yaml',
      );
      final identity = jsonObject(report.payload['input_identity']);
      final paths = jsonObjects(identity['inputs'])
          .map((row) => jsonObject(row['location'])['path']);
      expect(paths, contains('logical/target/pubspec.yaml'));
      expect(paths, isNot(contains('shared/target/pubspec.yaml')));
      expect(
        jsonObjects(identity['aliases']).any(
          (row) =>
              (row['observed_file_uri'] as String).endsWith(
                '/logical/src/pubspec.yaml',
              ) &&
              (row['canonical_file_uri'] as String).endsWith(
                '/shared/metadata/pubspec.yaml',
              ),
        ),
        true,
      );
    },
  );
  test(
    'special demanded targets refuse content and replay original native kind',
    () async {
      for (final (kind, stage, mutation) in [
        ('pipe', 'root', 'none'),
        ('pipe', 'intermediate', 'none'),
        ('pipe', 'name', 'none'),
        ('socket', 'name', 'none'),
        ('pipe', 'entrypoint', 'none'),
        ('pipe', 'entrypoint', 'inaccessible'),
        ('pipe', 'entrypoint', 'regular'),
        ('pipe', 'entrypoint', 'absent'),
        ('pipe', 'entrypoint', 'alias'),
      ]) {
        final root = await _prepared(sources: false);
        await _manifest(
          root,
          'selected',
          'dependencies: {core: {path: ${stage == 'intermediate' ? '../pipe/../target' : '../target'}}}\n',
        );
        final target = p.join(root.path, 'target');
        if (stage != 'root') {
          await Directory(p.join(target, 'lib')).create(recursive: true);
          if (stage != 'name') {
            await File(p.join(target, 'pubspec.yaml'))
                .writeAsString('name: core\n');
          }
          if (stage != 'entrypoint') {
            await File(p.join(target, 'lib', 'core.api'))
                .writeAsString('entry');
          }
        }
        final special = stage == 'intermediate'
            ? p.join(root.path, 'pipe')
            : stage == 'root'
            ? target
            : stage == 'name'
            ? p.join(target, 'pubspec.yaml')
            : p.join(target, 'lib', 'core.api');
        final short = await Directory.systemTemp.createTemp('aw-');
        addTearDown(() => short.delete(recursive: true));
        ServerSocket? socket;
        if (kind == 'socket') {
          final socketPath = p.join(short.path, 'socket');
          socket = await ServerSocket.bind(
            InternetAddress(socketPath, type: InternetAddressType.unix),
            0,
          );
          await Link(special).create(socketPath);
        } else if (mutation == 'alias') {
          for (final name in ['old', 'new']) {
            final made = await Process.run('mkfifo', [
              p.join(short.path, name),
            ]);
            expect(made.exitCode, 0);
          }
          await Link(special).create(p.join(short.path, 'old'));
        } else {
          final made = await Process.run('mkfifo', [special]);
          expect(made.exitCode, 0);
        }
        await _policy(root, """  packages:
    - {project: app, root: selected/, owner: app, dependencies: {constraints: {core: {source: path, roots: [{project: app, root: target/}], entrypoint: lib/core.api}}}}
    - {project: app, root: target/, owner: core}
""");
        final events = <String>[];
        var changed = false;
        final report =
            await _FileTrace(
              {special},
              events,
              refusedType: mutation == 'inaccessible' ? special : null,
            ).run(
              () => Inspection(
                startProcess:
                    (
                      executable,
                      arguments, {
                      required workingDirectory,
                      required environment,
                    }) async {
                      if (!changed &&
                          ['regular', 'absent', 'alias'].contains(mutation)) {
                        changed = true;
                        if (mutation == 'alias') {
                          await Link(special).delete();
                          await Link(special).create(p.join(short.path, 'new'));
                        } else {
                          await Zone.root.run(() => File(special).delete());
                          if (mutation == 'regular') {
                            await Zone.root.run(
                              () => File(special).writeAsString('replacement'),
                            );
                          }
                        }
                      }
                      return Process.start(
                        executable,
                        arguments,
                        workingDirectory: workingDirectory,
                        environment: environment,
                      );
                    },
                bindings: InspectionBindings([dartAdapterBinding]),
              ).check(RepositorySelection(root.path)),
            );
        await socket?.close();
        expect(
          events.where(
            (event) => event.startsWith('sync:') || event.startsWith('async:'),
          ),
          isEmpty,
          reason: '$kind $stage $mutation',
        );
        expect(
          report.status,
          mutation == 'none' ? 'negative' : 'incomplete',
          reason: '$kind $stage $mutation ${report.payload['unknowns']}',
        );
        final identity = jsonObject(report.payload['input_identity']);
        expect(identity['rechecked'], true);
        if (mutation == 'none') {
          expect(report.payload['unknowns'], isEmpty);
          final row = jsonObjects(report.payload['violations']).single;
          expect(row['code'], 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION');
          expect(
            row['rule_pointer'],
            '/external_dependencies/packages/0/dependencies/constraints/core${stage == 'name'
                ? ''
                : stage == 'root' || stage == 'intermediate'
                ? '/roots'
                : '/entrypoint'}',
          );
        } else if (mutation == 'inaccessible') {
          expect(
            jsonObjects(report.payload['unknowns']).single['code'],
            'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
          );
          expect(report.payload['violations'], isEmpty);
          expect(identity['changed_inputs'], isEmpty);
        } else {
          expect(
            jsonObjects(report.payload['unknowns'])
                .where((row) => row['code'] == 'INPUT_CHANGED'),
            isNotEmpty,
            reason:
                '$kind $stage $mutation ${report.payload['unknowns']} ${report.payload['tool_errors']}',
          );
          expect(
            jsonObjects(identity['changed_inputs']),
            contains(
              equals(
                mutation == 'alias'
                    ? {
                        'kind': 'external',
                        'canonical_file_uri': File(
                          p.join(short.resolveSymbolicLinksSync(), 'old'),
                        ).uri.toString(),
                      }
                    : {'kind': 'repository', 'path': 'target/lib/core.api'},
              ),
            ),
            reason: mutation,
          );
        }
        if (mutation == 'alias') {
          expect(
            jsonObjects(identity['aliases']).any(
              (row) =>
                  (row['observed_file_uri'] as String).contains(
                    '/selected/../target/lib/core.api',
                  ) &&
                  row['canonical_file_uri'] ==
                      File(p.join(short.resolveSymbolicLinksSync(), 'old')).uri
                          .toString(),
            ),
            true,
          );
        }
        expect(
          jsonObjects(identity['inputs']).where(
            (row) =>
                jsonObject(row['location'])['path'] ==
                p
                    .relative(special, from: root.path)
                    .split(p.separator)
                    .join('/'),
          ),
          isEmpty,
        );
      }
    },
    skip: Platform.isWindows
        ? 'POSIX FIFO and Unix-domain socket fixture.'
        : false,
  );
  test('central placement inspects every registered raw root independently of required presence and use owners', () async {
    final root = await _prepared(sources: false);
    for (final name in ['infra', 'app_manifest', 'utility', 'unregistered']) {
      await _manifest(
        root,
        name,
        'dependencies: {http: any}\ndev_dependencies: {closed: any}\ndependency_overrides: {http: null}\n',
      );
      await File(p.join(root.path, name, 'pubspec_overrides.yaml'))
          .writeAsString('dependency_overrides: {http: any}\n');
    }
    await _policy(root, '''  owners: {package:http: core}
  declarations:
    package:http: [{project: app, root: infra/./}, {project: app, root: infra/}]
    package:closed: []
  packages:
    - {project: app, root: infra/, owner: app, dependencies: {required: [http, needed]}}
    - {project: app, root: app_manifest/, dependencies: {deny: [http]}}
    - {project: app, root: utility/}
''');
    final events = <String>[];
    final watched = {
      for (final name in ['infra', 'app_manifest', 'utility', 'unregistered'])
        for (final file in ['pubspec.yaml', 'pubspec_overrides.yaml'])
          p.join(root.path, name, file),
    };
    final report = await _FileTrace(watched, events).run(
      () =>
          Inspection(bindings: InspectionBindings([dartAdapterBinding]))
              .check(RepositorySelection(root.path)),
    );
    expect(report.status, 'negative');
    final rows = jsonObjects(report.payload['violations']);
    expect(rows, hasLength(10));
    expect(jsonObjects(report.payload['unknowns']), isEmpty);
    for (final name in ['app_manifest', 'utility']) {
      final foreign = rows
          .where(
            (row) =>
                row['code'] == 'PACKAGE_DEPENDENCY_WRONG_ROOT' &&
                row['rule_pointer'] ==
                    '/external_dependencies/declarations/package:http' &&
                (row['path'] as String).startsWith('$name/'),
          )
          .toList();
      expect(foreign, hasLength(3));
      expect(
        foreign.map((row) => row['path']),
        unorderedEquals([
          '$name/pubspec.yaml',
          '$name/pubspec.yaml',
          '$name/pubspec_overrides.yaml',
        ]),
      );
      expect(
        foreign.every(
          (row) =>
              row['project_id'] == 'app' &&
              row['rule_pointer'] ==
                  '/external_dependencies/declarations/package:http',
        ),
        true,
      );
    }
    expect(
      rows.where(
        (row) =>
            row['rule_pointer'] ==
            '/external_dependencies/declarations/package:closed',
      ),
      hasLength(3),
    );
    expect(
      rows.singleWhere(
        (row) => row['code'] == 'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
      )['rule_pointer'],
      '/external_dependencies/packages/0/dependencies/required/1',
    );
    for (final path in watched) {
      expect(
        events.where((event) => event == 'sync:$path'),
        hasLength(p.basename(p.dirname(path)) == 'unregistered' ? 0 : 1),
        reason: path,
      );
    }
    await File(p.join(root.path, 'infra', 'pubspec.yaml'))
        .writeAsString('{}\n');
    final missing = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(
      jsonObjects(missing.payload['violations'])
          .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_REQUIRED_MISSING'),
      hasLength(2),
    );
    expect(
      jsonObjects(missing.payload['violations'])
          .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_WRONG_ROOT'),
      hasLength(8),
    );
  });
  test('physical manifest role table preserves independent findings before coverage', () async {
    final root = await _prepared(sources: false);
    await _manifest(root, 'physical', 'dependencies: {blocked: any}\n');
    await Directory(p.join(root.path, 'logical')).create();
    await Link(p.join(root.path, 'logical', 'pubspec.yaml'))
        .create(p.join(root.path, 'physical', 'pubspec.yaml'));
    for (final lexical in ['owned', 'excluded', 'outside_scope', 'unowned']) {
      for (final canonical in [
        'app',
        'core',
        'excluded',
        'outside_scope',
        'unowned',
      ]) {
        final admitted = lexical == 'owned'
            ? canonical == 'app'
            : canonical != 'core';
        final scope = <String>[
          if (lexical != 'outside_scope') 'logical/',
          if (canonical != 'outside_scope') 'physical/',
        ];
        final exclude = <String>[
          if (lexical == 'excluded') 'logical/',
          if (canonical == 'excluded') 'physical/',
        ];
        final ownsApp = <String>[
          if (lexical == 'owned') 'logical/',
          if (canonical == 'app' || canonical == 'excluded') 'physical/',
        ];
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
            'scope': scope,
            'exclude': exclude,
            'nodes': [
              {
                'id': 'app',
                'responsibility': 'App',
                'owns': ownsApp,
                'public': <Object?>[],
                'allows': <Object?>[],
              },
              {
                'id': 'core',
                'responsibility': 'Core',
                'owns': canonical == 'core' ? ['physical/'] : <String>[],
                'public': <Object?>[],
                'allows': <Object?>[],
              },
            ],
            'external_dependencies': {
              'packages': [
                {
                  'project': 'app',
                  'root': 'logical/',
                  if (lexical != 'owned') 'owner': 'app',
                  'dependencies': {
                    'required': ['needed'],
                    'deny': ['blocked'],
                  },
                },
              ],
            },
          }),
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        final reason =
            '$lexical → $canonical ${report.payload['unknowns']} ${report.payload['tool_errors']}';
        final roleUnknowns = jsonObjects(
          report.payload['unknowns'],
        ).where((row) => row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
        expect(
          report.status,
          admitted && jsonObjects(report.payload['unknowns']).isEmpty
              ? 'negative'
              : 'incomplete',
          reason: reason,
        );
        expect(
          jsonObjects(report.payload['violations']).map((row) => row['code']),
          unorderedEquals([
            'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
            'PACKAGE_DEPENDENCY_NOT_ALLOWED',
          ]),
          reason: reason,
        );
        expect(roleUnknowns, hasLength(admitted ? 0 : 1), reason: reason);
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['projects'])
              .single['status'],
          admitted ? 'complete' : 'partial',
          reason: reason,
        );
      }
    }
  });
  test('terminal admission isolates actual raw suppliers before owner and file coverage', () async {
    final root = await _terminalFixture();
    final auxiliary = File(p.join(root.path, 'auxiliary', 'pubspec.yaml'));
    final policy = File(p.join(root.path, 'architecture.yaml'));
    final original = jsonObject(jsonDecode(await policy.readAsString()));
    final modules = jsonObject(
      jsonObject(original['external_dependencies'])['modules'],
    );
    final client = jsonObject(modules['client']);
    final entry = jsonObject(
      jsonObject(client['entrypoints'])['package:collection'],
    );
    for (final (first, second, needsFile) in [
      ('old', 'new', true),
      ('new', 'old', true),
      ('old', 'new', false),
    ]) {
      entry['targets'] = {
        'allow': <String>[if (needsFile) 'collection.dart'],
      };
      await policy.writeAsString(jsonEncode(original));
      String auxiliaryText(String name) =>
          'name: auxiliary\ndependencies: {$name: any}\n';
      await auxiliary.writeAsString(auxiliaryText(first));
      final events = <String>[];
      final nativePaths = <String>{
        auxiliary.path,
        p.join(root.path, 'shared', 'pubspec.yaml'),
        for (final project in ['a', 'b', 'c'])
          for (final binding in [
            'selected',
            'selected_alias',
            'stable',
            'alternate',
            if (project != 'c') 'auxiliary_alias',
          ])
            p.join(root.path, project, binding, 'pubspec.yaml'),
      };
      final report = await _FileTrace(nativePaths, events).run(
        () => runZoned(
          () => Inspection(
            startProcess:
                (
                  executable,
                  arguments, {
                  required workingDirectory,
                  required environment,
                }) {
                  events.add('sdk');
                  return Process.start(
                    executable,
                    arguments,
                    workingDirectory: workingDirectory,
                    environment: environment,
                    includeParentEnvironment: false,
                  );
                },
            bindings: InspectionBindings([dartAdapterBinding]),
          ).check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeProjectInspection: (String id) {
              events.add('project:$id');
              if (id == 'b') auxiliary.writeAsStringSync(auxiliaryText(second));
            },
            #archwayBeforeInputRecheck: () => events.add('recheck'),
          },
        ),
      );
      final reason = '$first->$second needed=$needsFile';
      expect(
        report.status,
        'incomplete',
        reason: '$reason ${jsonEncode(report.diagnostics)}',
      );
      expect(report.payload['policy_valid'], true);
      expect(report.payload['analysis_complete'], false);
      expect(report.payload['tool_errors'], isEmpty);
      expect(events.where((event) => event == 'sdk'), hasLength(1));
      expect(events.where((event) => event.startsWith('project:')), [
        'project:a',
        'project:b',
        'project:c',
      ]);
      final recheck = events.indexOf('recheck');
      for (final project in ['a', 'b', 'c']) {
        final start = events.indexOf('project:$project');
        final end = project == 'c'
            ? recheck
            : events.indexOf(project == 'a' ? 'project:b' : 'project:c');
        final reads = events
            .sublist(start, end)
            .where((event) => event.startsWith('sync:'));
        // Each logical source reads once through its expanded parent; MAIN
        // plus both actual demands independently read the shared target.
        expect(
          reads.where(
            (event) =>
                event ==
                'sync:${p.join(root.path, project, 'selected', 'pubspec.yaml')}',
          ),
          hasLength(2),
          reason: '$reason $project sources',
        );
        expect(
          reads.where(
            (event) =>
                event == 'sync:${p.join(root.path, 'shared', 'pubspec.yaml')}',
          ),
          hasLength(3),
          reason: '$reason $project target MAIN and demands',
        );
        if (project == 'c') {
          expect(
            reads.any((event) => event.contains('/auxiliary_alias/')),
            false,
          );
          expect(
            reads.any((event) => event == 'sync:${auxiliary.path}'),
            false,
          );
        }
      }
      final violations = jsonObjects(report.payload['violations']);
      expect(violations.map((row) => row['project_id']), everyElement('c'));
      expect(
        violations.where((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED'),
        hasLength(1),
      );
      final declarations = violations
          .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED')
          .toList();
      expect(declarations.map((row) => row['path']), [
        'c/selected/pubspec.yaml',
        'c/selected_alias/pubspec.yaml',
      ]);
      expect(declarations.map((row) => row['rule_pointer']), [
        '/external_dependencies/packages/10/dependencies/deny/0',
        '/external_dependencies/packages/11/dependencies/deny/0',
      ]);
      expect(
        declarations.map((row) => row['source_range']),
        everyElement(isNull),
      );
      expect(violations, hasLength(needsFile ? 3 : 4));
      if (!needsFile) {
        final denied = violations.singleWhere(
          (row) => row['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
        );
        expect(denied['path'], 'c/lib/app/main.dart');
        expect(
          denied['rule_pointer'],
          '/external_dependencies/modules/client/entrypoints/package:collection/targets/allow',
        );
      }
      final unknowns = jsonObjects(report.payload['unknowns']);
      expect(
        unknowns.where(
          (row) => row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
        ),
        isEmpty,
        reason: reason,
      );
      final fileUnknowns = unknowns.where(
        (row) => row['code'] == 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
      );
      expect(fileUnknowns, hasLength(needsFile ? 1 : 0), reason: reason);
      if (needsFile) {
        expect(fileUnknowns.single['project_id'], 'c');
        expect(fileUnknowns.single['path'], 'c/lib/app/main.dart');
        expect(fileUnknowns.single['rule_pointer'], isNull);
      }
      final coverage = jsonObject(report.payload['coverage']);
      final projects = jsonObjects(coverage['projects']);
      expect(projects.map((row) => row['project_id']), ['a', 'b', 'c']);
      // Raw discovery conflicts conservatively affect all Dart file assignments.
      // c's PROJECT status distinguishes genuine needed-file uncertainty.
      expect(projects.map((row) => row['status']), [
        'partial',
        'partial',
        needsFile ? 'partial' : 'complete',
      ]);
      for (final project in projects) {
        expect(project['files'], 2);
        expect(project['analyzed_files'], 2);
        final context = jsonObjects(project['contexts']).single;
        expect(
          jsonObject(context['descriptor'])['root'],
          project['project_id'],
        );
      }
      final files = jsonObjects(coverage['files']);
      expect(files, hasLength(6));
      for (final file in files) {
        expect(file['assignment'], 'failed');
        expect(file['analysis'], 'partial');
        expect(file['unresolved_project_ids'], ['a', 'b']);
        expect(
          jsonObjects(file['candidates']).single['project_id'],
          (file['path'] as String).split('/').first,
        );
      }
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(edges, hasLength(2));
      expect(edges.map((edge) => edge['project_id']), everyElement('c'));
      final external = edges.singleWhere(
        (edge) => jsonObject(edge['resolution'])['kind'] == 'external',
      );
      const externalRange = {
        'path': 'c/lib/app/main.dart',
        'start': {'line': 1, 'column': 1},
        'end': {'line': 1, 'column': 37},
      };
      expect(external['source'], 'c/lib/app/main.dart');
      expect(external['source_range'], externalRange);
      if (needsFile) {
        expect(fileUnknowns.single['source_range'], externalRange);
      } else {
        expect(
          violations.singleWhere(
            (row) => row['code'] == 'EXTERNAL_DEPENDENCY_NOT_ALLOWED',
          )['source_range'],
          externalRange,
        );
      }
      expect(external['specifier'], 'package:collection/e\u0301.dart');
      expect(external['resolution'], {
        'kind': 'external',
        'identity': 'package:collection/e%CC%81.dart',
      });
      expect(report.payload['observed'], {
        'files': 6,
        'analyzed_files': 6,
        'edges': 2,
      });
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(identity['atomic_snapshot'], false);
      final inputs = jsonObjects(identity['inputs']);
      final aux = inputs.singleWhere(
        (input) =>
            jsonObject(input['location'])['path'] == 'auxiliary/pubspec.yaml',
      );
      expect(
        aux['hash'],
        'sha256:${sha256.convert(utf8.encode(auxiliaryText(first)))}',
      );
      expect(
        jsonObjects(identity['changed_inputs']).map((input) => input['path']),
        ['a/auxiliary_alias/pubspec.yaml', 'b/auxiliary_alias/pubspec.yaml'],
      );
      final aliases = jsonObjects(identity['aliases']);
      for (final project in ['a', 'b']) {
        expect(
          aliases.any(
            (alias) =>
                alias['observed_file_uri'] ==
                    File(
                      p.join(
                        root.path,
                        project,
                        'auxiliary_alias',
                        'pubspec.yaml',
                      ),
                    ).uri.toString() &&
                alias['canonical_file_uri'] == auxiliary.uri.toString(),
          ),
          true,
        );
      }
    }
  });
  test('eligible manifest aliases reconcile roles across projects even after YAML failure', () async {
    final root = await _prepared(sources: false);
    await _manifest(root, 'selected', 'dependencies: {blocked: any}\n');
    await Directory(p.join(root.path, 'alias')).create();
    await Link(p.join(root.path, 'alias', 'pubspec.yaml'))
        .create(p.join(root.path, 'selected', 'pubspec.yaml'));
    for (final role in ['app', 'core']) {
      await _policy(
        root,
        '''  declarations: {package:http: [{project: app, root: selected/}]}
  packages:
    - {project: app, root: selected/, owner: app, dependencies: {required: [needed], deny: [blocked]}}
    - {project: overlapping, root: alias/, owner: $role}
''',
        overlapping: true,
      );
      for (final malformed in [false, true]) {
        await File(p.join(root.path, 'selected', 'pubspec.yaml')).writeAsString(
          malformed ? 'dependencies: [\n' : 'dependencies: {blocked: any}\n',
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        final roleUnknowns = jsonObjects(report.payload['unknowns']).where(
          (row) => (row['message'] as String).startsWith('Manifest role'),
        );
        expect(
          roleUnknowns,
          hasLength(role == 'app' ? 0 : 1),
          reason: '$role $malformed',
        );
        if (role != 'app') {
          expect(roleUnknowns.single['project_id'], 'app');
          expect(roleUnknowns.single['path'], 'selected/pubspec.yaml');
          expect(
            roleUnknowns.single['rule_pointer'],
            '/external_dependencies/packages/0',
          );
        }
        expect(
          jsonObjects(report.payload['violations']),
          hasLength(malformed ? 0 : 2),
        );
        if (!malformed) {
          final coverage = jsonObjects(
            jsonObject(report.payload['coverage'])['projects'],
          );
          expect(
            coverage.singleWhere((row) => row['project_id'] == 'app')['status'],
            role == 'app' ? 'complete' : 'partial',
          );
          expect(
            coverage.singleWhere(
              (row) => row['project_id'] == 'overlapping',
            )['status'],
            'complete',
          );
        }
      }
    }
  });
  test('unproved physical identity blocks role assignment but preserves dependency bans', () async {
    final root = await _prepared(sources: false);
    final outside = await Directory.systemTemp.createTemp(
      'archway-role-outside-',
    );
    addTearDown(() => outside.delete(recursive: true));
    await File(p.join(outside.path, 'pubspec.yaml'))
        .writeAsString('dependencies: {blocked: any, foreign: any}\n');
    await Directory(p.join(root.path, 'logical')).create();
    final alias = Link(p.join(root.path, 'logical', 'pubspec.yaml'));
    for (final name in [
      'outside',
      if (!Platform.isWindows) r'literal\backslash',
      'e\u0301',
      if (!Platform.isWindows) 'wild*card',
      'percent%hash#',
    ]) {
      final String target;
      if (name == 'outside') {
        target = p.join(outside.path, 'pubspec.yaml');
      } else {
        await _manifest(
          root,
          name,
          'dependencies: {blocked: any, foreign: any}\n',
        );
        target = p.join(root.path, name, 'pubspec.yaml');
      }
      await alias.create(target);
      for (final active in [false, true]) {
        await _policy(root, '''  declarations: {package:foreign: []}
  packages:
    - {project: app, root: logical/, owner: app, dependencies: {deny: [blocked]${active ? ', required: [needed]' : ''}}}
''');
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        final unavailable = name != 'percent%hash#';
        expect(
          report.status,
          active && unavailable ? 'incomplete' : 'negative',
          reason: '$name $active',
        );
        expect(
          jsonObjects(report.payload['unknowns']),
          hasLength(active && unavailable ? 1 : 0),
          reason: '$name $active',
        );
        expect(
          jsonObjects(report.payload['violations']).map((row) => row['code']),
          unorderedEquals([
            'PACKAGE_DEPENDENCY_NOT_ALLOWED',
            'PACKAGE_DEPENDENCY_WRONG_ROOT',
            if (active) 'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
          ]),
        );
        expect(
          jsonObjects(jsonObject(report.payload['coverage'])['projects'])
              .single['status'],
          active && unavailable ? 'partial' : 'complete',
        );
      }
      await alias.delete();
    }
  });
  test('required presence uses complete native main names at the exact binding and section', () async {
    final root = await _prepared(sources: false);
    await _manifest(root, 'selected', '{}\n');
    await _manifest(root, 'other', 'dependencies: {http: any}\n');
    await File(p.join(root.path, 'selected', 'pubspec_overrides.yaml'))
        .writeAsString('dependency_overrides: {http: any}\n');
    await _policy(
      root,
      '  packages: [{project: app, root: selected/, owner: app, dependencies: {required: [http, http]}, dev_dependencies: {required: [lint]}, dependency_overrides: {deny: [blocked]}}, {project: app, root: other/, dependencies: {deny: [blocked]}}]\n',
    );
    for (final (text, missing, unknowns) in <(String?, List<String>, int)>[
      ('{}\n', ['http', 'lint'], 0),
      ('dependencies: null\ndev_dependencies: {}\n', ['http', 'lint'], 0),
      ('dependencies: {http: any}\ndev_dependencies: {lint: any}\n', [], 0),
      (
        'dependencies: {lint: any}\ndev_dependencies: {http: any}\ndependency_overrides: {http: any}\n',
        ['http', 'lint'],
        0,
      ),
      (
        'dependencies: {7: any, bad-name: any}\ndev_dependencies: {lint: any}\n',
        ['http'],
        2,
      ),
      (
        'dependencies: {7: any, http: any}\ndev_dependencies: {lint: any}\n',
        [],
        1,
      ),
      ('dependencies: [bad]\ndev_dependencies: {lint: any}\n', [], 1),
      ('dependencies: {http: any}\ndev_dependencies: [bad]\n', [], 1),
      ('[bad]\n', [], 3),
      ('dependencies: [\n', [], 3),
      ('dependencies: {}\ndependencies: {}\n', [], 3),
      (null, [], 3),
    ]) {
      final manifest = File(p.join(root.path, 'selected', 'pubspec.yaml'));
      if (text == null) {
        await manifest.delete();
      } else {
        await manifest.writeAsString(text);
      }
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(
        report.status,
        unknowns > 0
            ? 'incomplete'
            : missing.isEmpty
            ? 'ok'
            : 'negative',
        reason: '$text',
      );
      final rows = jsonObjects(report.payload['violations']);
      expect(rows, hasLength(missing.length), reason: '$text');
      for (final name in missing) {
        final row = rows.singleWhere(
          (row) => (row['message'] as String).contains('Dependency $name '),
        );
        final section = name == 'http' ? 'dependencies' : 'dev_dependencies';
        expect(row['code'], 'PACKAGE_DEPENDENCY_REQUIRED_MISSING');
        expect(
          row['rule_pointer'],
          '/external_dependencies/packages/0/$section/required/0',
        );
        expect(row['project_id'], 'app');
        expect(row['path'], 'selected/pubspec.yaml');
        expect(row['source_range'], isNull);
      }
      expect(jsonObjects(report.payload['unknowns']), hasLength(unknowns));
      expect(report.payload['observed'], {
        'files': 0,
        'analyzed_files': 0,
        'edges': 0,
      });
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    }
  });
  test('dev-only and independent sections use raw names and their own rules', () async {
    final root = await _prepared(sources: false);
    await _manifest(
      root,
      'selected',
      """dependencies: {shared: {sdk: flutter}, runtime_only: {workspace: true}}
dev_dependencies: {shared: {path: ../unused}, lint: any}
dependency_overrides: {shared: null, override_only: any, mapped: {path: ../unused}, numeric: 7, sequence: [any], boolean: true}
""",
    );
    await File(
      p.join(root.path, 'selected', 'pubspec_overrides.yaml'),
    ).writeAsString(
      'dependency_overrides: {shared: {path: ../unused}, override_only: any}\n',
    );
    for (final (rules, expected) in <(String, List<(String, String)>)>[
      (
        'dependency_overrides: {allow: [], deny: [shared, shared]}',
        [
          ('shared', 'dependency_overrides/deny/0'),
          ('override_only', 'dependency_overrides/allow'),
          ('mapped', 'dependency_overrides/allow'),
          ('numeric', 'dependency_overrides/allow'),
          ('sequence', 'dependency_overrides/allow'),
          ('boolean', 'dependency_overrides/allow'),
        ],
      ),
      (
        'dev_dependencies: {deny: [shared, shared]}',
        [('shared', 'dev_dependencies/deny/0')],
      ),
      (
        'dev_dependencies: {allow: []}',
        [
          ('shared', 'dev_dependencies/allow'),
          ('lint', 'dev_dependencies/allow'),
        ],
      ),
      (
        'dependencies: {allow: [shared]}, dev_dependencies: {allow: [lint], deny: [shared]}',
        [
          ('runtime_only', 'dependencies/allow'),
          ('shared', 'dev_dependencies/deny/0'),
        ],
      ),
    ]) {
      await _policy(
        root,
        '  owners: {package:shared: app}\n  modules: {app: {allow: [package:shared, package:lint]}}\n  packages: [{project: app, root: selected/, $rules}]\n',
      );
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      final rows = jsonObjects(report.payload['violations']);
      final occurrences = [
        for (final (name, pointer) in expected)
          (name, pointer, 'selected/pubspec.yaml'),
        if (rules.startsWith('dependency_overrides:')) ...[
          (
            'shared',
            'dependency_overrides/deny/0',
            'selected/pubspec_overrides.yaml',
          ),
          (
            'override_only',
            'dependency_overrides/allow',
            'selected/pubspec_overrides.yaml',
          ),
        ],
      ];
      expect(rows, hasLength(occurrences.length));
      for (final (name, pointer, path) in occurrences) {
        final row = rows.singleWhere(
          (row) =>
              (row['message'] as String).startsWith('Dependency $name in ') &&
              row['path'] == path,
        );
        expect(row['code'], 'PACKAGE_DEPENDENCY_NOT_ALLOWED');
        expect(
          row['rule_pointer'],
          '/external_dependencies/packages/0/$pointer',
        );
        expect(row['message'], contains(pointer.split('/').first));
        expect(row['path'], path);
        expect(row['project_id'], 'app');
      }
      expect(report.payload['unknowns'], isEmpty);
      expect(report.payload['observed'], {
        'files': 0,
        'analyzed_files': 0,
        'edges': 0,
      });
    }
  });

  test(
    'section faults and invalid entries retain independently completed names',
    () async {
      final root = await _prepared(sources: false);
      await _manifest(root, 'selected', '{}\n');
      await _policy(
        root,
        '  packages: [{project: app, root: selected/, dependencies: {allow: []}, dev_dependencies: {deny: [lint]}, dependency_overrides: {deny: [replacement]}}]\n',
      );
      for (final (text, names, pointers)
          in <(String, List<String>, List<String>)>[
            (
              'dependencies: [bad]\ndev_dependencies: {lint: any}\n',
              ['lint'],
              ['dependencies'],
            ),
            (
              'dependencies: {runtime: any}\ndev_dependencies: [bad]\n',
              ['runtime'],
              ['dev_dependencies'],
            ),
            (
              'dependencies: {runtime: any, bad-name: any, 7: any}\ndev_dependencies: {lint: any}\n',
              ['runtime', 'lint'],
              ['dependencies', 'dependencies'],
            ),
            (
              'dependencies: {runtime: any}\ndev_dependencies: {lint: any, bad-name: any, 9: any}\n',
              ['runtime', 'lint'],
              ['dev_dependencies', 'dev_dependencies'],
            ),
          ]) {
        await File(
          p.join(root.path, 'selected', 'pubspec.yaml'),
        ).writeAsString('${text}dependency_overrides: {replacement: null}\n');
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        expect(report.status, 'incomplete');
        expect(report.payload['analysis_complete'], false);
        final rows = jsonObjects(report.payload['violations']);
        expect(rows, hasLength(names.length + 1));
        for (final name in [...names, 'replacement']) {
          final row = rows.singleWhere(
            (row) =>
                (row['message'] as String).startsWith('Dependency $name in '),
          );
          expect(row['code'], 'PACKAGE_DEPENDENCY_NOT_ALLOWED');
          expect(
            row['rule_pointer'],
            '/external_dependencies/packages/0/${name == 'replacement'
                ? 'dependency_overrides/deny/0'
                : name == 'lint'
                ? 'dev_dependencies/deny/0'
                : 'dependencies/allow'}',
          );
        }
        final issues = jsonObjects(report.payload['unknowns']);
        expect(
          issues.map((row) => row['rule_pointer']),
          unorderedEquals(
            pointers.map(
              (section) => '/external_dependencies/packages/0/$section',
            ),
          ),
        );
        for (final issue in issues) {
          expect(issue['code'], 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
          expect(issue['message'], contains(issue['rule_pointer']));
          expect(issue['path'], 'selected/pubspec.yaml');
          expect(issue['project_id'], 'app');
          expect(
            issue['source_range'],
            pointers.length == 1
                ? {
                    'path': 'selected/pubspec.yaml',
                    'start': {
                      'line': pointers.single == 'dependencies' ? 1 : 2,
                      'column': pointers.single == 'dependencies' ? 15 : 19,
                    },
                    'end': {
                      'line': pointers.single == 'dependencies' ? 1 : 2,
                      'column': pointers.single == 'dependencies' ? 20 : 24,
                    },
                  }
                : null,
          );
        }
        expect(report.payload['tool_errors'], isEmpty);
        expect(report.payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
      }
      // A selected dev section cannot activate or diagnose the other section.
      await _policy(
        root,
        '  packages: [{project: app, root: selected/, dependencies: {}, dev_dependencies: {deny: [lint]}}]\n',
      );
      await File(
        p.join(root.path, 'selected', 'pubspec.yaml'),
      ).writeAsString('dependencies: [bad]\ndev_dependencies: {lint: any}\n');
      final report = await Inspection(
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path));
      expect(report.status, 'negative');
      expect(
        jsonObjects(report.payload['violations']).single['rule_pointer'],
        '/external_dependencies/packages/0/dev_dependencies/deny/0',
      );
      expect(report.payload['unknowns'], isEmpty);
    },
  );

  test(
    'raw names ignore values and module grants with empty or unrelated sources',
    () async {
      for (final (sources, section) in [
        (false, 'dependencies'),
        (true, 'dependencies'),
        (false, 'dependency_overrides'),
        (true, 'dependency_overrides'),
      ]) {
        final root = await _prepared(sources: sources);
        await _manifest(root, 'nested', '''$section:
  unused_sdk: {sdk: flutter}
  unused_path: {path: ../elsewhere}
  unused_workspace: {workspace: true}
''');
        await _policy(
          root,
          '''  owners: {package:unused_sdk: app}
  modules: {app: {allow: [package:unused_sdk, package:unused_path, package:unused_workspace]}}
  packages:
    - {project: app, root: nested/, $section: {allow: [], deny: [unused_sdk, unused_sdk]}}
${sources ? '' : '    - {project: overlapping, root: nested/, $section: {allow: [unused_sdk]}}\n'}''',
          overlapping: !sources,
        );
        final report = await Inspection(
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path));
        final declarations = jsonObjects(report.payload['violations'])
            .where((item) => item['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED')
            .toList();
        expect(report.status, 'negative');
        expect(declarations, hasLength(sources ? 3 : 5));
        final app = declarations.where((item) => item['project_id'] == 'app');
        expect(
          app.map((item) => item['rule_pointer']),
          unorderedEquals([
            '/external_dependencies/packages/0/$section/deny/0',
            '/external_dependencies/packages/0/$section/allow',
            '/external_dependencies/packages/0/$section/allow',
          ]),
        );
        expect(
          declarations.every(
            (item) =>
                item['path'] == 'nested/pubspec.yaml' &&
                item['source_range'] == null,
          ),
          true,
        );
        expect(report.payload['observed'], {
          'files': sources ? 2 : 0,
          'analyzed_files': sources ? 2 : 0,
          'edges': sources ? 1 : 0,
        });
        expect(jsonObjects(report.payload['unknowns']), isEmpty);
        if (!sources) {
          final unusedSdk = app.singleWhere(
            (row) =>
                row['rule_pointer'] ==
                '/external_dependencies/packages/0/$section/deny/0',
          );
          expect(
            unusedSdk['message'],
            allOf(contains('unused_sdk'), contains(section)),
          );
          expect(
            jsonObjects(jsonObject(report.payload['facts'])['edges']),
            isEmpty,
          );
          expect(
            jsonObject(report.payload['input_identity'])['rechecked'],
            true,
          );
        }
      }
    },
  );

  test(
    'absent and null selected sections are empty after a real manifest read',
    () async {
      final root = await _prepared(sources: false);
      await _manifest(root, 'selected', '{}\n');
      await _policy(
        root,
        '  packages: [{project: app, root: selected/, dependencies: {allow: []}, dev_dependencies: {allow: []}}]\n',
      );
      final path = p.join(root.path, 'selected', 'pubspec.yaml');
      for (final text in [
        '{}\n',
        'dependencies: null\ndev_dependencies: null\n',
      ]) {
        await File(path).writeAsString(text);
        final events = <String>[];
        final report = await _FileTrace({path}, events).run(
          () =>
              Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                  .check(RepositorySelection(root.path)),
        );
        expect(report.status, 'ok');
        expect(report.payload['violations'], isEmpty);
        expect(report.payload['unknowns'], isEmpty);
        expect(report.payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
        expect(events, contains('sync:$path'));
        expect(events, contains('async:$path'));
      }
    },
  );

  test('whole document faults retain independent declarations and compiler findings', () async {
    for (final fileName in ['pubspec.yaml', 'pubspec_overrides.yaml']) {
      for (final fault in [
        'missing',
        'unreadable',
        'directory',
        'dangling',
        'nonmapping',
        'syntax',
        'duplicate',
        'section',
      ]) {
        final root = await _prepared();
        await _manifest(root, 'good', 'dependencies: {kept: any}\n');
        await _manifest(
          root,
          'broken',
          'dependencies: {base: any}\ndependency_overrides: {repeated: null}\n',
        );
        final companion = p.join(root.path, 'broken', 'pubspec_overrides.yaml');
        await File(companion).writeAsString(
          'dependencies: [ignored]\ndev_dependencies: [ignored]\ndependency_overrides: {repeated: {path: ../unused}}\n',
        );
        final broken = p.join(root.path, 'broken', fileName);
        await File(broken).delete();
        if (fault == 'directory') {
          await Directory(broken).create();
        } else if (fault == 'dangling') {
          await Link(broken).create('missing-target');
        } else if (fault != 'missing') {
          await File(broken).writeAsString(switch (fault) {
            'nonmapping' => '[forbidden]\n',
            'syntax' => 'dependency_overrides: {forbidden: any}\nbroken: [\n',
            'duplicate' => 'dependency_overrides: {forbidden: any}\ndependency_overrides: {}\n',
            'section' =>
              'dependencies: {base: any}\ndependency_overrides: [bad]\n',
            _ => 'dependency_overrides: {forbidden: any}\n',
          });
        }
        await _policy(root, '''  packages:
    - {project: app, root: broken/, dependencies: {allow: []}, dependency_overrides: {allow: []}}
    - {project: app, root: good/, dependencies: {deny: [kept]}}
''');
        final events = <String>[];
        final report =
            await _FileTrace(
              {broken, companion, p.join(root.path, 'broken', 'pubspec.yaml')},
              events,
              refused: fault == 'unreadable' ? broken : null,
            ).run(
              () =>
                  Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                      .check(RepositorySelection(root.path)),
            );
        final absentOptional =
            fileName == 'pubspec_overrides.yaml' && fault == 'missing';
        expect(
          report.status,
          absentOptional ? 'negative' : 'incomplete',
          reason: '$fileName $fault',
        );
        final issues = jsonObjects(report.payload['unknowns'])
            .where(
              (item) => item['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
            )
            .toList();
        expect(
          issues,
          hasLength(
            absentOptional
                ? 0
                : fileName == 'pubspec.yaml' && fault != 'section'
                ? 2
                : 1,
          ),
        );
        for (final issue in issues) {
          expect(issue['path'], 'broken/$fileName');
          expect(issue['project_id'], 'app');
          if (fault == 'syntax') {
            expect(issue['source_range'], {
              'path': 'broken/$fileName',
              'start': {'line': 3, 'column': 1},
              'end': {'line': 3, 'column': 1},
            });
            if (fileName == 'pubspec_overrides.yaml') {
              expect(issue['recovery_hints'], [
                'Repair YAML syntax in broken/pubspec_overrides.yaml and rerun check.',
              ]);
            }
          } else if (fault == 'section') {
            expect(issue['source_range'], {
              'path': 'broken/$fileName',
              'start': {'line': 2, 'column': 23},
              'end': {'line': 2, 'column': 28},
            });
          } else if (fault != 'duplicate') {
            expect(issue['source_range'], isNull);
          }
          expect(
            issue['recovery_hints'],
            isNotEmpty,
            reason: '$fileName $fault',
          );
          expect(issue['message'], isNot(contains('Native read refused.')));
          expect(
            issue['rule_pointer'],
            startsWith('/external_dependencies/packages/0/'),
          );
        }
        final declarations = jsonObjects(report.payload['violations'])
            .where((item) => item['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED')
            .toList();
        final paths = <String>[
          'good/pubspec.yaml',
          if (fileName == 'pubspec.yaml') 'broken/pubspec_overrides.yaml',
          if (fileName == 'pubspec_overrides.yaml') ...[
            'broken/pubspec.yaml',
            'broken/pubspec.yaml',
          ],
          if (fileName == 'pubspec.yaml' && fault == 'section')
            'broken/pubspec.yaml',
        ];
        expect(
          declarations.map((item) => item['path']),
          unorderedEquals(paths),
          reason: '$fileName $fault',
        );
        for (final row in declarations.where(
          (item) => item['path'] == 'broken/pubspec_overrides.yaml',
        )) {
          expect(row['message'], contains('repeated in dependency_overrides'));
          expect(
            row['rule_pointer'],
            '/external_dependencies/packages/0/dependency_overrides/allow',
          );
        }
        expect(
          jsonObjects(report.payload['violations'])
              .where((item) => item['code'] == 'DEPENDENCY_NOT_ALLOWED'),
          hasLength(1),
        );
        expect(
          jsonObjects(report.payload['tool_errors']),
          isEmpty,
          reason: '$fileName $fault',
        );
        expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
        if (absentOptional) {
          expect(
            jsonObjects(jsonObject(report.payload['input_identity'])['inputs']),
            contains(
              allOf(
                containsPair('location', {
                  'kind': 'repository',
                  'path': 'broken/pubspec_overrides.yaml',
                }),
                containsPair('presence', 'absent'),
                containsPair('hash', null),
              ),
            ),
          );
        }
      }
    }
  });

  test('SDK replay retains a prefix already acquired by declarations for every consumer', () async {
    const childKey = 'ARCHWAY_SDK_REPLAY_TEST_ROOT';
    final selectedSdk = Platform.environment[childKey];
    if (selectedSdk == null) {
      // Preparation owns this genuine SDK copy. Only the child inspection may
      // change its optional cache; installed and shared fixture SDKs stay intact.
      final temporary = await Directory.systemTemp.createTemp(
        'archway-sdk-replay-',
      );
      final sdk = Directory(
        p.join(await temporary.resolveSymbolicLinks(), 'sdk'),
      );
      addTearDown(() => temporary.delete(recursive: true));
      await copyTree(
        Directory(p.dirname(p.dirname(Platform.resolvedExecutable))),
        sdk,
      );
      final child = await runProcess(
        [
          Platform.resolvedExecutable,
          '--suppress-analytics',
          'test',
          'test/dart_declarations_test.dart',
          '--plain-name',
          'SDK replay retains a prefix already acquired by declarations for every consumer',
        ],
        timeout: const Duration(minutes: 2),
        workingDirectory: Directory.current.path,
        environment: {
          ...Platform.environment,
          childKey: sdk.path,
          'PATH':
              '${p.join(sdk.path, 'bin')}${Platform.isWindows ? ';' : ':'}${Platform.environment['PATH'] ?? ''}',
        },
      );
      expect(
        child.exitCode,
        0,
        reason: '${utf8.decode(child.stdout)}\n${utf8.decode(child.stderr)}',
      );
      return;
    }
    final prepared = await _prepared();
    final temporary = await Directory.systemTemp.createTemp(
      'archway-sdk-consumers-',
    );
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    final cache = Directory(p.join(selectedSdk, 'bin', 'cache'));
    expect(cache.existsSync(), false);
    for (final id in ['a', 'b', 'c']) {
      final project = Directory(p.join(root.path, id));
      await copyTree(prepared, project);
      await _manifest(
        project,
        'selected',
        jsonEncode({
          'dependencies': {
            'blocked': 'any',
            if (id != 'b') 'core': {'path': cache.path},
          },
        }),
      );
      await File(p.join(project.path, 'analysis_options.yaml'))
          .writeAsString('analyzer:\n  exclude: [selected/**]\n');
    }
    await File(p.join(root.path, 'architecture.yaml')).writeAsString(
      jsonEncode({
        'version': 4,
        'subsystems': <Object?>[],
        'projects': [
          for (final id in ['a', 'b', 'c'])
            {
              'id': id,
              'adapter': 'dart',
              'package_roots': ['$id/'],
            },
        ],
        'scope': [
          for (final id in ['a', 'b', 'c']) '$id/lib/',
        ],
        'exclude': <String>[],
        'nodes': [
          for (final name in ['app', 'core'])
            {
              'id': name,
              'responsibility': name,
              'owns': [
                for (final id in ['a', 'b', 'c']) '$id/lib/$name/',
              ],
              'allows': <String>[],
              'public': <String>[],
            },
        ],
        'external_dependencies': {
          'packages': [
            for (final id in ['a', 'b', 'c'])
              {
                'project': id,
                'root': '$id/selected/',
                'owner': 'app',
                'dependencies': {
                  'deny': ['blocked'],
                  if (id != 'b')
                    'constraints': {
                      'core': {
                        'source': 'path',
                        'roots': [
                          {'project': 'a', 'root': 'a/lib/core/'},
                        ],
                        'entrypoint': 'private.dart',
                      },
                    },
                },
              },
            {'project': 'a', 'root': 'a/lib/core/', 'owner': 'core'},
          ],
        },
      }),
    );
    final events = <String>[];
    final report = await runZoned(
      () => Inspection(
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) {
              events.add('sdk');
              expect(
                executable,
                p.join(
                  selectedSdk,
                  'bin',
                  Platform.isWindows ? 'dart.exe' : 'dart',
                ),
              );
              expect(cache.existsSync(), false);
              return Process.start(
                executable,
                arguments,
                workingDirectory: workingDirectory,
                environment: environment,
                includeParentEnvironment: false,
              );
            },
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeProjectInspection: (String id) {
          events.add('project:$id');
          if (id == 'c') cache.createSync();
        },
      },
    );
    expect(events, [
      'project:a',
      'sdk',
      'project:b',
      'project:c',
    ], reason: jsonEncode(report.diagnostics));
    expect(report.status, 'incomplete');
    expect(report.payload['analysis_complete'], false);
    expect(report.payload['tool_errors'], isEmpty);
    final coverage = jsonObjects(
      jsonObject(report.payload['coverage'])['projects'],
    );
    expect(coverage.map((row) => row['project_id']), ['a', 'b', 'c']);
    expect(
      coverage.map((row) => row['status']),
      everyElement('partial'),
      reason: jsonEncode(report.diagnostics),
    );
    expect(jsonObjects(jsonObject(report.payload['facts'])['edges']), isEmpty);
    final violations = jsonObjects(report.payload['violations']);
    expect(
      violations.where((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED'),
      isEmpty,
    );
    // The existing raw gate withholds source and declaration evidence from
    // every conflicting supplier, including consumers of the warm SDK.
    expect(violations, isEmpty);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('manifest prefix survives failed SDK preparation with exact unknown attribution', () async {
    final root = await _prepared(sources: false);
    await _manifest(
      root,
      'good',
      'dependencies: {kept: any}\ndependency_overrides: {kept_override: null}\n',
    );
    await _policy(root, '''  packages:
    - {project: app, root: good/, owner: app, dependencies: {deny: [kept], required: [needed]}, dependency_overrides: {deny: [kept_override]}}
    - {project: app, root: absent/, owner: app, dependencies: {required: [needed]}}
''');
    final events = <String>[];
    final good = p.join(root.path, 'good', 'pubspec.yaml');
    final trace = _FileTrace({
      good,
      p.join(root.path, 'absent', 'pubspec.yaml'),
    }, events);
    final report = await trace.run(
      () => Inspection(
        startProcess:
            (
              executable,
              arguments, {
              required workingDirectory,
              required environment,
            }) async {
              events.add('sdk');
              expect(
                events.where((event) => event == 'sync:$good'),
                hasLength(1),
              );
              throw StateError('Selected SDK preflight failed.');
            },
        bindings: InspectionBindings([dartAdapterBinding]),
      ).check(RepositorySelection(root.path)),
    );
    expect(report.status, 'incomplete');
    expect(
      jsonObjects(report.payload['violations'])
          .map((row) => row['rule_pointer']),
      unorderedEquals([
        '/external_dependencies/packages/0/dependencies/deny/0',
        '/external_dependencies/packages/0/dependencies/required/0',
        '/external_dependencies/packages/0/dependency_overrides/deny/0',
      ]),
    );
    expect(
      jsonObjects(report.payload['unknowns']).single['rule_pointer'],
      '/external_dependencies/packages/1/dependencies',
    );
    expect(
      jsonObjects(report.payload['tool_errors']).map((item) => item['code']),
      contains('DART_SDK_UNAVAILABLE'),
    );
    expect(events.indexOf('sync:$good'), lessThan(events.indexOf('sdk')));
    expect(events, contains('async:$good'));
    expect(report.payload['observed'], {
      'files': 0,
      'analyzed_files': 0,
      'edges': 0,
    });
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });

  // Native findings in a and b precede cancellation in c. Their cold/warm SDK
  // preparation completes before c starts; compiler extraction follows admission.
  for (final boundary in [
    'before source',
    'between source files',
    'source to targets',
    'during target read',
    'between targets',
  ]) {
    test(
      'delivered path cancellation $boundary retains warm-project findings and unknown work',
      () async {
        final root = await _cancellationFixture();
        final events = <String>[];
        final signal =
            boundary == 'before source' || boundary == 'during target read'
            ? Completer<void>.sync()
            : Completer<void>();
        String native(String relative) =>
            p.joinAll([root.path, ...relative.split('/')]);
        final main = native('c/selected/pubspec.yaml');
        final companion = native('c/selected/pubspec_overrides.yaml');
        final first = native('c/first/pubspec.yaml');
        final later = native('c/later/pubspec.yaml');
        void deliver() {
          events.add('requested');
          signal.complete();
        }

        final report =
            await _FileTrace(
              {
                for (final id in ['a', 'b', 'c'])
                  for (final file in [
                    'selected/pubspec.yaml',
                    'selected/pubspec_overrides.yaml',
                    'first/pubspec.yaml',
                    'later/pubspec.yaml',
                  ])
                    native('$id/$file'),
              },
              events,
              onRead: (path, phase) {
                if (phase == 'after' &&
                    ((boundary == 'between source files' &&
                            p.normalize(path) == p.normalize(main)) ||
                        (boundary == 'source to targets' &&
                            p.normalize(path) == p.normalize(companion)) ||
                        ((boundary == 'during target read' ||
                                boundary == 'between targets') &&
                            p.normalize(path) == p.normalize(first)))) {
                  deliver();
                }
              },
            ).run(
              () => runZoned(
                () => Inspection(
                  cancelled: signal.future,
                  startProcess:
                      (
                        executable,
                        arguments, {
                        required workingDirectory,
                        required environment,
                      }) {
                        events.add('sdk');
                        return Process.start(
                          executable,
                          arguments,
                          workingDirectory: workingDirectory,
                          environment: environment,
                          includeParentEnvironment: false,
                        );
                      },
                  bindings: InspectionBindings([dartAdapterBinding]),
                ).check(RepositorySelection(root.path)),
                zoneValues: {
                  #archwayBeforeProjectInspection: (String id) {
                    events.add('project:$id');
                    if (id == 'c') {
                      expect(signal.isCompleted, false);
                      unawaited(
                        signal.future.then((_) => events.add('delivered')),
                      );
                      if (boundary == 'before source') deliver();
                    }
                  },
                },
              ),
            );
        expect(events.where((event) => event == 'sdk'), hasLength(1));
        expect(events.where((event) => event == 'delivered'), hasLength(1));
        final previousTargetRead = events.indexWhere(
          (event) =>
              event.startsWith('read:') &&
              p.normalize(event.replaceFirst('read:', '')) ==
                  p.normalize(native('b/later/pubspec.yaml')),
        );
        expect(previousTargetRead, greaterThanOrEqualTo(0));
        expect(previousTargetRead, lessThan(events.indexOf('project:c')));
        final attempted = [
          if (boundary != 'before source') main,
          if (boundary != 'before source' && boundary != 'between source files')
            companion,
          if (boundary == 'during target read' || boundary == 'between targets')
            first,
        ];
        for (final operation in ['sync', 'read']) {
          expect(
            events
                .where((event) => event.startsWith('$operation:'))
                .skip(8)
                .map(
                  (event) => p.normalize(event.replaceFirst('$operation:', '')),
                ),
            [for (final path in attempted) p.normalize(path)],
          );
        }
        expect(
          events
              .where((event) => event.startsWith('sync:'))
              .map((event) => p.normalize(event.replaceFirst('sync:', ''))),
          isNot(contains(p.normalize(later))),
        );
        expect(
          events
              .skip(events.indexOf('delivered') + 1)
              .where((event) => event.startsWith('sync:')),
          isEmpty,
        );
        expect(
          events.indexOf('requested'),
          lessThan(events.indexOf('delivered')),
        );
        expect(report.status, 'incomplete');
        expect(report.payload['policy_valid'], true);
        expect(report.payload['analysis_complete'], false);
        expect(report.policyHash, isNotNull);
        final violations = jsonObjects(report.payload['violations']);
        for (
          var index = 0;
          index < (boundary == 'before source' ? 2 : 3);
          index++
        ) {
          for (final (suffix, code) in [
            ('deny/0', 'PACKAGE_DEPENDENCY_NOT_ALLOWED'),
            ('required/0', 'PACKAGE_DEPENDENCY_REQUIRED_MISSING'),
            (
              'constraints/bad/source',
              'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION',
            ),
            if (index < 2 || boundary == 'between targets')
              ('constraints/first', 'PACKAGE_DEPENDENCY_CONSTRAINT_VIOLATION'),
          ]) {
            final row = violations.singleWhere(
              (row) =>
                  row['rule_pointer'] ==
                  '/external_dependencies/packages/${index * 3}/dependencies/$suffix',
            );
            expect(row['code'], code);
            expect(row['project_id'], ['a', 'b', 'c'][index]);
            expect(
              row['path'],
              '${['a', 'b', 'c'][index]}/selected/pubspec.yaml',
            );
            expect(row['source_range'], isNull);
          }
        }
        final canceledViolations = violations
            .where((row) => row['project_id'] == 'c')
            .toList();
        expect(
          canceledViolations,
          hasLength(
            boundary == 'before source'
                ? 0
                : boundary == 'between source files'
                ? 4
                : boundary == 'between targets'
                ? 6
                : 5,
          ),
        );
        final unknowns = jsonObjects(report.payload['unknowns']);
        expect(
          unknowns.map((row) => (row['rule_pointer'], row['path'])),
          unorderedEquals([
            if (boundary == 'before source') ...[
              (
                '/external_dependencies/packages/6/dependencies',
                'c/selected/pubspec.yaml',
              ),
              (
                '/external_dependencies/packages/6/dependency_overrides',
                'c/selected/pubspec.yaml',
              ),
            ] else ...[
              if (boundary != 'between targets')
                (
                  '/external_dependencies/packages/6/dependencies/constraints/first${boundary == 'during target read' ? '' : '/roots'}',
                  'c/selected/pubspec.yaml',
                ),
              (
                '/external_dependencies/packages/6/dependencies/constraints/later/roots',
                'c/selected/pubspec.yaml',
              ),
            ],
            if (boundary == 'before source' ||
                boundary == 'between source files')
              (
                '/external_dependencies/packages/6/dependency_overrides',
                'c/selected/pubspec_overrides.yaml',
              ),
          ]),
        );
        for (final row in unknowns) {
          expect(row['code'], 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
          expect(row['project_id'], 'c');
          expect(row['source_range'], isNull);
        }
        expect(
          canceledViolations.where(
            (row) =>
                (row['rule_pointer'] as String?)?.contains('/later') ?? false,
          ),
          isEmpty,
        );
        expect(
          jsonObjects(report.payload['tool_errors']).map((row) => row['code']),
          contains('INSPECTION_CANCELLED'),
        );
        expect(report.payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
        expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
      },
    );
  }

  // These are delivered signals on real acquisition, after Plan loading. A sync
  // signal can be observed inside issued synchronous work; it cannot preempt it.
  // Ordinary signals require the collector's yield before another binding/SDK.
  for (final (boundary, completed, attempted) in [
    ('before first binding', 0, <String>[]),
    ('before native read', 1, ['first', 'middle']),
    ('after native read', 1, ['first', 'middle']),
    ('between bindings', 1, ['first']),
    ('between files', 1, ['first']),
    ('before SDK', 3, ['first', 'middle', 'last']),
  ]) {
    test(
      'delivered manifest cancellation $boundary retains completed sections and stops work',
      () async {
        final root = await _prepared(sources: false);
        const roots = ['first', 'middle', 'last'];
        for (final name in roots) {
          await _manifest(
            root,
            name,
            'dependencies: {runtime: any}\ndev_dependencies: {lint: any}\n${boundary == 'between files' ? 'dependency_overrides: {replacement: null}\n' : ''}',
          );
        }
        await _policy(root, '''  packages:
    - {project: app, root: first/, owner: app, dependencies: {deny: [runtime], required: [needed]}, dev_dependencies: {deny: [lint], required: [needed_lint]}${boundary == 'between files' ? ', dependency_overrides: {allow: []}' : ''}}
    - {project: app, root: middle/, owner: app, dependencies: {deny: [runtime], required: [needed]}, dev_dependencies: {deny: [lint], required: [needed_lint]}}
    - {project: app, root: last/, owner: app, dependencies: {deny: [runtime], required: [needed]}, dev_dependencies: {deny: [lint], required: [needed_lint]}}
''');
        final signal =
            boundary == 'between bindings' ||
                boundary == 'between files' ||
                boundary == 'before SDK'
            ? Completer<void>()
            : Completer<void>.sync();
        final events = <String>[];
        void deliver() {
          events.add('cancel');
          signal.complete();
        }

        final first = p.join(root.path, 'first', 'pubspec.yaml');
        final middle = p.join(root.path, 'middle', 'pubspec.yaml');
        final last = p.join(root.path, 'last', 'pubspec.yaml');
        final trace = _FileTrace(
          {for (final name in roots) p.join(root.path, name, 'pubspec.yaml')},
          events,
          onRead: (path, phase) {
            if (phase == 'before') {
              if (boundary == 'before native read' && path == middle) deliver();
            } else if ((boundary == 'after native read' && path == middle) ||
                ((boundary == 'between bindings' ||
                        boundary == 'between files') &&
                    path == first) ||
                (boundary == 'before SDK' && path == last)) {
              deliver();
            }
          },
        );
        final report = await trace.run(
          () => runZoned(
            () => Inspection(
              cancelled: signal.future,
              startProcess:
                  (
                    executable,
                    arguments, {
                    required workingDirectory,
                    required environment,
                  }) {
                    events.add('sdk');
                    return Process.start(
                      executable,
                      arguments,
                      workingDirectory: workingDirectory,
                      environment: environment,
                      includeParentEnvironment: false,
                    );
                  },
              bindings: InspectionBindings([dartAdapterBinding]),
            ).check(RepositorySelection(root.path)),
            zoneValues: {
              #archwayBeforeProjectInspection: (String id) {
                expect(id, 'app');
                expect(signal.isCompleted, false);
                if (boundary == 'before first binding') deliver();
              },
            },
          ),
        );
        expect(events.where((event) => event == 'cancel'), hasLength(1));
        for (final operation in ['sync', 'read']) {
          expect(events.where((event) => event.startsWith('$operation:')), [
            for (final name in attempted)
              '$operation:${p.join(root.path, name, 'pubspec.yaml')}',
          ]);
        }
        if (boundary == 'before native read' ||
            boundary == 'after native read') {
          expect(
            events.indexOf('sync:$middle'),
            lessThan(events.indexOf('cancel')),
          );
          expect(
            events.indexOf('read:$middle'),
            boundary == 'before native read'
                ? greaterThan(events.indexOf('cancel'))
                : lessThan(events.indexOf('cancel')),
          );
        }
        expect(events, isNot(contains('sdk')));
        expect(report.status, 'incomplete');
        expect(report.payload['policy_valid'], true);
        expect(report.policyHash, isNotNull);
        expect(report.payload['analysis_complete'], false);
        final allViolations = jsonObjects(report.payload['violations']);
        final violations = allViolations
            .where(
              (row) => row['code'] != 'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
            )
            .toList();
        final requiredRows = allViolations
            .where(
              (row) => row['code'] == 'PACKAGE_DEPENDENCY_REQUIRED_MISSING',
            )
            .toList();
        expect(requiredRows, hasLength(completed * 2));
        for (var index = 0; index < completed; index++) {
          for (final section in ['dependencies', 'dev_dependencies']) {
            final row = requiredRows.singleWhere(
              (row) =>
                  row['rule_pointer'] ==
                  '/external_dependencies/packages/$index/$section/required/0',
            );
            expect(row['path'], '${roots[index]}/pubspec.yaml');
            expect(row['project_id'], 'app');
            expect(row['source_range'], isNull);
          }
        }
        final unknowns = jsonObjects(report.payload['unknowns']);
        expect(
          violations,
          hasLength(completed * 2 + (boundary == 'between files' ? 1 : 0)),
        );
        expect(
          unknowns,
          hasLength(
            (3 - completed) * 2 + (boundary == 'between files' ? 1 : 0),
          ),
        );
        if (boundary == 'between files') {
          expect(
            violations.singleWhere(
              (row) => row['rule_pointer'] == '/external_dependencies/packages/0/dependency_overrides/allow',
            )['path'],
            'first/pubspec.yaml',
          );
          expect(
            unknowns.singleWhere(
              (row) =>
                  row['rule_pointer'] ==
                  '/external_dependencies/packages/0/dependency_overrides',
            )['path'],
            'first/pubspec_overrides.yaml',
          );
        }
        for (var index = 0; index < roots.length; index++) {
          for (final section in ['dependencies', 'dev_dependencies']) {
            final row = (index < completed ? violations : unknowns).singleWhere(
              (row) =>
                  row['rule_pointer'] ==
                  '/external_dependencies/packages/$index/$section${index < completed ? '/deny/0' : ''}',
            );
            expect(row['path'], '${roots[index]}/pubspec.yaml');
            expect(row['project_id'], 'app');
            expect(row['source_range'], isNull);
            expect(
              row['code'],
              index < completed
                  ? 'PACKAGE_DEPENDENCY_NOT_ALLOWED'
                  : 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED',
            );
            expect(
              row['message'],
              contains(
                index < completed
                    ? 'Dependency ${section == 'dependencies' ? 'runtime' : 'lint'} in $section'
                    : 'Inspection cancelled.',
              ),
            );
          }
        }
        expect(
          jsonObjects(report.payload['tool_errors']).map((row) => row['code']),
          contains('INSPECTION_CANCELLED'),
        );
        expect(report.payload['observed'], {
          'files': 0,
          'analyzed_files': 0,
          'edges': 0,
        });
        expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
      },
    );
  }

  test('active bindings read once before SDK and inactive controls add no manifest work', () async {
    final root = await _prepared();
    await _manifest(
      root,
      'selected',
      'dependencies: {unused: any}\ndev_dependencies: {lint: any}\ndependency_overrides: {replacement: null}\n',
    );
    await Link(p.join(root.path, 'alias')).create('selected');
    final original = await File(p.join(root.path, 'architecture.yaml'))
        .readAsString();
    final selected = p.join(root.path, 'selected', 'pubspec.yaml');
    final alias = p.join(root.path, 'alias', 'pubspec.yaml');
    final inactive = p.join(root.path, 'inactive', 'pubspec.yaml');
    final baseline = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final baselineQuery = await _query(root);
    for (final block in [
      '',
      '  packages: []\n',
      '  packages: [{project: app, root: inactive/, dependencies: {deny: [], required: []}, dev_dependencies: {required: []}, dependency_overrides: {deny: []}}]\n',
    ]) {
      await File(p.join(root.path, 'architecture.yaml')).writeAsString(
        '$original\nexternal_dependencies:\n${block.isEmpty ? '  {}\n' : block}',
      );
      final events = <String>[];
      final report = await _FileTrace({inactive}, events).run(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
      );
      expect(events, isEmpty);
      expect(report.status, baseline.status);
      for (final key in [
        'facts',
        'observed',
        'violations',
        'unknowns',
        'coverage',
      ]) {
        expect(report.payload[key], baseline.payload[key]);
      }
      expect(await _query(root), baselineQuery);
      expect(report.policyHash, isNot(baseline.policyHash));
      expect(
        report.policyHash,
        'sha256:${sha256.convert(await File(p.join(root.path, 'architecture.yaml')).readAsBytes())}',
      );
    }
    // The matched control measures genuine compiler/provenance reads with the
    // same files and source edges. Only selected declaration acquisition differs.
    Future<({Report report, List<String> events})> inspect() async {
      final events = <String>[];
      final report = await _FileTrace({selected, alias, inactive}, events).run(
        () => runZoned(
          () => Inspection(
            startProcess:
                (
                  executable,
                  arguments, {
                  required workingDirectory,
                  required environment,
                }) {
                  events.add('sdk');
                  return Process.start(
                    executable,
                    arguments,
                    workingDirectory: workingDirectory,
                    environment: environment,
                    includeParentEnvironment: false,
                  );
                },
            bindings: InspectionBindings([dartAdapterBinding]),
          ).check(RepositorySelection(root.path)),
          zoneValues: {#archwayBeforeInputRecheck: () => events.add('recheck')},
        ),
      );
      return (report: report, events: events);
    }

    List<String> attempts(Iterable<String> events) => events
        .where(
          (event) => event.startsWith('sync:') || event.startsWith('async:'),
        )
        .toList();

    for (final repeats in [1, 3]) {
      await File(p.join(root.path, 'lib', 'app', 'main.dart')).writeAsString(
        List.filled(repeats, "import '../core/private.dart';\n").join(),
      );
      await File(p.join(root.path, 'architecture.yaml'))
          .writeAsString(original);
      final control = await inspect();
      expect(control.report.status, 'negative');
      await _policy(
        root,
        '''  modules: {app: {deny: [dart:unused_a, dart:unused_b]}}
  packages:
    - {project: app, root: selected/, dependencies: {deny: [unused]}, dev_dependencies: {deny: [lint]}, dependency_overrides: {deny: [replacement]}}
    - {project: app, root: alias/, dependencies: {deny: [unused]}, dev_dependencies: {allow: []}, dependency_overrides: {allow: []}}
    - {project: app, root: inactive/, dependencies: {deny: []}, dev_dependencies: {}, dependency_overrides: {}}
''',
      );
      final active = await inspect();
      final events = active.events;
      final report = active.report;
      final sdk = events.indexOf('sdk');
      final recheck = events.indexOf('recheck');
      final controlRecheck = control.events.indexOf('recheck');
      final compiler = attempts(control.events.take(controlRecheck));
      // Both logical source documents open the same expanded native parent.
      expect(attempts(events.take(sdk)), ['sync:$selected', 'sync:$selected']);
      expect(
        attempts(events.skip(sdk).take(recheck - sdk)),
        unorderedEquals(compiler),
      );
      expect(
        attempts(events.skip(recheck)),
        unorderedEquals(['async:$selected', 'async:$alias']),
      );
      expect(events.any((event) => event.endsWith(inactive)), false);
      expect(report.status, 'negative');
      expect(report.policyHash, isNot(control.report.policyHash));
      expect(
        report.policyHash,
        'sha256:${sha256.convert(await File(p.join(root.path, 'architecture.yaml')).readAsBytes())}',
      );
      expect(
        jsonObjects(report.payload['violations'])
            .where((item) => item['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED'),
        hasLength(6),
      );
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
    }
  });
}

Future<Directory> _prepared({bool sources = true}) async {
  final root = await dartFixture();
  final result = await Process.run(Platform.resolvedExecutable, [
    '--suppress-analytics',
    'pub',
    'get',
    '--offline',
  ], workingDirectory: root.path);
  expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
  if (!sources) {
    await Directory(p.join(root.path, 'lib')).delete(recursive: true);
  }
  return root;
}

// One offline Pub preparation supplies three independent source-empty packages.
// Targets are real native packages; the last c target must remain unknown.
// Keep their cold/warm preparation, native transactions and literal policy in
// one fixture so cancellation cannot inherit another project's declaration proof.
// ignore: source-lines-of-code, halstead-volume
Future<Directory> _cancellationFixture() async {
  final prepared = await _prepared(sources: false);
  final temporary = await Directory.systemTemp.createTemp('archway-cancel-');
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  for (final id in ['a', 'b', 'c']) {
    final project = Directory(p.join(root.path, id));
    await copyTree(prepared, project);
    await _manifest(
      project,
      'selected',
      'dependencies: {runtime: any, bad: any, first: {path: ../first}, later: {path: ../later}}\ndependency_overrides: {replacement: null}\n',
    );
    await File(p.join(project.path, 'selected', 'pubspec_overrides.yaml'))
        .writeAsString('dependency_overrides: {companion: null}\n');
    for (final name in ['first', 'later']) {
      await _manifest(
        project,
        name,
        'name: ${name == 'first' || id == 'c' ? 'wrong' : name}\n',
      );
      await Directory(p.join(project.path, name, 'lib')).create();
      await File(p.join(project.path, name, 'lib', 'entry.dart'))
          .writeAsString('library;\n');
    }
    await File(p.join(project.path, 'analysis_options.yaml')).writeAsString(
      'analyzer:\n  exclude: [selected/**, first/**, later/**]\n',
    );
  }
  final packages = StringBuffer();
  for (final id in ['a', 'b', 'c']) {
    packages.writeln(
      '    - {project: $id, root: $id/selected/, owner: app, dependencies: {deny: [runtime], required: [needed], constraints: {bad: {source: path, roots: [{project: $id, root: $id/first/}], entrypoint: lib/entry.dart}, first: {source: path, roots: [{project: $id, root: $id/first/}], entrypoint: lib/entry.dart}, later: {source: path, roots: [{project: $id, root: $id/later/}], entrypoint: lib/entry.dart}}}, dependency_overrides: {allow: []}}',
    );
    for (final name in ['first', 'later']) {
      packages.writeln('    - {project: $id, root: $id/$name/, owner: core}');
    }
  }
  final policy = dartPolicy.replaceFirst(
    '  - id: app\n    adapter: dart\n    package_roots: [./]',
    [
      for (final id in ['a', 'b', 'c'])
        '  - {id: $id, adapter: dart, package_roots: [$id/]}',
    ].join('\n'),
  );
  await File(p.join(root.path, 'architecture.yaml'))
      .writeAsString('$policy\nexternal_dependencies:\n  packages:\n$packages');
  return root;
}

Future<void> _manifest(Directory root, String name, String content) async {
  await Directory(p.join(root.path, name)).create();
  await File(p.join(root.path, name, 'pubspec.yaml')).writeAsString(content);
}

Future<void> _policy(
  Directory root,
  String block, {
  bool overlapping = false,
}) => File(p.join(root.path, 'architecture.yaml')).writeAsString(
  '${overlapping ? dartPolicy.replaceFirst('scope:', '  - {id: overlapping, adapter: dart, package_roots: [./]}\nscope:') : dartPolicy}\nexternal_dependencies:\n$block',
);

Future<Object?> _query(Directory root) async {
  final out = StringBuffer(), err = StringBuffer();
  expect(
    await CLI().run(['--root', root.path, 'node', 'app'], CliStreams(out, err)),
    0,
  );
  expect(err.toString(), '');
  return jsonObject(jsonDecode(out.toString()))['payload'];
}

/// Records real native read attempts; provider tracing and rechecks still run.
class _FileTrace {
  final Set<String> paths;
  final List<String> events;
  final String? refused;
  final String? refusedType;
  final void Function(String, String)? onRead;
  _FileTrace(
    Set<String> paths,
    this.events, {
    String? refused,
    String? refusedType,
    this.onRead,
  }) : paths = paths.map(p.normalize).toSet(),
       refused = refused == null ? null : p.normalize(refused),
       refusedType = refusedType == null ? null : p.normalize(refusedType);

  Future<T> run<T>(Future<T> Function() action) => IOOverrides.runZoned(
    action,
    fseGetTypeSync: (path, followLinks) {
      if (paths.contains(p.normalize(path))) events.add('type:$path');
      if (p.normalize(path) == refusedType) {
        throw FileSystemException('Native kind probe refused.', path);
      }
      return Zone.root.run(
        () => FileSystemEntity.typeSync(path, followLinks: followLinks),
      );
    },
    createFile: (path) {
      final native = Zone.root.run(() => File(path));
      return paths.contains(p.normalize(path))
          ? _TracedFile(native, this)
          : native;
    },
  );
}

// This native proxy forwards every File acquisition and identity operation.
// splitting it would hide which real operation is traced or refused.
// ignore: number-of-methods
class _TracedFile implements File {
  final File native;
  final _FileTrace trace;
  _TracedFile(this.native, this.trace);
  @override
  String get path => native.path;
  @override
  Uri get uri => native.uri;
  @override
  Directory get parent => native.parent;
  @override
  File get absolute => native.absolute;
  @override
  bool existsSync() => native.existsSync();
  @override
  Future<bool> exists() => native.exists();
  @override
  String resolveSymbolicLinksSync() => native.resolveSymbolicLinksSync();
  @override
  Future<String> resolveSymbolicLinks() => native.resolveSymbolicLinks();
  @override
  FileStat statSync() => native.statSync();
  @override
  Future<FileStat> stat() => native.stat();
  @override
  DateTime lastModifiedSync() => native.lastModifiedSync();
  @override
  Uint8List readAsBytesSync() {
    trace.events.add('sync:$path');
    trace.onRead?.call(path, 'before');
    if (p.normalize(path) == trace.refused) {
      throw FileSystemException('Native read refused.', path);
    }
    final bytes = native.readAsBytesSync();
    trace.events.add('read:$path');
    trace.onRead?.call(path, 'after');
    return bytes;
  }

  @override
  Future<Uint8List> readAsBytes() {
    trace.events.add('async:$path');
    return native.readAsBytes();
  }

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Three genuinely prepared compiler roots share native inputs only where the
// policy registers aliases. The hosted copy never mutates the prepared cache.
// Keep compiler preparation, native aliases and their policy in one fixture so
// raw-conflicting bytes and the independently stable role input stay explicit.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
Future<Directory> _terminalFixture() async {
  final temporary = await Directory.systemTemp.createTemp('archway-terminal-');
  final root = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => root.delete(recursive: true));
  final hosted = await hostedFixture();
  for (final id in ['a', 'b', 'c']) {
    await copyTree(hosted, Directory(p.join(root.path, id)));
    await File(p.join(root.path, id, 'analysis_options.yaml')).writeAsString(
      'analyzer:\n  exclude: [selected/**, selected_alias/**, stable/**, alternate/**, auxiliary_alias/**]\n',
    );
    await File(p.join(root.path, id, 'lib', 'app', 'main.dart')).writeAsString(
      id == 'c'
          ? "import 'package:collection/e\u0301.dart';\nimport '../core/private.dart';\n"
          : "import 'dart:io';\n",
    );
  }
  final configFile = File(
    p.join(root.path, 'c', '.dart_tool', 'package_config.json'),
  );
  final config = jsonObject(jsonDecode(await configFile.readAsString()));
  final collection = jsonObjects(config['packages'])
      .singleWhere((row) => row['name'] == 'collection');
  final installed = Directory.fromUri(
    configFile.uri.resolve(collection['rootUri'] as String),
  );
  final copied = await Directory.systemTemp.createTemp(
    'archway-terminal-hosted-',
  );
  addTearDown(() => copied.delete(recursive: true));
  await copyTree(installed, copied);
  await File(p.join(copied.path, 'lib', 'e\u0301.dart'))
      .writeAsString('class Entry {}\n');
  collection['rootUri'] = copied.uri.toString();
  await configFile.writeAsString(jsonEncode(config));
  await _manifest(root, 'shared', 'name: core\ndependencies: {present: any}\n');
  await Directory(p.join(root.path, 'shared', 'lib')).create();
  await File(p.join(root.path, 'shared', 'lib', 'core.api')).writeAsString('');
  await _manifest(
    root,
    'auxiliary',
    'name: auxiliary\ndependencies: {old: any}\n',
  );
  final bindings = <Map<String, Object?>>[];
  for (final id in ['a', 'b', 'c']) {
    await _manifest(
      root,
      '$id/selected',
      'name: selected\ndependencies: {core: {path: ../stable}, blocked: any}\n',
    );
    await Link(p.join(root.path, id, 'selected_alias')).create('selected');
    for (final alias in ['stable', 'alternate']) {
      await Link(p.join(root.path, id, alias)).create(p.join('..', 'shared'));
    }
    for (final source in ['selected', 'selected_alias']) {
      bindings.add({
        'project': id,
        'root': '$id/$source/',
        'owner': id == 'c' ? 'client' : id,
        'dependencies': {
          'deny': ['blocked'],
          'required': ['core'],
          'constraints': {
            'core': {
              'source': 'path',
              'roots': [
                for (final alias in ['stable', 'alternate'])
                  {'project': id, 'root': '$id/$alias/'},
              ],
              'entrypoint': 'lib/core.api',
            },
          },
        },
      });
    }
    bindings.add({
      'project': id,
      'root': '$id/stable/',
      'owner': id == 'c' ? 'target' : 'b',
      'dependencies': {
        'required': ['present'],
      },
    });
    bindings.add({
      'project': id,
      'root': '$id/alternate/',
      'owner': id == 'c' ? 'target' : 'b',
    });
    if (id != 'c') {
      await Link(p.join(root.path, id, 'auxiliary_alias'))
          .create(p.join('..', 'auxiliary'));
      bindings.add({
        'project': id,
        'root': '$id/auxiliary_alias/',
        'owner': id,
        'dependencies': {'allow': <String>[]},
      });
    }
  }
  await File(p.join(root.path, 'architecture.yaml')).writeAsString(
    jsonEncode({
      'version': 4,
      'subsystems': <Object?>[],
      'projects': [
        for (final id in ['a', 'b', 'c'])
          {
            'id': id,
            'adapter': 'dart',
            'package_roots': ['$id/'],
          },
      ],
      'scope': ['a/lib/', 'b/lib/', 'c/lib/', 'shared/lib/'],
      'exclude': <String>[],
      'nodes': [
        for (final id in ['a', 'b'])
          {
            'id': id,
            'responsibility': id,
            'owns': ['$id/lib/'],
            'allows': <String>[],
            'public': <String>[],
          },
        {
          'id': 'client',
          'responsibility': 'Client',
          'owns': ['c/lib/app/'],
          'allows': ['target'],
          'public': <String>[],
        },
        {
          'id': 'private',
          'responsibility': 'Private',
          'owns': ['c/lib/core/'],
          'allows': <String>[],
          'public': <String>[],
        },
        {
          'id': 'target',
          'responsibility': 'Target',
          'owns': ['shared/lib/'],
          'allows': <String>[],
          'public': ['shared/lib/core.api'],
        },
      ],
      'external_dependencies': {
        'modules': {
          'a': {
            'deny': ['dart:io'],
            'entrypoints': {
              'package:collection': {
                'targets': {
                  'allow': ['collection.dart'],
                },
              },
            },
          },
          'b': {
            'deny': ['dart:io'],
          },
          'client': {
            'entrypoints': {
              'package:collection': {
                'targets': {
                  'allow': ['collection.dart'],
                },
              },
            },
          },
        },
        'packages': bindings,
      },
    }),
  );
  return root;
}
