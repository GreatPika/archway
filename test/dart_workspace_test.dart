import 'dart:convert';
import 'dart:io';

import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/plan/policy_definition.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'dart_inspection_test.dart' show dartFixture, dartPolicy;
import 'support/json_values.dart';

// Keep common package-map validation and overlapping workspace discovery at the Inspection boundary.
// ignore: halstead-volume, source-lines-of-code, maintainability-index
void main() {
  test(
    'shared workspace configuration validates every declared package mapping',
    () async {
      final root = await dartFixture(
        main: 'class App {}',
        policy: dartPolicy.replaceFirst(
          'package_roots: [./]',
          'package_roots: [lib/app, lib/core]',
        ),
      );
      // A common package map is valid only if each declared package/path is
      // configured. One root's entry must not vouch for its unmapped sibling.
      final config = File('${root.path}/.dart_tool/package_config.json');
      await config.writeAsString(
        jsonEncode({
          'configVersion': 2,
          'packages': [
            {
              'name': 'app',
              'rootUri': '../lib/app/',
              'packageUri': './',
              'languageVersion': '3.13',
            },
          ],
        }),
      );
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['analysis_complete'], false);
      expect(jsonObject(report.payload['coverage'])['files'], hasLength(2));
    },
  );
  test('prepared pub workspaces use their common config and retain generated sources', () async {
    final root = await workspaceFixture();
    final policy = File('${root.path}/architecture.yaml');
    await policy.writeAsString(
      '${await policy.readAsString()}\nexternal_dependencies: {owners: {package:core: core}}\n',
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'negative', reason: jsonEncode(report.payload));
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
    expect(
      jsonObject(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .single['resolution'],
      )['kind'],
      'local',
    );
    expect(report.payload['analysis_complete'], true);
    expect(report.payload['observed'], {
      'files': 2,
      'analyzed_files': 2,
      'edges': 1,
    });
    final contexts = jsonObjects(
      jsonObjects(jsonObject(report.payload['coverage'])['projects'])
          .single['contexts'],
    );
    expect(contexts, hasLength(1));
    final descriptor = {
      'excluded_paths': <Object?>[],
      'included_paths': ['packages/app', 'packages/core'],
      'options_paths': <Object?>[],
      'package_config_path': '.dart_tool/package_config.json',
      'root': './',
      'sdk_version': Platform.version.split(' ').first,
    };
    expect(contexts.single['descriptor'], descriptor);
    expect(
      contexts.single['context_id'],
      'dart:workspace:${sha256.convert(utf8.encode(jsonEncode(descriptor)))}',
    );
  });
  test('workspace members preserve native alias parent routes', () async {
    final root = await workspaceFixture();
    final alias = Link('${root.path}/workspace-alias');
    await alias.create(
      Platform.isWindows ? 'packages' : p.join('packages', 'app'),
    );
    final member = Platform.isWindows
        ? 'workspace-alias/app/../core'
        : 'workspace-alias/../core';
    await Directory('${root.path}/core').create();
    final spec = File('${root.path}/pubspec.yaml');
    await spec.writeAsString(
      (await spec.readAsString()).replaceFirst(
        'workspace: [packages/app, packages/core]',
        'workspace: [packages/app, $member]',
      ),
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'negative', reason: jsonEncode(report.payload));
    expect(report.payload['analysis_complete'], true);
    expect(
      jsonObject(
        jsonObjects(jsonObject(report.payload['facts'])['edges'])
            .single['resolution'],
      )['kind'],
      'local',
    );
    final identity = jsonObject(report.payload['input_identity']);
    expect(identity['rechecked'], true);
    expect(
      jsonObjects(identity['aliases']),
      contains(
        equals({
          'observed_file_uri': '${root.uri}$member',
          'canonical_file_uri': File('${root.path}/packages/core').uri
              .toString(),
        }),
      ),
    );
  });

  test(
    'a stale common workspace map cannot borrow the container package identity',
    () async {
      final root = await workspaceFixture();
      final config = File('${root.path}/.dart_tool/package_config.json');
      final content = jsonObject(jsonDecode(await config.readAsString()));
      jsonObjects(content['packages'])
          .removeWhere((entry) => entry['name'] == 'core');
      await config.writeAsString(jsonEncode(content));
      final report = await Inspection().check(RepositorySelection(root.path));
      expect(report.status, 'incomplete');
      expect(report.payload['analysis_complete'], false);
    },
  );

  test('overlapping declared projects retain all workspace candidates without precedence', () async {
    final root = await workspaceFixture();
    final policy = File('${root.path}/architecture.yaml');
    await policy.writeAsString(
      (await policy.readAsString()).replaceFirst(
        'scope:',
        '  - {id: duplicate, adapter: dart, package_roots: [packages/app]}\nscope:',
      ),
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final rows = jsonObjects(jsonObject(report.payload['coverage'])['files']);
    expect(rows.first['assignment'], 'ambiguous');
    expect(jsonObjects(rows.first['candidates']).map((c) => c['project_id']), [
      'duplicate',
      'workspace',
    ]);
    expect(rows.last['assignment'], 'assigned');
    expect(rows, hasLength(2));
  });

  test('unfinished peer discovery retains independent workspace candidates and facts', () async {
    final root = await workspaceFixture();
    await Directory('${root.path}/broken/.dart_tool').create(recursive: true);
    await File('${root.path}/broken/.dart_tool/package_config.json')
        .writeAsString('{}');
    final policy = File('${root.path}/architecture.yaml');
    await policy.writeAsString(
      (await policy.readAsString()).replaceFirst(
        'scope:',
        '  - {id: broken, adapter: dart, package_roots: [broken]}\nscope:',
      ),
    );
    final report = await Inspection().check(RepositorySelection(root.path));
    expect(report.status, 'incomplete');
    final rows = jsonObjects(jsonObject(report.payload['coverage'])['files']);
    expect(rows, hasLength(2));
    expect(
      rows.every(
        (r) => r['assignment'] == 'failed' && r['discovery_complete'] == false,
      ),
      true,
    );
    expect(
      rows.every(
        (r) => jsonObjects(r['candidates']).single['project_id'] == 'workspace',
      ),
      true,
    );
    expect(
      rows.every(
        (r) =>
            (r['unresolved_project_ids'] as List<Object?>).single == 'broken',
      ),
      true,
    );
    expect(
      jsonObjects(report.payload['violations']).single['code'],
      'DEPENDENCY_NOT_ALLOWED',
    );
  });
}

