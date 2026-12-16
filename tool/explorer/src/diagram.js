import { blockHTML, edgeLabel, emptyHTML } from '#explorer/blocks.js';
import { layoutView } from '#explorer/layout.js';
import { esc, ICON, layerNum, translatedHTML, named, tile, typed } from '#explorer/markup.js';
import { viewTitle } from '#explorer/view_text.js';

export function createDiagram(world, translator) {
  const part = name => world.querySelector('#' + name);
  const board = part('board'), bands = part('bands'), edges = part('edges'), labels = part('labels');
  const empty = document.getElementById('empty');
  let latest = 0;
  let elements = null;
  const collect = (root, key) => new Map([...root.querySelectorAll(`[data-${key}]`)].map(el => [el.dataset[key], el]));

  async function draw(model, view) {
    const turn = ++latest;
    world.classList.add('measuring');
    board.innerHTML = view.nodes.map(n => blockHTML(model, n, translator)).join('');
    bands.innerHTML = ''; edges.innerHTML = '';
    labels.innerHTML = view.edges.map(edge => { const label = edgeLabel(view, edge, translator);
      return label && `<button type="button" class="badge elabel" data-variant="outline" data-key="${esc(edge.key)}">${esc(label)}</button>`; }).join('');
    const dom = { nodes: collect(board, 'el'), labels: collect(labels, 'key'), edges: new Map(), layers: [] };
    elements = dom;
    fitPlaces(board);
    empty.hidden = view.nodes.length > 0;
    if (!view.nodes.length) { empty.innerHTML = emptyHTML(model, translator); return { scene: null, stale: false }; }

    const scene = await layoutView(view, measure(view, dom));
    if (turn !== latest) return { scene: null, stale: true };
    place(view, scene, dom);
    world.classList.remove('measuring');
    return { scene, stale: false };
  }

  function measure(view, dom) {
    const size = el => ({ width: el.offsetWidth, height: el.offsetHeight });
    const entries = el => new Map([...el.querySelectorAll('[data-file]')].map(f => [f.dataset.file, { x: f.offsetLeft, y: f.offsetTop + f.offsetHeight / 2 }]));
    return {
      nodes: new Map(view.nodes.map(n => { const el = dom.nodes.get(n.key); return [n.key, { ...size(el), ...(n.kind === 'opened' ? { entries: entries(el) } : {}) }]; })),
      labels: new Map([...dom.labels].map(([key, el]) => [key, size(el)])),
    };
  }

  function place(view, scene, dom) {
    const move = (el, p) => { el.style.left = p.x + 'px'; el.style.top = p.y + 'px'; };
    for (const [key, box] of scene.nodes) move(dom.nodes.get(key), box);
    for (const e of scene.edges) if (e.label) move(dom.labels.get(e.key), e.label);
    const title = viewTitle(view.id, translator);
    bands.innerHTML = [scene.frame && frameHTML(scene.frame, esc(title)), ...scene.bands.map((b, i) => layerHTML(b, scene.bands[i - 1], translator)),
      ...scene.captions.map(c => captionHTML(view, c, title, translator))].filter(Boolean).join('');
    edges.innerHTML = arrowsHTML(view, scene);
    dom.edges = collect(edges, 'key');
    dom.layers = bands.querySelectorAll('.band[data-layer]');
    edges.setAttribute('width', scene.width); edges.setAttribute('height', scene.height);
    for (const el of [world, board, bands, labels]) { el.style.width = scene.width + 'px'; el.style.height = scene.height + 'px'; }
  }

  function paint(view, light) {
    if (!elements) return;
    const fade = (el, on) => el.classList.toggle('dim', !!light && !on);
    for (const el of elements.nodes.values()) {
      el.classList.toggle('sel-ring', !!light?.selected.has(el.dataset.el));
      fade(el, light?.lit.has(el.dataset.el));
    }
    for (const el of elements.layers) el.classList.toggle('sel-ring', light?.layer === el.dataset.layer);
    for (const e of view.edges) {
      const hot = !!light?.edges.has(e.key), line = elements.edges.get(e.key), text = elements.labels.get(e.key);
      if (line) {
        line.classList.toggle('hot', hot); fade(line, hot);
        line.firstElementChild.setAttribute('marker-end', `url(#ar-${hot ? 'hot' : 'norm'})`);
      }
      if (text) { text.classList.toggle('hot', hot); fade(text, hot); }
    }
  }

  return { draw, paint, shows: id => !!board.querySelector(`[data-id="${CSS.escape(id)}"]:not(.n-big)`) };
}

