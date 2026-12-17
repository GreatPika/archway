import test from 'node:test';
import assert from 'node:assert/strict';
import { blockHTML } from '#explorer/blocks.js';
import { breadcrumbHTML } from '#explorer/header.js';
import { inspectorHTML } from '#explorer/inspector.js';
import { treeHTML } from '#explorer/tree.js';
import { createTranslator } from '#explorer/translator.js';
import { ROOT, createModel } from '#explorer/model.js';
import { buildView } from '#explorer/view.js';
import { EXAMPLES, example, project } from './helpers.js';

test('every item that can be opened or selected has visible markup', () => {
  for (const model of EXAMPLES.map(example)) for (const id of [ROOT, ...model.ids()]) {
    const view = buildView(model, id);
    const selections = [null, ...view.nodes.map(n => ({ type: 'node', id: n.id })), ...view.edges.map(e => ({ type: 'edge', key: e.key })),
      ...view.layers.map(l => ({ type: 'layer', sub: id, id: l.id })),
      ...(id !== ROOT && model.get(id).public || []).map(path => ({ type: 'file', mod: id, path }))];
    const all = [...view.nodes.map(n => blockHTML(model, n)), ...selections.map(sel => inspectorHTML({ model, view: id, sel }, view)),
      breadcrumbHTML(model, id)];
    for (const html of all) {
      assert.ok(html.replace(/<[^>]*>/g, '').trim(), `${id}: no visible content`);
      assert.doesNotMatch(html, /undefined|\[object|NaN/, id);
    }
  }
});

test('the card counts what the project or a subsystem directly contains', () => {
  const model = example('shop-app'), view = buildView(model, ROOT);
  const text = (level, sel = null) => inspectorHTML({ model, view: level, sel }, view).replace(/<[^>]*>/g, '');
  assert.match(text(ROOT), /Contains: 5 subsystems\s/);
  assert.match(text('Orders'), /Contains: 4 layers · 1 subsystem · 5 modules\s/);
  assert.match(text(ROOT, { type: 'node', id: 'Catalog' }), /Contains: 3 modules\s/);
  assert.doesNotMatch(text('Checkout'), /Contains/);
  const empty = project({ subs: [{ id: 'Empty' }] });
  assert.doesNotMatch(inspectorHTML({ model: empty, view: 'Empty', sel: null }, buildView(empty, 'Empty')), /Contains/);
});

test('the link inspector identifies allows as the source', () => {
  const model = example('shop-app');
  const id = 'Orders';
  const view = buildView(model, id);
  const card = inspectorHTML({ model, view: id, sel: { type: 'edge', key: 'Checkout>OrderModel' } }, view);
  assert.match(card, /Declared in allows/);
});

test('selecting and opening a block use separate buttons', () => {
  const model = example('shop-app');
  for (const id of ['Orders', 'Checkout']) {
    const html = blockHTML(model, { kind: 'block', id });
    const buttons = [...html.matchAll(/<button\b([^>]*)>[\s\S]*?<\/button>/g)].map(match => match[1]);
    assert.equal(buttons.length, 2, id);
    const open = buttons.find(attrs => attrs.includes(`data-open="${id}"`));
    assert.match(open, new RegExp(`aria-label="Open [^"]* ${id}"`));
  }
});

test('localized action labels escape text and preserve the target identifier', () => {
  const russianTranslator = createTranslator({ locale: 'ru', entries: {
    'module.openAriaLabel': '{id}: открыть "<модуль>"',
  } });
  const model = example('shop-app');
  const html = blockHTML(model, { kind: 'block', id: 'Checkout' }, russianTranslator);
  assert.match(html, /data-open="Checkout"[^>]* aria-label="Checkout: открыть &quot;&lt;модуль&gt;&quot;"/);
  assert.match(html, /title="Open module"/);
});

const numbered = (prefix, count) => Array.from({ length: count }, (_, i) => `${prefix}${i + 1}`);
const large = project({
  subs: [{ id: 'Features' }, { id: 'Shared' }],
  mods: [{ id: 'Core', public: numbered('lib/core/api/file', 12).map(path => `${path}.dart`) }, ...numbered('Feature', 10).map(id => ({ id, in: 'Features' })),
    { id: 'Clock', in: 'Shared' }, { id: 'Log', in: 'Shared' }],
  links: [...numbered('Feature', 10).flatMap(id => [`${id}>Core`, `${id}>Clock`]), ...numbered('Feature', 9).map(id => `Core>${id}`), 'Feature1>Log'],
});
const card = (id, sel = null) => inspectorHTML({ model: large, view: id, sel }, buildView(large, id));
const sections = html => [...html.matchAll(/<details[^>]* data-section="(\w+)"( open)?/g)].map(([, key, open]) => [key, !!open]);
const chips = html => [...html.matchAll(/data-goto="(\w+)" /g)].map(([, id]) => id);

test('the module card lists links before files and closes long file sections', () => {
  assert.deepEqual(sections(card('Core')), [['outgoing', true], ['incoming', true], ['public', false], ['owned', true]]);
  assert.deepEqual(sections(card('Feature1')), [['outgoing', true], ['incoming', true], ['public', true], ['owned', true]]);
});

test('many linked modules are grouped by subsystem without losing any', () => {
  const html = card('Core');
  assert.equal((html.match(/data-group="Features"/g) ?? []).length, 2);
  for (const id of numbered('Feature', 10)) assert.ok(chips(html).includes(id), id);
  assert.doesNotMatch(card('Feature1'), /data-group=/);
});

test('file rows omit the shared directory and keep the full path in the tooltip', () => {
  const html = card('Core');
  assert.match(html, />lib\/core\/api\/<\/div>/);
  assert.match(html, /title="lib\/core\/api\/file12\.dart"[^>]*>[\s\S]*?>file12\.dart</);
});

test('a large arrow card groups links by target, or lists the only varying side', () => {
  const root = card(ROOT, { type: 'edge', key: 'Features>Shared' });
  assert.match(root, /data-group="Clock"[\s\S]*from 10 modules[\s\S]*data-group="Log"[\s\S]*from 1 module/);
  const incoming = card('Core', { type: 'edge', key: 'in:group:Features>Core' });
  assert.doesNotMatch(incoming, /data-group=/);
  assert.deepEqual(chips(incoming), numbered('Feature', 10));
  assert.deepEqual(chips(card('Core', { type: 'edge', key: 'out:group:Features' })), numbered('Feature', 9));
});

test('an open module shows counters instead of file lists', () => {
  const opened = buildView(large, 'Core').nodes.find(n => n.kind === 'opened');
  const html = blockHTML(large, opened);
  assert.doesNotMatch(html, /lib\/core/);
  assert.deepEqual([...html.matchAll(/data-show-section="(\w+)"/g)].map(match => match[1]), ['public', 'owned']);
});

test('a counter selection opens its section and keeps the module current in the tree', () => {
  const sel = { type: 'section', key: 'public' };
  assert.ok(sections(card('Core', sel)).every(([, open]) => open));
  assert.match(treeHTML({ model: large, view: 'Core', sel }, ''), /data-tree="Core"[^>]*aria-current="page"/);
});

test('the open module block can be selected and its card does not offer to open it again', () => {
  const opened = buildView(large, 'Core').nodes.find(n => n.kind === 'opened');
  assert.match(blockHTML(large, opened), /class="select-node"[^>]*>Core</);
  assert.doesNotMatch(card('Core', { type: 'node', id: 'Core' }), /data-open="Core"/);
  assert.match(card('Features', { type: 'node', id: 'Feature1' }), /data-open="Feature1"/);
});

test('large subsystem arrows keep the shared module reachable in both directions', () => {
  const features = numbered('Feature', 9);
  const model = project({
    subs: [{ id: 'Shared' }, { id: 'Features' }],
    mods: [{ id: 'Core', in: 'Shared' }, ...features.map(id => ({ id, in: 'Features' }))],
    links: features.flatMap(id => [`Core>${id}`, `${id}>Core`]),
  });
  const view = buildView(model, ROOT);
  for (const key of ['Shared>Features', 'Features>Shared']) {
    const html = inspectorHTML({ model, view: ROOT, sel: { type: 'edge', key } }, view);
    assert.deepEqual(chips(html).sort(), ['Core', ...features], key);
  }
});

test('all owned files are public without a fabricated count or list', () => {
  const model = project({ mods: [{ id: 'Core', public: 'all' }] });
  const view = buildView(model, 'Core');
  for (const html of [
    blockHTML(model, { kind: 'block', id: 'Core' }),
    blockHTML(model, { kind: 'opened', id: 'Core' }),
    inspectorHTML({ model, view: 'Core', sel: null }, view),
  ]) {
    assert.match(html, /All owned files are public/);
    assert.doesNotMatch(html, /3 public files|No public files/);
  }
});

test('contract links resolve from the export and keep local filenames literal', () => {
  const contracts = ['docs/a #?%&.md', 'https://example.org/a?x=1&y=2', 'javascript:alert(1)'];
  for (const project_root of ['./', '../../']) {
    const model = createModel({ source: { project_root }, subsystems: [], links: [],
      modules: [{ id: 'Plan', responsibility: '', owns: [], public: [], contracts }] }, 'architecture.yaml');
    const html = inspectorHTML({ model, view: 'Plan', sel: null }, buildView(model, 'Plan'));
    const links = [...html.matchAll(/<a [^>]*href="([^"]+)" target="_blank" rel="noopener">/g)];
    assert.deepEqual(links.map(match => match[1]), [
      project_root + 'docs/a%20%23%3F%25%26.md', 'https://example.org/a?x=1&amp;y=2', project_root + 'javascript%3Aalert(1)',
    ]);
    assert.ok(html.includes('docs/a #?%&amp;.md</a>'));
  }
});
