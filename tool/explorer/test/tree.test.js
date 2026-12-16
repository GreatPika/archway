import test from 'node:test';
import assert from 'node:assert/strict';
import { ROOT } from '#explorer/model.js';
import { treeHTML } from '#explorer/tree.js';
import { EXAMPLES, example, project } from './helpers.js';

const model = project({ subs: [{ id: 'Orders' }], mods: [{ id: 'Pay', in: 'Orders' }] });
const hits = query => [...treeHTML({ model, view: ROOT, sel: null }, query).matchAll(/data-(tree|tree-file|tree-open)="([^"]*)"[^>]* data-hit/g)].map(m => m[2]);

test('search marks the matching module or subsystem itself', () => {
  assert.deepEqual(hits('pay'), ['Pay', 'Pay', 'lib/Pay.dart']);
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

test('a selected module expands when it has contents', () => {
  const model = project({ subs: [{ id: 'Orders' }, { id: 'Empty' }], mods: [{ id: 'Pay', in: 'Orders' }, { id: 'Ship', in: 'Orders' }] });
  const html = treeHTML({ model, view: 'Orders', sel: { type: 'node', id: 'Pay' } }, '');
  const opened = id => html.match(new RegExp(`<details (open)?><summary data-tree="${id}"`))?.[1] === 'open';
  assert.deepEqual(['Orders', 'Pay', 'Ship'].map(opened), [true, true, false]);
  assert.match(html, /<a href="#" data-tree="Empty"/);
});

test('each public file appears once under its directory or directly in the module', () => {
  const model = project({ mods: [{ id: 'Pay', public: ['lib/Pay/api/pay.dart', 'lib/pay_routes.dart'] }] });
  const html = treeHTML({ model, view: 'Pay', sel: null }, '');
  assert.match(html, /Pay\/<\/span><\/a><ul><li><a href="#" data-tree-file="lib\/Pay\/api\/pay.dart"[^]*?>api\/pay.dart<\/span><\/a><\/li><\/ul>/);
  assert.match(html, /<\/ul><\/li><li><a href="#" data-tree-file="lib\/pay_routes.dart"/);
  for (const name of EXAMPLES) { const m = example(name);
    for (const id of m.ids()) if (m.get(id).kind === 'mod') {
      const files = [...treeHTML({ model: m, view: id, sel: null }, '').matchAll(/data-tree-file="([^"]*)" data-mod="([^"]*)"/g)].filter(x => x[2] === id).map(x => x[1]);
      assert.deepEqual(files.sort(), [...m.get(id).public].sort(), id);
    } }
});
