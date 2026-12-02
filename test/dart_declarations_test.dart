// CLI envelopes, native read faults and portable path tracing share this
// integration boundary with prepared Inspection fixtures and JSON assertions.
// ignore_for_file: number-of-imports, number-of-external-imports

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archway/src/cli/cli.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:test/test.dart';
import 'package:path/path.dart' as p;
import 'package:crypto/crypto.dart';

import 'dart_inspection_test.dart' show dartFixture, dartPolicy;
import 'support/json_values.dart';

// Real selected files are independent of the genuinely prepared outer package.
// Fault injection changes native acquisition, never supplies declaration evidence.
// ignore: source-lines-of-code, halstead-volume, maintainability-index, cyclomatic-complexity
void main() {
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
    final report = await _FileTrace(
      watched,
      events,
    ).run(() => Inspection().check(RepositorySelection(root.path)));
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
        hasLength(path.contains('/unregistered/') ? 0 : 1),
        reason: path,
      );
    }
    await File(p.join(root.path, 'infra', 'pubspec.yaml'))
        .writeAsString('{}\n');
    final missing = await Inspection().check(RepositorySelection(root.path));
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
            'version': 1,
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
        final report = await Inspection().check(RepositorySelection(root.path));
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
        final report = await Inspection().check(RepositorySelection(root.path));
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
  test('unavailable physical manifest identity never renames or escapes into a role and preserves legacy rules', () async {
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
        final report = await Inspection().check(RepositorySelection(root.path));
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
      final report = await Inspection().check(RepositorySelection(root.path));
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
      final report = await Inspection().check(RepositorySelection(root.path));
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
        final report = await Inspection().check(RepositorySelection(root.path));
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
          expect(issue['source_range'], isNull);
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
      final report = await Inspection().check(RepositorySelection(root.path));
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
        final report = await Inspection().check(RepositorySelection(root.path));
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
        final report = await _FileTrace(
          {path},
          events,
        ).run(() => Inspection().check(RepositorySelection(root.path)));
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
        final report = await _FileTrace(
          {broken, companion, p.join(root.path, 'broken', 'pubspec.yaml')},
          events,
          refused: fault == 'unreadable' ? broken : null,
        ).run(() => Inspection().check(RepositorySelection(root.path)));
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
          expect(issue['source_range'], isNull);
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
    final baseline = await Inspection().check(RepositorySelection(root.path));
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
      final report = await _FileTrace({
        inactive,
      }, events).run(() => Inspection().check(RepositorySelection(root.path)));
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
      expect(attempts(events.take(sdk)), ['sync:$selected', 'sync:$alias']);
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
  final void Function(String, String)? onRead;
  _FileTrace(Set<String> paths, this.events, {String? refused, this.onRead})
    : paths = paths.map(p.normalize).toSet(),
      refused = refused == null ? null : p.normalize(refused);

  Future<T> run<T>(Future<T> Function() action) => IOOverrides.runZoned(
    action,
    fseGetTypeSync: (path, followLinks) {
      if (paths.contains(p.normalize(path))) events.add('type:$path');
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
