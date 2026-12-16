import test from 'node:test';
import assert from 'node:assert/strict';
import { createRequire } from 'node:module';
import { ROOT } from '#explorer/model.js';
import { buildView } from '#explorer/view.js';
import { layoutView } from '#explorer/layout.js';
import { EXAMPLES, example } from './helpers.js';

const ELK = createRequire(import.meta.url)('elkjs/lib/elk.bundled.js');
const elk = new ELK();

const SIZE = { block: [216, 150], outside: [272, 110], opened: [440, 420] };
function fakeSizes(model, view) {
  const nodes = new Map(view.nodes.map(n => [n.key, { width: SIZE[n.kind][0], height: SIZE[n.kind][1],
    entries: n.kind === 'opened' ? new Map(model.get(n.id).public.map((f, i) => [f, { x: 40, y: 150 + i * 40 }])) : undefined }]));
  return { nodes, labels: new Map(view.edges.filter(e => e.links.length > 1).map(e => [e.key, { width: 70, height: 20 }])) };
}
const overlap = (a, b) => a.x < b.x + b.width - 1 && b.x < a.x + a.width - 1 && a.y < b.y + b.height - 1 && b.y < a.y + a.height - 1;

for (const name of EXAMPLES) test(`${name}: blocks stay separate, arrows avoid unrelated blocks, and rows follow their order`, async () => {
  const model = example(name);
  for (const id of [ROOT, ...model.ids()]) {
    const view = buildView(model, id);
    if (!view.nodes.length) continue;
    const scene = await layoutView(view, fakeSizes(model, view), elk);
    assert.deepEqual(scene.edges.map(e => e.key).sort(), view.edges.map(e => e.key).sort(), `${id}: layout changed the set of arrows`);
    const boxes = [...scene.nodes];
    boxes.forEach(([a, x], i) => boxes.slice(i + 1).forEach(([b, y]) => assert.ok(!overlap(x, y), `${id}: ${a} overlaps ${b}`)));
    for (const e of scene.edges) {
      const ve = view.edges.find(v => v.key === e.key);
      assert.ok(e.points.length > 1, `${id}: missing route for ${e.key}`);
      e.points.slice(1).forEach((q, i) => {
        const p = e.points[i];
        assert.ok(Math.abs(p.x - q.x) < .5 || Math.abs(p.y - q.y) < .5, `${id}: diagonal segment on ${e.key}`);
        const line = { x: Math.min(p.x, q.x), y: Math.min(p.y, q.y), width: Math.abs(p.x - q.x) + 2, height: Math.abs(p.y - q.y) + 2 };
        for (const [key, box] of boxes) if (![ve.a, ve.b, ve.fromId, ve.toId].includes(key)) assert.ok(!overlap(line, box), `${id}: ${e.key} crosses ${key}`);
      });
    }
    const [at, size] = view.mode === 'module' ? ['x', 'width'] : ['y', 'height'];
    const { in: above, out: below } = view.neighbours, outside = new Set([...above, ...below]);
    const inner = view.layers.length ? view.layers.map(l => l.keys) : [view.nodes.map(n => n.key).filter(k => !outside.has(k))];
    const rows = [above, ...inner, below].map(keys => keys.map(k => [k, scene.nodes.get(k)]));
    rows.forEach((row, i) => rows.slice(i + 1).flat().forEach(([m, b]) => row.forEach(([n, a]) =>
      assert.ok(a[at] + a[size] <= b[at], `${id}: ${n} must precede ${m}`))));
    for (const keys of [above, below]) assert.ok(new Set(keys.map(k => Math.round(scene.nodes.get(k)[at]))).size <= 1, `${id}: neighbors are misaligned`);
    const touches = (box, p) => p.x >= box.x - 1 && p.x <= box.x + box.width + 1 && p.y >= box.y - 1 && p.y <= box.y + box.height + 1;
    for (const e of scene.edges) { const ve = view.edges.find(v => v.key === e.key);
      assert.ok(touches(scene.nodes.get(ve.a), e.points[0]), `${id}: ${e.key} does not start at ${ve.a}`);
      assert.ok(touches(scene.nodes.get(ve.file ? ve.toId : ve.b), e.points.at(-1)), `${id}: ${e.key} does not end at ${ve.b}`);
      if (ve.file) assert.equal(Math.round(e.points.at(-1).x - scene.nodes.get(ve.toId).x), 40, `${id}: ${e.key} does not reach the file`);
    }
    if (view.inside) {
      const f = scene.frame, within = b => b.y >= f.y && b.y + b.height <= f.y + f.height;
      for (const n of view.nodes) assert.equal(within(scene.nodes.get(n.key)), n.kind === 'block', `${id}: ${n.key} is on the wrong side of the frame`);
      for (const b of scene.bands) assert.ok(within(b), `${id}: layer ${b.layer.id} extends outside the frame`);
      const own = new Set(view.inside);
      for (const e of view.edges) if (own.has(e.a) && own.has(e.b))
        for (const p of scene.edges.find(x => x.key === e.key).points) assert.ok(within({ ...p, height: 0 }), `${id}: internal link ${e.key} leaves the frame`);
      const titles = { x: f.x, y: f.y, width: 12 + 152, height: f.height };
      for (const e of scene.edges) e.points.slice(1).forEach((q, i) => { const p = e.points[i];
        assert.ok(!overlap({ x: Math.min(p.x, q.x) - 1, y: Math.min(p.y, q.y) - 1, width: Math.abs(p.x - q.x) + 2, height: Math.abs(p.y - q.y) + 2 }, titles), `${id}: ${e.key} crosses the frame labels`); });
    } else assert.equal(scene.frame, null);
    scene.bands.slice(1).forEach((b, i) => assert.ok(b.y >= scene.bands[i].y + scene.bands[i].height, `${id}: rows overlap`));
  }
});
