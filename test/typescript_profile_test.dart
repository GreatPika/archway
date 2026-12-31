// Test the guarded component through admission, real wire bytes and Plan.
// ignore_for_file: number-of-imports

import 'dart:convert';
import 'dart:io';

import 'package:archway/src/adapters/guarded_scip/acquisition.dart';
import 'package:archway/src/adapters/scip/scip.dart';
import 'package:archway/src/adapters/scip/scip.g.dart';
import 'package:archway/src/adapters/typescript/admission.dart';
import 'package:archway/src/adapters/typescript/profile.dart';
import 'package:archway/src/core/assessment/assessment.dart';
import 'package:archway/src/core/assessment/project_evidence.dart';
import 'package:archway/src/core/plan/plan.dart';
import 'package:archway/src/core/plan/policy_definition.dart';
import 'package:archway/src/core/plan/project_format.dart';
import 'package:archway/src/observations/guarded_inputs.dart';
import 'package:archway/src/policy_loading/policy_loader.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support/typescript_fixture.dart';

part 'typescript_packages.dart';

late String _root;
final _tool = installedTypeScriptTool();
const _target = 'lib/value.ts';
const _value =
    'console.log("loaded"); export type T = string; export const v = 1;';
final _format = typeScriptProjectFormat;

void _put(String name, String text) {
  File(p.join(_root, name))
    ..createSync(recursive: true)
    ..writeAsStringSync(text);
}

Future<Map<SourceCell, CellEvidence>> _profile(
  Map<String, String> files, {
  List<Occurrence> occurrences = const [],
  bool shared = false,
  bool missing = false,
}) {
  _prepare(files, shared);
  return _preparedProfile(files, occurrences, missing);
}

Future<Map<SourceCell, CellEvidence>> _preparedProfile(
  Map<String, String> files,
  List<Occurrence> occurrences,
  bool missing,
) async {
  final inputs = typeScriptInputs(_root);
  final admission = await _admit(files.keys.toSet(), inputs);
  final profile = _indexedProfile(
    files,
    admission.contexts,
    occurrences,
    missing,
  );
  final result = await profileTypeScript(admission, profile, _tool, inputs);
  expect(inputs.accepted, isTrue);
  expect(inputs.recheck(), isEmpty);
  return result;
}

void _prepare(Map<String, String> files, bool shared) {
  files.forEach(_put);
  _put('types/pkg/package.json', '{"types":"index.d.ts"}');
  _put('package.json', '{"type":"module"}');
  final members = jsonEncode(files.keys.toList());
  _put(
    'app.json',
    '''{"compilerOptions":{"module":"NodeNext","typeRoots":["./types"],"verbatimModuleSyntax":true},
    "files":$members${shared ? ',"references":[{"path":"./second.json"}]' : ''}}''',
  );
  if (shared) {
    _put(
      'second.json',
      '''{"compilerOptions":{"module":"NodeNext","verbatimModuleSyntax":false},
    "files":$members}''',
    );
  }
}

Future<TypeScriptAdmission> _admit(Set<String> files, GuardedInputs inputs) {
  return admitTypeScript(fixtureRequest(_root, files), _tool, inputs);
}

GuardedProfile _indexedProfile(
  Map<String, String> files,
  List<TypeScriptContext> contexts,
  List<Occurrence> occurrences,
  bool missing,
) {
  final root = Uri.file(_root).toString();
  final sources = {
    for (final f in files.keys)
      f: (file: f, uri: '$root/$f', bytes: utf8.encode(files[f]!)),
  };
  final cells = contexts.expand((c) => c.admission.cells);
  final index = ScipIndex.decode(
    _wireIndex(root, files.keys, occurrences, missing).writeToBuffer(),
    root: root,
    sources: sources,
    cells: cells,
    retainReference: isRequireReference,
  );
  return GuardedProfile(index, cells, {
    for (final source in sources.values)
      source.file: sha256.convert(source.bytes).toString(),
  });
}

Index _wireIndex(
  String root,
  Iterable<String> files,
  List<Occurrence> occurrences,
  bool missing,
) => Index(
  metadata: Metadata(projectRoot: root),
  documents: [
    for (final file in files)
      if (!missing || file != files.first)
        Document(
          relativePath: file,
          positionEncoding: 2,
          occurrences: file == files.first
              ? occurrences
              : [
                  Occurrence(
                    symbol: '$file/',
                    symbolRoles: 1,
                    range: [0, 0, 0],
                  ),
                ],
        ),
  ],
);