// Prepare both peer packages, their shared policy, and the real offline workspace resolution as one disposable fixture.
// ignore: halstead-volume
Future<Directory> workspaceFixture() async {
  final root = await Directory(
    await Directory.systemTemp.resolveSymbolicLinks(),
  ).createTemp('archway-workspace-');
  addTearDown(() => root.delete(recursive: true));
  await File('${root.path}/pubspec.yaml').writeAsString('''
name: workspace_root
environment:
  sdk: ^3.13.0
workspace: [packages/app, packages/core]
''');
  for (final name in ['app', 'core']) {
    await Directory('${root.path}/packages/$name/lib').create(recursive: true);
    await File('${root.path}/packages/$name/pubspec.yaml').writeAsString('''
name: $name
resolution: workspace
environment:
  sdk: ^3.13.0
''');
  }
  await File('${root.path}/architecture.yaml').writeAsString('''
version: 1
projects:
  - id: workspace
    adapter: dart
    package_roots: [packages/app, packages/core]
scope: [packages/]
exclude: []
nodes:
  - {id: app, responsibility: App, owns: [packages/app/], allows: [], public: []}
  - {id: core, responsibility: Core, owns: [packages/core/], allows: [], public: []}
''');
  await File('${root.path}/packages/app/lib/main.dart').writeAsString(
    "import '${File('${root.path}/packages/core/lib/value.g.dart').uri}';",
  );
  await File('${root.path}/packages/core/lib/value.g.dart')
      .writeAsString('class Value {}');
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
  return root;
}
