part of 'typescript_profile_test.dart';

const _app = 'app/use.mts';
const _peer = '1.0.0(peer@2.0.0)';
const _nestedPeer = '1.0.0(peer@2.0.0(nested@1.0.0))(sibling@1.0.0)';
const _folders = {
  'peers': 'foo@1.0.0_peer@2.0.0_nested@1.0.0__sibling@1.0.0',
  'short': 'foo@1.0.0_44b52cc89e10450ebc9b691d67bf16dd',
  'forged': 'foo@1.0.0_44b52cc89e10450ebc9b691d67bf16d0',
};
const _manifest = {
  'name': 'app',
  'dependencies': {
    'foo': '^1',
    'alias': 'npm:@scope/pkg@1',
    'other': 'npm:@scope/pkg@1',
    'local': '*',
  },
  'optionalDependencies': {'foo': '1.0.0'},
  'devDependencies': {'foo': '^1', '@types/foo': '1'},
  'peerDependencies': {'peer': '2'},
};
const _policy = '''
version: 5
projects: [{id: app, adapter: typescript, tsconfig: app.json, package_roots: [app/, workspace/]}]
scope: [app/]
exclude: []
subsystems: []
nodes:
  - {id: App, responsibility: App, owns: [app/], allows: [], public: []}
external_dependencies:
  packages:
    - project: app
      root: app/
      owner: App
      dependencies:
        constraints: {local: {source: path, roots: [{project: app, root: workspace/}], entrypoint: api.ts}}
      dev_dependencies: {deny: [foo, "@types/foo"]}
      optional_dependencies: {allow: [foo]}
      peer_dependencies: {required: [peer]}
    - {project: app, root: workspace/, owner: App}
forbidden_dependencies:
  foo_entry: {from: [{module: App}], to: [{dependency: "npm:foo", target_file: private.js}]}
  alias_entry: {from: [{module: App}], to: [{dependency: "npm:@scope/pkg", target_file: private.js}]}
  runtime: {from: [{module: App}], to: [{dependency: "npm:foo"}]}
  provider: {from: [{module: App}], to: [{dependency: "npm:@types/foo"}]}
''';

void _link(String name, String target) {
  final link = Link(p.join(_root, name));
  link.parent.createSync(recursive: true);
  link.createSync(p.join(_root, target));
}

void _install(bool pnpm, String change) {
  _put('app/package.json', jsonEncode(_manifest));
  _put(
    'workspace/package.json',
    '{"name":"local","version":"1.0.0","types":"api.ts"}',
  );
  _put('workspace/api.ts', 'export {};');
  _link('app/node_modules/local', 'workspace');
  _put('app/node_modules/@types/foo/index.d.ts', 'export const value: string;');
  _put(
    'app/node_modules/@types/foo/package.json',
    '{"name":"@types/foo","version":"1.0.0","types":"index.d.ts"}',
  );
  _installRuntime(pnpm, change);
  _put(
    'node_modules/alias/package.json',
    '{"name":"@scope/pkg","version":"1.0.0","exports":{"import":"./es.mjs","require":"./c.cjs"}}',
  );
  _put('node_modules/alias/es.mjs', '');
  _put('node_modules/alias/c.cjs', '');
  _put(
    'node_modules/other/package.json',
    '{"name":"@scope/pkg","version":"1.0.0","main":"es.mjs"}',
  );
  _put('node_modules/other/es.mjs', '');
  if (change == 'own lock' || change == 'competing locks') {
    _importerLock(pnpm);
  }
  if (change != 'lock' && change != 'own lock') _installLock(pnpm, change);
}

void _installRuntime(bool pnpm, String change) {
  final prefix = change == 'own lock' ? 'app/' : '';
  final store = change == 'alternate' ? 'vendor/store' : 'node_modules/.pnpm';
  if (const {'short', 'forged'}.contains(change)) {
    _put('node_modules/.modules.yaml', 'virtualStoreDirMaxLength: 42');
  }
  final folder = _folders[change] ?? 'foo@1.0.0_peer@2.0.0';
  final foo = pnpm
      ? '$prefix$store/$folder/node_modules/foo'
      : '${prefix}node_modules/foo';
  if (pnpm) _link('app/node_modules/foo', foo);
  _put(
    '$foo/package.json',
    jsonEncode({
      'name': change == 'manifest' ? 'wrong' : 'foo',
      'version': '1.0.0',
      'main': 'runtime.js',
    }),
  );
  if (change != 'entry' && change != 'nested') {
    _put('$foo/runtime.js', 'exports.value="ok";');
  }
}

