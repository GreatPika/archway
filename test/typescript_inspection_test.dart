// Exercise both Inspection and the issued session against a real verified child.
// ignore_for_file: number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/typescript_adapter.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/inspection/inspection.dart';
import 'package:archway/src/inspection/inspection_adapter_binding.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/typescript_fixture.dart';

const _policy = '''
version: 5
projects:
  - {id: web, adapter: typescript, tsconfig: app.json, package_roots: [./]}
scope: [src/]
exclude: []
subsystems: []
nodes:
  - {id: App, responsibility: App, owns: [src/a.ts], allows: [], public: []}
  - {id: Value, responsibility: Value, owns: [src/b.ts], allows: [], public: []}
''';

late String _root;
final _binding = installedTypeScriptBinding;
final _events = <String>[];
String _fault = '';
String? _scratch;

void _put(String path, String text) {
  File(p.join(_root, path))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
}

Future<Process> _start(
  String exe,
  List<String> args, {
  required String workingDirectory,
  required Map<String, String> environment,
}) async {
  expect(
    environment,
    Platform.isWindows
        ? {'SystemRoot': Platform.environment['SystemRoot']!}
        : isEmpty,
  );
  const writePrefix = '--allow-fs-write=';
  final output = args.where((a) => a.startsWith(writePrefix)).firstOrNull;
  if (output != null) {
    final directory = p.dirname(output.replaceFirst(writePrefix, ''));
    expect(Directory(directory).existsSync(), isTrue, reason: directory);
    _scratch = directory;
  }
  final child = await Process.start(
    exe,
    args,
    workingDirectory: workingDirectory,
    environment: environment,
    includeParentEnvironment: false,
  );
  final phase = !args.contains('--permission')
      ? 'node'
      : output != null
      ? 'index'
      : _scratch == null
      ? 'admission'
      : 'profile';
  _events.add('start $phase');
  return _Child(child, phase);
}

// Keep real pipes and exit. Delay delivery beyond exit and inject faults
// only at the transport boundary after the verified child has responded.
class _Child implements Process {
  final Process child;
  final String phase;
  _Child(this.child, this.phase);
  @override
  int get pid => child.pid;
  @override
  IOSink get stdin => child.stdin;
  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) =>
      child.kill(signal);
  @override
  Future<int> get exitCode => child.exitCode;
  @override
  Stream<List<int>> get stderr => child.stderr;
  @override
  Stream<List<int>> get stdout async* {
    final lines = (await child.stdout.transform(utf8.decoder).join()).split(
      '\n',
    );
    await child.exitCode;
    if (phase == 'index') {
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    if (phase == 'admission' && _fault.startsWith('declaration ')) {
      final end = jsonDecode(lines.last) as Map<String, Object?>;
      final result = end['result']! as Map<String, Object?>;
      final row =
          (result['declarations']! as List<Object?>).single
              as Map<String, Object?>;
      row[_fault.split(' ').last] = 1;
      lines.last = jsonEncode(end);
    }
    if (phase == 'profile') _alterProfile(lines);
    yield utf8.encode(lines.join('\n'));
    _events.add('closed $phase');
  }
}

Future<Report> _check() => Inspection(
  bindings: InspectionBindings([_binding]),
  startProcess: _start,
).check(RepositorySelection(_root));

void main() {
  _prepare();
  _preflightIsolation();
  _malformedDeclarations();
  _batchTests();
  _configurationGaps();
  _packageImports();
  _runtimeTargets();
  _installedAlias();
  _unprovedTargets();
  _ambientLoaders();
  _retireDuringStartup();
  _cancelBetweenCells();
}

void _configurationGaps() {
  for (final options in [
    '"module":"NodeNext","types":["*"]',
    '"module":"ESNext","moduleResolution":"Node16"',
  ]) {
    test('unsupported $options is incomplete without imports', () async {
      _put('src/a.ts', 'export const n = 1;');
      _put('app.json', '{"include":["src/**/*"],"compilerOptions":{$options}}');
      final result = await _check();
      expect(result.status, 'incomplete');
      expect(
        result.payload['unknowns'],
        contains(
          allOf(
            containsPair('code', 'TYPESCRIPT_CONFIGURATION_UNSUPPORTED'),
            containsPair('path', 'app.json'),
          ),
        ),
      );
    });
  }
}

