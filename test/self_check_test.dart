import 'dart:convert';
import 'dart:io';

import 'package:archway/src/cli/cli.dart';
import 'package:test/test.dart';
import 'package:yaml/yaml.dart';

import 'support/dart_fixture.dart';
import 'support/json_values.dart';

void _boundaryTests() {
  test(
    'root policy preserves nested Dart and common library boundaries',
    () async {
      final root = await _productionFixture();
      const nested = 'lib/src/adapters/dart/nested';
      await Directory('${root.path}/$nested').create(recursive: true);
      await File('${root.path}/$nested/helper.dart').writeAsString('library;');
      await File('${root.path}/lib/src/inspection/probe.dart')
          .writeAsString("import '../core/plan/policy_definition.dart';");
      await _check(root: root);
      await File('${root.path}/$nested/helper.dart')
          .writeAsString("import '../../../core/plan/plan.dart';");
      await File('${root.path}/lib/src/core/assessment/assessment.dart')
          .writeAsString("import '../../adapters/dart/nested/helper.dart';");
      await File('${root.path}/lib/src/inspection/probe.dart')
          .writeAsString("import '../adapters/dart/dart_adapter.dart';");
      final result = await _check(root: root, exit: 1);
      expect(
        jsonObjects(result['violations']).map((row) => row['rule_pointer']),
        unorderedEquals([
          endsWith('/allows'),
          endsWith('/allows'),
          '/forbidden_reachability/common-direction',
          '/forbidden_reachability/adapter-direction',
          '/forbidden_reachability/core-isolation',
        ]),
      );
    },
  );
}

void main() {
  _boundaryTests();
  if (Platform.environment['ARCHWAY_INSTALLED'] case final String executable) {
    _InstalledChecks(executable).register();
  }
  _sourceCheck();
  test(
    'external privileges apply to exact sources and conditional arms',
    () async {
      final root = await _productionFixture();
      await File('${root.path}/lib/src/core/plan/probe.dart')
          .writeAsString("import 'dart:io' if (dart.library.io) 'dart:math';");
      final report = await _check(root: root, exit: 1);
      expect(
        jsonObjects(report['violations']).map((v) => v['rule_pointer']),
        unorderedEquals([
          '/forbidden_dependencies/use-io',
          '/forbidden_reachability/core-isolation',
          endsWith('/plan/allow'),
          endsWith('/plan/allow'),
        ]),
      );
    },
  );
}

void _sourceCheck() {
  test('Archway checks its own production sources', () async {
    final report = await _check();
    _verifySources(report);
    _verifyDart(report);
    expect(jsonObjects(report['violations']), isEmpty);
    expect(
      jsonObjects(report['warnings'])
          .where((warning) => warning['code'] == 'CONTRACT_NOT_FOUND'),
      isEmpty,
    );
  }, timeout: const Timeout(Duration(minutes: 2)));
}

Future<Directory> _productionFixture() async {
  final source = await File('architecture.yaml').readAsString();
  final root = await dartFixture(policy: source);
  await Directory('${root.path}/lib').rename('${root.path}/unused');
  final policy = loadYaml(source) as YamlMap;
  final structure = policy['structure'] as YamlMap;
  for (final row in (structure['required_files'] as YamlList).cast<YamlMap>()) {
    final file = File('${root.path}/${row['path']}');
    await file.create(recursive: true);
    await file.writeAsString('library;');
  }
  await File('${root.path}/lib/src/cli/cli.dart')
      .writeAsString("import '../adapters/dart/dart_adapter.dart';");
  _prepareTools(root);
  return root;
}

void _prepareTools(Directory root) {
  final tools = Directory('${root.path}/$_tools')..createSync(recursive: true);
  File('${tools.path}package.json').writeAsStringSync('{"name":"tools"}');
  File(
    '${tools.path}tsconfig.json',
  ).writeAsStringSync('{"compilerOptions":{"module":"NodeNext","types":[]}}');
  for (final path in _authoredTools()) {
    File('${root.path}/$path').writeAsStringSync('export {};');
  }
  File('${tools.path}guard.ts').writeAsStringSync(
    "import './admission.js'; import './index.js'; import './profile.js';",
  );
}