void main() {
  setUp(() {
    _root = temporaryProject();
  });
  for (final ext in ['ts', 'tsx']) {
    test('exact $ext inventory including nested types and wrappers', () async {
      final result = await _inventory('ui/a.$ext');
      expect(result.every((e) => e.coverage == WorkCoverage.complete), isTrue);
    });
  }
  _typeExports();
  _variance();
  _conflicts();
  _missing();
  _scopeAndTypes();
  _uncertainWrites();
  _malformed();
  _kinds();
  _packages();
  _declarationRoutes();
  _loaderScopes();
  _constEnumScopes();
  _referenceModes();
  _sourceAliases();
  _ambiguousCss();
  _staticResources();
  _explicitBuiltins();
  _mappedOutputs();
  _unavailableRuntime();
  _selfReferences();
}

void _declarationRoutes() {
  for (final first in ['a.ts', 'linked.d.ts']) {
    test('declaration routes shared with $first first', () async {
      const files = {'a.ts': 'import "./lib/value.js";', _target: _value};
      files.forEach(_put);
      final second = first == 'a.ts' ? 'linked.d.ts' : 'a.ts';
      _routeConfigs(first, second);
      final result = await _preparedProfile(files, [], false);
      final cells = result.entries.where((e) => e.key.file == 'a.ts');
      expect(cells, hasLength(2));
      for (final entry in cells) {
        final app = entry.key.contextId.startsWith('app.json@');
        expect(entry.value.gaps, isEmpty);
        expect(
          entry.value.facts.single.typeOnly,
          (app ? first : second) == 'linked.d.ts',
        );
      }
    });
  }
}

void _routeConfigs(String first, String second) {
  Link(p.join(_root, 'linked.d.ts')).createSync('a.ts');
  const options = '"compilerOptions":{"module":"NodeNext"}';
  _put(
    'app.json',
    '{$options,"files":["$first","$_target"],"references":[{"path":"./second.json"}]}',
  );
  _put('second.json', '{$options,"files":["$second","$_target"]}');
}

void _loaderScopes() {
  for (final source in [
    'class C { [require("$_spec").key](require: string) { require("shadow") } }',
    'class C { @require("$_spec") method(require: string) { require("shadow") } }',
    'class C { method(@require("$_spec") require: string) { require("shadow") } }',
    'namespace Other.require { export const v = 1 } require("$_spec");',
    'namespace require { export interface A {} } require("$_spec");',
    'declare module "require" {}\nrequire("$_spec");',
  ]) {
    test('loader binding in $source', () async {
      final result = await _profile({'ui/a.ts': source, _target: _value});
      final cell = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(cell.facts.map((f) => f.specifier), [_spec]);
      expect(cell.gaps, isEmpty);
    });
  }
}

void _constEnumScopes() {
  for (final option in [
    'preserveConstEnums',
    'verbatimModuleSyntax',
    'isolatedModules',
  ]) {
    test('const enum namespace shadows loader only with $option', () async {
      const files = {
        'ui/a.ts':
            'namespace require { export const enum A { X } } require("$_spec");',
        _target: _value,
      };
      files.forEach(_put);
      _enumConfigs(option, files);
      final result = await _preparedProfile(files, [], false);
      final cells = result.entries.where((e) => e.key.file == 'ui/a.ts');
      expect(cells, hasLength(2));
      for (final entry in cells) {
        expect(entry.value.gaps, isEmpty);
        expect(entry.value.facts.map((f) => f.specifier), [
          if (entry.key.contextId.startsWith('second.json@')) _spec,
        ]);
      }
    });
  }
}

void _enumConfigs(String option, Map<String, String> files) {
  final members = jsonEncode(files.keys.toList());
  final options = '"compilerOptions":{"module":"NodeNext","$option"';
  _put(
    'app.json',
    '{$options:true},"files":$members,"references":[{"path":"./second.json"}]}',
  );
  _put('second.json', '{$options:false},"files":$members}');
}

void _referenceModes() {
  test('invalid reference mode keeps a gap beside valid requests', () async {
    final result = await _profile({
      'ui/a.ts': [
        '/// <reference types="pkg" resolution-mode="invalid" />',
        '/// <reference types="pkg" custom=">" resolution-mode="invalid" />',
        '/// <reference types="pkg" custom=">" resolution-mode="import" />',
        '/// <reference custom=">" resolution-mode="require" types="pkg" />',
        'import "$_spec";',
        'namespace require { export const x = 1 } require("shadow");',
      ].join('\n'),
      _target: _value,
      'types/pkg/index.d.ts': 'export {}',
    });
    final cell = result.entries
        .singleWhere((e) => e.key.file == 'ui/a.ts')
        .value;
    expect(
      cell.gaps.keys.map(
        (gap) => (gap.startLine, gap.startColumn, gap.endColumn),
      ),
      [(1, 22, 27), (2, 22, 27)],
    );
    expect(cell.facts.map((fact) => fact.span.startLine), [3, 4, 5]);
  });
}