void _unprovedTargets() {
  test(
    'unproved package mappings and resources retain located guidance',
    () async {
      _put(
        'app.json',
        '{"include":["src/**/*"],"compilerOptions":{"module":"NodeNext","paths":{"#x":["./src/a.ts"]}}}',
      );
      _put(
        'src/a.ts',
        'import "#x";\nimport "./missing.css";\nimport "node:fake";',
      );
      final report = await _check();
      expect(report.status, 'incomplete');
      final rows = (report.payload['unknowns'] as List)
          .cast<Map<String, Object?>>();
      expect(rows.map((u) => u['message']), [
        contains('package'),
        contains('CSS'),
        contains('builtin'),
      ]);
      expect(rows.map((u) => u['recovery_hints']), everyElement(isNotEmpty));
      expect(
        rows.map((u) => u['code']),
        everyElement('TYPESCRIPT_DEPENDENCY_UNKNOWN'),
      );
      expect(
        rows.map((u) => ((u['source_range'] as Map)['start'] as Map)['line']),
        [1, 2, 3],
      );
    },
  );
}

void _installedAlias() {
  test('local paths cannot hide an installed npm alias', () async {
    _put('architecture.yaml', '''${_policy}forbidden_dependencies:
  ban: {from: [{module: App}], to: [{dependency: 'npm:actual'}]}
''');
    _put(
      'package.json',
      '{"type":"module","dependencies":{"alias":"npm:actual@1.0.0"}}',
    );
    _put('package-lock.json', '''{"lockfileVersion":3,"packages":{
      "":{"dependencies":{"alias":"npm:actual@1.0.0"}},
      "node_modules/alias":{"name":"actual","version":"1.0.0"}}}''');
    _put(
      'node_modules/alias/package.json',
      '{"name":"actual","version":"1.0.0","main":"index.js"}',
    );
    _put('node_modules/alias/index.js', 'module.exports = 1;');
    _put(
      'app.json',
      '{"include":["src/**/*"],"compilerOptions":{"module":"NodeNext","paths":{"alias":["./src/b.ts"]}}}',
    );
    _put('src/a.ts', 'import "alias";');
    final report = await _check();
    expect(
      report.payload['violations'],
      contains(containsPair('rule_pointer', '/forbidden_dependencies/ban')),
    );
    expect(report.status, 'negative');
  });
}

void _runtimeTargets() {
  for (final (spec, source, branch) in [
    ('#x', 'import "#x";', 'import'),
    ('#x', 'export * from "#x";', 'import'),
    ('#x', 'import("#x");', 'import'),
    ('#x', 'declare function require(s:string):any; require("#x");', 'require'),
    ('app', 'import "app";', 'import'),
  ]) {
    test('runtime selection bypasses paths for $source', () async {
      _put(
        'architecture.yaml',
        _policy.replaceFirst('[src/a.ts]', '[src/a.ts, src/allowed.ts]'),
      );
      _put('src/allowed.ts', 'export const b = 0;');
      _put('app.json', '''{"include":["src/**/*"],"compilerOptions":{
        "module":"NodeNext","rootDir":"src","outDir":"out",
        "paths":{"$spec":["./src/allowed.ts"]}}}''');
      final field = spec == 'app' ? '"exports":{".":' : '"imports":{"#x":';
      _put(
        'package.json',
        '{"type":"module","name":"app",$field{"$branch":"./out/b.js","default":"./out/allowed.js"}}}',
      );
      _put('src/a.ts', source);
      final run = await _check();
      expect(run.status, 'negative', reason: run.payload.toString());
      expect(
        run.payload['violations'],
        contains(containsPair('code', 'DEPENDENCY_NOT_ALLOWED')),
      );
    });
  }
}

void _packageImports() {
  test(
    'package imports distinguish the runtime target from its types',
    () async {
      _put(
        'architecture.yaml',
        _policy.replaceFirst('[src/a.ts]', '[src/a.ts, src/interface.d.ts]'),
      );
      _put('src/interface.d.ts', 'export declare const b: number;');
      _put(
        'app.json',
        '{"include":["src/**/*"],"compilerOptions":{"module":"NodeNext"}}',
      );
      _put(
        'package.json',
        '{"name":"app","imports":{"#hidden":{"types":"./src/interface.d.ts","default":"./src/b.js"}}}',
      );
      _put('src/a.ts', 'import {b} from "#hidden"; console.log(b);');
      final run = await _check();
      expect(run.status, 'negative', reason: run.payload.toString());
      _put('src/a.ts', 'import type {b} from "#hidden"; type T = typeof b;');
      expect((await _check()).status, 'ok');
    },
  );
}

