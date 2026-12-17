import { groupBy, ROOT } from '#explorer/model.js';
import { esc, ICON, icon, item, translatedHTML, named, pathTile, tagline, tile, typed } from '#explorer/markup.js';
import { englishTranslator } from '#explorer/translator.js';
import { baseName } from '#explorer/view_text.js';

export function inspectorHTML({ model, view: level, sel }, view, translator = englishTranslator) {
  return `<article class="card m-3 in-[.focus]:m-0" data-size="sm">${cardFor(model, level, sel, view, translator)}</article>`;
}

function cardFor(model, level, sel, view, translator) {
  const translateHTML = (key, values, trustedSlots) => translatedHTML(translator, key, values, trustedSlots);
  const headerHTML = (kind, name, description, monospace) => cardHeaderHTML(translator, kind, name, description, monospace);
  if (model.error) return headerHTML(null, translateHTML('details.noData'), translateHTML('details.noDataHint'), false);
  if (!model.source) return headerHTML(null, translateHTML('diagram.loading'), '', false);
  const context = { model, translateHTML, headerHTML, chip: id => ichip(model, id) };
  const about = (id, isOpen) => id === ROOT ? projectCard(context) : model.get(id).kind === 'sub' ? subsystemCard(context, model.get(id), isOpen) : moduleCard(context, model.get(id), isOpen, sel?.type === 'section' ? sel.key : null);
  const edge = sel?.type === 'edge' && view.edges.find(e => e.key === sel.key);
  if (edge) return edgeCard(context, edge);
  if (sel?.type === 'node') return about(sel.id, sel.id === level);
  if (sel?.type === 'layer') return layerCard(context, sel);
  if (sel?.type === 'file') return fileCard(context, sel);
  return about(level, true);
}

const ichip = (model, id) => `<button type="button" class="badge h-6 k-${model.get(id).kind}" data-goto="${esc(id)}" title="${esc(id)}"><i></i><span class="truncate min-w-0">${esc(id)}</span></button>`;
const closeButtonHTML = translator => `<button type="button" class="btn card-action focus-only" data-variant="ghost" data-size="icon-sm" aria-label="${translatedHTML(translator, 'details.close')}" data-close>
  ${icon('x', 16)}</button>`;
const cardHeaderHTML = (translator, kind, name, description, monospace = true) => `<header${kind ? ` class="k-${kind}"` : ''}>
    ${kind ? `<div class="col-start-1">${tagline(kind, translator)}</div>` : ''}
    <h2 class="col-start-1 text-lg! font-semibold! wrap-anywhere ${monospace ? 'font-mono' : ''} ${kind ? 'text-(color:--k)' : ''}">${name}</h2>
    ${description ? `<p class="col-start-1 wrap-anywhere">${description}</p>` : ''}${closeButtonHTML(translator)}</header>`;
const block = (label, body, { count, tooltip } = {}) => `<section class="border-t pt-4"><h3 class="mb-2.5 flex items-center gap-2 text-sm font-medium"${tooltip
    ? ` title="${tooltip}"` : ''}>${label}${count == null ? '' : `<span class="badge tabular-nums" data-variant="secondary">${count}</span>`}</h3>${body}</section>`;
const foot = t => `<footer><p class="text-sm text-muted-foreground">${t}</p></footer>`;
const chips = ids => `<div class="flex flex-wrap gap-1.5">${ids}</div>`;
const muted = t => `<span class="text-muted-foreground">${t}</span>`;
const openBtn = (id, t) => `<section><button type="button" class="btn w-full" data-variant="outline" data-open="${esc(id)}">${t} ${ICON.open}</button></section>`;

const MAX_OPEN_ROWS = 8;
const accordionHTML = rows => `<div class="accordion">${rows.join('')}</div>`;
const accordionRowHTML = ({ attrs, open = false, look, tooltip, titleHTML, countHTML, body }) => `<details ${attrs}${open ? ' open' : ''}>
    <summary class="items-center! gap-2 ${look}"${tooltip ? ` title="${tooltip}"` : ''}>${titleHTML}${countHTML}${icon('chevron-down')}</summary><section>${body}</section></details>`;