const _bundlerConfig =
    '{"compilerOptions":{"module":"ESNext","moduleResolution":"Bundler"},"files":["a.ts"]}';

void _ambiguousCss() {
  test('ambiguous SCIP evidence prevents CSS exclusion', () async {
    _put('app.css', '');
    final result = await _profile(
      {'a.ts': 'import "./app.css";', _target: _value, 'other.ts': _value},
      occurrences: [
        for (final file in [_target, 'other.ts'])
          Occurrence(symbol: '$file/', range: [0, 7, 18]),
      ],
    );
    expect(result.values.first.gaps.keys.single.startLine, 1);
  });
}

void _staticResources() {
  test(
    'only proved CSS and SVG resources leave the source inventory',
    () async {
      const files = {
        'a.ts': '''import "./app.css";
import styles from "./app.module.css";
import "./missing.css";
import "./code.css";
import "./alias.css";
import logo from "./logo.svg";
import "./missing.svg";
import "./code.svg";''',
        'code.css.ts': _value,
        'code.svg.ts': _value,
      };
      files.forEach(_put);
      _put('app.json', _bundlerConfig);
      for (final name in [
        'app.css',
        'app.module.css',
        'code.css',
        'logo.svg',
        'code.svg',
      ]) {
        _put(name, '');
      }
      _link('alias.css', 'a.ts');
      final cell = (await _preparedProfile(files, [], false)).values.first;
      expect(cell.gaps.keys.map((s) => s.startLine), [3, 5, 7]);
      expect(cell.facts.map((f) => (f.target as DirectLocalTarget).path), [
        'code.css.ts',
        'code.svg.ts',
      ]);
    },
  );
}

void _explicitBuiltins() {
  test(
    'only explicit known Node requests establish a Bundler builtin',
    () async {
      const files = {
        'a.ts': '''import "node:async_hooks";
import type { Stats } from "node:fs";
import "node:invented";
import "async_hooks";''',
      };
      files.forEach(_put);
      _put('app.json', _bundlerConfig);
      final cell = (await _preparedProfile(files, [], false)).values.single;
      expect(
        cell.facts.map(
          (f) => ((f.target as DirectNamedTarget).dependencyKey, f.typeOnly),
        ),
        [('node:async_hooks', false), ('node:fs', true)],
      );
      expect(cell.gaps.keys.map((s) => s.startLine), [3, 4]);
    },
  );
}

void _sourceAliases() {
  for (final mode in ['NodeNext', 'ES2020']) {
    final options = mode == 'NodeNext'
        ? '{"module":"NodeNext","paths":{"@core/*":["./lib/*"]}}'
        : '{"module":"ES2020","moduleResolution":"node","paths":{"@core/value":["./lib/value.ts"]}}';
    test('explicit $mode paths resolve local sources without an installation', () async {
      const files = {
        'ui/a.ts':
            'import "@core/value";\nimport "@core/types";\nimport "unknown";',
        _target: _value,
        'lib/types.d.ts': 'export type T = string;',
      };
      files.forEach(_put);
      _put(
        'app.json',
        '{"compilerOptions":$options,"files":${jsonEncode(files.keys.toList())}}',
      );
      final result = await _preparedProfile(files, [], false);
      final evidence = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(evidence.facts.map((f) => (f.target as DirectLocalTarget).path), [
        _target,
      ]);
      expect(evidence.gaps.keys.map((s) => s.startLine).toSet(), {2, 3});
    });
  }
}

void _mappedOutputs() {
  test('runtime conditions must select a valid emitted path', () async {
    const files = {
      'src/a.ts': 'import "#path";\nimport "#nested";\nimport "#invalid";\nimport "#blocked";',
      'src/b.ts': _value,
    };
    files.forEach(_put);
    _put('package.json', """
      {"name":"app","type":"module","imports":{
        "#path":"./src/a.js",
        "#nested":{"node":{"types":"./out/a.js"},"default":"./out/b.js"},
        "#invalid":{"0":"./out/b.js","default":"./out/a.js"},
        "#blocked":{"node":null,"default":"./out/a.js"}}}
    """);
    _put('app.json', """
      {"compilerOptions":{"module":"NodeNext","rootDir":"src","outDir":"out",
        "paths":{"#*":["./src/a.ts"]}},"files":["src/a.ts","src/b.ts"]}
    """);
    final cell = (await _preparedProfile(files, [], false)).values.first;
    expect(cell.gaps.keys.map((s) => s.startLine), [1, 3, 4]);
    expect((cell.facts.single.target as DirectLocalTarget).path, 'src/b.ts');
  });
}

