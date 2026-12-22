import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/adapters/dart/dart_adapter.dart';

// Native IOOverrides/byte operations and physical paths, JSON schema validation,
// and shared physical fixtures jointly prove cancellation and recheck conservation.
// ignore_for_file: number-of-imports, number-of-external-imports
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/dart_fixture.dart'
    show dartFixture, dartPolicy, layeredPolicy, siblingContextFixture;
import 'support/physical_check.dart' show checkPhysical, inertDartBindings;
import '../tool/validation/json_schema.dart';
import 'support/json_values.dart';

// Keep conflict and recheck scenarios together to expose retained findings and conservation.
// ignore: source-lines-of-code, halstead-volume, cyclomatic-complexity, maintainability-index
void main() {
  test(
    'final input replay detects changes to an analyzer-excluded source',
    () async {
      final root = await dartFixture(main: '');
      const source = 'lib/app/source.g.dart';
      final generated = File.fromUri(root.uri.resolve(source));
      await generated.writeAsString("import '../core/private.dart';\n");
      await File.fromUri(root.uri.resolve('analysis_options.yaml'))
          .writeAsString("analyzer:\n  exclude: ['**/*.g.dart']\n");
      final baseline = jsonObject((await checkPhysical(root, 1))['payload']);
      expect(baseline['analysis_complete'], true);
      expect(jsonObjects(baseline['violations']).single['path'], source);
      final changed = await runZoned(
        () => checkPhysical(root, 2),
        zoneValues: {
          #archwayBeforeInputRecheck: () =>
              generated.writeAsStringSync('const changed = true;\n'),
        },
      );
      final payload = jsonObject(changed['payload']);
      expect(payload['analysis_complete'], false);
      final identity = jsonObject(payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(
        identity['changed_inputs'],
        contains(equals({'kind': 'repository', 'path': source})),
      );
      expect(payload['violations'], baseline['violations']);
    },
  );

  test('late repository alias and distinct external changes retain qualified facts', () async {
    final root = await dartFixture(
      main: "import 'package:one/one.dart';\nimport 'package:two/two.dart';\nimport '../core/private.dart';\n",
    );
    final outside = Directory.systemTemp.createTempSync(
      'archway-external-changes-',
    );
    final base = Directory(outside.resolveSymbolicLinksSync());
    addTearDown(() => base.deleteSync(recursive: true));
    final targets = <File>[];
    for (final name in ['one', 'two']) {
      final folder = Directory('${base.path}/$name')..createSync();
      Directory('${folder.path}/lib').createSync();
      File('${folder.path}/pubspec.yaml').writeAsStringSync(
        'name: $name\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
      );
      targets.add(
        File('${folder.path}/lib/$name.dart')
          ..writeAsStringSync('const $name = 1;\n'),
      );
    }
    File('${root.path}/pubspec.yaml').writeAsStringSync(
      'name: fixture\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\ndependencies:\n  one: {path: ${jsonEncode(p.join(base.path, 'one'))}}\n  two: {path: ${jsonEncode(p.join(base.path, 'two'))}}\n',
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
    File('${root.path}/first.yaml').writeAsStringSync('analyzer: {}\n');
    File('${root.path}/second.yaml').writeAsStringSync('analyzer: {}\n');
    final alias = Link('${root.path}/analysis_options.yaml')
      ..createSync('first.yaml');
    final clean = await Inspection(
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    expect(clean.status, 'negative');
    expect(clean.payload['observed'], {
      'files': 2,
      'analyzed_files': 2,
      'edges': 3,
    });
    final late = await runZoned(
      () =>
          Inspection(bindings: InspectionBindings([dartAdapterBinding]))
              .check(RepositorySelection(root.path)),
      zoneValues: {
        #archwayBeforeInputRecheck: () {
          File('${root.path}/lib/app/main.dart')
              .writeAsStringSync('class Changed {}\n');
          alias.updateSync('second.yaml');
          for (final target in targets) {
            target.writeAsStringSync('// changed\n');
          }
        },
      },
    );
    expect(late.status, 'incomplete');
    expect(late.payload['analysis_complete'], false);
    expect(late.payload['facts'], clean.payload['facts']);
    expect(late.payload['coverage'], clean.payload['coverage']);
    expect(late.payload['violations'], clean.payload['violations']);
    expect(late.payload['observed'], clean.payload['observed']);
    expect(late.payload['tool_errors'], isEmpty);
    final identity = jsonObject(late.payload['input_identity']);
    expect(identity['rechecked'], true);
    expect(
      identity['changed_inputs'],
      unorderedEquals([
        {'kind': 'repository', 'path': 'analysis_options.yaml'},
        {'kind': 'repository', 'path': 'lib/app/main.dart'},
        for (final target in targets)
          {'kind': 'external', 'canonical_file_uri': target.uri.toString()},
      ]),
    );
    final changes = jsonObjects(late.payload['unknowns'])
        .where((row) => row['code'] == 'INPUT_CHANGED')
        .toList();
    expect(
      changes.map((row) => row['message']),
      unorderedEquals([
        'Input analysis_options.yaml: final revalidation changed an original observation.',
        'Input lib/app/main.dart: final revalidation changed an original observation.',
        for (final target in targets)
          'Input ${target.uri}: final revalidation changed an original observation.',
      ]),
    );
    expect(
      changes.map((row) => row['path']),
      unorderedEquals([
        'analysis_options.yaml',
        'lib/app/main.dart',
        null,
        null,
      ]),
    );
    expect(
      changes.map((row) => row['recovery_hints']),
      everyElement([
        'Keep the recorded input stable until check finishes and run check again.',
      ]),
    );
  });

  test('reachability warnings wait for actual final input replay', () async {
    for (final positive in [true, false]) {
      final root = await dartFixture(
        main: positive ? "import '../core/private.dart';\n" : 'class Main {}\n',
        policy:
            dartPolicy
                .replaceFirst('allows: []', 'allows: [core]')
                .replaceFirst(
                  'owns: [lib/core/]\n    allows: []\n    public: []',
                  'owns: [lib/core/]\n    allows: []\n    public: [lib/core/private.dart]',
                ) +
            r'''
forbidden_reachability:
  ban:
    from: [{path: lib/app/main.dart}]
    to: [{path: lib/core/private.dart}]
    ignore_edges:
      - {from: lib/core/disconnected.dart, to: {path: lib/core/private.dart}}
      - {from: 'lib\core\private.dart', to: {path: lib/app/main.dart}}
      - {from: lib/core/private.dart, to: {path: 'lib\app\main.dart'}}
''',
      );
      await File('${root.path}/lib/core/disconnected.dart')
          .writeAsString("import 'private.dart';\n");
      final clean = await checkPhysical(root, positive ? 1 : 0);
      final baseline = jsonObject(clean['payload']);
      expect(clean['status'], positive ? 'negative' : 'ok');
      expect(baseline['analysis_complete'], true);
      expect(baseline['warnings'], [
        {
          'code': 'REACHABILITY_EXCEPTION_UNUSED',
          'severity': 'warning',
          'message': 'Unused reachability exception for rule "ban": "lib/core/private.dart" → "lib/app/main.dart".',
          'rule_pointer': '/forbidden_reachability/ban/ignore_edges/1',
          'source_range': null,
          'project_id': null,
          'path': null,
          'recovery_hints': <String>[],
        },
      ]);
      final proofs = jsonObjects(baseline['violations']);
      if (positive) {
        expect(proofs.single['code'], 'REACHABILITY_FORBIDDEN');
        expect(proofs.single['rule_pointer'], '/forbidden_reachability/ban');
        expect(proofs.single['source_range'], {
          'path': 'lib/app/main.dart',
          'start': {'line': 1, 'column': 1},
          'end': {'line': 1, 'column': 31},
        });
        expect(
          proofs.single['message'],
          startsWith(
            'Forbidden reachability rule "ban": "lib/app/main.dart" → "lib/core/private.dart". Edges: "lib/app/main.dart":1:1-1:31 (project "app", context ',
          ),
        );
      } else {
        expect(proofs, isEmpty);
      }
      var changed = false;
      final late = await runZoned(
        () => checkPhysical(root, 2),
        zoneValues: {
          #archwayBeforeInputRecheck: () {
            File('${root.path}/lib/core/private.dart')
                .writeAsStringSync('class Changed {}\n');
            changed = true;
          },
        },
      );
      final payload = jsonObject(late['payload']);
      expect(changed, true);
      expect(late['status'], 'incomplete');
      expect(payload['analysis_complete'], false);
      expect(jsonObject(payload['input_identity'])['rechecked'], true);
      expect(
        jsonObject(payload['input_identity'])['changed_inputs'],
        contains(
          equals({'kind': 'repository', 'path': 'lib/core/private.dart'}),
        ),
      );
      expect(payload['warnings'], isEmpty);
      expect(payload['violations'], baseline['violations']);
      expect(jsonObjects(payload['unknowns']).map((row) => row['code']), [
        'INPUT_CHANGED',
      ]);
    }
  });
  test('raw policy changes report the baseline endpoint in INPUT_CHANGED', () async {
    final temporary = await Directory.systemTemp.createTemp(
      'archway-policy-replay-',
    );
    final base = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => base.delete(recursive: true));
    for (final outside in [false, true]) {
      final root = await Directory(p.join(base.path, 'repo-$outside')).create();
      final actual = p.join(outside ? base.path : root.path, 'actual');
      await Directory('$actual/child').create(recursive: true);
      await Link('${root.path}/alias')
          .create(Platform.isWindows ? actual : p.join(actual, 'child'));
      const policy =
          'version: 4\nsubsystems: []\nprojects: [{id: app, adapter: dart, package_roots: [./]}]\nscope: []\nexclude: []\nnodes: []\n';
      final baseline = File(p.join(actual, 'architecture.yaml'))
        ..writeAsStringSync(policy);
      File('${root.path}/architecture.yaml').writeAsStringSync(policy);
      final route = Platform.isWindows
          ? 'alias/child/../architecture.yaml'
          : 'alias/../architecture.yaml';
      final raw = p.join(root.path, route);
      expect(File(raw).resolveSymbolicLinksSync(), baseline.path);
      final report = await runZoned(
        () =>
            Inspection(bindings: inertDartBindings)
                .check(RepositorySelection(root.path, route)),
        zoneValues: {
          #archwayBeforeInputRecheck: () {
            baseline.writeAsStringSync('$policy# changed\n');
          },
        },
      );
      expect(File(raw).readAsStringSync(), '$policy# changed\n');
      expect(report.status, 'incomplete');
      expect(report.payload['analysis_complete'], false);
      expect(
        jsonObjects(report.payload['unknowns'])
            .where((row) => row['code'] == 'INPUT_CHANGED')
            .map((row) => row['path']),
        [outside ? null : 'actual/architecture.yaml'],
      );
      final identity = jsonObject(report.payload['input_identity']);
      expect(identity['rechecked'], true);
      expect(identity['changed_inputs'], [
        outside
            ? {
                'kind': 'external',
                'canonical_file_uri': baseline.uri.toString(),
              }
            : {'kind': 'repository', 'path': 'actual/architecture.yaml'},
      ]);
      expect(
        identity['aliases'],
        contains(
          equals({
            'observed_file_uri': '${root.uri}$route',
            'canonical_file_uri': baseline.uri.toString(),
          }),
        ),
      );
    }
  });

  test(
    'raw policy without a physical baseline never fabricates a location',
    () async {
      for (final rejected in [false, true]) {
        final root = await dartFixture(policy: layeredPolicy);
        final original = File('${root.path}/architecture.yaml');
        final accepted = (await original.readAsString()).replaceFirst(
          'version: 4',
          rejected ? 'version: 9' : 'version: 4',
        );
        await original.delete();
        await Directory('${root.path}/actual/child').create(recursive: true);
        final actual = File(p.join(root.path, 'actual', 'architecture.yaml'));
        await actual.writeAsString(accepted);
        await Link('${root.path}/alias')
            .create(Platform.isWindows ? 'actual' : p.join('actual', 'child'));
        final route = Platform.isWindows
            ? 'alias/child/../architecture.yaml'
            : 'alias/../architecture.yaml';
        final raw = p.join(root.path, route);
        expect(File(raw).resolveSymbolicLinksSync(), actual.path);
        expect(original.existsSync(), false);
        final attempts = <String>[];
        final report = await runZoned(
          () =>
              Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                  .check(RepositorySelection(root.path, route)),
          zoneValues: {
            #archwayBeforeObservationCanonical: (String path) {
              attempts.add(path);
              if (path == raw) {
                throw FileSystemException('Policy metadata unavailable', path);
              }
            },
          },
        );
        expect(
          report.policyHash,
          'sha256:${sha256.convert(utf8.encode(accepted))}',
        );
        expect(report.status, rejected ? 'invalid_policy' : 'incomplete');
        expect(report.payload['analysis_complete'], false);
        final identity = jsonObject(report.payload['input_identity']);
        expect(
          jsonObjects(identity['inputs'])
              .where((row) => row['kind'] == 'policy'),
          isEmpty,
          reason: 'No physical baseline authorizes a policy location.',
        );
        expect(identity['changed_inputs'], isEmpty);
        expect(
          jsonObjects(identity['aliases'])
              .where((row) => row['observed_file_uri'] == '${root.uri}$route'),
          isEmpty,
        );
        if (rejected) {
          expect(
            attempts,
            isEmpty,
            reason: 'Rejected policy starts no physical observation.',
          );
          expect(report.diagnostics, isNotEmpty);
          expect(report.payload['tool_errors'], isEmpty);
        } else {
          expect(attempts.where((path) => path == raw), [raw]);
          expect(
            jsonObjects(report.payload['tool_errors'])
                .map((row) => row['code']),
            ['INPUT_OBSERVATION_FAILED'],
          );
          expect(
            jsonObjects(report.payload['violations']).single['code'],
            'DEPENDENCY_NOT_ALLOWED',
          );
        }
      }
    },
  );

  test('warm SDK replay cannot make an unrelated manifest a conflict supplier', () async {
    final root = await projectsFixture();
    for (final id in ['a', 'b', 'c']) {
      final result = await Process.run(Platform.resolvedExecutable, [
        '--suppress-analytics',
        'pub',
        'get',
        '--offline',
      ], workingDirectory: '${root.path}/packages/$id');
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
    }
    final first = File(p.join(root.path, 'packages', 'a', 'pubspec.yaml'));
    final independent = File(
      p.join(root.path, 'packages', 'b', 'pubspec.yaml'),
    );
    final companion = File(
      p.join(root.path, 'packages', 'a', 'pubspec_overrides.yaml'),
    );
    final independentCompanion = File(
      p.join(root.path, 'packages', 'b', 'pubspec_overrides.yaml'),
    );
    await companion.writeAsString(
      'dependency_overrides: {blocked_override_a: null}\n',
    );
    await independentCompanion.writeAsString(
      'dependency_overrides: {blocked_override_b: null}\n',
    );
    final firstBytes = await first.readAsString();
    final selectedBytes =
        '${firstBytes}dependencies: {blocked_a: any}\n'
        'dev_dependencies: {blocked_dev_a: any}\n';
    await first.writeAsString(selectedBytes);
    await independent.writeAsString(
      '${await independent.readAsString()}dependencies: {blocked_b: any}\n'
      'dev_dependencies: {blocked_dev_b: any}\n',
    );
    final policy = File('${root.path}/architecture.yaml');
    await policy.writeAsString(
      '${(await policy.readAsString()).replaceFirst('package_roots: [packages/c/]', 'package_roots: [packages/a/, packages/c/]')}\nexternal_dependencies:\n  packages:\n'
      '    - {project: a, root: packages/a/, dependencies: {allow: []}, dev_dependencies: {allow: []}, dependency_overrides: {allow: []}}\n'
      '    - {project: b, root: packages/b/, dependencies: {allow: []}, dev_dependencies: {allow: []}, dependency_overrides: {allow: []}}\n'
      '    - {project: c, root: packages/a/, dependencies: {allow: []}, dev_dependencies: {allow: []}, dependency_overrides: {allow: []}}\n',
    );
    var current = '';
    var launches = 0;
    final attempts = <(String, String)>[];
    final native = _NativeFiles();
    final report = await IOOverrides.runZoned(
      () => runZoned(
        () => Inspection(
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
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeInputRecheck: () {
            current = 'recheck';
            first.writeAsStringSync(selectedBytes);
          },
          #archwayBeforeProjectInspection: (String id) {
            current = id;
            if (id == 'c') {
              first.writeAsStringSync(
                '${firstBytes}dependencies: {changed_a: any}\n'
                'dev_dependencies: {changed_dev_a: any}\n',
              );
            }
          },
        },
      ),
      createFile: (path) {
        final file = native.createFile(path);
        return [
              'pubspec.yaml',
              'pubspec_overrides.yaml',
            ].contains(p.basename(path))
            ? _SourceReadFile(
                file,
                null,
                attempt: () => attempts.add((current, p.normalize(path))),
              )
            : file;
      },
    );
    expect(
      attempts.where((item) => item.$1 == 'a').map((item) => item.$2),
      contains(first.path),
    );
    expect(
      attempts.where((item) => item.$1 == 'b').map((item) => item.$2),
      contains(independent.path),
    );
    expect(
      attempts
          .where((item) => item.$1 == 'b')
          .any((item) => item.$2 == first.path),
      false,
    );
    expect(
      attempts.where((item) => item.$1 == 'c').map((item) => item.$2),
      contains(first.path),
    );
    expect(
      attempts
          .where((item) => item.$1 == 'recheck' && item.$2 == first.path)
          .length,
      greaterThanOrEqualTo(2),
    );
    expect(
      attempts.where((item) => item.$1 == 'a').map((item) => item.$2),
      contains(companion.path),
    );
    expect(
      attempts.where((item) => item.$1 == 'b').map((item) => item.$2),
      contains(independentCompanion.path),
    );
    expect(
      attempts
          .where((item) => item.$1 == 'b')
          .any((item) => item.$2 == companion.path),
      false,
    );
    expect(first.readAsStringSync(), selectedBytes);
    expect(launches, 1);
    expect(report.status, 'incomplete');
    expect(
      jsonObject(report.payload['input_identity'])['changed_inputs'],
      contains(
        equals({'kind': 'repository', 'path': 'packages/a/pubspec.yaml'}),
      ),
    );
    final violations = jsonObjects(report.payload['violations']);
    expect(
      violations
          .where((item) => item['project_id'] == 'b')
          .map((item) => item['code']),
      unorderedEquals([
        'PACKAGE_DEPENDENCY_NOT_ALLOWED',
        'PACKAGE_DEPENDENCY_NOT_ALLOWED',
        'DEPENDENCY_NOT_ALLOWED',
        'PACKAGE_DEPENDENCY_NOT_ALLOWED',
      ]),
    );
    expect(
      violations.any(
        (item) => item['project_id'] == 'a' || item['project_id'] == 'c',
      ),
      false,
    );
    expect(violations, hasLength(4));
    for (final (section, name) in [
      ('dependencies', 'blocked_b'),
      ('dev_dependencies', 'blocked_dev_b'),
      ('dependency_overrides', 'blocked_override_b'),
    ]) {
      final row = violations.singleWhere(
        (row) =>
            row['message'] ==
            'Dependency $name in $section at packages/b/ is denied.',
      );
      expect(
        row['path'],
        'packages/b/${section == 'dependency_overrides' ? 'pubspec_overrides.yaml' : 'pubspec.yaml'}',
      );
      expect(
        row['rule_pointer'],
        '/external_dependencies/packages/1/$section/allow',
      );
    }
    expect(
      jsonObjects(jsonObject(report.payload['facts'])['edges'])
          .map((row) => [row['project_id'], row['source']]),
      [
        ['b', 'packages/b/lib/main.dart'],
      ],
    );
    expect(
      jsonObjects(jsonObject(report.payload['coverage'])['projects'])
          .map((row) => [row['project_id'], row['status']]),
      [
        ['a', 'partial'],
        ['b', 'complete'],
        ['c', 'partial'],
      ],
    );
    for (final row in jsonObjects(
      jsonObject(report.payload['coverage'])['files'],
    )) {
      expect(row['assignment'], 'failed');
      expect(row['analysis'], 'partial');
      expect(row['discovery_complete'], false);
      expect(row['unresolved_project_ids'], ['a', 'c']);
    }
    expect(jsonObjects(report.payload['tool_errors']), isEmpty);
    expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
  });
  for (final mode in [
    'stable',
    'conflict',
    'late retarget',
    'late read fault',
  ]) {
    test('selected manifest aliases preserve original routes through $mode', () async {
      final retarget = mode == 'conflict';
      final lateRetarget = mode == 'late retarget';
      final readFault = mode == 'late read fault';
      final root = await projectsFixture();
      const declarations =
          'dependencies: {blocked: any}\n'
          'dev_dependencies: {blocked_dev: any}\n';
      final first = File(p.join(root.path, 'configs', 'selected-first.yaml'));
      final second = File(p.join(root.path, 'configs', 'selected-second.yaml'));
      final bytes =
          '${await File(p.join(root.path, 'packages', 'a', 'pubspec.yaml')).readAsString()}$declarations';
      await first.writeAsString(bytes);
      await second.writeAsString(bytes);
      final shared = Link(p.join(root.path, 'configs', 'selected.yaml'))
        ..createSync('selected-first.yaml');
      for (final id in ['a', 'c']) {
        final manifest = File(
          p.join(root.path, 'packages', id, 'pubspec.yaml'),
        );
        await manifest.delete();
        Link(manifest.path)
            .createSync(p.join('..', '..', 'configs', 'selected.yaml'));
      }
      final mapping = File(
        p.join(root.path, 'packages', 'c', '.dart_tool', 'package_config.json'),
      );
      await mapping.writeAsString(
        (await mapping.readAsString()).replaceFirst('package_c', 'package_a'),
      );
      final independent = File(
        p.join(root.path, 'packages', 'b', 'pubspec.yaml'),
      );
      await independent.writeAsString(
        '${await independent.readAsString()}$declarations',
      );
      final policy = File('${root.path}/architecture.yaml');
      await policy.writeAsString(
        '${(await policy.readAsString()).replaceFirst('scope: [packages/]', 'scope: [packages/a/lib/, packages/b/lib/, packages/c/lib/]')}\nexternal_dependencies:\n  packages:\n'
        '    - {project: a, root: packages/a/, dependencies: {allow: []}, dev_dependencies: {allow: []}}\n'
        '    - {project: b, root: packages/b/, dependencies: {allow: []}, dev_dependencies: {allow: []}}\n'
        '    - {project: c, root: packages/c/, dependencies: {allow: []}, dev_dependencies: {allow: []}}\n',
      );
      final attempts = <(String, String, String)>[];
      var current = '';
      final native = _NativeFiles();
      void traceRead(String path, File file) {
        attempts.add((
          current,
          p.normalize(path),
          file.resolveSymbolicLinksSync(),
        ));
        if (readFault &&
            current == 'recheck' &&
            p.equals(
              path,
              p.join(root.path, 'packages', 'a', 'pubspec.yaml'),
            )) {
          throw FileSystemException('Selected recheck failed.', path);
        }
      }

      final report = await IOOverrides.runZoned(
        () => runZoned(
          () =>
              Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                  .check(RepositorySelection(root.path)),
          zoneValues: {
            #archwayBeforeProjectInspection: (String id) {
              current = id;
              if (retarget && id == 'c') {
                shared.updateSync('selected-second.yaml');
              }
            },
            #archwayBeforeInputRecheck: () {
              current = 'recheck';
              shared.updateSync(
                lateRetarget ? 'selected-second.yaml' : 'selected-first.yaml',
              );
              if (readFault) {
                independent.writeAsStringSync('$bytes\n');
              }
            },
          },
        ),
        createFile: (path) {
          final file = native.createFile(path);
          return p.basename(path) == 'pubspec.yaml'
              ? _SourceReadFile(
                  file,
                  null,
                  attempt: () => traceRead(path, file),
                )
              : file;
        },
      );
      final identity = jsonObject(report.payload['input_identity']);
      for (final id in ['a', 'b', 'c']) {
        final path = p.join(root.path, 'packages', id, 'pubspec.yaml');
        expect(
          attempts,
          contains((
            id,
            path,
            id == 'b'
                ? independent.path
                : retarget && id == 'c'
                ? second.path
                : first.path,
          )),
        );
        expect(
          attempts,
          contains((
            'recheck',
            path,
            id == 'b'
                ? independent.path
                : lateRetarget
                ? second.path
                : first.path,
          )),
        );
      }
      expect(first.readAsStringSync(), bytes);
      expect(second.readAsStringSync(), bytes);
      expect(
        shared.targetSync(),
        lateRetarget ? 'selected-second.yaml' : 'selected-first.yaml',
      );
      expect(identity['rechecked'], !readFault);
      expect(identity['atomic_snapshot'], false);
      expect(report.status, mode == 'stable' ? 'negative' : 'incomplete');
      expect(report.payload['analysis_complete'], mode == 'stable');
      expect(
        jsonObjects(report.payload['tool_errors']).map((row) => row['code']),
        readFault ? ['INPUT_RECHECK_FAILED'] : <String>[],
      );
      final violations = jsonObjects(report.payload['violations']);
      final eligible = retarget ? ['b'] : ['a', 'b', 'c'];
      expect(violations, hasLength(retarget ? 3 : 9));
      expect(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .map((row) => row['project_id']),
        eligible,
      );
      for (final (id, index) in [('a', 0), ('b', 1), ('c', 2)]) {
        final rows = violations
            .where((row) => row['project_id'] == id)
            .toList();
        if (!eligible.contains(id)) {
          expect(rows, isEmpty);
          continue;
        }
        expect(
          rows.map((row) => row['code']),
          unorderedEquals([
            'DEPENDENCY_NOT_ALLOWED',
            'PACKAGE_DEPENDENCY_NOT_ALLOWED',
            'PACKAGE_DEPENDENCY_NOT_ALLOWED',
          ]),
        );
        final source = rows.singleWhere(
          (row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED',
        );
        expect(source['path'], 'packages/$id/lib/main.dart');
        for (final (section, name) in [
          ('dependencies', 'blocked'),
          ('dev_dependencies', 'blocked_dev'),
        ]) {
          final row = rows.singleWhere(
            (row) =>
                row['message'] ==
                'Dependency $name in $section at packages/$id/ is denied.',
          );
          expect(row['path'], 'packages/$id/pubspec.yaml');
          expect(
            row['rule_pointer'],
            '/external_dependencies/packages/$index/$section/allow',
          );
        }
      }
      if (retarget || lateRetarget) {
        expect(
          identity['changed_inputs'],
          contains(
            equals({'kind': 'repository', 'path': 'packages/a/pubspec.yaml'}),
          ),
        );
        expect(
          identity['changed_inputs'],
          contains(
            equals({'kind': 'repository', 'path': 'packages/c/pubspec.yaml'}),
          ),
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .map((row) => row['code'])
              .toSet(),
          retarget
              ? {'INPUT_CHANGED', 'ANALYSIS_CONTEXT_DISCOVERY_FAILED'}
              : {'INPUT_CHANGED'},
        );
      } else if (readFault) {
        expect(
          identity['changed_inputs'],
          contains(
            equals({'kind': 'repository', 'path': 'packages/b/pubspec.yaml'}),
          ),
        );
        expect(
          jsonObjects(report.payload['unknowns']).map((row) => row['code']),
          everyElement('INPUT_CHANGED'),
        );
      } else {
        expect(identity['changed_inputs'], isEmpty);
        expect(report.payload['unknowns'], isEmpty);
      }
      // Both original routes must be read even though the public table stores
      // their shared canonical baseline only once.
      expect(
        jsonObjects(identity['inputs']).where(
          (row) =>
              jsonObject(row['location'])['path'] ==
              'configs/selected-first.yaml',
        ),
        hasLength(1),
      );
      for (final id in ['a', 'c']) {
        expect(
          identity['aliases'],
          contains(
            equals({
              'observed_file_uri': File(
                p.join(root.path, 'packages', id, 'pubspec.yaml'),
              ).uri.toString(),
              'canonical_file_uri': (retarget && id == 'c' ? second : first).uri
                  .toString(),
            }),
          ),
        );
      }
      for (final project in jsonObjects(
        jsonObject(report.payload['coverage'])['projects'],
      )) {
        expect(
          project['status'],
          retarget && project['project_id'] != 'b' ? 'partial' : 'complete',
        );
      }
      for (final row in jsonObjects(
        jsonObject(report.payload['coverage'])['files'],
      )) {
        expect(row['discovery_complete'], !retarget);
        expect(
          row['unresolved_project_ids'],
          retarget ? ['a', 'c'] : <String>[],
        );
        expect(row['assignment'], retarget ? 'failed' : 'assigned');
        expect(row['analysis'], retarget ? 'partial' : 'complete');
      }
      expectConservation(report.payload, expectedPaths: projectPaths);
    });
  }
  for (final (fileName, present) in [
    ('pubspec.yaml', true),
    ('pubspec_overrides.yaml', true),
    ('pubspec_overrides.yaml', false),
  ]) {
    test(
      'selected $fileName ${present ? 'present' : 'absent'} rechecks after SDK failure retain completed declarations',
      () async {
        final section = fileName == 'pubspec.yaml'
            ? 'dependencies'
            : 'dependency_overrides';
        final root = await dartFixture();
        final manifest = File(p.join(root.path, fileName));
        final original =
            '${await manifest.exists() ? await manifest.readAsString() : ''}$section: {kept: null}\n';
        if (present) await manifest.writeAsString(original);
        final policy = File('${root.path}/architecture.yaml');
        await policy.writeAsString(
          '${await policy.readAsString()}\nexternal_dependencies:\n  packages:\n'
          '    - {project: app, root: ./, $section: {allow: []}}\n',
        );
        var rechecking = false;
        var launches = 0;
        final attempts = <bool>[];
        final native = _NativeFiles();
        final report = await IOOverrides.runZoned(
          () => runZoned(
            () => Inspection(
              startProcess:
                  (
                    executable,
                    arguments, {
                    required workingDirectory,
                    required environment,
                  }) async {
                    launches++;
                    expect(attempts, present ? [false] : isEmpty);
                    throw StateError('Selected SDK preflight failed.');
                  },
              bindings: InspectionBindings([dartAdapterBinding]),
            ).check(RepositorySelection(root.path)),
            zoneValues: {
              #archwayBeforeInputRecheck: () {
                rechecking = true;
                manifest.writeAsStringSync('$original\n');
              },
            },
          ),
          createFile: (path) {
            final file = native.createFile(path);
            return p.equals(path, manifest.path)
                ? _SourceReadFile(
                    file,
                    null,
                    attempt: () => attempts.add(rechecking),
                  )
                : file;
          },
        );
        expect(launches, 1);
        if (present) expect(attempts, containsAllInOrder([false, true]));
        expect(report.status, 'incomplete');
        expect(report.payload['analysis_complete'], false);
        final violations = jsonObjects(report.payload['violations']);
        expect(violations, hasLength(present ? 1 : 0));
        for (final violation in violations) {
          expect(violation['code'], 'PACKAGE_DEPENDENCY_NOT_ALLOWED');
          expect(violation['path'], fileName);
          expect(violation['project_id'], 'app');
          expect(
            violation['rule_pointer'],
            '/external_dependencies/packages/0/$section/allow',
          );
          expect(
            violation['message'],
            'Dependency kept in $section at ./ is denied.',
          );
          expect(violation['source_range'], isNull);
        }
        expect(
          jsonObjects(report.payload['tool_errors']).map((row) => row['code']),
          ['DART_SDK_UNAVAILABLE'],
        );
        expect(
          jsonObjects(report.payload['unknowns'])
              .map((row) => [row['code'], row['path']]),
          contains(equals(['INPUT_CHANGED', fileName])),
        );
        final identity = jsonObject(report.payload['input_identity']);
        expect(identity['rechecked'], true);
        if (!present) {
          expect(
            jsonObjects(identity['inputs']),
            contains(
              allOf(
                containsPair('location', {
                  'kind': 'repository',
                  'path': fileName,
                }),
                containsPair('presence', 'absent'),
                containsPair('hash', null),
              ),
            ),
          );
        }
        expect(
          identity['changed_inputs'],
          contains(equals({'kind': 'repository', 'path': fileName})),
        );
        expect(
          jsonObjects(jsonObject(report.payload['facts'])['edges']),
          isEmpty,
        );
        expectConservation(report.payload);
      },
    );
  }
  test(
    'inactive package rules preserve checks and manifest read attempts',
    () async {
      final root = await dartFixture(
        main: "import '../core/private.dart'; import 'dart:io';",
      );
      final policy = File('${root.path}/architecture.yaml');
      final original = await policy.readAsString();
      Map<String, Object?>? expected;
      List<String>? expectedAttempts;
      for (final suffix in [
        '',
        '\nexternal_dependencies: {}\n',
        '\nexternal_dependencies: {modules: {}}\n',
        '\nexternal_dependencies: {modules: {app: {}}}\n',
        '\nexternal_dependencies: {modules: {app: {deny: []}}}\n',
      ]) {
        await policy.writeAsString('$original$suffix');
        final attempts = <String>[];
        final native = _NativeFiles();
        final report = await IOOverrides.runZoned(
          () =>
              Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                  .check(RepositorySelection(root.path)),
          createFile: (path) {
            final file = native.createFile(path);
            return p.basename(path) == 'pubspec.yaml'
                ? _SourceReadFile(
                    file,
                    null,
                    attempt: () => attempts.add(p.normalize(path)),
                  )
                : file;
          },
        );
        expect(report.status, 'negative');
        final payload = jsonObject(jsonDecode(jsonEncode(report.payload)));
        final identity = jsonObject(payload['input_identity']);
        identity['inputs'] = jsonObjects(identity['inputs'])
            .where((row) => row['kind'] != 'policy')
            .toList();
        attempts.sort();
        expected ??= payload;
        expectedAttempts ??= attempts;
        expect(payload, expected, reason: suffix);
        expect(attempts, expectedAttempts, reason: suffix);
        expect(attempts, isNotEmpty);
      }
    },
  );
  test('delivered cancellation retains overlapping candidates and aggregate conservation', () async {
    final root = await siblingContextFixture();
    await File('${root.path}/a/lib/entry.dart')
        .writeAsString("library shared; part 'helper.dart';\n");
    await File('${root.path}/a/lib/helper.dart')
        .writeAsString('part of shared; const offset = 10;\n');
    await File('${root.path}/architecture.yaml').writeAsString('''version: 4
subsystems: []
projects:
  - id: p
    adapter: dart
    package_roots: [a/]
  - id: q
    adapter: dart
    package_roots: [a/]
scope: [a/lib/helper.dart]
exclude: []
nodes:
  - id: supported
    responsibility: Local library and part
    owns: [a/lib/entry.dart, a/lib/helper.dart]
    allows: []
    public: []
''');
    for (final cancel in [false, true]) {
      final signal = Completer<void>();
      Timer? delivery;
      var readReached = false;
      final native = _NativeFiles();
      final helper = p.join(root.path, 'a', 'lib', 'helper.dart');
      final report = await IOOverrides.runZoned(
        () => Inspection(
          cancelled: signal.future,
          bindings: InspectionBindings([dartAdapterBinding]),
        ).check(RepositorySelection(root.path)),
        createFile: (path) {
          final file = native.createFile(path);
          if (!p.equals(path, helper)) return file;
          return _SourceReadFile(file, () {
            if (readReached) return;
            readReached = true;
            // Corpus observation reads asynchronously. The real synchronous
            // compiler source read queues delivery for its named owner await.
            if (cancel) delivery = Timer(Duration.zero, signal.complete);
          });
        },
      );
      expect(readReached, true);
      delivery?.cancel();
      final files = jsonObjects(
        jsonObject(report.payload['coverage'])['files'],
      );
      final projects = jsonObjects(
        jsonObject(report.payload['coverage'])['projects'],
      );
      expect(files, hasLength(1));
      expect(files.single['assignment'], 'ambiguous');
      expect(files.single['analysis'], 'partial');
      expect(
        jsonObjects(files.single['candidates']).map((c) => c['project_id']),
        ['p', 'q'],
      );
      final edges = jsonObjects(jsonObject(report.payload['facts'])['edges']);
      expect(
        edges.map((edge) => edge['project_id']),
        cancel ? ['p'] : ['p', 'q'],
      );
      expect(
        edges.every(
          (edge) =>
              edge['kind'] == 'part_of' &&
              jsonObject(edge['resolution'])['kind'] == 'local',
        ),
        true,
      );
      for (final project in projects) {
        expect(project['files'], 1);
        expect(project['analyzed_files'], 1);
      }
      expectConservation(report.payload, expectedPaths: ['a/lib/helper.dart']);
      expect(jsonObject(report.payload['input_identity'])['rechecked'], true);
      if (cancel) {
        expect(signal.isCompleted, true);
        expect(projects.map((project) => project['status']), [
          'complete',
          'partial',
        ]);
        expect(
          jsonObjects(report.payload['tool_errors'])
              .map((issue) => issue['code']),
          contains('INSPECTION_CANCELLED'),
        );
      }
    }
  });
  final schema = ContractSchema(
    jsonObject(
      jsonDecode(
        File('contracts/json/public-result.schema.json').readAsStringSync(),
      ),
    ),
  );
  test('raw conflicts withhold the sole closing module edge and retain an independent cycle', () async {
    final root = await projectsFixture();
    final policy = File('${root.path}/architecture.yaml');
    final prefix = policy.readAsStringSync().split('nodes:').first;
    await policy.writeAsString('''${prefix}nodes:
  - {id: x, responsibility: X, owns: [packages/a/lib/private.dart, packages/b/lib/main.dart, packages/c/lib/open.dart], allows: [], public: []}
  - {id: y, responsibility: Y, owns: [packages/a/lib/main.dart, packages/b/lib/private.dart, packages/c/lib/target.dart], allows: [], public: []}
  - {id: u, responsibility: U, owns: [packages/c/lib/main.dart], allows: [], public: []}
  - {id: v, responsibility: V, owns: [packages/c/lib/private.dart], allows: [], public: []}
forbidden_reachability:
  unsupported:
    from: [{path: packages/b/lib/main.dart}]
    to: [{path: packages/b/lib/private.dart}]
  independent:
    from: [{path: packages/c/lib/main.dart}]
    to: [{path: packages/c/lib/private.dart}]
''');
    await File('${root.path}/packages/c/lib/private.dart')
        .writeAsString("import 'main.dart';\n");
    await File('${root.path}/packages/c/lib/open.dart')
        .writeAsString("import 'target.dart';\n");
    await File('${root.path}/packages/c/lib/target.dart')
        .writeAsString('class Target {}\n');
    final shared = File('${root.path}/configs/shared.yaml');
    final original = shared.readAsStringSync();
    final report = await checkBetweenProjects(
      root,
      beforeSecond: () => shared.writeAsStringSync('$original\n'),
      beforeThird: () => shared.writeAsStringSync(original),
    );
    expect(report.status, 'incomplete');
    final payload = report.payload;
    final cycles = jsonObjects(payload['violations'])
        .where((row) => row['code'] == 'MODULE_DEPENDENCY_CYCLE');
    expect(cycles.map((row) => row['message']), [
      'Module dependency cycle: u → v → u. Edges: "packages/c/lib/main.dart":1:1-1:25; "packages/c/lib/private.dart":1:1-1:20.',
    ]);
    final reach = jsonObjects(payload['violations'])
        .where((row) => row['code'] == 'REACHABILITY_FORBIDDEN')
        .toList();
    expect(reach, hasLength(1));
    expect(reach.single['rule_pointer'], '/forbidden_reachability/independent');
    expect(reach.single['path'], 'packages/c/lib/main.dart');
    expect(reach.single['project_id'], 'c');
    expect(reach.single['source_range'], {
      'path': 'packages/c/lib/main.dart',
      'start': {'line': 1, 'column': 1},
      'end': {'line': 1, 'column': 25},
    });
    expect(
      reach.single['message'],
      startsWith(
        'Forbidden reachability rule "independent": "packages/c/lib/main.dart" → "packages/c/lib/private.dart". Edges: "packages/c/lib/main.dart":1:1-1:25 (project "c", context ',
      ),
    );
    final edges = jsonObjects(jsonObject(payload['facts'])['edges']);
    expect(edges, hasLength(3));
    expect(edges.every((row) => row['project_id'] == 'c'), true);
    expect(
      edges.any((row) => row['source'] == 'packages/c/lib/open.dart'),
      true,
    );
    expect(
      jsonObjects(payload['unknowns'])
          .any((row) => row['code'] == 'INPUT_CHANGED'),
      true,
    );
    expectConservation(
      payload,
      expectedPaths: [
        ...projectPaths,
        'packages/c/lib/open.dart',
        'packages/c/lib/target.dart',
      ]..sort(),
    );
  });

  test('conflicting shared bytes invalidate both suppliers even when final bytes match the first', () async {
    final root = await projectsFixture();
    final shared = File('${root.path}/configs/shared.yaml');
    final original = shared.readAsStringSync();
    final report = await checkBetweenProjects(
      root,
      beforeSecond: () => shared.writeAsStringSync('$original\n'),
      beforeThird: () => shared.writeAsStringSync(original),
    );
    expect(shared.readAsStringSync(), original);
    expect(report.status, 'incomplete');
    expectConflict(report.payload);
    final changed = jsonObjects(report.payload['unknowns'])
        .where((row) => row['code'] == 'INPUT_CHANGED')
        .single;
    expect(jsonObject(report.payload['input_identity'])['changed_inputs'], [
      {'kind': 'repository', 'path': 'configs/shared.yaml'},
    ]);
    expect(changed['path'], 'configs/shared.yaml');
    expect(
      changed['message'],
      'Input configs/shared.yaml: earlier observations conflict (projects: a, b); final revalidation changed an original observation.',
    );
    expect(changed['recovery_hints'], [
      'Restore one stable input for the recorded suppliers and run check again.',
    ]);
  });
  test(
    'each changed resource names only its own conflicting suppliers',
    () async {
      final root = await projectsFixture(includeIndependentPackage: true);
      for (final path in [
        'lib/main.dart',
        'lib/private.dart',
        'pubspec.yaml',
        '.dart_tool/package_config.json',
      ]) {
        final source = File('${root.path}/packages/c/$path');
        final target = File('${root.path}/packages/e/$path');
        await target.parent.create(recursive: true);
        await target.writeAsString(
          source.readAsStringSync().replaceAll('package_c', 'package_e'),
        );
      }
      final policy = File('${root.path}/architecture.yaml');
      await policy.writeAsString(
        policy
            .readAsStringSync()
            .replaceFirst(
              'projects:\n',
              'projects:\n  - {id: e, adapter: dart, package_roots: [packages/e/]}\n',
            )
            .replaceFirst(
              'owns: [packages/a/lib/main.dart',
              'owns: [packages/e/lib/main.dart, packages/a/lib/main.dart',
            )
            .replaceFirst(
              'owns: [packages/a/lib/private.dart',
              'owns: [packages/e/lib/private.dart, packages/a/lib/private.dart',
            ),
      );
      final first = File('${root.path}/configs/shared.yaml');
      final second = File('${root.path}/configs/second.yaml');
      await second.writeAsString('{}');
      for (final id in ['c', 'e']) {
        await File('${root.path}/packages/$id/analysis_options.yaml')
            .writeAsString('include: ../../configs/second.yaml\n');
      }
      final inspected = <String>[];
      final report = await runZoned(
        () =>
            Inspection(bindings: InspectionBindings([dartAdapterBinding]))
                .check(RepositorySelection(root.path)),
        zoneValues: {
          #archwayBeforeProjectInspection: (String id) {
            inspected.add(id);
            if (id == 'b') {
              first.writeAsStringSync('{}\n');
            }
            if (id == 'c') {
              first.writeAsStringSync('{}');
            }
            if (id == 'e') {
              second.writeAsStringSync('{}\n');
            }
          },
        },
      );
      expect(inspected, ['a', 'b', 'c', 'd', 'e']);
      expect(report.status, 'incomplete');
      final payload = report.payload;
      expect(payload['tool_errors'], isEmpty);
      expect(
        jsonObjects(payload['unknowns'])
            .where((row) => row['code'] == 'INPUT_CHANGED')
            .map((row) => [row['path'], row['message'], row['recovery_hints']]),
        [
          [
            'configs/second.yaml',
            'Input configs/second.yaml: earlier observations conflict (projects: c, e); final revalidation changed an original observation.',
            [
              'Restore one stable input for the recorded suppliers and run check again.',
            ],
          ],
          [
            'configs/shared.yaml',
            'Input configs/shared.yaml: earlier observations conflict (projects: a, b); final revalidation changed an original observation.',
            [
              'Restore one stable input for the recorded suppliers and run check again.',
            ],
          ],
        ],
      );
      expect(jsonObject(payload['input_identity'])['changed_inputs'], [
        {'kind': 'repository', 'path': 'configs/second.yaml'},
        {'kind': 'repository', 'path': 'configs/shared.yaml'},
      ]);
      expect(jsonObject(payload['input_identity'])['rechecked'], true);
      expect(first.readAsStringSync(), '{}');
      expect(second.readAsStringSync(), '{}\n');
      expect(
        jsonObjects(jsonObject(payload['facts'])['edges']).map(
          (row) => [
            row['project_id'],
            row['source'],
            jsonObject(row['resolution'])['path'],
          ],
        ),
        [
          ['d', 'lib/app/main.dart', 'lib/core/private.dart'],
        ],
      );
      expect(
        jsonObjects(payload['violations'])
            .map((row) => [row['project_id'], row['path'], row['code']]),
        [
          ['d', 'lib/app/main.dart', 'DEPENDENCY_NOT_ALLOWED'],
        ],
      );
    },
  );
  test('parent absence remains evidence when the compiler subsequently reads the new source', () async {
    final root = await dartFixture(
      policy: dartPolicy
          .replaceFirst('scope: [lib/]', 'scope: [lib/, lib/new.dart]')
          .replaceFirst('owns: [lib/core/]', 'owns: []'),
    );
    final appeared = File('${root.path}/lib/new.dart');
    final report = await Inspection(
      startProcess:
          (
            executable,
            arguments, {
            required workingDirectory,
            required environment,
          }) async {
            if (arguments.contains('--version')) {
              appeared.writeAsStringSync('class Added {}');
            }
            return Process.start(
              executable,
              arguments,
              workingDirectory: workingDirectory,
              environment: environment,
              includeParentEnvironment: false,
            );
          },
      bindings: InspectionBindings([dartAdapterBinding]),
    ).check(RepositorySelection(root.path));
    final payload = report.payload;
    expect(report.status, 'incomplete');
    expect(jsonObject(payload['input_identity'])['rechecked'], true);
    expect(
      jsonObject(payload['input_identity'])['changed_inputs'],
      contains(equals({'kind': 'repository', 'path': 'lib/new.dart'})),
    );
    expect(
      jsonObject(payload['input_identity'])['inputs'],
      contains(
        allOf(
          containsPair('location', {
            'kind': 'repository',
            'path': 'lib/new.dart',
          }),
          containsPair('presence', 'absent'),
          containsPair('hash', null),
        ),
      ),
    );
    expect(jsonObject(payload['facts'])['edges'], isEmpty);
    expect(jsonObjects(payload['violations']).single['code'], 'SOURCE_UNOWNED');
    expect(payload['observed'], {'files': 2, 'analyzed_files': 2, 'edges': 0});
    for (final row in jsonObjects(jsonObject(payload['coverage'])['files'])) {
      expect(row['assignment'], 'failed');
      expect(row['analysis'], 'partial');
      expect(row['unresolved_project_ids'], ['app']);
    }
    expectConservation(payload);
  });

  test('an independent Dart package retains its violation through shared-input conflicts', () async {
    final root = await projectsFixture(includeIndependentPackage: true);
    final shared = File('${root.path}/configs/shared.yaml');
    final original = shared.readAsStringSync();
    final report = await checkBetweenProjects(
      root,
      beforeSecond: () => shared.writeAsStringSync('$original\n'),
      beforeThird: () => shared.writeAsStringSync(original),
    );
    final payload = report.payload;
    expect(report.status, 'incomplete');
    expect(payload['tool_errors'], isEmpty);
    expect(payload['observed'], {'files': 8, 'analyzed_files': 8, 'edges': 2});
    expect(
      jsonObjects(jsonObject(payload['facts'])['edges'])
          .map((e) => e['project_id'])
          .toSet(),
      {'c', 'd'},
    );
    expect(
      jsonObjects(payload['violations']).map((e) => e['project_id']).toSet(),
      {'c', 'd'},
    );
    for (final file in jsonObjects(jsonObject(payload['coverage'])['files'])) {
      if (!(file['path'] as String).startsWith('lib/')) {
        continue;
      }
      expect(file['assignment'], 'failed');
      expect(file['analysis'], 'partial');
      expect(file['project_id'], isNull);
      expect(file['discovery_complete'], false);
      expect(file['unresolved_project_ids'], ['a', 'b']);
    }
    expect(jsonObject(payload['input_identity'])['rechecked'], true);
    expectConservation(
      payload,
      expectedPaths: [
        'lib/app/main.dart',
        'lib/core/private.dart',
        ...projectPaths,
      ],
    );
  });

  test('cross-project alias disagreement invalidates both suppliers with equal target bytes', () async {
    final root = await projectsFixture();
    final shared = File('${root.path}/configs/shared.yaml');
    final original = shared.readAsStringSync();
    shared.deleteSync();
    File('${root.path}/configs/first.yaml').writeAsStringSync(original);
    File('${root.path}/configs/second.yaml').writeAsStringSync(original);
    final alias = Link(shared.path)..createSync('first.yaml');
    final report = await checkBetweenProjects(
      root,
      beforeSecond: () => alias.updateSync('second.yaml'),
      beforeThird: () => alias.updateSync('first.yaml'),
    );
    expect(report.status, 'incomplete');
    expectConflict(report.payload);
    expect(
      jsonObject(report.payload['input_identity'])['aliases'],
      contains(
        equals({
          'observed_file_uri': shared.uri.toString(),
          'canonical_file_uri': File('${root.path}/configs/first.yaml').uri
              .toString(),
        }),
      ),
    );
  });

  test('file-to-directory conflict cannot restore discovery by restoring the original file', () async {
    final root = await projectsFixture();
    final shared = File('${root.path}/configs/shared.yaml');
    final original = shared.readAsStringSync();
    final report = await checkBetweenProjects(
      root,
      beforeSecond: () {
        shared.deleteSync();
        Directory(shared.path).createSync();
      },
      beforeThird: () {
        Directory(shared.path).deleteSync();
        shared.writeAsStringSync(original);
      },
    );
    final payload = report.payload;
    expect(report.status, 'incomplete');
    expect(payload['analysis_complete'], false);
    expect(jsonObject(payload['input_identity'])['rechecked'], true);
    expect(jsonObject(payload['input_identity'])['atomic_snapshot'], false);
    expect(
      jsonObject(payload['input_identity'])['changed_inputs'],
      contains(equals({'kind': 'repository', 'path': 'configs/shared.yaml'})),
    );
    expect(
      jsonObjects(jsonObject(payload['facts'])['edges']).single['project_id'],
      'c',
    );
    expect(jsonObjects(payload['violations']).single['project_id'], 'c');
    expect(payload['observed'], {'files': 6, 'analyzed_files': 4, 'edges': 1});
    for (final row in jsonObjects(jsonObject(payload['coverage'])['files'])) {
      final id = (row['path'] as String).split('/')[1];
      expect(
        jsonObjects(row['candidates']).map((c) => c['project_id']),
        id == 'b' ? <String>[] : [id],
      );
      expect(row['analysis'], id == 'b' ? 'not_attempted' : 'partial');
      expect(row['assignment'], 'failed');
      expect(row['discovery_complete'], false);
      expect(row['unresolved_project_ids'], ['a', 'b']);
    }
    expect(
      jsonObjects(payload['tool_errors'])
          .map((e) => [e['code'], e['project_id']]),
      [
        ['DART_ANALYSIS_FAILED', 'b'],
        ['DART_OPTIONS_INVALID', 'b'],
      ],
    );
    expect(jsonObjects(payload['tool_errors']).last, {
      'code': 'DART_OPTIONS_INVALID',
      'severity': 'error',
      'message':
          'Dart options include readAsStringSync: FileSystemException: Native input is not a file, path = ${shared.uri}. Include chain: ${root.uri}packages/b/analysis_options.yaml:1:10 --../../configs/shared.yaml--> ${shared.uri}.',
      'rule_pointer': null,
      'source_range': {
        'path': 'packages/b/analysis_options.yaml',
        'start': {'line': 1, 'column': 10},
        'end': {'line': 1, 'column': 35},
      },
      'project_id': 'b',
      'path': 'packages/b/analysis_options.yaml',
      'recovery_hints': [
        'Check that the included target is a readable regular UTF-8 file and check access permissions outside check, then rerun check.',
      ],
    });
    expectConservation(payload, expectedPaths: projectPaths);
  });

  test('a recheck I/O failure remains incomplete while later changed inputs and findings survive', () async {
    final root = await dartFixture();
    final report = await runZoned(
      () => checkPhysical(root, 2),
      zoneValues: {
        #archwayBeforeInputRecheck: () {
          File('${root.path}/lib/app/main.dart').deleteSync();
          Link('${root.path}/lib/app/main.dart').createSync('main.dart');
          File('${root.path}/lib/core/private.dart')
              .writeAsStringSync('class Changed {}');
        },
      },
    );
    final payload = jsonObject(report['payload']);
    expect(report['status'], 'incomplete');
    expect(payload['analysis_complete'], false);
    expect(jsonObject(payload['input_identity'])['rechecked'], false);
    expect(jsonObject(payload['input_identity'])['atomic_snapshot'], false);
    expect(
      jsonObject(payload['input_identity'])['changed_inputs'],
      contains(equals({'kind': 'repository', 'path': 'lib/core/private.dart'})),
    );
    expect(
      jsonObjects(payload['tool_errors']).map((d) => d['code']),
      contains('INPUT_RECHECK_FAILED'),
    );
    expect(
      jsonObjects(payload['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
    expect(payload['observed'], {'files': 2, 'analyzed_files': 2, 'edges': 1});
    expectConservation(payload);
  });

  test('an unreadable selected directory is a corpus gap, not an empty clean region', () async {
    final root = await dartFixture(
      policy: dartPolicy
          .replaceFirst('package_roots: [./]', 'package_roots: [lib/]')
          .replaceFirst('scope: [lib/]', 'scope: [lib/, unreadable/]'),
    );
    final gap = await Directory('${root.path}/unreadable').create();
    await File('${gap.path}/hidden.dart').writeAsString('class Added {}');
    expect((await Process.run('/bin/chmod', ['000', gap.path])).exitCode, 0);
    try {
      var unreadable = false;
      try {
        await gap.list().toList();
      } on FileSystemException catch (error) {
        expect(error.osError?.errorCode, 13);
        unreadable = true;
      }
      if (!unreadable) {
        markTestSkipped('This process can bypass directory read permissions.');
        return;
      }
      final report = await checkPhysical(root, 2);
      final payload = jsonObject(report['payload']);
      expect(report['status'], 'incomplete');
      expect(payload['analysis_complete'], false);
      expect(
        jsonObjects(payload['unknowns']).map((d) => d['code']),
        contains('CORPUS_ENUMERATION_FAILED'),
      );
      expect(jsonObject(payload['input_identity'])['rechecked'], true);
      expect(jsonObject(payload['input_identity'])['atomic_snapshot'], false);
      expect(jsonObject(payload['input_identity'])['changed_inputs'], isEmpty);
      expect(
        jsonObjects(payload['violations']).single['code'],
        'DEPENDENCY_NOT_ALLOWED',
      );
      expect(payload['observed'], {
        'files': 2,
        'analyzed_files': 2,
        'edges': 1,
      });
      expectConservation(payload);
    } finally {
      expect((await Process.run('/bin/chmod', ['700', gap.path])).exitCode, 0);
    }
  }, skip: !Platform.isLinux);

  test(
    'CLI retains a qualified module cycle after final replay mutation',
    () async {
      final root = await dartFixture(policy: layeredPolicy);
      final closing = File('${root.path}/lib/core/private.dart');
      await closing.writeAsString("import '../app/main.dart';\n");
      final report = await runZoned(
        () => checkPhysical(root, 2),
        zoneValues: {
          #archwayBeforeInputRecheck: () =>
              closing.writeAsStringSync('class Changed {}\n'),
        },
      );
      expect(schema.errors(report), isEmpty);
      expect(report['status'], 'incomplete');
      final payload = jsonObject(report['payload']);
      expect(payload['analysis_complete'], false);
      expect(
        jsonObjects(payload['violations'])
            .where((row) => row['code'] == 'MODULE_DEPENDENCY_CYCLE')
            .map((row) => row['message']),
        [
          'Module dependency cycle: app → core → app. Edges: "lib/app/main.dart":1:1-1:31; "lib/core/private.dart":1:1-1:27.',
        ],
      );
      expect(jsonObject(payload['facts'])['edges'], hasLength(2));
      expect(jsonObject(payload['input_identity'])['rechecked'], true);
      expect(
        jsonObject(payload['input_identity'])['changed_inputs'],
        contains(
          equals({'kind': 'repository', 'path': 'lib/core/private.dart'}),
        ),
      );
      expect(
        jsonObjects(payload['unknowns'])
            .any((row) => row['code'] == 'INPUT_CHANGED'),
        true,
      );
      expectConservation(payload);
    },
  );

  final inputMutations = <(String, String, void Function(Directory))>[
    (
      'bytes',
      'lib/core/private.dart',
      (root) =>
          File('${root.path}/lib/core/private.dart')
              .writeAsStringSync('class Changed {}\n'),
    ),
    (
      'absent probe',
      'lib/app/missing.dart',
      (root) =>
          File('${root.path}/lib/app/missing.dart')
              .writeAsStringSync('class Added {}'),
    ),
    (
      'corpus inventory',
      'lib/app',
      (root) =>
          File('${root.path}/lib/app/new.dart')
              .writeAsStringSync('class Added {}'),
    ),
    (
      'config inventory',
      './',
      (root) => File('${root.path}/extra_options.yaml').writeAsStringSync('{}'),
    ),
    (
      'alias mapping',
      'analysis_options.yaml',
      (root) =>
          Link('${root.path}/analysis_options.yaml').updateSync('second.yaml'),
    ),
    (
      'included lint configuration',
      'nested.yaml',
      (root) =>
          File('${root.path}/nested.yaml')
              .writeAsStringSync('linter: {rules: [avoid_print]}\n'),
    ),
    (
      'disappearance',
      'lib/core/private.dart',
      (root) => File('${root.path}/lib/core/private.dart').deleteSync(),
    ),
  ];
  for (final (mutation, changedPath, change) in inputMutations) {
    test(
      'CLI preserves baseline findings after $mutation changes at final recheck',
      () async {
        final initiallyAbsent = mutation == 'absent probe';
        final root = await dartFixture(
          policy: layeredPolicy,
          main:
              "import '../core/private.dart';\n${initiallyAbsent ? "import './missing.dart';\n" : ''}",
        );
        for (final name in ['first.yaml', 'second.yaml']) {
          await File('${root.path}/$name').writeAsString('{}');
        }
        if (mutation == 'included lint configuration') {
          await File('${root.path}/first.yaml')
              .writeAsString('include: nested.yaml\n');
          await File('${root.path}/nested.yaml')
              .writeAsString('linter: {rules: [prefer_const_constructors]}\n');
        }
        await Link('${root.path}/analysis_options.yaml').create('first.yaml');
        final report = await runZoned(
          () => checkPhysical(root, 2),
          zoneValues: {#archwayBeforeInputRecheck: () => change(root)},
        );
        final payload = _expectChangedInputReport(
          report,
          schema: schema,
          changedPath: changedPath,
          expectedEdges: initiallyAbsent ? 2 : 1,
          initiallyAbsent: initiallyAbsent,
        );
        if (mutation == 'included lint configuration') {
          expect(payload['tool_errors'], isEmpty);
        }
        if (mutation == 'alias mapping') {
          expect(
            jsonObject(payload['input_identity'])['aliases'],
            contains(
              equals({
                'observed_file_uri': File('${root.path}/analysis_options.yaml')
                    .uri
                    .toString(),
                'canonical_file_uri': File('${root.path}/first.yaml').uri
                    .toString(),
              }),
            ),
          );
        }
        expect(payload['violations'], hasLength(1));
      },
    );
  }

  const validManifest = 'dependencies: {selected_blocked: any}\n';
  for (final (mutation, initialContents, removeManifest) in [
    ('bytes', validManifest, false),
    ('disappearance', validManifest, true),
    ('absent probe', null, false),
    ('invalid YAML', 'dependencies: {untrusted: any}\nbroken: [\n', false),
  ]) {
    test(
      'CLI preserves baseline findings after manifest $mutation changes at final recheck',
      () async {
        const changedPath = 'selected/pubspec.yaml';
        final root = await dartFixture(policy: layeredPolicy);
        final selected = File(p.join(root.path, 'selected', 'pubspec.yaml'));
        await selected.parent.create();
        final independent = File(p.join(root.path, 'pubspec.yaml'));
        await independent.writeAsString(
          '${await independent.readAsString()}dependencies: {kept: any}\n',
        );
        final policy = File('${root.path}/architecture.yaml');
        await policy.writeAsString(
          '${await policy.readAsString()}\nexternal_dependencies:\n  packages:\n'
          '    - {project: app, root: ./, dependencies: {allow: []}}\n'
          '    - {project: app, root: selected/, dependencies: {allow: []}}\n',
        );
        if (initialContents != null) {
          await selected.writeAsString(initialContents);
        }
        final initiallyAbsent = initialContents == null;
        final declarationFailed = initiallyAbsent || mutation == 'invalid YAML';
        var rechecking = false;
        final attempts = <bool>[];
        final native = _NativeFiles();
        final report = await runZoned(
          () => IOOverrides.runZoned(
            () => checkPhysical(root, 2),
            createFile: (path) {
              final file = native.createFile(path);
              return p.equals(path, selected.path)
                  ? _SourceReadFile(
                      file,
                      null,
                      attempt: () => attempts.add(rechecking),
                    )
                  : file;
            },
          ),
          zoneValues: {
            #archwayBeforeInputRecheck: () {
              rechecking = true;
              if (removeManifest) {
                selected.deleteSync();
              } else {
                selected.writeAsStringSync('dependencies: {late: any}\n');
              }
            },
          },
        );
        final payload = _expectChangedInputReport(
          report,
          schema: schema,
          changedPath: changedPath,
          expectedEdges: 1,
          initiallyAbsent: initiallyAbsent,
        );
        final declarations = jsonObjects(payload['violations'])
            .where((row) => row['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED');
        expect(
          declarations.map(
            (row) => [row['path'], row['rule_pointer'], row['message']],
          ),
          [
            [
              'pubspec.yaml',
              '/external_dependencies/packages/0/dependencies/allow',
              'Dependency kept in dependencies at ./ is denied.',
            ],
            if (!declarationFailed)
              [
                'selected/pubspec.yaml',
                '/external_dependencies/packages/1/dependencies/allow',
                'Dependency selected_blocked in dependencies at selected/ is denied.',
              ],
          ],
        );
        for (final row in declarations) {
          expect(row['project_id'], 'app');
          expect(row['source_range'], isNull);
        }
        expect(attempts, contains(initiallyAbsent));
        if (!initiallyAbsent && !removeManifest) {
          expect(attempts, containsAllInOrder([false, true]));
        }
        final failed = jsonObjects(
          payload['unknowns'],
        ).where((row) => row['code'] == 'PACKAGE_DEPENDENCY_ANALYSIS_FAILED');
        if (declarationFailed) {
          expect(failed, hasLength(1));
          expect(failed.single['path'], changedPath);
          expect(failed.single['project_id'], 'app');
          expect(
            failed.single['rule_pointer'],
            '/external_dependencies/packages/1/dependencies',
          );
        } else {
          expect(failed, isEmpty);
        }
      },
    );
  }
}

// The result assertion checks status, schema, changed route and preserved independent findings together.
// ignore: halstead-volume, number-of-parameters, source-lines-of-code
Map<String, Object?> _expectChangedInputReport(
  Map<String, Object?> report, {
  required ContractSchema schema,
  required String changedPath,
  required int expectedEdges,
  required bool initiallyAbsent,
}) {
  expect(report['status'], 'incomplete');
  expect(schema.errors(report), isEmpty);
  expect(
    jsonObjects(jsonObject(report['tool_versions'])['projects'])
        .single['runtime_version'],
    Platform.version.split(' ').first,
  );
  final payload = jsonObject(report['payload']);
  expect(payload['analysis_complete'], false);
  expect(payload['tool_errors'], isEmpty);
  expect(jsonObject(payload['input_identity'])['rechecked'], true);
  expect(jsonObject(payload['input_identity'])['atomic_snapshot'], false);
  expect(
    jsonObject(payload['input_identity'])['changed_inputs'],
    contains(equals({'kind': 'repository', 'path': changedPath})),
  );
  expect(
    jsonObjects(payload['unknowns']).map((d) => d['code']),
    contains('INPUT_CHANGED'),
  );
  expect(payload['observed'], {
    'files': 2,
    'analyzed_files': 2,
    'edges': expectedEdges,
  });
  final source = jsonObjects(payload['violations'])
      .singleWhere((row) => row['code'] == 'DEPENDENCY_NOT_ALLOWED');
  expect(source['code'], 'DEPENDENCY_NOT_ALLOWED');
  expect(source['rule_pointer'], '/nodes/0/allows');
  if (initiallyAbsent) {
    expect(
      jsonObject(payload['input_identity'])['inputs'],
      contains(
        allOf(
          containsPair('location', {'kind': 'repository', 'path': changedPath}),
          containsPair('presence', 'absent'),
          containsPair('hash', null),
        ),
      ),
    );
  }
  expectConservation(payload);
  return payload;
}

Future<Report> checkBetweenProjects(
  Directory root, {
  required void Function() beforeSecond,
  required void Function() beforeThird,
}) async {
  final inspected = <String>[];
  final report = await runZoned(
    () =>
        Inspection(bindings: InspectionBindings([dartAdapterBinding]))
            .check(RepositorySelection(root.path)),
    zoneValues: {
      #archwayBeforeProjectInspection: (String id) {
        inspected.add(id);
        if (id == 'b') {
          beforeSecond();
        }
        if (id == 'c') {
          beforeThird();
        }
      },
    },
  );
  expect(inspected, containsAllInOrder(['a', 'b', 'c']));
  return report;
}

// Prepare the three suppliers and their shared input as one consistent conflict fixture.
// ignore: source-lines-of-code, halstead-volume
Future<Directory> projectsFixture({
  bool includeIndependentPackage = false,
}) async {
  final root = await dartFixture();
  if (!includeIndependentPackage) {
    await Directory('${root.path}/lib').delete(recursive: true);
  }
  await Directory('${root.path}/configs').create();
  await File('${root.path}/configs/shared.yaml').writeAsString('{}');
  for (final id in ['a', 'b', 'c']) {
    final package = '${root.path}/packages/$id';
    await Directory('$package/lib').create(recursive: true);
    await Directory('$package/.dart_tool').create();
    await File('$package/lib/main.dart')
        .writeAsString("import './private.dart';\n");
    await File('$package/lib/private.dart').writeAsString('class Private {}');
    await File('$package/pubspec.yaml').writeAsString(
      'name: package_$id\nenvironment:\n  sdk: ">=3.13.0 <4.0.0"\n',
    );
    await File('$package/.dart_tool/package_config.json').writeAsString(
      jsonEncode({
        'configVersion': 2,
        'packages': [
          {
            'name': 'package_$id',
            'rootUri': '../',
            'packageUri': 'lib/',
            'languageVersion': '3.13',
          },
        ],
        'generator': 'pub',
        'generatorVersion': '3.13.3',
      }),
    );
    await File(
      '$package/analysis_options.yaml',
    ).writeAsString(id == 'c' ? '{}' : 'include: ../../configs/shared.yaml\n');
  }
  await File('${root.path}/architecture.yaml').writeAsString('''version: 4
subsystems: []
projects:
${includeIndependentPackage ? '  - {id: d, adapter: dart, package_roots: [lib/]}' : ''}
  - {id: c, adapter: dart, package_roots: [packages/c/]}
  - {id: b, adapter: dart, package_roots: [packages/b/]}
  - {id: a, adapter: dart, package_roots: [packages/a/]}
scope: [packages/${includeIndependentPackage ? ', lib/' : ''}]
exclude: []
nodes:
  - {id: callers, responsibility: Callers, owns: [packages/a/lib/main.dart, packages/b/lib/main.dart, packages/c/lib/main.dart${includeIndependentPackage ? ', lib/app/' : ''}], allows: [], public: []}
  - {id: private, responsibility: Private, owns: [packages/a/lib/private.dart, packages/b/lib/private.dart, packages/c/lib/private.dart${includeIndependentPackage ? ', lib/core/' : ''}], allows: [], public: []}
''');
  return root;
}

// Check retained findings and every supplier projection together after the shared-input conflict.
// ignore: halstead-volume, source-lines-of-code
void expectConflict(Map<String, Object?> payload) {
  expect(payload['analysis_complete'], false);
  expect(payload['tool_errors'], isEmpty);
  expect(jsonObject(payload['input_identity'])['rechecked'], true);
  expect(jsonObject(payload['input_identity'])['atomic_snapshot'], false);
  expect(
    jsonObject(payload['input_identity'])['changed_inputs'],
    contains(equals({'kind': 'repository', 'path': 'configs/shared.yaml'})),
  );
  expect(
    jsonObjects(payload['unknowns']).map((d) => d['code']),
    contains('INPUT_CHANGED'),
  );
  expect(payload['observed'], {'files': 6, 'analyzed_files': 6, 'edges': 1});
  expect(
    jsonObjects(jsonObject(payload['facts'])['edges']).single['project_id'],
    'c',
  );
  expect(
    jsonObjects(payload['violations'])
        .map((d) => [d['code'], d['project_id']])
        .toList(),
    [
      ['DEPENDENCY_NOT_ALLOWED', 'c'],
    ],
  );
  for (final row in jsonObjects(jsonObject(payload['coverage'])['files'])) {
    final id = (row['path'] as String).split('/')[1];
    expect(row['assignment'], 'failed');
    expect(row['analysis'], 'partial');
    expect(row['discovery_complete'], false);
    expect(row['unresolved_project_ids'], ['a', 'b']);
    expect(row['project_id'], isNull);
    expect(row['context_id'], isNull);
    expect(jsonObjects(row['candidates']).map((c) => c['project_id']), [id]);
  }
  for (final project in jsonObjects(
    jsonObject(payload['coverage'])['projects'],
  )) {
    expect(project['adapter'], 'dart');
    expect(
      project['status'],
      project['project_id'] == 'c' ? 'complete' : 'partial',
    );
    expect(project['files'], 2);
    expect(project['analyzed_files'], 2);
    expect(project['contexts'], isNotEmpty);
  }
  expectConservation(payload, expectedPaths: projectPaths);
}

const projectPaths = [
  'packages/a/lib/main.dart',
  'packages/a/lib/private.dart',
  'packages/b/lib/main.dart',
  'packages/b/lib/private.dart',
  'packages/c/lib/main.dart',
  'packages/c/lib/private.dart',
];

// Cross-check corpus, project, context, edge, and input counts as one conservation oracle.
// ignore: source-lines-of-code, halstead-volume, maintainability-index
void expectConservation(
  Map<String, Object?> payload, {
  List<String> expectedPaths = const [
    'lib/app/main.dart',
    'lib/core/private.dart',
  ],
}) {
  final files = jsonObjects(jsonObject(payload['coverage'])['files']);
  final projects = jsonObjects(jsonObject(payload['coverage'])['projects']);
  final edges = jsonObjects(jsonObject(payload['facts'])['edges']);
  expect(files.map((f) => f['path']).toList(), expectedPaths);
  final paths = files.map((f) => f['path']).toSet();
  expect(paths.length, files.length);
  expect(payload['observed'], {
    'files': files.length,
    'analyzed_files': files
        .where((f) => ['complete', 'partial'].contains(f['analysis']))
        .length,
    'edges': edges.length,
  });
  final contexts = {
    for (final project in projects)
      for (final context in jsonObjects(project['contexts']))
        '${project['project_id']}|${context['context_id']}',
  };
  for (final file in files) {
    if (file['assignment'] == 'assigned') {
      expect(file['candidates'], [
        {'project_id': file['project_id'], 'context_id': file['context_id']},
      ]);
      expect(file['discovery_complete'], true);
      expect(file['unresolved_project_ids'], isEmpty);
    } else {
      expect(file['project_id'], isNull);
      expect(file['context_id'], isNull);
    }
    for (final candidate in jsonObjects(file['candidates'])) {
      expect(
        contexts,
        contains('${candidate['project_id']}|${candidate['context_id']}'),
      );
    }
    for (final unresolved in file['unresolved_project_ids'] as List<Object?>) {
      expect(projects.map((p) => p['project_id']), contains(unresolved));
    }
  }
  for (final edge in edges) {
    expect(paths, contains(edge['source']));
    final source = files.singleWhere((f) => f['path'] == edge['source']);
    expect(
      source['candidates'],
      contains(
        equals({
          'project_id': edge['project_id'],
          'context_id': edge['context_id'],
        }),
      ),
    );
    expect(jsonObject(edge['source_range'])['path'], edge['source']);
    expect(contexts, contains('${edge['project_id']}|${edge['context_id']}'));
  }
  for (final project in projects) {
    final members = files.where(
      (f) =>
          jsonObjects(f['candidates'])
              .any((c) => c['project_id'] == project['project_id']),
    );
    expect(project['files'], members.length);
    expect(
      project['analyzed_files'],
      members
          .where((f) => ['complete', 'partial'].contains(f['analysis']))
          .length,
    );
  }
  final inputs = jsonObjects(jsonObject(payload['input_identity'])['inputs']);
  expect(
    inputs
        .map((i) => '${i['kind']}|${jsonEncode(i['location'])}')
        .toSet()
        .length,
    inputs.length,
  );
}

// Delegate native operations unchanged; only a completed synchronous source
// read queues the existing cancellation signal. No compiler result is replaced.
final class _NativeFiles extends IOOverrides {}

// Delegate the SDK File surface required by real acquisition; only synchronous
// source-byte reads signal cancellation, so splitting this proxy would hide it.
// ignore: number-of-methods
class _SourceReadFile implements File {
  final File _file;
  final void Function()? _read;
  final void Function()? attempt;
  _SourceReadFile(this._file, this._read, {this.attempt});
  @override
  String get path => _file.path;
  @override
  Uri get uri => _file.uri;
  @override
  File get absolute => _file.absolute;
  @override
  Directory get parent => _file.parent;
  @override
  bool existsSync() => _file.existsSync();
  @override
  Future<bool> exists() => _file.exists();
  @override
  String resolveSymbolicLinksSync() => _file.resolveSymbolicLinksSync();
  @override
  Future<String> resolveSymbolicLinks() => _file.resolveSymbolicLinks();
  @override
  FileStat statSync() => _file.statSync();
  @override
  Future<FileStat> stat() => _file.stat();
  @override
  Uint8List readAsBytesSync() {
    attempt?.call();
    final bytes = _file.readAsBytesSync();
    _read?.call();
    return bytes;
  }

  @override
  Future<Uint8List> readAsBytes() {
    attempt?.call();
    return _file.readAsBytes();
  }

  @override
  String readAsStringSync({Encoding encoding = utf8}) =>
      encoding.decode(readAsBytesSync());
  @override
  Future<String> readAsString({Encoding encoding = utf8}) =>
      _file.readAsString(encoding: encoding);
  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