const groupHTML = (kind, id, count, body) => accordionRowHTML({ attrs: `data-group="${esc(id)}"`, look: 'py-2', tooltip: esc(id), body,
  titleHTML: `${tile(kind, true)}${named(kind, esc(id), 'flex-1 truncate min-w-0')}`, countHTML: `<span class="shrink-0 text-muted-foreground tabular-nums">${count}</span>` });
const byGroupSize = ([, a], [, b]) => b.length - a.length;

function linkedModulesHTML(context, ids) {
  const chipsHTML = ids => chips(ids.map(context.chip).join(''));
  if (ids.length <= MAX_OPEN_ROWS) return chipsHTML(ids);
  return accordionHTML(groupBy(ids, id => context.model.get(id).parent).sort(byGroupSize).map(([parent, members]) =>
    parent ? groupHTML('sub', parent, members.length, chipsHTML(members)) : `<div class="py-2">${chipsHTML(members)}</div>`));
}

// Rows share one directory heading, so a narrow card keeps the file names visible.
function pathsHTML(paths, rowHTML) {
  const directories = paths.map(path => path.replace(/\/$/, '').split('/').slice(0, -1));
  const [first] = directories;
  let depth = 0;
  while (depth < first.length && directories.every(parts => parts[depth] === first[depth])) depth++;
  const shared = first.slice(0, depth).map(part => part + '/').join('');
  return `${shared && `<div class="mb-1 font-mono text-xs text-muted-foreground break-all">${esc(shared)}</div>`}${paths.map(path => rowHTML(path, path.slice(shared.length))).join('')}`;
}
const PATH_ROW = 'flex items-center gap-2 rounded-md py-1';
const pathName = name => `<span class="font-mono text-sm truncate min-w-0">${esc(name)}</span>`;
const ownedRow = (path, name) => `<div class="${PATH_ROW}" title="${esc(path)}">${pathTile(path)}${pathName(name)}</div>`;
const publicRow = id => (path, name) => `<a href="#" class="${PATH_ROW} hover:bg-muted/50" data-file-goto="${esc(path)}" data-mod="${esc(id)}" title="${esc(path)}">${tile('pub', true)}${pathName(name)}</a>`;
const items = list => `<div class="item-group gap-1!">${list.join('')}</div>`;

function placeBlock(context, e) {
  if (!e.parent && !context.model.layersOf(ROOT)) return `<section>${muted(context.translateHTML('project.rootLocation'))}</section>`;
  const layer = context.model.layerOf(e.id);
  const row = (k, label, body) => `<span class="leading-6">${typed(k, label)}</span>${chips(body)}`;
  return `<section><div class="grid grid-cols-[auto_minmax(0,1fr)] gap-x-3 gap-y-1.5">
    ${e.parent ? row('sub', context.translateHTML('type.subsystem'), context.model.ancestors(e.id).map(context.chip).join('<span class="text-muted-foreground self-center">/</span>')) : ''}
    ${layer ? row('layer', context.translateHTML('type.layer'), `<button type="button" class="badge h-6 k-layer" data-layer-goto="${esc(layer.id)}" data-sub="${esc(layer.sub)}" title="${esc(layer.id)}"><i></i><span class="truncate min-w-0">${esc(layer.id)}</span></button>`) : ''}</div></section>`;
}

function containsBlock({ model, translateHTML }, children, layers) {
  const subsystems = children.filter(id => model.get(id).kind === 'sub').length, modules = children.length - subsystems;
  const counts = [
    layers && typed('layer', translateHTML('layer.count', { count: layers.length })),
    subsystems && typed('sub', translateHTML('subsystem.count', { count: subsystems })),
    modules && typed('mod', translateHTML('module.count', { count: modules })),
  ].filter(Boolean);
  return counts.length ? `<section class="text-sm">${translateHTML('subsystem.contains')}: ${counts.join(' · ')}</section>` : '';
}