void _unavailableRuntime() {
  test('runtime mappings cannot fall through a missing branch or load declarations', () async {
    const files = {
      'a.ts': 'import "#x";\nimport "app";\nimport type {T} from "app";',
      'api.d.ts': 'export type T = string;',
      'allowed.ts': _value,
    };
    files.forEach(_put);
    _put('package.json', """
      {"name":"app","type":"module","exports":"./api.d.ts",
       "imports":{"#x":{"import":"./missing.js","default":"./allowed.js"}}}
    """);
    _put('app.json', """
      {"compilerOptions":{"module":"NodeNext","paths":{"#x":["./allowed.ts"]}},
       "files":["a.ts","api.d.ts","allowed.ts"]}
    """);
    final cell = (await _preparedProfile(files, [], false)).values.first;
    expect(cell.gaps.keys.map((s) => s.startLine), [1, 2]);
    expect(cell.facts.single.typeOnly, isTrue);
  });
}

void _selfReferences() {
  for (final key in ['other', 'foo']) {
    test('unresolved $key paths cannot prove a runtime self-reference', () async {
      const files = {'ui/a.ts': 'import "foo";', 'api.ts': _value};
      files.forEach(_put);
      _put('runtime.js', 'exports.v = 2;');
      _put(
        'package.json',
        '{"name":"foo","exports":{"types":"./api.ts","default":"./runtime.js"}}',
      );
      _put(
        'app.json',
        '{"compilerOptions":{"module":"NodeNext","paths":{"$key":["./missing.ts"]}},"files":["ui/a.ts","api.ts"]}',
      );
      final result = await _preparedProfile(files, [], false);
      final evidence = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(evidence.facts, isEmpty);
      expect(evidence.gaps.keys.map((s) => s.startLine), [1]);
    });
  }
}

const _spec = '../lib/value.js';

void _typeExports() {
  test(
    'star re-exports retain explicit type markers and original spans',
    () async {
      final result = await _profile({
        'ui/a.ts':
            '''export type * from "$_spec";
export type * as values from "$_spec";
export * from "$_spec";
export typ * from "$_spec";''',
        _target: _value,
      });
      final evidence = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(
        evidence.facts.map(
          (f) =>
              (f.kind.label, f.typeOnly, f.span.startLine, f.span.startColumn),
        ),
        [
          ('export', true, 1, 20),
          ('export', true, 2, 30),
          ('export', false, 3, 15),
        ],
      );
      expect(evidence.gaps.keys.map((s) => s.startLine).toSet(), {4});
    },
  );
}

void _variance() {
  test(
    'variance modifiers are distinct from malformed parameter lists',
    () async {
      final result = await _profile({
        'ui/a.d.ts': '''export type Producer<out ValueType = unknown> = {read(): ValueType};
interface Consumer<in T> {write(value: T): void}
type Invalid<other T> = {};
type Missing<out default> = {};
type Colon<in T: number> = {};''',
      });
      expect(result.values.single.gaps.keys.map((s) => s.startLine).toSet(), {
        3,
        4,
        5,
      });
    },
  );
}

List<String> _lines(String file) => [
  '/// <reference path="../lib/value.ts" />',
  '/// <reference types="pkg" />',
  '/*😀*/ import "$_spec";',
  'import {type T,v} from "$_spec";',
  'import x = require("$_spec");',
  'export * from "$_spec";',
  'import((`$_spec`));',
  '(require)(("$_spec"));',
  'type A = Array<Promise<import("$_spec").T>>;',
  r'import "../lib/val\u0075e.js";',
  '// require("noise")',
  'const alias = require; alias("noise");',
  'function a({require}){ require("noise") }',
  'function b(){ require("noise"); var require }',
  'try {} catch(require){ require("noise") }',
  '{ require("noise"); const {a:require}=obj }',
  'function c(){ require("noise"); function require(){} }',
  if (file.endsWith('tsx')) 'const view=<div>require("noise")</div>;',
];
Future<Iterable<CellEvidence>> _inventory(String file) async {
  final lines = _lines(file);
  final result = await _profile({
    file: lines.join('\r\n'),
    _target: _value,
    'types/pkg/index.d.ts': 'export {}',
    'ui/shadow.ts': 'require("noise"); import {v as require} from "$_spec";',
    'ui/ambient.d.ts': 'import "$_spec";',
  });
  final entry = result.entries.singleWhere((e) => e.key.file == file);
  final evidence = entry.value;
  _relations(evidence);
  _locations(entry.key, evidence, lines);
  CellEvidence forFile(String name) =>
      result.entries.singleWhere((e) => e.key.file == name).value;
  expect(forFile('ui/shadow.ts').facts.single.kind.label, 'import');
  expect(forFile('ui/ambient.d.ts').facts.single.typeOnly, isTrue);
  return result.values;
}

