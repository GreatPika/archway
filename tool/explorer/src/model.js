export const ROOT = '__root__';

export function createModel(data, source) {
  const entries = new Map();
  for (const s of data.subsystems) entries.set(s.id, { id: s.id, kind: 'sub', parent: s.parent_id, resp: s.responsibility,
    children: s.children.map(c => c.id), layers: s.layers });
  for (const m of data.modules) entries.set(m.id, { id: m.id, kind: 'mod', parent: m.parent_id, resp: m.responsibility,
    owns: m.owns, public: m.public, contracts: m.contracts ?? [] });
  const roots = [...entries.values()].filter(e => e.parent == null).map(e => e.id);
  const links = data.links.map(l => ({ from: l.from, to: l.to, ok: l.decision === 'allowed' }));
  const outgoing = new Map(), incoming = new Map();
  for (const link of links) {
    if (!outgoing.has(link.from)) outgoing.set(link.from, []);
    if (!incoming.has(link.to)) incoming.set(link.to, []);
    outgoing.get(link.from).push(link);
    incoming.get(link.to).push(link);
  }

  const get = id => entries.get(id);
  const ancestors = id => {
    const chain = [];
    for (let p = get(id)?.parent; p; p = get(p).parent) chain.unshift(p);
    return chain;
  };
  const modulesUnder = id => get(id).kind === 'mod' ? [id] : get(id).children.flatMap(modulesUnder);

  const layerOf = id => {
    const sub = get(id)?.parent, n = sub && get(sub).layers ? get(sub).layers.findIndex(l => l.members.includes(id)) : -1;
    return n < 0 ? null : { sub, id: get(sub).layers[n].id, n: n + 1 };
  };
  const meeting = ({ from, to }) => {
    const a = [...ancestors(from), from], b = [...ancestors(to), to];
    let i = 0; while (a[i] === b[i]) i++;
    const side = (id, part) => ({ id, part, layer: layerOf(part) });
    return { sub: a[i - 1] ?? null, from: side(from, a[i]), to: side(to, b[i]) };
  };

  return Object.freeze({
    source, error: '', roots, links,
    get, ancestors, modulesUnder, layerOf, meeting,
    has: id => entries.has(id),
    ids: () => [...entries.keys()],
    childrenOf: id => id === ROOT ? roots : get(id).children,
    uses: id => [...(outgoing.get(id) ?? [])],
    usedBy: id => [...(incoming.get(id) ?? [])],
  });
}

const NOTHING = { subsystems: [], modules: [], links: [] };
export const emptyModel = createModel(NOTHING, '');
export const failedModel = message => Object.freeze({ ...emptyModel, error: message });