function fitPlaces(board) {
  for (const row of board.querySelectorAll('.where .v')) {
    row.classList.add('fit');
    while (row.scrollWidth > row.clientWidth + 1 && row.querySelectorAll('.badge.k-sub').length > 1) {
      const first = row.querySelector('.badge.k-sub'), next = first.nextElementSibling;
      first.remove();
      if (next && !next.matches('.badge')) next.remove();
      if (!row.firstElementChild.classList.contains('more')) row.insertAdjacentHTML('afterbegin', '<span class="more">…</span><span>/</span>');
    }
    row.classList.remove('fit');
  }
}

const boxStyle = ({ x, y, width, height }) => `left:${x}px;top:${y}px${width ? `;width:${width}px` : ''}${height ? `;height:${height}px` : ''}`;

const frameHTML = (frame, name) => `<div class="frame k-sub rounded-2xl border border-(--k)/45 bg-(--k)/4" style="${boxStyle(frame)}"><div class="flex items-center gap-1.5 w-38 h-8 mt-1.5 ml-3 text-sm font-medium" title="${name}">${tile('sub', true)}${named('sub', name, 'truncate')}</div></div>`;

function layerHTML({ layer, ...box }, prev, translator) {
  const id = esc(layer.id);
  const label = translatedHTML(translator, 'diagram.layerLabel', { number: layer.n, id: layer.id });
  return `<div class="band k-layer flex rounded-xl border border-(--k)/25 bg-(--k)/4" data-layer="${id}" style="${boxStyle(box)}">
      <button type="button" class="band-tab flex items-center gap-2.5 w-38 p-3 text-left cursor-pointer rounded-l-xl border-r border-(--k)/25 bg-(--k)/6 hover:bg-(--k)/12" data-layer-tab="${id}" aria-label="${label}" title="${id}">
        ${layerNum(layer.n)}<span class="min-w-0"><span class="block text-xs">${typed('layer', translatedHTML(translator, 'type.layer'))}</span>${named('layer', id, 'line-clamp-3 wrap-anywhere text-sm font-medium')}</span></button></div>
    ${prev ? `<div class="text-muted-foreground" style="left:${box.x + 21}px;top:${(prev.y + prev.height + box.y) / 2 - 8}px">${ICON.down}</div>` : ''}`;
}

function captionHTML(view, { side, ...box }, viewName, translator) {
  const key = side === 'in' ? 'links.incomingCaption' : 'links.outgoingCaption';
  const isModuleView = view.mode === 'module';
  const styledViewName = named(isModuleView ? 'mod' : 'sub', esc(viewName), isModuleView ? 'font-medium' : 'block font-medium');
  const values = { viewName };
  const tooltip = translatedHTML(translator, key, values);
  const caption = translatedHTML(translator, key, values, { viewName: styledViewName });
  return isModuleView
    ? `<div class="max-w-75 truncate text-sm text-muted-foreground" style="${boxStyle(box)}" title="${tooltip}">${caption}</div>`
    : `<div class="flex items-center w-35 text-sm text-muted-foreground" style="${boxStyle(box)}" title="${tooltip}"><span class="line-clamp-4 wrap-anywhere">${caption}</span></div>`;
}

const MARKERS = { norm: 'color-mix(in oklab, var(--foreground) 50%, transparent)',
  hot: 'var(--foreground)' };

function arrowsHTML(view, scene) {
  const about = new Map(view.edges.map(e => [e.key, e]));
  const markers = Object.entries(MARKERS).map(([id, color]) =>
    `<marker id="ar-${id}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,1 L9,5 L0,9 z" fill="${color}"/></marker>`);
  return `<defs>${markers.join('')}</defs>` + scene.edges.filter(e => e.points.length).map(e => {
    const d = roundedPath(e.points), { outside } = about.get(e.key);
    return `<g class="edge${outside ? ' out' : ''}" data-key="${esc(e.key)}"><path class="line" d="${d}" fill="none" marker-end="url(#ar-norm)"/>
      <path class="hit" d="${d}" fill="none" stroke="transparent" stroke-width="14"/></g>`;
  }).join('');
}

function roundedPath(pts, r = 10) {
  let d = `M${pts[0].x},${pts[0].y}`;
  for (let i = 1; i < pts.length - 1; i++) {
    const p0 = pts[i - 1], p = pts[i], p1 = pts[i + 1];
    const d0 = Math.hypot(p.x - p0.x, p.y - p0.y), d1 = Math.hypot(p1.x - p.x, p1.y - p.y);
    if (!d0 || !d1) continue;
    const rr = Math.min(r, d0 / 2, d1 / 2);
    d += ` L${p.x + (p0.x - p.x) / d0 * rr},${p.y + (p0.y - p.y) / d0 * rr} Q${p.x},${p.y} ${p.x + (p1.x - p.x) / d1 * rr},${p.y + (p1.y - p.y) / d1 * rr}`;
  }
  return d + ` L${pts.at(-1).x},${pts.at(-1).y}`;
}
