import test from 'node:test';
import assert from 'node:assert/strict';
import { ROOT } from '#explorer/model.js';
import { treeHTML } from '#explorer/tree.js';
import { project } from './helpers.js';
import { graphs } from './exported_graphs.js';

const model = project({ subs: [{ id: 'Orders' }], mods: [{ id: 'Pay', in: 'Orders' }] });
const hitsIn = (model, query) => [...treeHTML({ model, view: ROOT, sel: null }, query).matchAll(/data-tree="([^"]*)"[^>]* data-hit/g)].map(m => m[1]);
const hits = query => hitsIn(model, query);

test('search marks the matching module or subsystem itself', () => {
  assert.deepEqual(hits('pay'), ['Pay']);
  assert.deepEqual(hits('order'), ['Orders']);
});

test('an empty search marks no matches', () => assert.deepEqual(hits(''), []));

test('the tree shows layers in order with their contents and supports searching by name', () => {
  const model = project({ subs: [{ id: 'Orders', layers: [{ id: 'api', members: ['Web'] }, { id: 'domain', members: ['Core', 'Calc'] }] }, { id: 'Plain' }],
    mods: [{ id: 'Core', in: 'Orders' }, { id: 'Web', in: 'Orders' }, { id: 'Calc', in: 'Orders' }, { id: 'Free', in: 'Plain' }] });
  const tree = (query, sel = null) => treeHTML({ model, view: 'Orders', sel }, query);
  const rows = html => [...html.matchAll(/data-(?:tree|layer-goto)="([^"]*)"/g)].map(m => m[1]);
  assert.deepEqual(rows(tree('')), ['Orders', 'api', 'Web', 'domain', 'Core', 'Calc', 'Plain', 'Free']);
  assert.deepEqual(rows(tree('core')), ['Orders', 'domain', 'Core']);
  assert.deepEqual(rows(tree('domain')), ['Orders', 'domain']);
  assert.match(tree('domain'), /data-layer-goto="domain"[^>]* data-hit/);
  assert.match(tree('', { type: 'layer', sub: 'Orders', id: 'api' }), /data-layer-goto="api"[^>]* aria-current="page"/);
});

test('only the way to the current place is expanded', () => {
  const layers = [{ id: 'api', members: ['Web'] }, { id: 'domain', members: ['Core'] }];
  const model = project({ subs: [{ id: 'Orders', layers }, { id: 'Other' }, { id: 'Empty' }], mods: [{ id: 'Web', in: 'Orders' }, { id: 'Core', in: 'Orders' }, { id: 'Ship', in: 'Other' }] });
  const opened = (view, sel = null) => [...treeHTML({ model, view, sel }, '').matchAll(/<details open><summary data-(?:tree|layer-goto)="([^"]*)"/g)].map(m => m[1]);
  assert.deepEqual(opened(ROOT), []);
  assert.deepEqual(opened('Orders'), ['Orders']);
  assert.deepEqual(opened('Orders', { type: 'node', id: 'Core' }), ['Orders', 'domain']);
  assert.deepEqual(opened('Core'), ['Orders', 'domain']);
  assert.deepEqual(opened('Orders', { type: 'layer', sub: 'Orders', id: 'api' }), ['Orders', 'api']);
  assert.match(treeHTML({ model, view: ROOT, sel: null }, ''), /<a href="#" data-tree="Empty"/);
});

test('subsystems, layers and modules share the same row: an icon and a name', () => {
  const model = project({ subs: [{ id: 'Orders', layers: [{ id: 'api', members: ['Web'] }] }], mods: [{ id: 'Web', in: 'Orders' }] });
  const shape = html => html.replace(/k-\w+/g, 'k').replace(/#i-[\w-]+/g, '#i').replace(/Orders|api|Web/g, 'name');
  const bodies = [...treeHTML({ model, view: ROOT, sel: null }, '').matchAll(/<(?:summary|a) [^>]*>(.*?)<\/(?:summary|a)>/gs)].map(m => m[1]);
  assert.equal(bodies.length, 3);
  assert.equal(new Set(bodies.map(shape)).size, 1);
});

test('the tree lists every subsystem and module once and never lists paths', () => {
  for (const [, model] of graphs) {
    const modules = model.ids().filter(id => model.get(id).kind === 'mod');
    for (const view of modules) {
      const html = treeHTML({ model, view, sel: null }, '');
      assert.deepEqual([...html.matchAll(/data-tree="([^"]*)"/g)].map(m => m[1]).sort(), model.ids().sort());
      assert.doesNotMatch(html, /#i-(file|folder|log-in)"/);
    }
  }
});

test('searching for a path or any part of it finds the module that owns it', () => {
  const model = project({ mods: [{ id: 'Pay', public: ['lib/Pay/api/card.dart'] }, { id: 'Ship' }] });
  for (const query of ['lib/Pay/internal/unlisted.dart', 'lib/Pay/api/card.dart', 'Pay/api', 'card.dart', 'CARD']) assert.deepEqual(hitsIn(model, query), ['Pay'], query);
  assert.deepEqual(hitsIn(model, 'lib/Unknown/card.dart'), []);
});

test('a selected file keeps its module current in the tree', () => {
  const html = treeHTML({ model, view: 'Pay', sel: { type: 'file', path: 'lib/Pay.dart', mod: 'Pay' } }, '');
  assert.deepEqual([...html.matchAll(/data-tree="([^"]*)"[^>]*aria-current="page"/g)].map(m => m[1]), ['Pay']);
});

test('opened branches survive navigation and layer names stay local to their parent', () => {
  const model = project({
    subs: ['Orders', 'Other'].map(id => ({ id, layers: [{ id: 'api', members: [id + 'Web'] }] })),
    mods: ['Orders', 'Other'].map(id => ({ id: id + 'Web', in: id })),
  });
  const expanded = [{ tree: 'Orders' }, { sub: 'Orders', layerGoto: 'api' }];
  const html = treeHTML({ model, view: 'Other', sel: null }, '', undefined, expanded);
  assert.deepEqual([...html.matchAll(/<details open><summary data-(?:tree|layer-goto)="([^"]*)"/g)].map(m => m[1]),
    ['Orders', 'api', 'Other']);
});
