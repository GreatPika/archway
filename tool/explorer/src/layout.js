const SPACING = {
  'elk.algorithm': 'layered',
  'elk.edgeRouting': 'ORTHOGONAL',
  'elk.layered.spacing.edgeNodeBetweenLayers': '18',
  'elk.layered.spacing.edgeEdgeBetweenLayers': '14',
  'elk.spacing.edgeNode': '24',
  'elk.spacing.edgeEdge': '14',
  'elk.spacing.edgeLabel': '6',
  'elk.edgeLabels.inline': 'true',
  'elk.layered.nodePlacement.strategy': 'NETWORK_SIMPLEX',
  'elk.layered.thoroughness': '40',
  'elk.separateConnectedComponents': 'false',
};
const MODE = {
  level: { 'elk.direction': 'DOWN', 'elk.layered.spacing.nodeNodeBetweenLayers': '34', 'elk.spacing.nodeNode': '44' },
  module: { 'elk.direction': 'RIGHT', 'elk.layered.spacing.nodeNodeBetweenLayers': '110', 'elk.spacing.nodeNode': '16' },
};
const padding = (top, right, bottom, left) => ({ 'elk.padding': `[top=${top},left=${left},bottom=${bottom},right=${right}]` });
const order = n => ({ 'elk.partitioning.partition': String(n) });
const ORDERED = { 'elk.partitioning.activate': 'true' };

const EDGE = 12;
const PAD = 22;
const FRAME_TITLE = 32;
const TITLE_COLUMN = 164;
const ROW_CAPTION = 152;
const COLUMN_CAPTION = 30;

let engine;
const defaultEngine = () => engine ??= new globalThis.ELK();

export async function layoutView(view, sizes, elk = defaultEngine()) {
  return toScene(view, await elk.layout(toGraph(view, sizes)));
}

const portId = p => `${p.side}:${p.name ?? ''}`;

function portsOf(node, size) {
  const port = (id, x, y, side, inward = 0) => ({ id, x, y, width: 0, height: 0, layoutOptions: { 'elk.port.side': side, 'elk.port.borderOffset': String(-inward) } });
  const out = node.ports.out, file = name => size.entries?.get(name) ?? { x: 0, y: size.height / 2 };
  return [
    ...node.ports.in.map(name => port(portId({ side: 'in', name }), file(name).x, file(name).y, 'WEST', file(name).x)),
    ...out.map((name, i) => port(portId({ side: 'out', name }), size.width, 60 + (size.height - 80) * (i + 1) / (out.length + 1), 'EAST')),
  ];
}

const isUpward = view => {
  const row = new Map(view.layers.flatMap(l => l.keys.map(k => [k, l.n])));
  return e => row.get(e.a) > row.get(e.b);
};

function toGraph(view, sizes) {
  const options = { ...SPACING, ...MODE[view.mode] };
  const block = n => {
    const { width, height } = sizes.nodes.get(n.key);
    return { id: 'n|' + n.key, width, height, ...(n.ports ? { ports: portsOf(n, sizes.nodes.get(n.key)), layoutOptions: { 'elk.portConstraints': 'FIXED_POS' } } : {}) };
  };
  const group = (id, children, ...own) => ({ id, children, layoutOptions: Object.assign({}, options, ...own) });
  const at = (node, n) => ({ ...node, layoutOptions: { ...node.layoutOptions, ...order(n) } });

  const byKey = new Map(view.nodes.map(n => [n.key, block(n)])), blocks = keys => keys.map(k => byKey.get(k));
  const caption = view.mode === 'module' ? padding(COLUMN_CAPTION, 0, 0, 0) : padding(0, 0, 0, ROW_CAPTION);
  const side = (name, n) => view.neighbours[name].length ? [at(group('side|' + name, blocks(view.neighbours[name]), caption), n)] : [];
  const layers = () => view.layers.map(l => at(group('layer|' + l.id, blocks(l.keys), padding(PAD, PAD, PAD, PAD)), l.n));
  const frame = () => view.layers.length
    ? group('frame', layers(), ORDERED, padding(FRAME_TITLE + EDGE, EDGE, EDGE, EDGE + TITLE_COLUMN))
    : group('frame', blocks(view.inside), padding(FRAME_TITLE + PAD, PAD, PAD, EDGE + TITLE_COLUMN));

  const outside = new Set([...view.neighbours.in, ...view.neighbours.out]);
  const middle = view.inside ? [frame()] : blocks(view.nodes.map(n => n.key).filter(k => !outside.has(k)));
  const grouped = view.inside || outside.size, upward = isUpward(view);
  return {
    ...group('root', grouped ? [...side('in', 0), ...middle.map(n => at(n, 1)), ...side('out', 2)] : middle,
      { 'elk.hierarchyHandling': 'INCLUDE_CHILDREN', 'elk.json.shapeCoords': 'ROOT', 'elk.json.edgeCoords': 'ROOT' },
      grouped ? ORDERED : {}, padding(EDGE, EDGE, EDGE, EDGE)),
    edges: view.edges.map(e => {
      const label = sizes.labels.get(e.key), port = e.port && portId(e.port);
      const from = e.port?.side === 'out' ? port : 'n|' + e.a, to = e.port?.side === 'in' ? port : 'n|' + e.b, up = upward(e);
      return { id: 'e|' + e.key, sources: [up ? to : from], targets: [up ? from : to],
        labels: label ? [{ id: 'l|' + e.key, text: e.key, width: label.width, height: label.height }] : [] };
    }),
  };
}

function toScene(view, res) {
  const placed = new Map(), routes = new Map();
  (function collect(node) {
    for (const e of node.edges ?? []) routes.set(e.id, e);
    for (const c of node.children ?? []) { placed.set(c.id, { x: c.x, y: c.y, width: c.width, height: c.height }); collect(c); }
  })(res);

  const nodes = new Map(view.nodes.map(n => [n.key, placed.get('n|' + n.key)]));
  const frame = placed.get('frame') ?? null;
  const bands = view.layers.map(layer => { const { y, height } = placed.get('layer|' + layer.id);
    return { layer, x: frame.x + EDGE, y, width: frame.width - EDGE * 2, height }; });
  const captions = ['in', 'out'].filter(side => placed.has('side|' + side)).map(side => { const { x, y, height } = placed.get('side|' + side);
    return view.mode === 'module' ? { side, x, y } : { side, x, y, height }; });

  const upward = isUpward(view);
  const edges = view.edges.map(e => {
    const r = routes.get('e|' + e.key), s = r?.sections?.[0];
    if (!s) return { key: e.key, points: [], label: null };
    const points = [s.startPoint, ...(s.bendPoints ?? []), s.endPoint].map(({ x, y }) => ({ x, y }));
    if (upward(e)) points.reverse();
    const label = r.labels?.[0];
    return { key: e.key, points, label: label ? { x: label.x, y: label.y } : null };
  });

  return { width: res.width, height: res.height, nodes, edges, frame, bands, captions };
}
