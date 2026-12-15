import test from 'node:test';
import assert from 'node:assert/strict';
import { blockHTML } from '#explorer/blocks.js';
import { levelSummary, pathHTML } from '#explorer/header.js';
import { inspectorHTML } from '#explorer/inspector.js';
import { ROOT } from '#explorer/model.js';
import { buildView } from '#explorer/view.js';
import { EXAMPLES, example } from './helpers.js';

test('разметка есть для всего, что можно открыть и выбрать', () => {
  for (const model of EXAMPLES.map(example)) for (const id of [ROOT, ...model.ids()]) {
    const view = buildView(model, id);
    const selections = [null, ...view.nodes.map(n => ({ type: 'node', id: n.id })), ...view.edges.map(e => ({ type: 'edge', key: e.key })),
      ...view.layers.map(l => ({ type: 'layer', sub: id, id: l.id })),
      ...(id !== ROOT && model.get(id).public || []).map(path => ({ type: 'file', mod: id, path }))];
    const all = [...view.nodes.map(n => blockHTML(model, n)), ...selections.map(sel => inspectorHTML({ model, view: id, sel }, view)),
      pathHTML(model, id), Object.values(levelSummary(model, id)).join('')];
    for (const html of all) {
      assert.ok(html.replace(/<[^>]*>/g, '').trim(), `${id}: нет видимого содержимого`);
      assert.doesNotMatch(html, /undefined|\[object|NaN/, id);
    }
  }
});

test('карточка связи указывает, что она объявлена в allows', () => {
  const model = example('shop-app');
  const id = 'Orders';
  const view = buildView(model, id);
  const card = inspectorHTML({ model, view: id, sel: { type: 'edge', key: 'Checkout>OrderModel' } }, view);
  assert.match(card, /Объявлено в allows/);
});

test('выбор и открытие блока доступны отдельными кнопками', () => {
  const model = example('shop-app');
  for (const id of ['Orders', 'Checkout']) {
    const html = blockHTML(model, { kind: 'block', id });
    const buttons = [...html.matchAll(/<button\b([^>]*)>[\s\S]*?<\/button>/g)].map(match => match[1]);
    assert.equal(buttons.length, 2, id);
    const open = buttons.find(attrs => attrs.includes(`data-open="${id}"`));
    assert.match(open, new RegExp(`aria-label="Открыть [^"]* ${id}"`));
  }
});