void _importerLock(bool pnpm) {
  if (pnpm) {
    _put('app/pnpm-lock.yaml', '''
lockfileVersion: '9.0'
importers:
  .:
    optionalDependencies:
      foo: {specifier: 1.0.0, version: '$_peer'}
packages:
  foo@1.0.0: {}
snapshots:
  foo@$_peer: {}
''');
  } else {
    _put(
      'app/package-lock.json',
      jsonEncode({
        'lockfileVersion': 3,
        'packages': {
          '': _manifest,
          'node_modules/foo': {'version': '1.0.0'},
        },
      }),
    );
  }
}

String _toolLock(String change) {
  final tools = switch (change) {
    'tool header' => 'packageManagerDependencies: {pnpm: {specifier: 12.18.0, version: 12.18.0}}',
    'second project' => 'dependencies: {foo: {specifier: 2, version: 2.0.0}}',
    _ => null,
  };
  return tools == null
      ? ''
      : "---\nlockfileVersion: '9.0'\nimporters:\n  .:\n    $tools\n---\n";
}

String _workspaceOverrides(String change) {
  if (change == 'empty overrides') {
    _put('pnpm-workspace.yaml', 'overrides: {}');
    _put('package.json', '{"pnpm":{"overrides":{}}}');
  }
  if (!change.endsWith('workspace override')) return '';
  final selected = change == 'stale workspace override' ? '2.0.0' : '1.0.0';
  _put('pnpm-workspace.yaml', 'overrides: {foo: $selected}');
  final key = change == 'conflicting workspace override' ? 'foo' : 'other';
  _put('package.json', '{"pnpm":{"overrides":{"$key":"2.0.0"}}}');
  return 'overrides: {foo: 1.0.0}';
}

void _installLock(bool pnpm, String change) {
  if (pnpm) {
    final version = _folders.containsKey(change)
        ? _nestedPeer
        : change == 'peer'
        ? '1.0.0(peer@3.0.0)'
        : _peer;
    final overrides = _workspaceOverrides(change);
    _put('pnpm-lock.yaml', '''${_toolLock(change)}
lockfileVersion: '9.0'
$overrides
importers:
  app:
    optionalDependencies:
      foo: {specifier: 1.0.0, version: '$version'}
    dependencies:
      local: {specifier: '*', version: 'link:../workspace'}
packages:
  foo@1.0.0: {}
snapshots:
  foo@$_peer: {}
  foo@1.0.0(peer@3.0.0): {}
  foo@$_nestedPeer: {}
''');
  } else {
    _put(
      'package-lock.json',
      jsonEncode({
        'lockfileVersion': 3,
        'packages': {
          'app': _manifest,
          'app/node_modules/local': {
            'link': true,
            'resolved': change == 'link' ? 'other' : 'workspace',
          },
          'workspace': {'name': 'local', 'version': '1.0.0'},
          if (change == 'stale') 'app/node_modules/foo': {'version': '2.0.0'},
          'node_modules/foo': {'version': '1.0.0'},
          'node_modules/other': {'name': '@scope/pkg', 'version': '1.0.0'},
          'node_modules/alias': {'name': '@scope/pkg', 'version': '1.0.0'},
        },
      }),
    );
  }
}

Future<({TypeScriptAdmission admission, CellEvidence cell})> _inspectPackages(
  String source, {
  bool pnpm = false,
  String change = '',
}) async {
  _install(pnpm, change);
  final selection = RepositorySelection(_root);
  final plan = await _packagePlan(selection, source, change);
  final inputs = typeScriptInputs(_root);
  final request = _requestPackages(plan, selection);
  final admission = await admitTypeScript(request, _tool, inputs);
  final profile = _indexedProfile(
    {_app: source},
    admission.contexts,
    [],
    false,
  );
  final cell = (await profileTypeScript(
    admission,
    profile,
    _tool,
    inputs,
  )).values.single;
  expect(inputs.recheck(), isEmpty);
  _judgments(plan, request, admission, (
    cell: cell,
    entryMissing: change == 'entry' || change == 'nested',
  ));
  return (admission: admission, cell: cell);
}

