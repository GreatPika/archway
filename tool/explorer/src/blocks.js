import { esc, ICON, translatedHTML, tagline, typed } from '#explorer/markup.js';
import { englishTranslator } from '#explorer/translator.js';
import { ownedPathsSummary, dictionaryTypeByKind } from '#explorer/view_text.js';

export const blockHTML = (model, node, translator = englishTranslator) => BLOCK[node.kind](model, node, translator);

const BLOCK = {
  block: (model, { id }, translator) => model.get(id).kind === 'sub' ? subsystem(model, id, translator) : module(model, id, translator),
  outside, opened,
};
function openButtonHTML(id, kind, translator) {
  const typeName = dictionaryTypeByKind[kind];
  const tooltip = translatedHTML(translator, `${typeName}.open`);
  const ariaLabel = translatedHTML(translator, `${typeName}.openAriaLabel`, { id });
  return `<button type="button" class="btn card-action row-end-2 relative z-10" data-variant="outline" data-size="icon-sm" data-open="${esc(id)}" title="${tooltip}" aria-label="${ariaLabel}">${ICON.open}</button>`;
}
const fact = (k, icon, text, title = '') => `<span class="k-${k} flex items-center gap-1.5 text-(color:--k)"${title && ` title="${title}"`}>${icon}${text}</span>`;
const SMALL = 'text-xs text-muted-foreground';
const chip = (k, name, title = '') => `<span class="badge k-${k}"${title && ` title="${esc(title)}"`}><i></i><span class="wrap-anywhere whitespace-normal">${esc(name)}</span></span>`;

const card = (k, look, id, key, translator, { resp = '', body = '', foot = '', selectionAriaLabel = '' }) =>
  `<div class="n ${look} k-${k} el card text-left cursor-pointer" data-size="sm" data-el="${esc(key)}" data-id="${esc(id)}" title="${esc(id)}">
    <header class="items-center">${tagline(k, translator)}
      <h3 class="col-span-full font-mono wrap-anywhere text-(color:--k)"><button type="button" class="select-node"${selectionAriaLabel && ` aria-label="${selectionAriaLabel}"`}>${esc(id)}</button></h3>
      ${openButtonHTML(id, k, translator)}${resp && `<p class="col-span-full wrap-anywhere">${esc(resp)}</p>`}</header>
    ${body && `<section>${body}</section>`}${foot && `<footer class="flex-wrap gap-x-3 gap-y-1 text-xs">${foot}</footer>`}</div>`;

const MAX_MEMBER_CHIPS = 6;
function membersHTML(model, ids, headingHTML, translator) {
  const hidden = ids.length - MAX_MEMBER_CHIPS;
  return `<div class="flex flex-wrap items-center gap-1"><div class="w-full ${SMALL}">${headingHTML}</div>${ids.slice(0, MAX_MEMBER_CHIPS).map(id => chip(model.get(id).kind, id, id)).join('')}
      ${hidden > 0 ? `<span class="${SMALL}">${translatedHTML(translator, 'subsystem.moreChildren', { count: hidden })}</span>` : ''}</div>`;
}

function subsystem(model, id, translator) {
  const e = model.get(id);
  return card('sub', 'n-sub w-68', id, id, translator, { selectionAriaLabel: translatedHTML(translator, 'subsystem.selectAriaLabel', { id }), resp: e.resp,
    body: membersHTML(model, e.children, translatedHTML(translator, e.children.length ? 'subsystem.contains' : 'state.empty'), translator) });
}

function publicSummary(e, translator) {
  return e.allPublic ? translatedHTML(translator, 'publicFiles.all')
    : translatedHTML(translator, 'publicFiles.count', { count: e.public.length });
}

function module(model, id, translator) {
  const e = model.get(id);
  return card('mod', 'w-68', id, id, translator, { selectionAriaLabel: translatedHTML(translator, 'module.selectAriaLabel', { id }), resp: e.resp,
    foot: `${fact('file', e.owns.some(o => o.endsWith('/')) ? ICON.folder : ICON.file, esc(ownedPathsSummary(e, translator)))}${fact('pub', ICON.pub, publicSummary(e, translator))}` });
}

function outside(model, { key, id, members }, translator) {
  const body = members ? membersHTML(model, members, typed('mod', translatedHTML(translator, 'module.count', { count: members.length })), translator)
    : locationHTML(model, id, translator);
  return card(model.get(id).kind, 'n-out w-68', id, key, translator, { body });
}

function opened(model, { id }, translator) {
  const e = model.get(id);
  const counter = (section, k, icon, text) => `<button type="button" class="btn justify-start relative z-10" data-variant="outline" data-size="sm" data-show-section="${section}">${fact(k, icon, text)}</button>`;
  return `<div class="n n-big k-mod el card w-80" data-el="${esc(id)}" data-id="${esc(id)}">
    <header>${tagline('mod', translator)}<h3 class="col-span-full font-mono wrap-anywhere text-(color:--k)" title="${esc(id)}"><button type="button" class="select-node">${esc(id)}</button></h3><p class="wrap-anywhere" title="${esc(e.resp)}">${esc(e.resp)}</p></header>
    ${model.ancestors(id).length ? `<section>${locationHTML(model, id, translator)}</section>` : ''}
    <section class="grid gap-1.5">
      ${counter('public', 'pub', ICON.pub, publicSummary(e, translator))}
      ${counter('owned', 'file', ICON.folder, esc(ownedPathsSummary(e, translator)))}</section></div>`;
}

function locationHTML(model, id, translator) {
  const chain = model.ancestors(id), layer = model.layerOf(id);
  if (!chain.length && !layer) return '';
  const place = 'v flex items-center gap-1 min-w-0 overflow-hidden whitespace-nowrap';
  return `<div class="where grid grid-cols-[auto_minmax(0,1fr)] items-center gap-x-2 gap-y-1 ${SMALL}">${chain.length ? `${typed('sub', translatedHTML(translator, 'location.subsystem'))}<span class="${place}" title="${esc(chain.join(' / '))}">${chain.map(a => chip('sub', a)).join('<span>/</span>')}</span>` : ''}
    ${layer ? `${typed('layer', translatedHTML(translator, 'location.layer'))}<span class="${place}" title="${esc(layer.id)}">${chip('layer', layer.id)}</span>` : ''}</div>`;
}

export function edgeLabel(edge, translator = englishTranslator) {
  if (edge.links.length < 2) return '';
  return translator.text('links.count', { count: edge.links.length });
}

export function emptyHTML(model, translator = englishTranslator) {
  const box = (icon, title, text) => `<div class="empty"><header><figure>${icon}</figure><h3>${title}</h3>${text ? `<p>${text}</p>` : ''}</header></div>`;
  if (model.error) return box(ICON.warn, translatedHTML(translator, 'diagram.loadError'), translatedHTML(translator, 'diagram.loadErrorHint'));
  if (!model.source) return box(ICON.file, translatedHTML(translator, 'diagram.loading'));
  if (!model.roots.length) return box(ICON.sub, translatedHTML(translator, 'diagram.emptyPolicy'));
  return box(ICON.sub, translatedHTML(translator, 'diagram.emptySubsystem'), translatedHTML(translator, 'diagram.emptySubsystemHint'));
}
