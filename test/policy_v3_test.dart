import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';

import '../tool/validation/json_schema.dart';
import 'support/dart_fixture.dart';
import 'support/json_values.dart';

final _policy = dartPolicy
    .replaceFirst('allows: []', 'allows: [core]')
    .replaceFirst('allows: []\n    public: []', 'allows: []\n    public: all');

ContractSchema _schema(String name) => ContractSchema(
  jsonDecode(File('contracts/json/$name.schema.json').readAsStringSync()),
);

final _results = _schema('public-result');

Future<Map<String, Object?>> _run(
  Directory root,
  List<String> args,
  int exit,
) async {
  final out = StringBuffer(), err = StringBuffer();
  final code = await CLI().run([
    '--root',
    root.path,
    ...args,
  ], CliStreams(out, err));
  final result = jsonObject(jsonDecode(out.toString()));
  expect(_results.errors(result), isEmpty);
  expect(code, exit, reason: '${result['diagnostics']}');
  return result;
}

// Starter bytes, planned-query admission and unsupported versions share the
// current public publication boundary and runner (61 SLOC, HV 2726.490).
// ignore: source-lines-of-code, halstead-volume
void main() {
  test('init previews and creates an explicit policy 4 project', () async {
    final root = await Directory.systemTemp.createTemp(
      'archway-explicit-init-',
    );
    addTearDown(() => root.delete(recursive: true));
    final preview = await _run(root, ['init', '--dry-run', '--no-skill'], 0);
    final planned = jsonObjects(jsonObject(preview['payload'])['planned_files'])
        .single;
    expect(planned['path'], 'architecture.yaml');
    expect(planned['content'], '''# Archway: dart template
version: 4
subsystems: []
projects:
  - id: app
    adapter: dart
    package_roots: [./]
scope: []
exclude: []
nodes: []
''');
    expect(await root.list().length, 0);
    await _run(root, ['init', '--no-skill'], 0);
    expect(
      await File('${root.path}/architecture.yaml').readAsString(),
      planned['content'],
    );
    await _run(root, ['validate'], 0);
  });
  test(
    'explicit policy 4 projects authorize planned paths in response 6',
    () async {
      final root = await dartFixture(
        policy: _policy.replaceFirst('version: 4', 'version: 4'),
      );
      final result = await _run(root, [
        'allows',
        '--paths',
        'lib/app/a.dart',
        'lib/core/future.dart',
      ], 0);
      expect(result['status'], 'ok');
      expect(jsonObject(result['payload'])['policy_decision'], 'allowed');
      expect(result['schema_version'], 6);
      final versions = jsonObject(result['tool_versions']);
      expect(versions.keys, unorderedEquals(['archway', 'projects']));
      expect(
        versions['archway'],
        isA<String>().having((v) => v.isNotEmpty, 'nonempty', isTrue),
      );
      expect(versions['projects'], isEmpty);
    },
  );
  test('unsupported policy versions fail before inspection in the current envelope', () async {
    final root = await dartFixture(
      policy: dartPolicy.replaceFirst('version: 4', 'version: 2'),
    );
    final result = await _run(root, ['check'], 2);
    expect(result['schema_version'], 6);
    expect(
      jsonObjects(result['diagnostics']).single['code'],
      'POLICY_VERSION_UNSUPPORTED',
    );
    expect(jsonObject(result['payload'])['policy_valid'], isFalse);
  });
  _denialTests();
  _visibilityTests();
  _reachabilityTests();
  _structureTests();
  _libraryTests();
  _graphPolicyTests();
}

void _denialTests() {
  test('all cannot grant a dependency or override a direct ban', () async {
    for (final policy in [
      _policy.replaceFirst('allows: [core]', 'allows: []'),
      '''$_policy
forbidden_dependencies:
  deny: {from: [{module: app}], to: [{module: core}]}
''',
    ]) {
      final root = await dartFixture(policy: policy);
      final result = await _run(root, [
        'allows',
        '--paths',
        'lib/app/main.dart',
        'lib/core/private.dart',
      ], 1);
      expect(jsonObject(result['payload'])['reason'], 'not_allowed');
    }
  });
}

void _visibilityTests() {
  test(
    'all exposes owned future paths and real required files to granted modules',
    () async {
      final root = await dartFixture(
        policy: '''$_policy
external_dependencies:
  packages: [{project: app, root: ./}]
structure:
  required_files:
    - {project: app, root: ./, path: lib/core/private.dart, owner: core, public: true}
''',
      );
      final future = await _run(root, [
        'allows',
        '--paths',
        'lib/app/a.dart',
        'lib/core/future.dart',
      ], 0);
      expect(future['schema_version'], 6);
      final node = await _run(root, ['node', 'core'], 0);
      expect(jsonObject(jsonObject(node['payload'])['node'])['public'], 'all');
      final check = await _run(root, ['check'], 0);
      expect(check['schema_version'], 6);
      expect(jsonObject(check['payload'])['violations'], isEmpty);
    },
  );
}

