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

test('назад и вперёд возвращают и уровень, и выбор', () => {
  const { store } = loaded();
  store.select({ type: 'node', id: 'A' });
  store.open('A');
  store.back();
  assert.deepEqual([store.state.view, store.state.sel], [ROOT, { type: 'node', id: 'A' }]);
  store.forward();
  assert.deepEqual([store.state.view, store.state.sel], ['A', null]);
});

test('новый переход стирает «вперёд», новые данные — всю историю', () => {
  const { store } = loaded();
  store.open('A'); store.back(); store.open('m');
  assert.equal(store.canGoForward, false);
  store.load(store.state.model);
  assert.equal(store.canGoBack, false);
});

test('выбор на том же уровне — не шаг истории: «назад» всегда меняет уровень', () => {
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

test('незнакомый уровень открывает весь проект', () => {
  const { store } = loaded();
  store.open('нет такого');
  assert.equal(store.state.view, ROOT);
});

test('reveal открывает родителя и выбирает объект', () => {
  const { store } = loaded();
  store.reveal('m');
  assert.deepEqual([store.state.view, store.state.sel.id], ['A', 'm']);
  store.reveal('top');
  assert.equal(store.state.view, ROOT);
});

test('подписчик знает, что именно изменилось', () => {
  const { store, log } = loaded();
  store.select({ type: 'node', id: 'A' });
  store.setDirection('in');
  store.select(null);
  store.open('A');
  assert.deepEqual(log, ['selection', 'filter', 'selection', 'view']);
});

test('уровень просмотра нельзя присвоить напрямую через store.state', () => {
  const { store } = loaded();
  assert.throws(() => { store.state.view = 'A'; }, TypeError);
});
