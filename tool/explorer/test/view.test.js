import test from 'node:test';
import assert from 'node:assert/strict';
import { ROOT } from '#explorer/model.js';
import { buildView, highlight } from '#explorer/view.js';
import { EXAMPLES, example, project } from './helpers.js';

const layers = [{ id: 'api', members: ['Api'] }, { id: 'domain', members: ['Core'] }];
const model = project({
  subs: [{ id: 'Orders', layers }, { id: 'Pay' }, { id: 'UI' }],
  mods: [{ id: 'Api', in: 'Orders' }, { id: 'Core', in: 'Orders' }, { id: 'Card', in: 'Pay' }, { id: 'Cash', in: 'Pay' }, { id: 'Screen', in: 'UI' }],
  links: ['Api>Core', 'Core>Api!', 'Api>Card', 'Api>Cash', 'Screen>Api'],
});
const edge = (view, key) => view.edges.find(e => e.key === key);

test('связи модулей сворачиваются в одну стрелку между подсистемами', () => {
  const view = buildView(model, ROOT);
  assert.deepEqual(view.edges.map(e => e.key).sort(), ['Orders>Pay', 'UI>Orders']);
  assert.equal(edge(view, 'Orders>Pay').links.length, 2);
  assert.equal(view.inside, null);
});

test('связь внутри одного блока стрелкой не становится', () => {
  assert.equal(edge(buildView(model, ROOT), 'Orders>Orders'), undefined);
});

test('подсистема: внутри её слои, снаружи соседи — сверху кто может использовать, снизу кого', () => {
  const view = buildView(model, 'Orders');
  assert.deepEqual(view.inside, ['Api', 'Core']);
  assert.deepEqual(view.layers.map(l => [l.n, l.id, l.keys]), [[1, 'api', ['Api']], [2, 'domain', ['Core']]]);
  assert.deepEqual(view.neighbours, { in: ['in:UI'], out: ['out:Pay'] });
  assert.deepEqual(buildView(model, 'Pay').layers, [], 'без слоёв в YAML полос слоёв нет');
  assert.deepEqual(view.nodes.map(n => n.key), ['Api', 'Core', 'in:UI', 'out:Pay']);
  assert.deepEqual([edge(view, 'Api>Pay').outside, edge(view, 'Api>Core').outside], [true, false]);
});

test('сосед, с разрешением в обе стороны стоит с обеих сторон — и у подсистемы, и у модуля', () => {
  const both = project({ subs: [{ id: 'S' }], mods: [{ id: 'a', in: 'S' }, { id: 'X' }], links: ['X>a', 'a>X'] });
  for (const id of ['S', 'a']) {
    const view = buildView(both, id);
    assert.deepEqual(view.neighbours, { in: ['in:X'], out: ['out:X'] }, id);
    assert.ok(view.edges.every(e => e.outside), id);
  }
});

test('красная стрелка — только если Archway запретил все связи за ней', () => {
  const view = buildView(model, 'Orders');
  assert.equal(edge(view, 'Core>Api').tone, 'warn');
  assert.equal(edge(view, 'Api>Core').tone, 'norm');
  const mixed = project({ subs: [{ id: 'A' }, { id: 'B' }], mods: [{ id: 'a1', in: 'A' }, { id: 'a2', in: 'A' }, { id: 'b', in: 'B' }], links: ['a1>b', 'a2>b!'] });
  const e = edge(buildView(mixed, ROOT), 'A>B');
  assert.deepEqual([e.tone, e.conflicts, e.links.length], ['norm', 1, 2]);
});

test('открытый модуль: на каждый вход своя стрелка, без входов — в сам модуль', () => {
  const two = project({ mods: [{ id: 'A' }, { id: 'B', public: ['x.dart', 'y.dart'] }], links: ['A>B'] });
  assert.deepEqual(buildView(two, 'B').edges.map(e => e.b), ['file:x.dart', 'file:y.dart']);
  const none = project({ mods: [{ id: 'A' }, { id: 'B', public: [] }], links: ['A>B'] });
  assert.deepEqual(buildView(none, 'B').edges.map(e => e.b), ['B']);
});

test('подсветка учитывает выбранное направление', () => {
  const view = buildView(model, 'Orders'), sel = { type: 'node', id: 'Api' };
  assert.equal(highlight(view, model, null, 'both'), null);
  assert.equal(highlight(view, model, sel, 'both').edges.size, 4);
  assert.deepEqual([...highlight(view, model, sel, 'in').edges].sort(), ['Core>Api', 'UI>Api']);
  assert.deepEqual([...highlight(view, model, sel, 'out').lit].sort(), ['Api', 'Core', 'out:Pay']);
});

test('выбор слоя подсвечивает его участников и их связи', () => {
  const h = highlight(buildView(model, 'Orders'), model, { type: 'layer', sub: 'Orders', id: 'domain' }, 'both');
  assert.deepEqual([...h.selected], ['Core']);
  assert.deepEqual([...h.edges].sort(), ['Api>Core', 'Core>Api']);
});

test('направление действует и на выбранный слой', () => {
  const edges = dir => [...highlight(buildView(model, 'Orders'), model, { type: 'layer', sub: 'Orders', id: 'domain' }, dir).edges];
  assert.deepEqual(edges('out'), ['Core>Api']);
  assert.deepEqual(edges('in'), ['Api>Core']);
});

for (const name of EXAMPLES) test(`${name}: на каждом экране стрелки ведут в существующие блоки, ключи не повторяются`, () => {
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
