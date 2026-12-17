import test from 'node:test';
import assert from 'node:assert/strict';
import { ROOT } from '#explorer/model.js';
import { buildView, highlight } from '#explorer/view.js';
import { EXAMPLES, example, project } from './helpers.js';

const layers = [{ id: 'api', members: ['Api'] }, { id: 'domain', members: ['Core'] }];
const model = project({
  subs: [{ id: 'Orders', layers }, { id: 'Pay' }, { id: 'UI' }],
  mods: [{ id: 'Api', in: 'Orders' }, { id: 'Core', in: 'Orders' }, { id: 'Card', in: 'Pay' }, { id: 'Cash', in: 'Pay' }, { id: 'Screen', in: 'UI' }],
  links: ['Api>Core', 'Api>Card', 'Api>Cash', 'Screen>Api'],
});
const edge = (view, key) => view.edges.find(e => e.key === key);

test('module links are grouped into one arrow between subsystems', () => {
  const view = buildView(model, ROOT);
  assert.deepEqual(view.edges.map(e => e.key).sort(), ['Orders>Pay', 'UI>Orders']);
  assert.equal(edge(view, 'Orders>Pay').links.length, 2);
  assert.equal(view.inside, null);
});

test('links within a single block do not produce arrows', () => {
  assert.equal(edge(buildView(model, ROOT), 'Orders>Orders'), undefined);
});

test('subsystem layers stay inside, with consumers above and dependencies below', () => {
  const view = buildView(model, 'Orders');
  assert.deepEqual(view.inside, ['Api', 'Core']);
  assert.deepEqual(view.layers.map(l => [l.n, l.id, l.keys]), [[1, 'api', ['Api']], [2, 'domain', ['Core']]]);
  assert.deepEqual(view.neighbours, { in: ['in:UI'], out: ['out:Pay'] });
  assert.deepEqual(buildView(model, 'Pay').layers, [], 'layer bands require layers in the policy');
  assert.deepEqual(view.nodes.map(n => n.key), ['Api', 'Core', 'in:UI', 'out:Pay']);
  assert.deepEqual([edge(view, 'Api>Pay').outside, edge(view, 'Api>Core').outside], [true, false]);
});

test('bidirectional neighbors appear on both sides of modules and subsystems', () => {
  const both = project({ subs: [{ id: 'S' }], mods: [{ id: 'a', in: 'S' }, { id: 'X' }], links: ['X>a', 'a>X'] });
  for (const id of ['S', 'a']) {
    const view = buildView(both, id);
    assert.deepEqual(view.neighbours, { in: ['in:X'], out: ['out:X'] }, id);
    assert.ok(view.edges.every(e => e.outside), id);
  }
});

test('each incoming allowance ends at the open module', () => {
  for (const publicFiles of [['x.dart', 'y.dart'], []]) {
    const m = project({ mods: [{ id: 'A' }, { id: 'B', public: publicFiles }, { id: 'C' }], links: ['A>B', 'C>B', 'B>A'] });
    const view = buildView(m, 'B');
    assert.deepEqual(view.edges.map(e => [e.a, e.b]), [['in:A', 'B'], ['in:C', 'B'], ['B', 'out:A']]);
    assert.deepEqual(view.edges.flatMap(e => e.links), m.links);
    const incoming = view.edges[0];
    const selected = highlight(view, m, { type: 'edge', key: incoming.key }, 'both');
    assert.deepEqual([...selected.edges], [incoming.key]);
    assert.deepEqual([...selected.lit].sort(), ['B', 'in:A']);
    for (const path of publicFiles) {
      assert.equal(highlight(view, m, { type: 'file', mod: 'B', path }, 'both'), null, 'a public file is not on the diagram');
      assert.equal(highlight(view, m, { type: 'section', key: 'public' }, 'both'), null, 'a card section is not on the diagram');
    }
  }
});

test('an open module groups neighbors from one subsystem when there are more than four', () => {
  const ids = (prefix, count) => Array.from({ length: count }, (_, i) => `${prefix}${i + 1}`);
  const many = ids('Many', 5), few = ids('Few', 4), free = ids('Free', 5);
  const m = project({
    subs: [{ id: 'Big' }, { id: 'Small' }],
    mods: [{ id: 'Core' }, ...many.map(id => ({ id, in: 'Big' })), ...few.map(id => ({ id, in: 'Small' })), ...free.map(id => ({ id }))],
    links: [...[...many, ...few, ...free].map(id => `${id}>Core`), ...many.map(id => `Core>${id}`)],
  });
  const view = buildView(m, 'Core');
  assert.deepEqual(view.neighbours, { in: ['in:group:Big', ...[...few, ...free].map(id => `in:${id}`)], out: ['out:group:Big'] });
  const group = view.nodes.find(n => n.key === 'in:group:Big');
  assert.deepEqual([group.id, group.members], ['Big', many]);
  assert.equal(edge(view, 'in:group:Big>Core').links.length, 5);
  assert.equal(view.edges.flatMap(e => e.links).length, m.links.length, 'grouping loses no link');
  assert.deepEqual([...highlight(view, m, { type: 'node', id: 'Big' }, 'in').edges], ['out:group:Big']);
});

test('the open module can be selected and follows the direction filter', () => {
  const m = project({ mods: [{ id: 'A' }, { id: 'B' }, { id: 'C' }], links: ['A>B', 'B>C'] });
  const view = buildView(m, 'B'), select = dir => highlight(view, m, { type: 'node', id: 'B' }, dir);
  assert.deepEqual([...select('both').selected], ['B']);
  assert.deepEqual([...select('both').lit].sort(), ['B', 'in:A', 'out:C']);
  assert.deepEqual([...select('in').edges], ['in:A>B']);
  assert.deepEqual([...select('out').edges], ['out:C']);
});

test('highlighting respects the selected direction', () => {
  const view = buildView(model, 'Orders'), sel = { type: 'node', id: 'Api' };
  assert.equal(highlight(view, model, null, 'both'), null);
  assert.equal(highlight(view, model, sel, 'both').edges.size, 3);
  assert.deepEqual([...highlight(view, model, sel, 'in').edges].sort(), ['UI>Api']);
  assert.deepEqual([...highlight(view, model, sel, 'out').lit].sort(), ['Api', 'Core', 'out:Pay']);
});

test('selecting a layer highlights its members and their links', () => {
  const h = highlight(buildView(model, 'Orders'), model, { type: 'layer', sub: 'Orders', id: 'domain' }, 'both');
  assert.deepEqual([...h.selected], ['Core']);
  assert.deepEqual([...h.edges].sort(), ['Api>Core']);
});

test('the direction filter also applies to a selected layer', () => {
  const edges = dir => [...highlight(buildView(model, 'Orders'), model, { type: 'layer', sub: 'Orders', id: 'domain' }, dir).edges];
  assert.deepEqual(edges('out'), []);
  assert.deepEqual(edges('in'), ['Api>Core']);
});

for (const name of EXAMPLES) test(`${name}: all views have unique arrows with existing endpoints`, () => {
  const m = example(name);
  for (const id of [ROOT, ...m.ids()]) {
    const view = buildView(m, id);
    const keys = view.nodes.map(n => n.key), ends = new Set(keys);
    assert.equal(new Set(keys).size, keys.length, id);
    assert.equal(new Set(view.edges.map(e => e.key)).size, view.edges.length, id);
    for (const e of view.edges) assert.ok(ends.has(e.a) && ends.has(e.b), `${id}: ${e.key}`);
  }
});