ProjectRequest _requestPackages(Plan plan, RepositorySelection selection) =>
    ProjectRequest(
      selection,
      plan.projectsById['app']!,
      CanonicalCorpus.fromAdmitted({_app}).sourceViews([_format])[_format]!,
      adapterLabel: 'TypeScript',
      repeatedEvidenceCode: 'repeat',
      contextDescriptorRecovery: 'descriptor',
      contextMembershipRecovery: 'membership',
      selectedDependencies: plan.selectedDependencies('app'),
      mainPresenceRoots: {'app/'},
      mainNameRoots: {'workspace/', 'missing/'},
      entryFileKeys: plan.entryFileKeys,
    );

void _judgments(
  Plan plan,
  ProjectRequest request,
  TypeScriptAdmission admission,
  ({CellEvidence cell, bool entryMissing}) use,
) {
  final cell = use.cell;
  final project = ProjectEvidence(
    request,
    [admission.contexts.single.admission],
    [],
    [],
    discoveryComplete: true,
    declarations: admission.declarations,
  );
  final recorder = CellRecorder(project, project.cells.single)..begin();
  for (final fact in cell.facts) {
    recorder.record(fact, fact.span.startColumn);
  }
  if (cell.gaps.isNotEmpty) recorder.incomplete();
  final rows = {'app': project};
  final assessment = assignEvidence(plan, [_app], rows)
    ..projectEvidence(plan, rows, {});
  expect(
    assessment.violations.map((v) => v['code']),
    isNot(contains('PACKAGE_DEPENDENCY_REQUIRED_MISSING')),
  );
  _declarationBans(assessment);
  _useBans(assessment, cell, use.entryMissing);
}

void _useBans(
  InspectionAssessment assessment,
  CellEvidence cell,
  bool missingEntry,
) {
  final uses = assessment.violations.where((v) => v['path'] == _app);
  final foo = cell.facts.where((f) => f.specifier == 'foo');
  expect(uses.map((v) => (v['code'], v['rule_pointer'])), [
    if (foo.isNotEmpty || missingEntry)
      ('DEPENDENCY_FORBIDDEN', '/forbidden_dependencies/runtime'),
    if (cell.facts.any((f) => f.specifier == 'local'))
      ('LOCAL_TARGET_OUTSIDE_SCOPE', null),
  ]);
  final missing = assessment.unknowns.where(
    (v) => v['code'] == 'EXTERNAL_DEPENDENCY_ANALYSIS_FAILED',
  );
  expect(missing.map((v) => v['path']), [if (missingEntry) _app]);
}

void _packages() {
  group('package evidence', () {
    _unusedDeclarations();
    _selfImport();
    _moduleAugmentations();
    _importProviders();
    _typeSubpath();
    _localTypeReferences();
    _typeProvider();
    _directiveProviders();
    _aliasedProvider();
    _providers();
    _aliases();
    _instances();
    test(
      'shadowed and unverified builtins leave adjacent imports intact',
      () async {
        _put('app/node_modules/fs/index.js', '');
        final result = await _inspectPackages(
          'import "fs"; import "node:unknown"; import "node:fs/promises"; import "node:path";',
        );
        expect(result.cell.gaps, hasLength(2));
        expect(
          result.cell.facts.map(
            (f) => (f.specifier, (f.target as DirectNamedTarget).dependencyKey),
          ),
          [('node:fs/promises', 'node:fs'), ('node:path', 'node:path')],
        );
      },
    );
  });
}

void _unusedDeclarations() {
  test('unused independent sections and physical workspace entry', () async {
    final result = await _inspectPackages('');
    final roots = result.admission.declarations;
    expect(roots.keys, unorderedEquals(['app/', 'workspace/', 'missing/']));
    final app = roots['app/']!;
    _peerDeclaration(app);
    expect(roots['missing/']!.mainManifest, isNull);
    expect(
      app.occurrencesOf('foo').map((o) => (o.pointer, o.range)),
      unorderedEquals([
        ('/dependencies/foo', '^1'),
        ('/devDependencies/foo', '^1'),
        ('/optionalDependencies/foo', '1.0.0'),
      ]),
    );
    _workspaceProof(app);
  });
}

