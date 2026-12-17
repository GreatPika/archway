import { groupBy, ROOT } from '#explorer/model.js';

export function buildView(model, id) {
  return id !== ROOT && model.get(id).kind === 'mod' ? buildModule(model, id) : buildLevel(model, id);
}

function buildLevel(model, id) {
  const children = model.childrenOf(id);
  const path = x => [ROOT, ...model.ancestors(x), x];
  const here = id === ROOT ? [ROOT] : path(id);
  const shownAs = m => {
    const p = path(m);
    let i = 0; while (here[i + 1] && here[i + 1] === p[i + 1]) i++;
    return { id: p[i + 1], outside: i < here.length - 1 };
  };

  const edges = new Map(), usersOutside = new Set(), usedOutside = new Set();
  for (const link of model.links) {
    const a = shownAs(link.from), b = shownAs(link.to);
    if ((a.outside && b.outside) || a.id === b.id) continue;
    if (a.outside) usersOutside.add(a.id);
    if (b.outside) usedOutside.add(b.id);
    const key = a.id + '>' + b.id;
    if (!edges.has(key)) edges.set(key, { key, a: (a.outside ? 'in:' : '') + a.id, b: (b.outside ? 'out:' : '') + b.id,
      fromId: a.id, toId: b.id, outside: a.outside || b.outside, links: [] });
    edges.get(key).links.push(link);
  }

  const layers = id === ROOT ? null : model.get(id).layers;
  const top = [...usersOutside], bottom = [...usedOutside];
  const outside = side => x => ({ key: `${side}:${x}`, kind: 'outside', id: x });
  const above = top.map(outside('in')), below = bottom.map(outside('out'));

  return { mode: 'level', id, inside: id === ROOT ? null : children,
    layers: (layers ?? []).map((l, i) => ({ id: l.id, n: i + 1, keys: l.members })),
    neighbours: { in: above.map(n => n.key), out: below.map(n => n.key) },
    edges: [...edges.values()],
    nodes: [...children.map(x => ({ key: x, kind: 'block', id: x })), ...above, ...below] };
}

const MAX_SEPARATE_NEIGHBOURS = 4;

// A module can have dozens of neighbors. One block per subsystem keeps the diagram readable.
function moduleNeighbours(model, side, links) {
  const neighbour = link => side === 'in' ? link.from : link.to;
  return groupBy(links, link => model.get(neighbour(link)).parent ?? neighbour(link)).flatMap(([id, links]) => links.length > MAX_SEPARATE_NEIGHBOURS
    ? [{ key: `${side}:group:${id}`, kind: 'outside', id, members: links.map(neighbour), links }]
    : links.map(link => ({ key: `${side}:${neighbour(link)}`, kind: 'outside', id: neighbour(link), links: [link] })));
}

function buildModule(model, id) {
  const left = moduleNeighbours(model, 'in', model.usedBy(id)), right = moduleNeighbours(model, 'out', model.uses(id));
  const edges = [
    ...left.map(n => ({ key: `${n.key}>${id}`, a: n.key, b: id, port: { side: 'in', name: null }, fromId: n.id, toId: id, outside: true, links: n.links })),
    ...right.map(n => ({ key: n.key, a: id, b: n.key, port: { side: 'out', name: n.key }, fromId: id, toId: n.id, outside: true, links: n.links })),
  ];
  return { mode: 'module', id, inside: null, layers: [], edges,
    neighbours: { in: left.map(n => n.key), out: right.map(n => n.key) },
    nodes: [...left, { key: id, kind: 'opened', id, ports: { in: [null], out: right.map(n => n.key) } }, ...right] };
}

export function highlight(view, model, sel, dir) {
  const isOnlyOnCard = sel?.type === 'file' || sel?.type === 'section';
  if (!sel || isOnlyOnCard) return null;
  const members = sel.type === 'layer' ? model.get(sel.sub)?.layers?.find(l => l.id === sel.id)?.members ?? [] : [];
  const related = {
    edge: e => e.key === sel.key,
    layer: e => (dir !== 'in' && members.includes(e.fromId)) || (dir !== 'out' && members.includes(e.toId)),
    node: e => (dir !== 'in' && e.fromId === sel.id) || (dir !== 'out' && e.toId === sel.id),
  }[sel.type];
  const edges = new Set(), selected = new Set(), lit = new Set();
  for (const e of view.edges) if (related(e)) { edges.add(e.key); lit.add(e.a); lit.add(e.b); }
  for (const n of view.nodes) {
    if (n.kind === 'opened') lit.add(n.key);
    if ((sel.type === 'node' && n.id === sel.id) || members.includes(n.id)) selected.add(n.key);
  }
  for (const key of selected) lit.add(key);
  return { edges, selected, lit, layer: sel.type === 'layer' ? sel.id : null };
}
