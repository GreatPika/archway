import test from 'node:test';
import assert from 'node:assert/strict';
import { edgeLabel } from '#explorer/blocks.js';
import { buildView } from '#explorer/view.js';
import { EXAMPLES, example } from './helpers.js';
import { ROOT } from '#explorer/model.js';
import { createTranslator } from '#explorer/translator.js';

test('only arrows that group links show an English link count', () => {
  for (const name of EXAMPLES) { const model = example(name);
    for (const id of [ROOT, ...model.ids()]) { const view = buildView(model, id);
      for (const e of view.edges) { const text = edgeLabel(view, e);
        const expected = view.mode === 'level' && e.links.length > 1 ? `${e.links.length} links` : '';
        assert.equal(text, expected, `${name} ${id} ${e.key}`);
      } } }
});

test('grouped arrows use the locale of the entry that supplies the count', () => {
  const view = { mode: 'level' };
  const edge = { links: Array(21).fill({}) };
  const russianTranslator = createTranslator({ locale: 'ru', entries: {
    'links.count': { one: '{count} связь', other: '{count} связей' },
  } });
  assert.equal(edgeLabel(view, edge, russianTranslator), '21 связь');
  assert.equal(edgeLabel(view, edge, createTranslator({ locale: 'ru' })), '21 links');
});
