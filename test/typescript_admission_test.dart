// Exercise the real guarded component, independent compiler and Plan request
// directly, with the independent compiler supplied by the test environment.
// ignore_for_file: number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/typescript/admission.dart';
import 'package:archway/src/adapters/typescript/guarded_process.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/observations/guarded_inputs.dart';
import 'package:archway/src/runtime/runtime_process.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

const _files = {'a.ts', 'empty.tsx', 'b.d.mts', 'c.cts', 'unused.ts'};
final _format = typeScriptProjectFormat;
late String _root;
late GuardedProcess _tool;
void _put(String name, String text) {
  File(p.join(_root, name))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
}

Future<List<TypeScriptContext>> _admit() async {
  final request = ProjectRequest(
    RepositorySelection(_root),
    PlanProject('app', _format, ['./'], 0, configFile: 'app.json'),
    CanonicalCorpus.fromAdmitted(_files).sourceViews([_format])[_format]!,
    adapterLabel: 'TypeScript',
    repeatedEvidenceCode: 'repeat',
    contextDescriptorRecovery: 'descriptor',
    contextMembershipRecovery: 'membership',
  );
  return (await admitTypeScript(request, _tool, GuardedInputs(_root))).contexts;
}

void _prepareTool() {
  final component = Directory('tool/typescript/build')
      .resolveSymbolicLinksSync();
  _tool = GuardedProcess(
    RuntimeProcesses(null, null),
    Platform.environment['ARCHWAY_TEST_NODE']!,
    component,
    {
      for (final file in Directory(component).listSync().whereType<File>())
        p.basename(file.path): sha256
            .convert(file.readAsBytesSync())
            .toString(),
    },
  );
}

void main() {
  _prepareTool();
  setUp(() {
    final temp = Directory.systemTemp.createTempSync();
    addTearDown(() => temp.deleteSync(recursive: true));
    _root = temp.resolveSymbolicLinksSync();
    for (final name in {..._files, 'excluded.ts', 'other.js'}) {
      _put(name, '');
    }
    _put('a.ts', 'import "alias"; const unrelated: number = "text";');
  });
  _formatTest();
  test(
    'shared files survive distinct referenced modes without an index',
    () async {
      _prepareOverlap();
      final contexts = await _admit();
      expect(contexts.map((c) => c.admission.descriptor['config_path']), [
        'app.json',
        'ref/tsconfig.json',
      ]);
      _verifyMembership(contexts);
      await _verifyOptions(contexts);
    },
  );
  _invalidClosures();
  _modeCases();
  _bundlerDefault();
  _unsupportedOptions();
  _baseUrlCases();
}

void _prepareOverlap() {
  _put('base/options.json', '''{"compilerOptions":{"module":"NodeNext",
    "paths":{"alias":["./one.ts"]},"types":["sample"]}}''');
  _put('app.json', '''{"extends":"./base/options.json","files":["a.ts","empty.tsx","excluded.ts"],
    "references":[{"path":"./ref"}]}''');
  _put(
    'ref/tsconfig.json',
    '''{"compilerOptions":{"module":"ESNext","moduleResolution":"Bundler",
    "customConditions":["browser"],"paths":{"alias":["./two.ts"]}},
    "include":["../a.ts","../b.d.mts","../c.cts"]}''',
  );
  _put('base/one.ts', 'export {}');
  _put('ref/two.ts', 'export {}');
  _put('node_modules/@types/sample/index.d.ts', '');
}

void _verifyMembership(List<TypeScriptContext> contexts) {
  final first = contexts.first, second = contexts.last;
  expect(first.admission.contextId, isNot(second.admission.contextId));
  expect(first.admission.cells.map((c) => c.file), ['a.ts', 'empty.tsx']);
  expect(second.admission.cells.map((c) => c.file), [
    'a.ts',
    'b.d.mts',
    'c.cts',
  ]);
  expect(_files.difference(contexts.expand((c) => c.sources.keys).toSet()), {
    'unused.ts',
  });
  for (final context in contexts) {
    _compareCompiler(context);
  }
}

Future<void> _verifyOptions(List<TypeScriptContext> contexts) async {
  final first = contexts.first, second = contexts.last;
  _expectMode(first, inherited: true);
  _expectMode(second, inherited: false);
  _put(
    'base/options.json',
    '{"compilerOptions":{"module":"NodeNext","strict":true}}',
  );
  final changed = await _admit();
  expect(changed.first.admission.contextId, isNot(first.admission.contextId));
  expect(changed.last.admission.contextId, second.admission.contextId);
}

void _compareCompiler(TypeScriptContext context) {
  final compiler = Platform.environment['ARCHWAY_TEST_TSC']!;
  final result = Process.runSync(compiler, [
    '--showConfig',
    '-p',
    context.config,
  ], workingDirectory: _root);
  expect(result.exitCode, 0, reason: result.stdout.toString());
  // Root lists precede reference redirects and transitive imports.
  final parsed = jsonDecode(result.stdout as String) as Map<String, Object?>;
  final listed = (parsed['files'] as List<Object?>).cast<String>().map(
    (file) => p.relative(p.join(p.dirname(context.config), file), from: _root),
  );
  expect(context.sources.keys, unorderedEquals(listed.where(_files.contains)));
}