void _providers() {
  for (final pnpm in [false, true]) {
    for (final change in [
      '',
      'entry',
      'manifest',
      'own lock',
      'competing locks',
      'lock',
      if (pnpm) ...['peer', 'tool header', 'second project', ..._folders.keys],
      if (pnpm) ...[
        'workspace override',
        'stale workspace override',
        'conflicting workspace override',
        'empty overrides',
      ],
      if (pnpm) 'alternate' else 'stale',
    ]) {
      test('${pnpm ? 'pnpm' : 'npm'} provider $change', () async {
        final result = await _inspectPackages(
          'import {value} from "foo"; console.log(value);',
          pnpm: pnpm,
          change: change,
        );
        expect(
          result.admission.declarations['app/']!
              .occurrencesOf('@types/foo')
              .single
              .pointer,
          '/devDependencies/@types~1foo',
        );

        _provider(result.cell, change);
      });
    }
  }
}

void _provider(CellEvidence cell, String change) {
  const verified = {
    '',
    'tool header',
    'workspace override',
    'empty overrides',
    'entry',
    'own lock',
    'peers',
    'short',
    'alternate',
  };
  if (verified.contains(change)) {
    expect(cell.facts, hasLength(1));
    final target = cell.facts.single.target as DirectNamedTarget;
    expect(
      (target.dependencyKey, target.entryFile),
      ('npm:foo', change == 'entry' ? null : 'runtime.js'),
    );
  } else {
    expect(cell.facts, isEmpty);
    expect(cell.gaps.keys.single.startLine, 1);
  }
}

void _aliases() {
  for (final change in ['', 'link']) {
    test('alias modes, builtin and workspace $change', () async {
      final result = await _inspectPackages(
        'import "alias"; require("alias"); import "node:fs"; import "local";',
        change: change,
      );
      expect(
        result.cell.facts.map(
          (f) => switch (f.target) {
            DirectNamedTarget t => (t.dependencyKey, t.entryFile),
            DirectLocalTarget t => ('local', t.path),
            _ => null,
          },
        ),
        [
          ('npm:@scope/pkg', 'es.mjs'),
          ('npm:@scope/pkg', 'c.cjs'),
          ('node:fs', null),
          if (change == '') ('local', 'workspace/api.ts'),
        ],
      );
      expect(result.cell.gaps, hasLength(change == '' ? 0 : 1));
    });
  }
}

Future<Plan> _packagePlan(
  RepositorySelection selection,
  String source,
  String change,
) async {
  _put(_app, source);
  _put(
    'app.json',
    '{"compilerOptions":{"module":"NodeNext"},"files":["$_app"]}',
  );
  _put(
    'architecture.yaml',
    change == 'nested'
        ? _policy.replaceFirst('[app/, workspace/]', '[./]')
        : _policy,
  );

  final loaded = await loadPlan(selection, formats: ProjectFormats([_format]));
  return loaded.plan ?? fail(loaded.diagnostics.map((d) => d.message).join());
}

void _workspaceProof(PackageDeclarationRoot app) {
  final detail =
      app.occurrencesOf('local').single.detail ??
      fail('Missing workspace proof');
  expect(
    (detail.status, detail.entry, detail.manifest?.path),
    ('valid', 'workspace/api.ts', 'workspace/package.json'),
  );
  expect(detail.targets, [('app', 'workspace/')]);
}

void _declarationBans(InspectionAssessment assessment) {
  final findings = assessment.violations.where(
    (v) => v['code'] == 'PACKAGE_DEPENDENCY_NOT_ALLOWED',
  );
  expect(
    findings.map((v) => (v['path'], v['rule_pointer'])),
    unorderedEquals([
      for (final i in [0, 1])
        (
          'app/package.json',
          '/external_dependencies/packages/0/dev_dependencies/deny/$i',
        ),
    ]),
  );
}

void _instances() {
  test('nested bindings preserve physical workspace judgments', () async {
    final result = await _inspectPackages(
      'import "foo"; import "local";',
      change: 'nested',
    );
    _workspaceProof(result.admission.declarations['app/']!);
    expect(result.cell.facts.map((f) => f.specifier), ['foo', 'local']);
  });
  test('same-key aliases preserve their distinct installations', () async {
    final result = await _inspectPackages('import "alias"; import "other";');
    final targets = result.cell.facts.map((f) => f.target as DirectNamedTarget);
    expect(targets.map((t) => t.dependencyKey), [
      'npm:@scope/pkg',
      'npm:@scope/pkg',
    ]);
    expect(targets.map((t) => t.identity).toSet(), hasLength(2));
  });
}