void _ambientLoaders() {
  for (final declaration in [
    'var require: any',
    'function require(id: string): any',
  ]) {
    test(
      'declare $declaration does not hide a forbidden loader call',
      () async {
        _put('src/a.ts', 'export {}; declare $declaration; require("./b");');
        final result = await _check();
        expect(result.status, 'negative', reason: result.payload.toString());
        expect(
          result.payload['violations'],
          contains(containsPair('code', 'DEPENDENCY_NOT_ALLOWED')),
        );
      },
    );
  }
}

void _prepare() {
  setUp(() {
    _events.clear();
    _fault = '';
    _scratch = null;
    _root = temporaryProject();
    _project();
  });
}

void _project() {
  _put('architecture.yaml', _policy);
  _put(
    'app.json',
    '{"files":["src/a.ts","src/b.ts"],"compilerOptions":{"module":"NodeNext"}}',
  );
  _put('package.json', '{"name":"app","version":"1.0.0","type":"module"}');
  _put('src/a.ts', 'import {b} from "./b.js"; console.log(b);');
  _put('src/b.ts', 'export const b=1;');
}

void _preflightIsolation() {
  test(
    'preflight is shared within one run and inputs stay per project',
    () async {
      for (final run in [1, 2]) {
        final adapter = _binding.open(RuntimeProcesses(_start, null), null);
        for (final id in ['web', 'second']) {
          final request = fixtureRequest(_root, {
            'src/a.ts',
            'src/b.ts',
          }, id: id);
          final session = await adapter.admit(request);
          await session.retire();
        }
        expect(_events.where((e) => e == 'start node'), hasLength(run));
        expect(adapter.guardedInputs.toSet(), hasLength(2));
      }
    },
  );
}

void _malformedDeclarations() {
  for (final field in ['directory', 'records']) {
    test('malformed declaration $field fails admission', () async {
      _fault = 'declaration $field';
      final adapter = _binding.open(RuntimeProcesses(_start, null), null);
      final request = fixtureRequest(
        _root,
        {'src/a.ts', 'src/b.ts'},
        id: 'web',
        mainNameRoots: {'./'},
      );
      await expectLater(
        adapter.admit(request),
        throwsA(isA<InspectionAdapterFailure>()),
      );
      expect(_events, contains('closed admission'));
      expect(adapter.guardedInputs, hasLength(1));
    });
  }
}

void _batchTests() {
  test('profile starts after stock index EOF and retains a denial', () async {
    final result = await _check();
    expect(_events, [
      for (final phase in ['node', 'admission', 'index', 'profile']) ...[
        'start $phase',
        'closed $phase',
      ],
    ], reason: result.payload.toString());
    expect(result.status, 'negative', reason: result.payload.toString());
    expect(result.payload['violations'], isNotEmpty);
    expect(
      Directory(_scratch ?? fail('No stock process')).existsSync(),
      isFalse,
    );
  });
  _rejectBatches();
}

const _invalidProbes = {
  'unknown operation': ('unknown', {'throwIfNoEntry': false}),
  'unknown option': ('statSync', {'throwIfNoEntry': false, 'other': true}),
  'invalid option': ('statSync', {'throwIfNoEntry': 0}),
};

Map<String, List<Object?>> _invalidTargets([String root = '']) => {
  'workspace directory': [p.join(root, 'src'), 'src'],
  'invalid Windows file': [p.join(root, 'bad?.ts'), 'bad?.ts'],
  'invalid Windows entry': [
    'npm',
    'fake',
    'bad?.ts',
    p.join(root, 'node_modules', 'fake'),
    '1.0.0',
  ],
  'relative local': ['fake.ts', 'fake.ts'],
  'relative npm': ['npm', 'fake', null, 'node_modules/fake', '1.0.0'],
  'unobserved local': [p.join(root, 'fake.ts'), 'fake.ts'],
  'unobserved npm': [
    'npm',
    'fake',
    null,
    p.join(root, 'node_modules', 'fake'),
    '1.0.0',
  ],
  'wrong projection': [p.join(root, 'src', 'b.ts'), 'src/a.ts'],
};

