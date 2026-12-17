import test from 'node:test';
import assert from 'node:assert/strict';
import { ROOT } from '#explorer/model.js';
import { createStore } from '#explorer/store.js';
import { project } from './helpers.js';

function loaded() {
  const store = createStore(), log = [];
  store.load(project({ subs: [{ id: 'A' }], mods: [{ id: 'm', in: 'A' }, { id: 'top' }] }));
  store.subscribe(what => log.push(what));
  return { store, log };
}

test('loading a single populated root subsystem starts inside it without a history entry', () => {
  const store = createStore();
  store.load(project({ subs: [{ id: 'System' }], mods: [{ id: 'Api', in: 'System' }] }));
  assert.deepEqual([store.state.view, store.canGoBack], ['System', false]);
  store.open(ROOT);
  assert.equal(store.state.view, ROOT);
  store.back();
  assert.equal(store.state.view, 'System');
});

test('loading a leaf, empty graph or multiple roots keeps the overview', () => {
  const store = createStore();
  for (const data of [{}, { mods: [{ id: 'Api' }] }, { subs: [{ id: 'Empty' }] },
    { subs: [{ id: 'A' }, { id: 'B' }], mods: [{ id: 'm', in: 'A' }] }]) {
    store.load(project(data));
    assert.equal(store.state.view, ROOT);
  }
});

test('back and forward restore the view and selection', () => {
  const { store } = loaded();
  store.select({ type: 'node', id: 'A' });
  store.open('A');
  store.back();
  assert.deepEqual([store.state.view, store.state.sel], [ROOT, { type: 'node', id: 'A' }]);
  store.forward();
  assert.deepEqual([store.state.view, store.state.sel], ['A', null]);
});

test('navigation clears forward history and loading data resets all history', () => {
  const { store } = loaded();
  store.open('A'); store.back(); store.open('m');
  assert.equal(store.canGoForward, false);
  store.load(store.state.model);
  assert.equal(store.canGoBack, false);
});

test('selecting an item in the same view leaves navigation history intact', () => {
  const { store, log } = loaded();
  store.open('A');
  store.open('A', { type: 'node', id: 'm' });
  assert.equal(store.state.sel.id, 'm');
  assert.deepEqual(log, ['view', 'selection']);
  store.back();
  assert.deepEqual([store.state.view, store.canGoBack], [ROOT, false]);
  store.open(ROOT);
  assert.deepEqual([store.canGoBack, store.canGoForward], [false, true]);
});

test('an unknown view opens the project overview', () => {
  const { store } = loaded();
  store.open('missing view');
  assert.equal(store.state.view, ROOT);
});

test('reveal opens the parent and selects the item', () => {
  const { store } = loaded();
  store.reveal('m');
  assert.deepEqual([store.state.view, store.state.sel.id], ['A', 'm']);
  store.reveal('top');
  assert.equal(store.state.view, ROOT);
});

test('subscribers receive the type of each state change', () => {
  const { store, log } = loaded();
  store.select({ type: 'node', id: 'A' });
  store.setDirection('in');
  store.select(null);
  store.open('A');
  assert.deepEqual(log, ['selection', 'filter', 'selection', 'view']);
});

test('store state prevents assigning the view directly', () => {
  const { store } = loaded();
  assert.throws(() => { store.state.view = 'A'; }, TypeError);
});
