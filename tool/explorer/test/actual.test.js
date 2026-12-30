import { registerHooks } from 'node:module';
import test from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdirSync, mkdtempSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { homedir, tmpdir } from 'node:os';

const home = realpathSync(mkdtempSync(join(tmpdir(), 'archway-explorer-')));
const root = join(home, 'project');
test.after(() => rmSync(home, { recursive: true, force: true }));

function cli(exit, ...args) {
  const result = spawnSync('dart', ['--suppress-analytics', 'run', 'bin/archway.dart', '--root', root, ...args], {
    cwd: new URL('../../../', import.meta.url), encoding: 'utf8', maxBuffer: 16000000,
    env: { ...process.env, PUB_CACHE: process.env.PUB_CACHE ?? join(homedir(), '.pub-cache'), HOME: home, LOCALAPPDATA: home },
  });
  assert.equal(result.status, exit, result.stderr || result.stdout.slice(0, 1500));
  return result;
}

function put(path, value) {
  const file = join(root, path);
  mkdirSync(dirname(file), { recursive: true });
  writeFileSync(file, typeof value === 'string' ? value : JSON.stringify(value));
}

let check;
test.before(() => {
  put('architecture.yaml', `version: 5
projects:
  - {id: demo, adapter: dart, package_roots: [demo/]}
  - {id: web, adapter: typescript, tsconfig: app.json, package_roots: [web/]}
scope: [demo/lib/, web/src/]
exclude: []
subsystems: []
intra_module_file_cycles: true
nodes:
  - {id: App, responsibility: App, owns: [web/], allows: [Unused], public: all}
  - {id: Core, responsibility: Core, owns: [demo/lib/], allows: [], public: all}
  - {id: Unused, responsibility: Unused, owns: [], allows: [], public: all}
external_dependencies:
  packages:
    - project: web
      root: web/
      owner: App
      dependencies: {allow: [foo]}
      dev_dependencies: {deny: ["@types/foo"]}
forbidden_dependencies:
  entry: {from: [{module: App}], to: [{dependency: "npm:foo", target_file: private.js}]}
  runtime: {from: [{module: App}], to: [{dependency: "npm:foo"}]}
  provider: {from: [{module: App}], to: [{dependency: "npm:@types/foo"}]}
`);
  put('demo/pubspec.yaml', 'name: demo\nenvironment: {sdk: ^3.14.0}');
  put('demo/.dart_tool/package_config.json', { configVersion: 2,
    packages: [{ name: 'demo', rootUri: '../', packageUri: 'lib/', languageVersion: '3.14' }] });
  put('demo/lib/a&b.dart', "import 'b.dart'; import 'missing</script>.dart';");
  put('demo/lib/b.dart', "import 'a&b.dart';");
  put('app.json', { files: ['web/src/a.mts', 'web/src/b.mts'], compilerOptions: { module: 'NodeNext' } });
  put('web/src/a.mts', 'import "foo"; import type { B } from "./b.mjs";');
  put('web/src/b.mts', 'export type B = string;');
  const manifest = { name: 'web', version: '1.0.0', dependencies: { foo: '1' }, peerDependencies: { foo: '*' }, devDependencies: { '@types/foo': '1' } };
  put('web/package.json', manifest);
  put('web/node_modules/@types/foo/package.json', { name: '@types/foo', version: '1.0.0', types: 'index.d.ts' });
  put('web/node_modules/@types/foo/index.d.ts', 'export const value: string;');
  put('web/node_modules/foo/package.json', { name: 'foo', version: '1.0.0', main: 'runtime.js' });
  put('web/node_modules/foo/runtime.js', 'exports.value="ok";');
  put('package-lock.json', { lockfileVersion: 3, packages: { web: manifest, 'web/node_modules/foo': { version: '1.0.0' } } });
  cli(0, 'setup', 'typescript', '--offline', 'tool/typescript/typescript.bin');
  check = JSON.parse(cli(2, 'check', '--detail', 'full').stdout).payload;
  assert.ok(check.violations.some(v => v.witness?.length === 2), JSON.stringify(check.violations));
  assert.deepEqual(check.facts.edges.map(e => [e.source, e.resolution.path ?? e.resolution.kind]), [
    ['demo/lib/a&b.dart', 'demo/lib/b.dart'], ['demo/lib/a&b.dart', 'unresolved'],
    ['demo/lib/b.dart', 'demo/lib/a&b.dart'], ['web/src/a.mts', 'external'], ['web/src/a.mts', 'web/src/b.mts'],
  ]);
  assert.equal(check.facts.edges.length, 5, JSON.stringify(check.unknowns));
  assert.ok(check.violations.some(v => v.rule_pointer === '/forbidden_dependencies/runtime'), JSON.stringify(check.violations));
});

test('ordinary HTML still renders the unused permission through the bundled inspector', async () => {
  const html = await render(cli(0, 'export', '--format', 'html').stdout);
  assert.match(html, /Declared in allows/);
  assert.match(html, /Unused/);
});

