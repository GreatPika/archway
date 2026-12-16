import test from 'node:test';
import assert from 'node:assert/strict';
import { blockHTML } from '#explorer/blocks.js';
import { breadcrumbHTML, levelSummary } from '#explorer/header.js';
import { inspectorHTML } from '#explorer/inspector.js';
import { createTranslator } from '#explorer/translator.js';
import { ROOT } from '#explorer/model.js';
import { buildView } from '#explorer/view.js';
import { EXAMPLES, example } from './helpers.js';

test('every item that can be opened or selected has visible markup', () => {
  for (const model of EXAMPLES.map(example)) for (const id of [ROOT, ...model.ids()]) {
    const view = buildView(model, id);
    const selections = [null, ...view.nodes.map(n => ({ type: 'node', id: n.id })), ...view.edges.map(e => ({ type: 'edge', key: e.key })),
      ...view.layers.map(l => ({ type: 'layer', sub: id, id: l.id })),
      ...(id !== ROOT && model.get(id).public || []).map(path => ({ type: 'file', mod: id, path }))];
    const all = [...view.nodes.map(n => blockHTML(model, n)), ...selections.map(sel => inspectorHTML({ model, view: id, sel }, view)),
      breadcrumbHTML(model, id), Object.values(levelSummary(model, id)).join('')];
    for (const html of all) {
      assert.ok(html.replace(/<[^>]*>/g, '').trim(), `${id}: no visible content`);
      assert.doesNotMatch(html, /undefined|\[object|NaN/, id);
    }
  }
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