void _selfImport() {
  test('self-reference precedes same-name installation', () async {
    const files = {'use.mts': 'import "foo";', 'a.mts': _value};
    _installLookup(files);
    final rows = await _preparedProfile(files, [], false);
    final use = rows.entries.singleWhere((e) => e.key.file == 'use.mts').value;
    expect((use.facts.single.target as DirectLocalTarget).path, 'a.mts');
  });
}

List<Occurrence> _augmentationSymbols() {
  const prefix = 'scip-typescript npm widget 1.0.0';
  const symbols = [
    "$prefix react/`'widget/sub'`/",
    "scip-typescript npm widget 2.0.0 react/`'widget/sub'`/",
    "scip-typescript npm other 1.0.0 react/`'widget/sub'`/",
    'local.ts/',
  ];
  return [
    for (final (line, extra) in symbols.indexed)
      for (final symbol in ['$prefix index/', extra])
        Occurrence(symbol: symbol, range: [line, 7, 19]),
  ];
}

void _moduleAugmentations() {
  test('module augmentation must agree with the installed package', () async {
    final files = {'use.cts': 'import "widget/sub";\n' * 4, 'local.ts': ''};
    _installLookup(files);
    _put('node_modules/widget/sub.js', '');
    final rows = await _preparedProfile(files, _augmentationSymbols(), false);
    final cell = rows[rows.keys.singleWhere((c) => c.file == 'use.cts')]!;
    expect(cell.gaps.keys.map((s) => s.startLine), [2, 3, 4]);
    expect(
      (cell.facts.single.target as DirectNamedTarget).dependencyKey,
      'npm:widget',
    );
  });
}

void _importProviders() {
  for (final spec in ['widget', 'widget/sub']) {
    test(
      'type import and runtime request prove distinct providers for $spec',
      () async {
        final files = {
          'use.cts': 'import type { Item } from "$spec"; import "$spec";',
        };
        _installLookup(files);
        _put('node_modules/@types/widget/sub.d.ts', 'export interface Item {}');
        _put('node_modules/widget/sub.js', '');
        final rows = await _preparedProfile(files, [], false);
        final cell = rows.values.single;
        expect(
          cell.facts.map(
            (f) => (f.typeOnly, (f.target as DirectNamedTarget).dependencyKey),
          ),
          [(true, 'npm:@types/widget'), (false, 'npm:widget')],
        );
        expect(cell.gaps, isEmpty);
      },
    );
  }
}

void _typeSubpath() {
  test(
    'type reference subpaths retain the verified package identity',
    () async {
      const files = {
        'use.cts':
            '/// <reference types="widget/client" />\n'
            '/// <reference types="widget/sub/../client" />\n'
            r'/// <reference types="widget/sub\..\client" />'
            '\n'
            '/// <reference types="widget/missing" />',
      };
      _installLookup(files);
      _put('node_modules/widget/client.d.ts', 'export {};');
      final cell = (await _preparedProfile(files, [], false)).values.single;
      final fact = cell.facts.single;
      expect(
        (
          fact.specifier,
          fact.typeOnly,
          (fact.target as DirectNamedTarget).dependencyKey,
        ),
        ('widget/client', true, 'npm:widget'),
      );
      expect(cell.gaps.keys.map((s) => s.startLine), [2, 3, 4]);
    },
  );
}

