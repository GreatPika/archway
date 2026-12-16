import { esc, ICON, item, translatedHTML, ownedItem, tagline, tile, typed } from '#explorer/markup.js';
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
  return `<button type="button" class="btn card-action relative z-10" data-variant="ghost" data-size="icon-xs" data-open="${esc(id)}" title="${tooltip}" aria-label="${ariaLabel}">${ICON.open}</button>`;
}
const fact = (k, icon, text, title = '') => `<span class="k-${k} flex items-center gap-1.5 text-(color:--k)"${title && ` title="${title}"`}>${icon}${text}</span>`;
const SMALL = 'text-xs text-muted-foreground';
const chip = (k, name, title = '') => `<span class="badge k-${k}"${title && ` title="${esc(title)}"`}><i></i><span class="truncate">${esc(name)}</span></span>`;

const card = (k, look, id, key, translator, { resp = '', body = '', foot = '', selectionAriaLabel = '' }) =>
  `<div class="n ${look} k-${k} el card text-left cursor-pointer" data-size="sm" data-el="${esc(key)}" data-id="${esc(id)}" title="${esc(id)}">
    <header>${tagline(k, translator)}
      <h3 class="font-mono truncate text-(color:--k)"><button type="button" class="select-node"${selectionAriaLabel && ` aria-label="${selectionAriaLabel}"`}>${esc(id)}</button></h3>
      ${openButtonHTML(id, k, translator)}${resp && `<p class="col-span-full line-clamp-2 wrap-anywhere">${esc(resp)}</p>`}</header>
    ${body && `<section>${body}</section>`}${foot && `<footer class="flex-wrap gap-x-3 gap-y-1 text-xs">${foot}</footer>`}</div>`;

function subsystem(model, id, translator) {
  const e = model.get(id), kids = e.children, show = kids.slice(0, 6);
  return card('sub', 'n-sub w-68', id, id, translator, { selectionAriaLabel: translatedHTML(translator, 'subsystem.selectAriaLabel', { id }), resp: e.resp,
    body: `<div class="flex flex-wrap items-center gap-1"><div class="w-full ${SMALL}">${translatedHTML(translator, kids.length ? 'subsystem.contains' : 'state.empty')}</div>${show.map(c => chip(model.get(c).kind, c, c)).join('')}
      ${kids.length > show.length ? `<span class="${SMALL}">${translatedHTML(translator, 'subsystem.moreChildren', { count: kids.length - show.length })}</span>` : ''}</div>` });
}

function module(model, id, translator) {
  const e = model.get(id);
  return card('mod', 'w-56', id, id, translator, { selectionAriaLabel: translatedHTML(translator, 'module.selectAriaLabel', { id }), resp: e.resp,
    foot: `${fact('file', e.owns.some(o => o.endsWith('/')) ? ICON.folder : ICON.file, esc(ownedPathsSummary(e, translator)))}${fact('pub', ICON.pub, translatedHTML(translator, 'publicFiles.count', { count: e.public.length }))}` });
}

function outside(model, { key, id }, translator) {
  const k = model.get(id).kind;
  return card(k, 'n-out w-68', id, key, translator, { body: locationHTML(model, id, translator) });
}

function opened(model, { id }, translator) {
  const e = model.get(id);
  const translateHTML = key => translatedHTML(translator, key);
  const entry = p => item({ tag: 'button', cls: 'file el text-left cursor-pointer', variant: 'outline', fig: tile('pub', true), title: `<span class="truncate min-w-0">${esc(p)}</span>`,
    attrs: `data-el="file:${esc(p)}" data-file="${esc(p)}" data-mod="${esc(id)}" title="${esc(p)}"` });
  const list = (k, icon, label, rows, none, note = '') => `<section><div class="text-xs">${fact(k, icon, label)}</div>
      <div class="grid grid-cols-1 gap-1.5 mt-2 ml-2 pl-3.5 border-l">${rows.join('') || `<div class="${SMALL}">${none}</div>`}${note && `<div class="${SMALL}">${note}</div>`}</div></section>`;
  return `<div class="n n-big k-mod el card w-110" data-el="${esc(id)}" data-id="${esc(id)}">
    <header>${tagline('mod', translator)}<h3 class="font-mono truncate text-(color:--k)" title="${esc(id)}">${esc(id)}</h3><p class="line-clamp-2 wrap-anywhere" title="${esc(e.resp)}">${esc(e.resp)}</p></header>
    ${model.ancestors(id).length ? `<section>${locationHTML(model, id, translator)}</section>` : ''}
    ${list('pub', ICON.pub, translateHTML('publicFiles.heading'), e.public.map(entry), translateHTML('publicFiles.empty'))}
    ${list('file', ICON.folder, translateHTML('ownership.heading'), e.owns.map(ownedItem), translateHTML('ownership.empty'), translateHTML('ownership.explanation'))}</div>`;
}

function locationHTML(model, id, translator) {
  const chain = model.ancestors(id), layer = model.layerOf(id);
  if (!chain.length) return '';
  const place = 'v flex items-center gap-1 min-w-0 overflow-hidden whitespace-nowrap';
  return `<div class="where grid grid-cols-[auto_minmax(0,1fr)] items-center gap-x-2 gap-y-1 ${SMALL}">${typed('sub', translatedHTML(translator, 'location.subsystem'))}<span class="${place}" title="${esc(chain.join(' / '))}">${chain.map(a => chip('sub', a)).join('<span>/</span>')}</span>
    ${layer ? `${typed('layer', translatedHTML(translator, 'location.layer'))}<span class="${place}" title="${esc(layer.id)}">${chip('layer', layer.id)}</span>` : ''}</div>`;
}

export function edgeLabel(view, edge, translator = englishTranslator) {
  if (view.mode === 'module' || edge.links.length < 2) return '';
  return translator.text('links.count', { count: edge.links.length });
}

export function emptyHTML(model, translator = englishTranslator) {
  const box = (icon, title, text) => `<div class="empty"><header><figure>${icon}</figure><h3>${title}</h3>${text ? `<p>${text}</p>` : ''}</header></div>`;
  if (model.error) return box(ICON.warn, translatedHTML(translator, 'diagram.loadError'), esc(model.error));
  if (!model.source) return box(ICON.file, translatedHTML(translator, 'diagram.loading'));
  if (!model.roots.length) return box(ICON.sub, translatedHTML(translator, 'diagram.emptyPolicy'));
  return box(ICON.sub, translatedHTML(translator, 'diagram.emptySubsystem'), translatedHTML(translator, 'diagram.emptySubsystemHint'));
}