void _invalidClosures() {
  for (final entry in {
    'missing root': null,
    'missing base': '{"extends":"./missing"}',
    'extends cycle': '{"extends":"./app.json"}',
    'reference cycle': '{"references":[{"path":"./app.json"}]}',
    'missing reference': '{"references":[{"path":"./missing"}]}',
    'missing path': '{"references":[{}]}',
    'numeric path': '{"references":[{"path":42}]}',
    'missing member': '{"files":["absent.ts"]}',
    'invalid include': '{"include":false}',
  }.entries) {
    test('rejects incomplete closure with ${entry.key}', () async {
      if (entry.value case final String config) _put('app.json', config);
      await expectLater(_admit(), throwsFormatException);
    });
  }
}

void _modeCases() {
  for (final pair in [
    ('Node20', 'Node16', ''),
    ('ES2020', 'Node10', ''),
    ('NodeNext', 'Bundler', ''),
    ('NodeNext', 'NodeNext', ',"types":["*"]'),
    ('NodeNext', 'NodeNext', ',"futureMode":true'),
  ]) {
    test('retains membership and qualifies $pair', () async {
      _put('app.json', '''{"compilerOptions":{"module":"${pair.$1}",
        "moduleResolution":"${pair.$2}"${pair.$3}},"files":["link.ts"]}''');
      Link(p.join(_root, 'link.ts')).createSync('a.ts');
      final contexts = await _admit();
      expect(contexts, hasLength(1));
      final context = contexts.single;
      expect(context.sources, {
        'a.ts': (
          route: p.join(_root, 'link.ts'),
          physical: p.join(_root, 'a.ts'),
        ),
      });
      expect(
        context.gap,
        pair.$2 == 'Bundler' || pair.$3.isNotEmpty ? isNotNull : isNull,
      );
    });
  }
}

void _formatTest() {
  test('TypeScript selects supported sources and policy vocabulary', () {
    expect(
      {
        ..._files,
        'other.js',
        'view.vue',
        'a.d.ts',
        'b.mts',
        'c.d.cts',
      }.where(_format.isSourcePath).toSet(),
      {..._files, 'a.d.ts', 'b.mts', 'c.d.cts'},
    );
    expect(_format.configField, 'tsconfig');
    expect(_format.supportsTypeOnly, isTrue);
    expect(_format.allowsMultipleContextsPerSource, isTrue);
    expect(_format.admitsUseSelector('node:fs'), isTrue);
    expect(_format.admitsPackageSelector('npm:@org/1-lib.js'), isTrue);
    expect(
      _format.declarationSections.keys,
      unorderedEquals([
        'dependencies',
        'dev_dependencies',
        'optional_dependencies',
        'peer_dependencies',
      ]),
    );
  });
}

void _expectMode(TypeScriptContext context, {required bool inherited}) {
  expect(context.gap, isNull);
  final options = jsonDecode(context.options) as Map<String, Object?>;
  expect((options['paths'] as Map<String, Object?>)['alias'], [
    inherited ? './one.ts' : './two.ts',
  ]);
  // Public ts.ModuleKind and ts.ModuleResolutionKind wire values.
  if (inherited) {
    expect(options['module'], 199);
    expect(options['types'], ['sample']);
    expect(
      p.equals(options['pathsBasePath'] as String, p.join(_root, 'base')),
      isTrue,
    );
  } else {
    expect(options['module'], 99);
    expect(options['moduleResolution'], 100);
    expect(options['customConditions'], ['browser']);
  }
}

void _bundlerDefault() {
  test(
    'ESNext defaults to the same Bundler context as explicit resolution',
    () async {
      _put(
        'app.json',
        '{"compilerOptions":{"module":"ESNext"},"files":["a.ts"]}',
      );
      final implicit = (await _admit()).single;
      expect(implicit.gap, isNull);
      _put('app.json', '''{"compilerOptions":{"module":"ESNext",
      "moduleResolution":"Bundler"},"files":["a.ts"]}''');
      final explicit = (await _admit()).single;
      expect(explicit.gap, isNull);
      expect(implicit.admission.contextId, explicit.admission.contextId);
    },
  );
}

void _baseUrlCases() {
  for (final (module, resolution, inherited) in [
    ('ESNext', 'Bundler', false),
    ('Node20', 'Node16', true),
    ('NodeNext', 'NodeNext', true),
    ('ES2020', 'Node10', true),
  ]) {
    test(
      '$module/$resolution qualifies baseUrl against its release compiler',
      () async {
        const option = '"baseUrl":"./src"';
        if (inherited) _put('base.json', '{"compilerOptions":{$option}}');
        _put('app.json', '''{${inherited ? '"extends":"./base.json",' : ''}
        "compilerOptions":{"module":"$module","moduleResolution":"$resolution"
          ${inherited ? '' : ',$option'}},"files":["a.ts"]}''');
        final context = (await _admit()).single;
        expect(context.sources.keys, ['a.ts']);
        expect(context.gap, resolution == 'Node10' ? isNull : isNotNull);
      },
    );
  }
}

void _unsupportedOptions() {
  for (final option in ['"target":"ES2026"', '"lib":["es2026"]']) {
    test('unsupported $option preserves both sets of roots', () async {
      _put('app.json', '''{"compilerOptions":{"module":"NodeNext",$option},
        "files":["a.ts"],"references":[{"path":"./ref"}]}''');
      _put('ref/tsconfig.json', '''{"compilerOptions":{"module":"NodeNext"},
        "files":["../empty.tsx"]}''');
      final contexts = await _admit();
      expect(contexts.first.gap, isNotNull);
      expect(contexts.last.gap, isNull);
      expect(contexts.first.sources.keys, ['a.ts']);
      expect(contexts.last.sources.keys, ['empty.tsx']);
      for (final context in contexts) {
        _compareCompiler(context);
      }
    });
  }
}