void _reachabilityTests() {
  test(
    'except_from removes starts but leaves intermediate files and targets',
    () async {
      final root = await dartFixture(
        main: "import 'nested/dart_bridge.dart';",
        policy: '''$_policy
forbidden_reachability:
  boundary:
    from: [{module: app}]
    except_from: [{path: lib/app/**/dart_*}]
    to: [{module: core}]
  terminal:
    from: [{module: app}]
    except_from: [{path: lib/app/**/dart_*}]
    to: [{path: lib/app/nested/dart_bridge.dart}]
''',
      );
      final bridge = File('${root.path}/lib/app/nested/dart_bridge.dart');
      await bridge.create(recursive: true);
      await bridge.writeAsString("export '../../core/private.dart';");
      final result = await _run(root, ['check'], 1);
      final rows = jsonObjects(jsonObject(result['payload'])['violations']);
      expect(
        rows.map((v) => v['rule_pointer']),
        unorderedEquals([
          '/forbidden_reachability/boundary',
          '/forbidden_reachability/terminal',
        ]),
      );
      expect(rows.map((v) => v['path']), everyElement('lib/app/main.dart'));
      await File('${root.path}/lib/app/main.dart').writeAsString('library;');
      final clean = await _run(root, ['check'], 0);
      expect(jsonObject(clean['payload'])['violations'], isEmpty);
    },
  );
}

void _structureTests() {
  test('required edges, rooted dependency users and self edges share the checked graph', () async {
    final root = await dartFixture(
      policy: '''$_policy
structure:
  forbid_self_dependencies: true
  required_dependencies: [{from: lib/app/main.dart, to: lib/core/private.dart}]
  dependency_roots: {dart:async: lib/app/main.dart}
''',
      main: "import 'main.dart';",
    );
    final entry = File('${root.path}/lib/app/main.dart');
    await File('${root.path}/lib/core/private.dart')
        .writeAsString("import 'dart:async';");
    final report = await _run(root, ['check'], 1);
    expect(
      jsonObjects(jsonObject(report['payload'])['violations'])
          .map((v) => v['code']),
      unorderedEquals([
        'SELF_DEPENDENCY',
        'REQUIRED_DEPENDENCY_MISSING',
        'DEPENDENCY_USER_UNREACHABLE',
      ]),
    );
    await entry.writeAsString("import 'missing.dart';");
    final incomplete = await _run(root, ['check'], 2);
    expect(
      jsonObjects(jsonObject(incomplete['payload'])['violations']),
      isEmpty,
    );
    await entry.writeAsString("import '../core/private.dart';");
    await _run(root, ['check'], 0);
  });
}

void _libraryTests() {
  test('strict libraries reject parts and escaped conditional URIs', () async {
    final root = await dartFixture(
      policy: '''$_policy
structure: {strict_libraries: true}
''',
      main: r"""import 'dart:io' if (dart.library.io) 'dart:as\x79nc';
part 'piece.dart';""",
    );
    await File('${root.path}/lib/app/piece.dart')
        .writeAsString("part of 'main.dart';");
    final report = await _run(root, ['check'], 1);
    expect(
      jsonObjects(jsonObject(report['payload'])['violations'])
          .map((v) => v['code']),
      unorderedEquals([
        'NONCANONICAL_DEPENDENCY_URI',
        'LIBRARY_PART_FORBIDDEN',
        'LIBRARY_PART_FORBIDDEN',
      ]),
    );
  });
}

void _graphPolicyTests() {
  test('a root reaches dependency users through exports and cycles', () async {
    final root = await dartFixture(
      policy: '''$_policy
structure:
  dependency_roots: {dart:io: lib/app/main.dart, dart:async: lib/app/main.dart}
''',
      main: "import 'bridge.dart';",
    );
    await File('${root.path}/lib/app/bridge.dart')
        .writeAsString("export 'main.dart'; export '../core/private.dart';");
    await File('${root.path}/lib/core/private.dart')
        .writeAsString("import 'dart:io'; import 'dart:async';");
    final result = await _run(root, ['check'], 0);
    expect(jsonObject(result['payload'])['violations'], isEmpty);
  });
  test('graph structure validates keys, file intent and booleans at their original fields', () async {
    for (final (row, location) in [
      ('strict_libraries: 1', 'strict_libraries'),
      ('forbid_self_dependencies: []', 'forbid_self_dependencies'),
      ('dependency_roots: {bogus: lib/a.dart}', 'dependency_roots/bogus'),
      (
        'required_dependencies: [{from: lib/, to: lib/a.dart}]',
        'required_dependencies/0/from',
      ),
    ]) {
      final root = await dartFixture(policy: '$_policy\nstructure:\n  $row\n');
      final result = await _run(root, ['validate'], 2);
      expect(
        jsonObjects(result['diagnostics']).first['rule_pointer'],
        '/structure/$location',
      );
    }
  });
}