void _localTypeReferences() {
  test(
    'relative and absolute type references reach the same local file',
    () async {
      const target = 'local.d.ts';
      final absolute = p.join(_root, target).replaceAll(r'\', '/');
      final files = {
        'use.cts':
            '/// <reference types="./$target" />\n'
            '/// <reference types="$absolute" />',
        target: 'export {};',
      };
      _installLookup(files);
      final rows = await _preparedProfile(files, [], false);
      final cell = rows.entries
          .singleWhere((e) => e.key.file == 'use.cts')
          .value;
      expect(cell.facts.map((f) => (f.target as DirectLocalTarget).path), [
        target,
        target,
      ]);
      expect(cell.gaps, isEmpty);
    },
  );
}

void _typeProvider() {
  for (final provider in ['@types/node', 'node']) {
    test(
      'named type reference preserves literal and selected $provider',
      () async {
        const files = {'use.mts': '/// <reference types="node" />'};
        _installLookup(files);
        _put('node_modules/node/index.d.ts', '');
        _put(
          'node_modules/node/package.json',
          '{"name":"node","version":"1.0.0","types":"index.d.ts"}',
        );
        if (provider == 'node') {
          _put(
            'app.json',
            '{"compilerOptions":{"module":"NodeNext","typeRoots":["./node_modules"]},"files":["use.mts"]}',
          );
        }
        final rows = await _preparedProfile(files, [], false);
        final fact = rows.values.single.facts.single;
        final target = fact.target as DirectNamedTarget;
        expect(
          (fact.specifier, fact.typeOnly, target.dependencyKey),
          ('node', true, 'npm:$provider'),
        );
        expect(
          target.identity,
          Uri.directory(p.join(_root, 'node_modules/$provider')).toString(),
        );
      },
    );
  }
}

void _installLookup(Map<String, String> files) {
  files.forEach(_put);
  _put(
    'app.json',
    '{"compilerOptions":{"module":"NodeNext"},"files":${jsonEncode(files.keys.toList())}}',
  );
  const packages = ['foo', 'node', '@types/node', 'widget', '@types/widget'];
  final manifest = {
    'name': 'foo',
    'exports': './a.mts',
    'dependencies': {for (final name in packages) name: '1.0.0'},
  };
  _put('package.json', jsonEncode(manifest));
  _put(
    'package-lock.json',
    jsonEncode({
      'lockfileVersion': 3,
      'packages': {
        '': manifest,
        for (final name in packages) 'node_modules/$name': {'version': '1.0.0'},
      },
    }),
  );
  for (final name in packages) {
    final file = name.startsWith('@types/') ? 'index.d.ts' : 'runtime.js';
    _put('node_modules/$name/$file', '');
    _put(
      'node_modules/$name/package.json',
      '{"name":"$name","version":"1.0.0","main":"$file"}',
    );
  }
}

void _peerDeclaration(PackageDeclarationRoot app) {
  final peer = app.collections['peer_dependencies']!.names['peer']!.single;
  expect((peer.pointer, peer.range), ('/peerDependencies/peer', '2'));
  expect(app.mainNamePresence('peer'), (present: true, complete: true));
}

void _directiveProviders() {
  for (final explicit in [false, true]) {
    test(
      'unverified fs types never become a builtin, explicit roots $explicit',
      () async {
        const files = {'use.mts': '/// <reference types="fs" />'};
        _installLookup(files);
        _put('node_modules/@types/fs/index.d.ts', '');
        _put('node_modules/@types/fs/package.json', '{"types":"index.d.ts"}');
        if (explicit) {
          _put(
            'app.json',
            '{"compilerOptions":{"module":"NodeNext","typeRoots":["./node_modules/@types"]},"files":["use.mts"]}',
          );
        }
        final rows = await _preparedProfile(files, [], false);
        final cell = rows.values.single;
        expect(cell.facts, isEmpty);
        expect(cell.gaps.keys.single.startLine, 1);
      },
    );
  }
}

void _aliasedProvider() {
  test('aliased type provider keeps its installed slot and actual name', () async {
    const files = {'use.mts': '/// <reference types="node" />'};
    _installLookup(files);
    const dependencies = '{"@types/node":"npm:@scope/node-types@1.0.0"}';
    const provider =
        '{"name":"@scope/node-types","version":"1.0.0","types":"index.d.ts"}';
    _put('package.json', '{"dependencies":$dependencies}');
    _put('node_modules/@types/node/package.json', provider);
    _put(
      'package-lock.json',
      '{"lockfileVersion":3,"packages":{"":{"dependencies":$dependencies},"node_modules/@types/node":$provider}}',
    );
    final rows = await _preparedProfile(files, [], false);
    final fact = rows.values.single.facts.single;
    final target = fact.target as DirectNamedTarget;
    expect(
      (fact.specifier, target.dependencyKey),
      ('node', 'npm:@scope/node-types'),
    );
    expect(
      target.identity,
      Uri.directory(p.join(_root, 'node_modules/@types/node')).toString(),
    );
  });
}