for (const format of ['html', 'mermaid']) test(`actual ${format} maps only proved uses in a mixed check`, async () => {
  const { stdout, stderr } = cli(2, 'export', '--actual', '--format', format);
  const frame = JSON.parse(stderr);
  assert.equal(frame.status, 'incomplete');
  assert.deepEqual(frame.tool_versions.projects.map(p => p.project_id), ['demo', 'web']);
  const document = format === 'html' ? await render(stdout) : stdout;
  if (format === 'html') assert.match(document, /href="\.\/demo\/lib\/a%26b.dart"/);
  assert.doesNotMatch(document, /<script|<\/script>/);
  const text = assertSites(document, check, format === 'html');
  for (const label of ['demo/lib/a&b.dart', 'web/src/b.mts', 'type_only', 'npm:foo', 'runtime.js', 'Witness',
    '/peerDependencies/foo', '/devDependencies/@types~1foo', '/dependencies/foo', 'missing', ...check.facts.edges.map(e => e.context_id),
    ...[...check.violations, ...check.unknowns].flatMap(d => [d.code, d.rule_pointer]).filter(Boolean)]) {
    assert.ok(text.includes(label), label);
  }
  assert.doesNotMatch(text, /Unused|forbidden_dependencies.provider|npm:@types\/foo/);
});


for (const [status, exit] of [['ok', 0], ['negative', 1]]) test(`actual HTML renders ${status} without a gap`, async () => {
  put('demo/lib/a&b.dart', "import 'b.dart';");
  put('architecture.yaml', `version: 5
projects: [{id: demo, adapter: dart, package_roots: [demo/]}]
scope: [demo/lib/]
exclude: []
subsystems: []
intra_module_file_cycles: ${exit === 1}
nodes: [{id: Core, responsibility: Core, owns: [demo/lib/], allows: [], public: all}]
`);
  const { stdout, stderr } = cli(exit, 'export', '--actual', '--format', 'html');
  if (exit) assert.equal(JSON.parse(stderr).status, status);
  else assert.equal(stderr, '');
  const html = await render(stdout);
  assert.ok(html.includes(status));
  const report = JSON.parse(cli(exit, 'check', '--detail', 'full').stdout).payload;
  assert.equal(report.facts.edges.length, 2);
  assertSites(html, report, true);
  assert.equal(html.includes('Witness'), exit === 1);
});

async function render(stdout) {
  const data = JSON.parse(stdout.split('id="archway-data">')[1].split('</script>')[0]);
  const { imports } = JSON.parse(stdout.match(/<script type="importmap">([\s\S]*?)<\/script>/)[1]);
  const hooks = registerHooks({ resolve(name, context, next) {
    return Object.hasOwn(imports, name) ? { url: imports[name], shortCircuit: true } : next(name, context);
  } });
  try {
    if (!data.status) {
      const { createModel, ROOT } = await import(imports['#explorer/model.js']);
      const { inspectorHTML } = await import(imports['#explorer/inspector.js']);
      const { buildView } = await import(imports['#explorer/view.js']);
      const model = createModel(data, data.source.policy_path);
      const view = buildView(model, ROOT);
      return inspectorHTML({ model, view: ROOT, sel: { type: 'edge', key: view.edges[0].key } }, view);
    }
    const { observedHTML } = await import(imports['#explorer/observed.js']);
    return observedHTML(data, key => key);
  } finally {
    hooks.deregister();
  }
}

const span = ({ path, start, end }) => `${path}:${start.line}:${start.column}-${end.line}:${end.column}`;

function assertSites(output, report, html) {
  const text = html ? output.replaceAll('&amp;', '&').replace(/<[^>]*>/g, '')
    : output.replace(/#(\d+);/g, (_, rune) => String.fromCodePoint(+rune));
  const nodes = new Map([...text.matchAll(/^  (n\d+)\["(.*)"\]$/gm)].map(([, id, label]) => [id, label]));
  const links = html ? [...text.matchAll(/(\S+) → (\S+)\s+([^\n]+)/g)].filter(m => m[3].includes(' · runtime · ') || m[3].includes(' · type_only · '))
    .map(([, from, to, label]) => [from, to, label])
    : [...text.matchAll(/^  (n\d+) -->\|"(.*)"\| (n\d+)$/gm)].map(([, a, label, b]) => [nodes.get(a), nodes.get(b), label]);
  const edges = report.facts.edges.filter(e => e.resolution.kind !== 'unresolved');
  assert.deepEqual(links.map(([from, to]) => [from, to]), edges.map(e => [e.source, e.resolution.path ?? 'npm:foo']));
  for (const [i, edge] of edges.entries()) {
    for (const value of [edge.project_id, edge.context_id, edge.kind, edge.type_only ? 'type_only' : 'runtime', span(edge.source_range)]) {
      assert.ok(links[i][2].includes(value), value);
    }
  }
  const steps = report.violations.flatMap(v => v.witness ?? []);
  assert.equal(text.match(/Witness /g)?.length ?? 0, steps.length);
  let offset = 0;
  for (const step of steps) {
    const { source, target, kind } = step.dependency;
    const label = `Witness ${step.project_id} · ${step.context_id} · ${span(step.source_range)} · ${kind} ${source} → ${target}`;
    const index = text.indexOf(label, offset);
    assert.ok(index >= offset, label);
    offset = index + label.length;
  }
  const unresolved = report.facts.edges.filter(e => e.resolution.kind === 'unresolved');
  assert.equal(text.includes('missing'), unresolved.length > 0);
  for (const edge of unresolved) {
    assert.ok(text.includes(span(edge.source_range)));
    assert.ok(links.every(([, , label]) => !label.includes(span(edge.source_range))));
  }
  return text;
}