function projectCard(context) {
  const { model, chip, headerHTML, translateHTML } = context;
  const layers = model.layersOf(ROOT);
  return `${headerHTML(null, translateHTML('project.title'), '', false)}
    ${containsBlock(context, model.roots, layers)}
    ${layers ? layerList(context, layers) : model.roots.length ? block(translateHTML('project.topLevel'), chips(model.roots.map(chip).join(''))) : ''}
    ${foot(translateHTML('project.diagramExplanation'))}`;
}

const LAYER_ROW = 'items-start! px-0! py-1.5!';
const layerTitle = id => `<span class="k-layer text-(color:--k) truncate min-w-0" title="${esc(id)}">${esc(id)}</span>`;
function layerList(context, layers) {
  return block(context.translateHTML('layer.order'), items(layers.map(l => item({ cls: LAYER_ROW, fig: tile('layer', true), title: layerTitle(l.id),
    extra: `<div class="flex flex-wrap gap-1.5 mt-1.5">${l.members.map(context.chip).join('')}</div>` }))));
}
function subsystemCard(context, e, isOpen) {
  const lay = e.layers ? layerList(context, e.layers)
    : block(context.translateHTML('subsystem.contents'), e.children.length ? chips(e.children.map(context.chip).join('')) : muted(context.translateHTML('subsystem.empty')));
  return `${context.headerHTML('sub', esc(e.id), esc(e.resp))}
    ${containsBlock(context, e.children, e.layers)}
    ${e.parent || context.model.layerOf(e.id) ? placeBlock(context, e) : ''}
    ${isOpen ? '' : openBtn(e.id, context.translateHTML('subsystem.open'))}
    ${lay}`;
}
function moduleCard(context, e, isOpen, requestedSection) {
  const { translateHTML } = context;
  const contractReferenceHTML = reference => {
    const href = /^https?:\/\//i.test(reference) ? reference
      : context.model.projectRoot + reference.split('/').map(encodeURIComponent).join('/');
    return `<a class="underline underline-offset-4 break-all block" href="${esc(href)}" target="_blank" rel="noopener">${esc(reference)}</a>`;
  };
  const sectionHTML = (key, label, values, bodyHTML, { field, open = values.length <= MAX_OPEN_ROWS } = {}) => accordionRowHTML({
    attrs: `data-section="${key}"`, open: open || key === requestedSection, look: 'sticky top-0 z-10 bg-card py-3',
    tooltip: field && translateHTML('details.policyField', { field }), titleHTML: `<h3 class="flex-1">${translateHTML(label)}</h3>`,
    countHTML: `<span class="badge tabular-nums" data-variant="secondary">${values.length}</span>`, body: bodyHTML(values) });
  const emptyHTML = textHTML => `<p class="not-last:border-b py-3 text-sm text-muted-foreground">${textHTML}</p>`;
  const linksHTML = (key, label, ids, field) => ids.length ? sectionHTML(key, label, ids, ids => linkedModulesHTML(context, ids), { field, open: true })
    : emptyHTML(`${translateHTML(label)}: ${translateHTML('state.none')}`);
  const ownedHTML = paths => `${pathsHTML(paths, ownedRow)}<p class="mt-2 text-xs text-muted-foreground">${translateHTML('ownership.explanation')}</p>`;
  return `${context.headerHTML('mod', esc(e.id), esc(e.resp))}
    ${placeBlock(context, e)}
    ${isOpen ? '' : openBtn(e.id, translateHTML('module.open'))}
    <section class="border-t">${accordionHTML([
      linksHTML('outgoing', 'links.outgoing', context.model.uses(e.id).map(l => l.to), 'allows'),
      linksHTML('incoming', 'links.incoming', context.model.usedBy(e.id).map(l => l.from)),
      e.allPublic ? emptyHTML(translateHTML('publicFiles.all')) :
        e.public.length ? sectionHTML('public', 'publicFiles.heading', e.public, paths => pathsHTML(paths, publicRow(e.id)), { field: 'public' }) : emptyHTML(translateHTML('publicFiles.empty')),
      e.owns.length ? sectionHTML('owned', 'ownership.heading', e.owns, ownedHTML, { field: 'owns' }) : emptyHTML(translateHTML('ownership.empty')),
      e.contracts.length ? sectionHTML('contracts', 'details.contracts', e.contracts, references => references.map(contractReferenceHTML).join(''), { field: 'contracts' }) : '',
    ])}</section>`;
}
function layerCard(context, { sub, id }) {
  const layers = context.model.layersOf(sub), i = layers.findIndex(l => l.id === id), l = layers[i];
  const position = { position: i + 1, total: layers.length };
  const positionHTML = sub === ROOT ? context.translateHTML('layer.rootPosition', position)
    : context.translateHTML('layer.position', position, { subsystem: named('sub', esc(sub)) });
  return `${context.headerHTML('layer', esc(id), positionHTML)}
    ${block(context.translateHTML('layer.contents'), chips(l.members.map(context.chip).join('')))}
    ${block(context.translateHTML('layer.allLayersHeading'), items(layers.map((x, j) => item({ fig: tile('layer', true), title: layerTitle(x.id), variant: j === i ? 'muted' : 'default',
      attrs: j === i ? '' : `data-layer-goto="${esc(x.id)}" data-sub="${esc(sub)}"` }))))}`;
}
function fileCard(context, { path, mod }) {
  const users = context.model.usedBy(mod);
  return `${context.headerHTML('pub', esc(baseName(path)), `<span class="font-mono">${esc(path)}</span>`)}
    ${block(context.translateHTML('type.module'), chips(context.chip(mod)))}
    ${block(context.translateHTML('links.incomingModuleHeading'), users.length ? linkedModulesHTML(context, users.map(l => l.from)) : muted(context.translateHTML('state.none')), { count: users.length })}`;
}
function edgeCard(context, e) {
  const name = (id, cls) => named(context.model.get(id).kind, esc(id), cls), arrow = '<span class="text-muted-foreground">→</span>';
  const title = `${name(e.fromId)} ${arrow} ${name(e.toId)}`;
  const only = e.links.length === 1 && e.links[0].from === e.fromId && e.links[0].to === e.toId ? e.links[0] : null;
  if (only) return context.headerHTML(null, title, context.translateHTML('links.declaredIn', { field: 'allows' }));
  return `${context.headerHTML(null, title)}${block(context.translateHTML('links.groupedHeading', { count: e.links.length }), groupedLinksHTML(context, e, name, arrow))}`;
}

function groupedLinksHTML(context, { links, fromId, toId }, name, arrow) {
  if (links.length <= MAX_OPEN_ROWS) return items(links.map(l => item({
    attrs: `data-goto="${esc(l.from)}" title="${esc(l.from)} → ${esc(l.to)}"`, variant: 'outline',
    title: `${name(l.from, 'truncate min-w-0')}${arrow}${name(l.to, 'truncate min-w-0')}` })));
  const { from, to } = links[0];
  if (links.every(l => l.from === from)) {
    const targets = chips(links.map(l => context.chip(l.to)).join(''));
    return from === fromId ? targets : chips(context.chip(from) + arrow) + targets;
  }
  const byTarget = groupBy(links, l => l.to);
  if (byTarget.length === 1) {
    const sources = chips(links.map(l => context.chip(l.from)).join(''));
    return to === toId ? sources : sources + chips(arrow + context.chip(to));
  }
  return accordionHTML(byTarget.sort(byGroupSize).map(([target, incoming]) => groupHTML('mod', target, context.translateHTML('links.fromModules', { count: incoming.length }),
    chips(incoming.map(l => context.chip(l.from)).join('')))));
}