void _rejectBatches() {
  for (final fault in [
    'duplicate',
    'missing row',
    'wrong hash',
    'foreign file',
    'foreign context',
    'lost receipt',
    'substitution',
    'drift',
    ..._invalidProbes.keys,
    ..._invalidTargets().keys,
  ]) {
    test('$fault rejects the whole acquired batch after admission', () async {
      _fault = fault;
      if (fault == 'workspace directory') {
        _put('architecture.yaml', _policy.replaceFirst('[./]', '[src/]'));
      }
      if (_invalidTargets().containsKey(fault)) {
        _put('src/a.ts', 'import "fake";');
      }
      final result = await _check();
      expect(_events, contains('closed profile'));
      _expectFailedBatch(result);
      expect(
        Directory(_scratch ?? fail('No stock process')).existsSync(),
        isFalse,
      );
    });
  }
}

void _expectFailedBatch(Report result) {
  expect(result.status, 'incomplete');
  expect(result.payload['observed'], containsPair('edges', 0));
  expect(result.payload['tool_errors'], isNotEmpty);
  final files = (result.payload['coverage'] as Map<String, Object?>)['files'];
  expect(files, hasLength(2));
  expect(
    files,
    everyElement(
      allOf(
        containsPair('assignment', 'assigned'),
        containsPair('analysis', 'failed'),
      ),
    ),
  );
}

void _retireDuringStartup() {
  test('retirement during index startup waits for acquisition', () async {
    late ProjectSession session;
    late Future<int> retired;
    final runtime = RuntimeProcesses((
      exe,
      args, {
      required workingDirectory,
      required environment,
    }) {
      if (args.any((arg) => arg.startsWith('--allow-fs-write='))) {
        retired = session.retire().then((_) => session.evidence.facts.length);
      }
      return _start(
        exe,
        args,
        workingDirectory: workingDirectory,
        environment: environment,
      );
    }, null);
    session = await _binding
        .open(runtime, null)
        .admit(fixtureRequest(_root, {'src/a.ts', 'src/b.ts'}, id: 'web'));
    await session.acquire();
    expect(session.evidence.facts, hasLength(1));
    expect(await retired, 1);
  });
}

void _cancelBetweenCells() {
  test('one acquisition and cancellation between committed cells', () async {
    final runtime = _Runtime();
    final session = await _binding
        .open(runtime, null)
        .admit(fixtureRequest(_root, {'src/a.ts', 'src/b.ts'}, id: 'web'));
    addTearDown(session.retire);
    runtime.evidence = session.evidence;
    final pending = session.acquire();
    await expectLater(session.acquire(), throwsStateError);
    await pending;
    expect(session.evidence.facts, hasLength(1));
    expect(session.evidence.cells.map((c) => c.coverage), [
      WorkCoverage.complete,
      WorkCoverage.notAttempted,
    ]);
  });
}

class _Runtime extends RuntimeProcesses {
  ProjectEvidence? evidence;
  _Runtime() : super(_start, null);
  @override
  bool get cancelled => evidence?.facts.isNotEmpty ?? false;
}

void _alterProfile(List<String> lines) {
  if (_invalidTargets(_root)[_fault] case final List<Object?> target) {
    _replaceTarget(lines, target);
  }
  if (_invalidProbes[_fault] case (final operation, final options)) {
    final absent = p.join(_root, 'absent.ts');
    lines.first = jsonEncode([
      [operation, absent, options],
      [absent, <Object?>[], 'missing'],
      0,
    ]);
  }
  if (_fault == 'lost receipt') lines.removeAt(0);
  if (_fault == 'substitution') lines[0] = lines[1];
  if (_fault == 'drift') _put('src/b.ts', 'export const b=2;');
  if (_fault.isNotEmpty) _alterRows(lines);
}

void _alterRows(List<String> lines) {
  final end = jsonDecode(lines.last) as Map<String, Object?>;
  final rows = (end['result']! as List<Object?>).cast<List<Object?>>();
  switch (_fault) {
    case 'duplicate':
      rows.last = rows.first;
    case 'missing row':
      rows.removeLast();
    case 'wrong hash':
      rows.last[2] = rows.first[2];
    case 'foreign file':
      rows.last[0] = 'src/foreign.ts';
    case 'foreign context':
      rows.last[1] = 'unseen';
    default:
      return;
  }
  lines.last = jsonEncode(end);
}

void _replaceTarget(List<String> lines, List<Object?> target) {
  final end = jsonDecode(lines.last) as Map<String, Object?>;
  final cells = (end['result']! as List<Object?>).cast<List<Object?>>();
  final sites =
      cells.singleWhere((c) => c.first == 'src/a.ts').last as List<Object?>;
  (sites.single as List<Object?>).last = target;
  lines.last = jsonEncode(end);
}