Future<Map<String, Object?>> _check({Directory? root, int exit = 0}) async {
  final out = StringBuffer(), err = StringBuffer();
  final status = await CLI().run([
    if (root != null) ...['--root', root.path],
    'check',
    '--detail',
    'full',
  ], CliStreams(out, err));
  final result = jsonObject(jsonDecode(out.toString()));
  final payload = jsonObject(result['payload']);
  expect(
    status,
    exit,
    reason:
        '${result['diagnostics']} ${payload['violations']} '
        '${payload['unknowns']} ${payload['tool_errors']} $err',
  );
  expect(payload['analysis_complete'], isTrue);
  return payload;
}

const _tools = 'tool/typescript/';
Iterable<String> _files(Map<String, Object?> report, String project) =>
    jsonObjects(jsonObject(report['coverage'])['files'])
        .where(
          (row) =>
              row['project_id'] == project && row['analysis'] == 'complete',
        )
        .map((row) => row['path'] as String);

Iterable<String> _authoredTools() {
  final result = Process.runSync('git', [
    'ls-files',
    '-z',
    '--',
    'tool/*.ts',
    'tool/*.tsx',
    'tool/*.mts',
    'tool/*.cts',
  ]);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  return (result.stdout as String)
      .split('\x00')
      .where((name) => name.isNotEmpty);
}

// The compiler preprocessor enumerates literal imports independently of
// Archway's syntax inventory and SCIP. No inspected module is loaded.
Iterable<(String, String, String, String)> _sourceImports(
  Iterable<String> files,
) {
  final probe = Process.runSync('node', [
    '-e',
    r'''
const ts = require('./tool/typescript/node_modules/typescript');
const {readFileSync, realpathSync} = require('node:fs');
const {isBuiltin} = require('node:module');
const {dirname, join} = require('node:path').posix;
const {pathToFileURL} = require('node:url');
const imports = process.argv.slice(1).flatMap(source => {
  const text = readFileSync(source, 'utf8');
  return ts.preProcessFile(text, true, true).importedFiles.map(({fileName}) => {
    if (fileName.startsWith('.')) {
      const target = join(dirname(source), fileName.replace(/\.js$/, '') + '.ts');
      return [source, fileName, 'local', target];
    }
    if (isBuiltin(fileName)) return [source, fileName, 'builtin', fileName];
    const root = realpathSync(join('tool/typescript/node_modules', fileName));
    return [source, fileName, 'external', pathToFileURL(root + '/').href];
  });
});
process.stdout.write(JSON.stringify(imports));
''',
    ...files,
  ]);
  expect(probe.exitCode, 0, reason: probe.stderr.toString());
  final rows = jsonDecode(probe.stdout as String) as List<Object?>;
  return rows.cast<List<Object?>>().map(
    (row) => (
      row[0] as String,
      row[1] as String,
      row[2] as String,
      row[3] as String,
    ),
  );
}

void _verifySources(Map<String, Object?> report) {
  final files = _authoredTools();
  expect(_files(report, 'tools'), unorderedEquals(files));
  final edges = jsonObjects(jsonObject(report['facts'])['edges']);
  final imports = edges.where((edge) => edge['project_id'] == 'tools').map((
    edge,
  ) {
    final resolution = jsonObject(edge['resolution']);
    final kind = resolution['kind'];
    return (
      edge['source'],
      edge['specifier'],
      kind,
      resolution[kind == 'local' ? 'path' : 'identity'],
    );
  });
  expect(imports, unorderedEquals(_sourceImports(files)));
}

class _InstalledChecks {
  final String executable;
  late Directory home;

  _InstalledChecks(this.executable);

  void register() {
    setUp(() {
      home = Directory.systemTemp.createTempSync();
      addTearDown(() => home.deleteSync(recursive: true));
    });
    _isolatedDart();
    _prerequisites();
    _reverseImport();
    _ownership();
  }

