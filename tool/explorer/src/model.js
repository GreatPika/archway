export const ROOT = '__root__';

export function groupBy(values, keyOf) {
  const groups = new Map();
  for (const value of values) {
    const key = keyOf(value);
    if (!groups.has(key)) groups.set(key, []);
    groups.get(key).push(value);
  }
  return [...groups];
}

export function createModel(data, source) {
  const entries = new Map();
  for (const s of data.subsystems) entries.set(s.id, { id: s.id, kind: 'sub', parent: s.parent_id, resp: s.responsibility,
    children: s.children.map(c => c.id), layers: s.layers });
  for (const m of data.modules) entries.set(m.id, { id: m.id, kind: 'mod', parent: m.parent_id, resp: m.responsibility,
    owns: m.owns, public: m.public === 'all' ? [] : m.public, allPublic: m.public === 'all', contracts: m.contracts ?? [] });
  const roots = [...entries.values()].filter(e => e.parent == null).map(e => e.id);
  const links = data.links;
  const outgoing = new Map(groupBy(links, link => link.from)), incoming = new Map(groupBy(links, link => link.to));

  const get = id => entries.get(id);
  const ancestors = id => {
    const chain = [];
    for (let p = get(id)?.parent; p; p = get(p).parent) chain.unshift(p);
    return chain;
  };

  const layersOf = id => id === ROOT ? data.root_layers ?? null : get(id)?.layers;
  const layerOf = id => {
    const sub = get(id)?.parent ?? ROOT, layers = layersOf(sub);
    const n = layers?.findIndex(l => l.members.includes(id)) ?? -1;
    return n < 0 ? null : { sub, id: layers[n].id, n: n + 1 };
  };
  const owns = (id, path) => get(id).owns.some(owned => owned.endsWith('/') ? `${path}/`.startsWith(owned) : path === owned);

  return Object.freeze({
    source, projectRoot: data.source?.project_root ?? './', error: '', roots, links,
    get, ancestors, layerOf, layersOf, owns,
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
