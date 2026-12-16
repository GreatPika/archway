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
      const file = highlight(view, m, { type: 'file', mod: 'B', path }, 'both');
      assert.deepEqual([...file.selected], ['file:' + path]);
      assert.deepEqual([...file.edges], [], 'a module allowance does not establish file access');
    }
  }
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
    for (const n of view.nodes) if (n.kind === 'opened') for (const f of m.get(n.id).public) ends.add('file:' + f);
    assert.equal(new Set(keys).size, keys.length, id);
    assert.equal(new Set(view.edges.map(e => e.key)).size, view.edges.length, id);
    for (const e of view.edges) assert.ok(ends.has(e.a) && ends.has(e.b), `${id}: ${e.key}`);
  }
});