void _relations(CellEvidence evidence) {
  expect(evidence.gaps, isEmpty);
  expect(evidence.facts.map((fact) => (fact.kind.label, fact.typeOnly)), [
    ('import_type', true),
    ('import_type', true),
    ('import', false),
    ('import', false),
    ('require', false),
    ('export', false),
    ('dynamic_import', false),
    ('require', false),
    ('import_type', true),
    ('import', false),
  ]);
}

void _locations(SourceCell cell, CellEvidence evidence, List<String> lines) {
  for (final (i, fact) in evidence.facts.indexed) {
    final line = lines[i], start = lines[i].indexOf(RegExp('["`]'));
    expect(fact.span, (
      startLine: i + 1,
      startColumn: start + 1,
      endLine: i + 1,
      endColumn: line.lastIndexOf(line[start]) + 2,
    ));
    expect(
      fact.specifier,
      i == 0
          ? '../lib/value.ts'
          : i == 1
          ? 'pkg'
          : _spec,
    );
    expect(
      (fact.target as DirectLocalTarget).path,
      i == 1 ? 'types/pkg/index.d.ts' : _target,
    );
    expect(
      (fact.source, fact.contextId, fact.branch, fact.kind.participatesInGraph),
      (cell.file, cell.contextId, null, true),
    );
  }
}

Future<Map<SourceCell, CellEvidence>> _conflictCases() => _profile(
  {
    'ui/a.ts': '''import "../lib/value.js";
require(foo);
import(`x\${name}`);
require("../lib/value.js");
import "../lib/value.js";
with (obj) { require("../lib/value.js") }
import type {type T} from "../lib/value.js";
''',
    _target: _value,
    'lib/other.ts': 'export {}',
  },
  occurrences: [
    Occurrence(
      symbol: 'scip-typescript npm @types/node 1.0.0 require.',
      range: [3, 0, 7],
    ),
    Occurrence(symbol: 'local 1', range: [3, 0, 7]),
    for (final file in [_target, 'lib/other.ts'])
      Occurrence(symbol: '$file/', range: [4, 7, 24]),
  ],
);

void _conflicts() {
  test(
    'computed, uncertain, conflicting and ambiguous sites retain a denial',
    () async {
      final result = await _conflictCases();
      final evidence = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(
        evidence.gaps.keys.map(
          (s) => (s.startLine, s.startColumn, s.endColumn),
        ),
        [
          (2, 9, 12),
          (3, 8, 18),
          (4, 9, 26),
          (5, 8, 25),
          (6, 22, 39),
          (7, 27, 44),
        ],
      );
      expect(evidence.facts.single.span.startLine, 1);
      await _bans(evidence.facts.single, false);
    },
  );
}

void _missing() {
  test(
    'missing document preserves independently resolved facts with gaps',
    () async {
      final result = await _profile({
        'ui/a.ts': 'import "../lib/value.js";',
        _target: _value,
      }, missing: true);
      final evidence = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(evidence.gaps.keys.single, evidence.facts.single.span);
      expect(evidence.gaps.values.single, isNull);
      expect(evidence.coverage, WorkCoverage.partial);
    },
  );
}

void _malformed() {
  for (final invalid in [
    'const = ;',
    'require(require());',
    'import("$_spec", 01);',
    'import x from ;',
    r'import "../lib/value\056js";',
  ]) {
    test('malformed $invalid does not hide an independent import', () async {
      final result = await _profile({
        'ui/a.ts': 'import "../lib/value.js";\n$invalid',
        _target: _value,
      });
      final evidence = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(evidence.gaps.keys.map((s) => s.startLine), [2]);
      expect(evidence.facts.single.span.startLine, 1);
    });
  }
}

