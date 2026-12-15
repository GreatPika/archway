import test from 'node:test';
import assert from 'node:assert/strict';
import { edgeLabel } from '#explorer/blocks.js';
import { buildView } from '#explorer/view.js';
import { EXAMPLES, example } from './helpers.js';
import { ROOT } from '#explorer/model.js';

test('подпись есть только у стрелок с несколькими связями, запреты считаются, когда запрещена лишь часть', () => {
  for (const name of EXAMPLES) { const model = example(name);
    for (const id of [ROOT, ...model.ids()]) { const view = buildView(model, id);
      for (const e of view.edges) { const text = edgeLabel(view, e);
        assert.equal(!!text, view.mode === 'level' && e.links.length > 1, `${name} ${id} ${e.key}`);
        assert.equal(/запрет/.test(text), !!text && e.conflicts > 0 && e.conflicts < e.links.length, `${name} ${id} ${e.key}`);
      } } }
});