  Future<Map<String, Object?>> run(
    List<String> args, {
    String? path,
    int code = 0,
  }) async {
    final result = await Process.run(
      executable,
      args,
      environment: {
        Platform.isWindows ? 'LOCALAPPDATA' : 'HOME': home
            .resolveSymbolicLinksSync(),
        if (path != null)
          'PATH': [
            File(Platform.resolvedExecutable).parent.path,
            path,
          ].join(Platform.isWindows ? ';' : ':'),
      },
    );
    expect(result.stderr, isEmpty);
    final frame = jsonObject(jsonDecode(result.stdout as String));
    expect(
      result.exitCode,
      code,
      reason: '${frame['status']} ${frame['diagnostics']}',
    );
    expect(frame['schema_version'], 7);
    return jsonObject(frame['payload']);
  }

  static const check = ['check', '--detail', 'full'];
  Future<void> setup() async {
    await run(['setup', 'typescript', '--offline', '${_tools}typescript.bin']);
  }

  void _isolatedDart() {
    test('installed Dart inspection needs neither Node nor assets', () async {
      final dir = Directory('.dart_tool').createTempSync('self-check-');
      addTearDown(() => dir.deleteSync(recursive: true));
      final policy = File('${dir.path}/dart.yaml')
        ..writeAsStringSync('''
version: 5
projects: [{id: archway, adapter: dart, package_roots: [./]}]
scope: [bin/, lib/]
exclude: []
subsystems: []
nodes: [{id: app, responsibility: Dart production sources, owns: [bin/, lib/], allows: [], public: all}]
''');
      final report = await run([
        ...check,
        '--policy',
        policy.path,
      ], path: home.path);
      expect(report['projects'], 1);
      _verifyDart(report);
    });
  }

  void _prerequisites() {
    test(
      'installed mixed check recovers after missing prerequisites',
      () async {
        Future<void> unavailable(String cause, {String? path}) async {
          final report = await run(check, path: path, code: 2);
          expect(
            jsonObjects(report['tool_errors']).single['message'],
            contains(cause),
          );
          _verifyDart(report);
        }

        await unavailable('missing component');
        await setup();
        await unavailable('missing Node executable', path: home.path);
        await unavailable(
          'observed Node v24.',
          path: Platform.environment['ARCHWAY_OLD_NODE']!,
        );
        final mixed = await run(check);
        _verifySources(mixed);
        _verifyDart(mixed);
      },
      timeout: const Timeout(Duration(minutes: 3)),
    );
  }

  void _reverseImport() {
    test(
      'installed check rejects a reverse import from syntax to guard',
      () async {
        await setup();
        final root = await _productionFixture();
        final args = ['--root', root.path, ...check];
        await run(args);
        File('${root.path}/${_tools}syntax.ts')
            .writeAsStringSync("import './guard.js';");
        final report = await run(args, code: 1);
        expect(
          jsonObjects(report['violations']),
          contains(
            predicate<Map<String, Object?>>(
              (v) =>
                  v['path'] == '${_tools}syntax.ts' &&
                  v['code'] == 'DEPENDENCY_NOT_ALLOWED',
            ),
          ),
        );
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }

  void _ownership() {
    test('installed command assigns every tool to its narrow owner', () async {
      for (final path in _authoredTools()) {
        final result = await run(['owner', path]);
        expect(result['owner_id'], switch (path) {
          '${_tools}guard.ts' => 'guard',
          '${_tools}index.ts' => 'indexer',
          '${_tools}tree_sitter.ts' => 'tree_sitter',
          _ => 'profile',
        });
      }
    });
  }
}

void _verifyDart(Map<String, Object?> report) {
  expect(
    _files(report, 'archway'),
    unorderedEquals([
      for (final root in ['bin', 'lib'])
        for (final file in Directory(
          root,
        ).listSync(recursive: true).whereType<File>())
          if (file.path.endsWith('.dart')) file.path.replaceAll('\\', '/'),
    ]),
  );
}