void _scopeAndTypes() {
  test(
    'directive after hashbang, type positions and default parameter survive',
    () async {
      final result = await _profile({
        'ui/a.ts':
            '''#!/usr/bin/env node
/// <reference path="../lib/value.ts" />
foo as import("$_spec").T;
foo satisfies import("$_spec").T;
function f<T extends import("$_spec").T>() {}
function g(x=require("$_spec")) { var require=foo }
import("$_spec") as unknown;''',
        _target: _value,
      });
      final evidence = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(
        evidence.facts.map((f) => (f.span.startLine, f.kind.label, f.typeOnly)),
        [
          (2, 'import_type', true),
          (3, 'import_type', true),
          (4, 'import_type', true),
          (5, 'import_type', true),
          (6, 'require', false),
          (7, 'dynamic_import', false),
        ],
      );
      expect(evidence.gaps, isEmpty);
    },
  );
}

void _uncertainWrites() {
  for (final write in [
    '({require}=obj);',
    'for(require of xs){}',
    'require++;',
    '--require;',
  ]) {
    test('uncertain require after $write', () async {
      final result = await _profile({
        'ui/a.ts': '$write\nrequire("$_spec");',
        _target: _value,
      });
      final evidence = result.entries
          .singleWhere((e) => e.key.file == 'ui/a.ts')
          .value;
      expect(evidence.facts, isEmpty);
      expect(evidence.gaps.keys.single.startLine, 2);
    });
  }
}

Future<void> _bans(DirectDependencyFact fact, bool typeOnly) async {
  _put('architecture.yaml', '''
version: 5
projects: [{id: app, adapter: typescript, tsconfig: app.json, package_roots: [./]}]
scope: [ui/, lib/]
exclude: []
subsystems: []
nodes:
  - {id: UI, responsibility: View, owns: [ui/], allows: [Lib], public: []}
  - {id: Lib, responsibility: Library, owns: [lib/], allows: [], public: all}
forbidden_dependencies:
  types: {from: [{module: UI}], to: [{module: Lib}], type_only: true}
  runtime: {from: [{module: UI}], to: [{module: Lib}], type_only: false}
  either: {from: [{module: UI}], to: [{module: Lib}]}
''');
  final loaded = await loadPlan(
    RepositorySelection(_root),
    formats: ProjectFormats([_format]),
  );
  final plan =
      loaded.plan ?? fail(loaded.diagnostics.map((d) => d.message).join());
  final matches = plan.directLocalMatches(
    fact.source,
    (fact.target as DirectLocalTarget).path ?? fail('Missing target'),
    typeOnly: fact.typeOnly,
  );
  expect(matches.rules.map((r) => r.id), [
    typeOnly ? 'types' : 'runtime',
    'either',
  ]);
}

const _forms = [
  ('import type {T}', true),
  ('export type {T}', true),
  ('import {type T}', false),
  ('export {type T}', false),
];

void _kinds() {
  for (final (form, whole) in _forms) {
    test('NodeNext $form preserves only the emitted requests', () async {
      final result = await _profile({
        'ui/a.ts': '$form from "../lib/value.js";',
        _target: _value,
      }, shared: true);
      final cells = result.entries.where((e) => e.key.file == 'ui/a.ts');
      expect(cells, hasLength(2));
      for (final cell in cells) {
        final preserved = cell.key.contextId.startsWith('app.json@');
        final typeOnly = !preserved || whole;
        expect(cell.value.coverage, WorkCoverage.complete);
        final fact = cell.value.facts.single;
        expect(
          (fact.typeOnly, fact.contextId, fact.specifier),
          (typeOnly, cell.key.contextId, '../lib/value.js'),
        );
        await _bans(fact, typeOnly);
        _checkEmit(preserved, typeOnly);
      }
    });
  }
}

void _checkEmit(bool preserved, bool typeOnly) {
  final emit = Process.runSync(Platform.environment['ARCHWAY_TEST_TSC']!, [
    '--ignoreConfig',
    '--module',
    'NodeNext',
    '--verbatimModuleSyntax',
    preserved.toString(),
    'ui/a.ts',
    '--outDir',
    'dist',
    '--rootDir',
    '.',
  ], workingDirectory: _root);
  expect(emit.exitCode, 0, reason: emit.stdout.toString());
  expect(
    File(p.join(_root, 'dist/ui/a.js'))
        .readAsStringSync()
        .contains('../lib/value.js'),
    !typeOnly,
  );
}
