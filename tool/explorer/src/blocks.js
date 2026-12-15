import { esc, ICON, item, ownedItem, tagline, tile, typed } from '#explorer/markup.js';
import { nBans, nLinks, nPub, ownsText } from '#explorer/words.js';

export const blockHTML = (model, node) => BLOCK[node.kind](model, node);

const BLOCK = {
  block: (model, { id }) => model.get(id).kind === 'sub' ? subsystem(model, id) : module(model, id),
  outside, opened,
};
function enter(id, kind) {
  const action = kind === 'sub' ? 'Открыть подсистему' : 'Открыть модуль';
  return `<button type="button" class="btn card-action relative z-10" data-variant="ghost" data-size="icon-xs" data-open="${esc(id)}" title="${action}" aria-label="${action} ${esc(id)}">${ICON.open}</button>`;
}
const fact = (k, icon, text, title = '') => `<span class="k-${k} flex items-center gap-1.5 text-(color:--k)"${title && ` title="${title}"`}>${icon}${text}</span>`;
const bansHTML = n => n ? fact('bad', ICON.warn, nBans(n), 'Записано в allows, но запрещено слоями') : '';
const SMALL = 'text-xs text-muted-foreground';
const chip = (k, name, title = '') => `<span class="badge k-${k}"${title && ` title="${esc(title)}"`}><i></i><span class="truncate">${esc(name)}</span></span>`;

const card = (k, look, id, key, { resp = '', body = '', foot = '', label = '' }) =>
  `<div class="n ${look} k-${k} el card text-left cursor-pointer" data-size="sm" data-el="${esc(key)}" data-id="${esc(id)}" title="${esc(id)}">
    <header>${tagline(k)}
      <h3 class="font-mono truncate text-(color:--k)"><button type="button" class="select-node"${label && ` aria-label="${label} ${esc(id)}"`}>${esc(id)}</button></h3>
      ${enter(id, k)}${resp && `<p class="col-span-full line-clamp-2 wrap-anywhere">${esc(resp)}</p>`}</header>
    ${body && `<section>${body}</section>`}${foot && `<footer class="flex-wrap gap-x-3 gap-y-1 text-xs">${foot}</footer>`}</div>`;

function subsystem(model, id) {
  const e = model.get(id), kids = e.children, show = kids.slice(0, 6);
  const bans = model.modulesUnder(id).flatMap(m => model.uses(m)).filter(l => !l.ok).length;
  return card('sub', 'n-sub w-68', id, id, { label: 'Подсистема', resp: e.resp, foot: bansHTML(bans),
    body: `<div class="flex flex-wrap items-center gap-1"><div class="w-full ${SMALL}">${kids.length ? 'Внутри' : 'Пока пусто'}</div>${show.map(c => chip(model.get(c).kind, c, c)).join('')}
      ${kids.length > show.length ? `<span class="${SMALL}">ещё ${kids.length - show.length}</span>` : ''}</div>` });
}

function module(model, id) {
  const e = model.get(id), bans = model.uses(id).filter(l => !l.ok).length;
  return card('mod', 'w-56', id, id, { label: 'Модуль', resp: e.resp,
    foot: `${fact('file', e.owns.some(o => o.endsWith('/')) ? ICON.folder : ICON.file, ownsText(e))}${fact('pub', ICON.pub, nPub(e.public.length))}${bansHTML(bans)}` });
}

function outside(model, { key, id }) {
  const k = model.get(id).kind;
  return card(k, 'n-out w-68', id, key, { body: whereHTML(model, id) });
}

function opened(model, { id }) {
  const e = model.get(id);
  const entry = p => item({ tag: 'button', cls: 'file el text-left cursor-pointer', variant: 'outline', fig: tile('pub', true), title: `<span class="truncate min-w-0">${esc(p)}</span>`,
    attrs: `data-el="file:${esc(p)}" data-file="${esc(p)}" data-mod="${esc(id)}" title="${esc(p)}"` });
  const list = (k, icon, label, rows, none, note = '') => `<section><div class="text-xs">${fact(k, icon, label)}</div>
      <div class="grid grid-cols-1 gap-1.5 mt-2 ml-2 pl-3.5 border-l">${rows.join('') || `<div class="${SMALL}">${none}</div>`}${note && `<div class="${SMALL}">${note}</div>`}</div></section>`;
  return `<div class="n n-big k-mod el card w-110" data-el="${esc(id)}" data-id="${esc(id)}">
    <header>${tagline('mod')}<h3 class="font-mono truncate text-(color:--k)" title="${esc(id)}">${esc(id)}</h3><p class="line-clamp-2 wrap-anywhere" title="${esc(e.resp)}">${esc(e.resp)}</p></header>
    ${model.ancestors(id).length ? `<section>${whereHTML(model, id)}</section>` : ''}
    ${list('pub', ICON.pub, 'Входы — их могут использовать другие модули', e.public.map(entry), 'нет: другие модули не могут его использовать')}
    ${list('file', ICON.folder, 'Папки и файлы модуля', e.owns.map(ownedItem), 'ничего', 'какие файлы лежат в папках, Archway пока не показывает')}</div>`;
}

function whereHTML(model, id) {
  const chain = model.ancestors(id), layer = model.layerOf(id);
  if (!chain.length) return '';
  const place = 'v flex items-center gap-1 min-w-0 overflow-hidden whitespace-nowrap';
  return `<div class="where grid grid-cols-[auto_minmax(0,1fr)] items-center gap-x-2 gap-y-1 ${SMALL}">${typed('sub', 'подсистема')}<span class="${place}" title="${esc(chain.join(' / '))}">${chain.map(a => chip('sub', a)).join('<span>/</span>')}</span>
    ${layer ? `${typed('layer', 'слой')}<span class="${place}" title="${esc(layer.id)}">${chip('layer', layer.id)}</span>` : ''}</div>`;
}

export function edgeLabel(view, e) {
  if (view.mode === 'module' || e.links.length < 2) return '';
  if (e.conflicts && e.tone !== 'warn') return `${nLinks(e.links.length)} · ${ICON.warn}${nBans(e.conflicts)}`;
  return nLinks(e.links.length);
}

export function emptyHTML(model) {
  const box = (icon, title, text) => `<div class="empty"><header><figure>${icon}</figure><h3>${title}</h3>${text ? `<p>${text}</p>` : ''}</header></div>`;
  if (model.error) return box(ICON.warn, 'Данные не загрузились', esc(model.error));
  if (!model.source) return box(ICON.file, 'Загрузка…');
  if (!model.roots.length) return box(ICON.sub, 'В политике нет ни модулей, ни подсистем');
  return box(ICON.sub, 'Подсистема пока пустая', 'В ней нет ни модулей, ни вложенных подсистем.');
}
