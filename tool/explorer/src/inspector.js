import { ROOT } from '#explorer/model.js';
import { esc, ICON, icon, item, layerNum, translatedHTML, named, ownedItem, tagline, tile, typed } from '#explorer/markup.js';
import { englishTranslator } from '#explorer/translator.js';
import { baseName } from '#explorer/view_text.js';

export function inspectorHTML({ model, view: level, sel }, view, translator = englishTranslator) {
  return `<article class="card" data-size="sm">${cardFor(model, level, sel, view, translator)}</article>`;
}

function cardFor(model, level, sel, view, translator) {
  const translateHTML = (key, values, trustedSlots) => translatedHTML(translator, key, values, trustedSlots);
  const headerHTML = (kind, name, description, monospace) => cardHeaderHTML(translator, kind, name, description, monospace);
  if (!model.source) return headerHTML(null, translateHTML('details.noData'), translateHTML('details.noDataHint'), false);
  const context = { model, translateHTML, headerHTML, chip: id => ichip(model, id), links: (list, end) => chips(list.map(l => ichip(model, l[end])).join('')) };
  const about = (id, isOpen) => id === ROOT ? projectCard(context) : model.get(id).kind === 'sub' ? subsystemCard(context, model.get(id), isOpen) : moduleCard(context, model.get(id), isOpen);
  const edge = sel?.type === 'edge' && view.edges.find(e => e.key === sel.key);
  if (edge) return edgeCard(context, edge);
  if (sel?.type === 'node') return about(sel.id, false);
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
const items = list => `<div class="item-group gap-1!">${list.join('')}</div>`;

function placeBlock(context, e) {
  if (!e.parent) return `<section>${muted(context.translateHTML('project.rootLocation'))}</section>`;
  const layer = context.model.layerOf(e.id);
  const row = (k, label, body) => `<span class="leading-6">${typed(k, label)}</span>${chips(body)}`;
  return `<section><div class="grid grid-cols-[auto_minmax(0,1fr)] gap-x-3 gap-y-1.5">
    ${row('sub', context.translateHTML('type.subsystem'), context.model.ancestors(e.id).map(context.chip).join('<span class="text-muted-foreground self-center">/</span>'))}
    ${layer ? row('layer', context.translateHTML('type.layer'), `<button type="button" class="badge h-6 k-layer" data-layer-goto="${esc(layer.id)}" data-sub="${esc(layer.sub)}" title="${esc(layer.id)}"><i></i><span class="truncate min-w-0">${esc(layer.id)}</span></button>`) : ''}</div></section>`;
}

function projectCard({ model, chip, headerHTML, translateHTML }) {
  return `${headerHTML(null, translateHTML('project.title'), '', false)}
    ${model.roots.length ? block(translateHTML('project.topLevel'), chips(model.roots.map(chip).join(''))) : ''}
    ${foot(translateHTML('project.diagramExplanation'))}`;
}

const LAYER_ROW = 'items-start! px-0! py-1.5!';
const layerTitle = id => `<span class="k-layer text-(color:--k) truncate min-w-0" title="${esc(id)}">${esc(id)}</span>`;
function subsystemCard(context, e, isOpen) {
  const lay = e.layers
    ? block(context.translateHTML('layer.order'), items(e.layers.map((l, i) => item({ cls: LAYER_ROW, fig: layerNum(i + 1), title: layerTitle(l.id),
        extra: `<div class="flex flex-wrap gap-1.5 mt-1.5">${l.members.map(context.chip).join('')}</div>` }))))
    : block(context.translateHTML('subsystem.contents'), e.children.length ? chips(e.children.map(context.chip).join('')) : muted(context.translateHTML('subsystem.empty')));
  return `${context.headerHTML('sub', esc(e.id), esc(e.resp))}
    ${e.parent ? placeBlock(context, e) : ''}
    ${isOpen ? '' : openBtn(e.id, context.translateHTML('subsystem.open'))}
    ${lay}`;
}
function moduleCard(context, e, isOpen) {
  const out = context.model.uses(e.id), inc = context.model.usedBy(e.id);
  const policyFieldTooltip = field => context.translateHTML('details.policyField', { field });
  const contractReferenceHTML = reference => /^https?:\/\//.test(reference) ? `<a class="underline underline-offset-4 break-all block" href="${esc(reference)}" target="_blank" rel="noopener">${esc(reference)}</a>`
    : `<div class="font-mono break-all">${esc(reference)}</div>`;
  return `${context.headerHTML('mod', esc(e.id), esc(e.resp))}
    ${placeBlock(context, e)}
    ${isOpen ? '' : openBtn(e.id, context.translateHTML('module.open'))}
    ${block(context.translateHTML('publicFiles.heading'), `${e.public.length
        ? items(e.public.map(p => item({ fig: tile('pub', true), title: `<span class="truncate min-w-0">${esc(p)}</span>`, variant: 'outline',
            attrs: `data-file-goto="${esc(p)}" data-mod="${esc(e.id)}" title="${esc(p)}"` })))
        : muted(context.translateHTML('publicFiles.empty'))}`, { count: e.public.length, tooltip: policyFieldTooltip('public') })}
    ${block(context.translateHTML('links.incoming'), inc.length ? context.links(inc, 'from') : muted(context.translateHTML('state.none')), { count: inc.length })}
    ${block(context.translateHTML('links.outgoing'), out.length ? context.links(out, 'to') : muted(context.translateHTML('state.none')), { count: out.length, tooltip: policyFieldTooltip('allows') })}
    ${block(context.translateHTML('ownership.heading'), e.owns.length ? items(e.owns.map(ownedItem)) : muted(context.translateHTML('ownership.empty')), { tooltip: policyFieldTooltip('owns') })}
    ${e.contracts.length ? block(context.translateHTML('details.contracts'), e.contracts.map(contractReferenceHTML).join(''), { tooltip: policyFieldTooltip('contracts') }) : ''}`;
}
function layerCard(context, { sub, id }) {
  const s = context.model.get(sub), i = s.layers.findIndex(l => l.id === id), l = s.layers[i];
  const positionHTML = context.translateHTML('layer.position', { position: i + 1, total: s.layers.length }, { subsystem: named('sub', esc(sub)) });
  return `${context.headerHTML('layer', esc(id), positionHTML)}
    ${block(context.translateHTML('layer.contents'), chips(l.members.map(context.chip).join('')))}
    ${block(context.translateHTML('layer.allLayersHeading'), items(s.layers.map((x, j) => item({ fig: layerNum(j + 1), title: layerTitle(x.id), variant: j === i ? 'muted' : 'default',
      attrs: j === i ? '' : `data-layer-goto="${esc(x.id)}" data-sub="${esc(sub)}"` }))))}`;
}
function fileCard(context, { path, mod }) {
  const users = context.model.usedBy(mod);
  return `${context.headerHTML('pub', esc(baseName(path)), `<span class="font-mono">${esc(path)}</span>`)}
    ${block(context.translateHTML('type.module'), chips(context.chip(mod)))}
    ${block(context.translateHTML('links.incomingModuleHeading'), users.length ? context.links(users, 'from') : muted(context.translateHTML('state.none')), { count: users.length })}`;
}
function edgeCard(context, e) {
  const name = (id, cls) => named(context.model.get(id).kind, esc(id), cls), arrow = '<span class="text-muted-foreground">→</span>';
  const title = `${name(e.fromId)} ${arrow} ${name(e.toId)}`;
  const only = e.links.length === 1 && e.links[0].from === e.fromId && e.links[0].to === e.toId ? e.links[0] : null;
  if (only) return context.headerHTML(null, title, context.translateHTML('links.declaredIn', { field: 'allows' }));
  return `${context.headerHTML(null, title)}${block(context.translateHTML('links.groupedHeading', { count: e.links.length }), items(e.links.map(l => item({
    attrs: `data-goto="${esc(l.from)}" title="${esc(l.from)} → ${esc(l.to)}"`, variant: 'outline',
    title: `${name(l.from, 'truncate min-w-0')}${arrow}${name(l.to, 'truncate min-w-0')}` }))))}`;
}
