import { ROOT } from '#explorer/model.js';
import { esc, icon, named, tagline, tile, typed } from '#explorer/markup.js';
import { nMods, nPub, nSubs, ownsText, plural, title } from '#explorer/words.js';

export function levelSummary(model, id) {
  const e = id === ROOT ? null : model.get(id);
  if (e?.kind === 'mod') return { tag: tagline('mod'), name: id, title: named('mod', esc(id)), text: `${ownsText(e)} · ${nPub(e.public.length)}` };
  const parts = model.childrenOf(id), subs = parts.filter(x => model.get(x).kind === 'sub').length, mods = parts.length - subs;
  return { tag: e ? tagline('sub') : '', name: title(id), title: e ? named('sub', esc(id)) : title(id),
    text: [e?.layers && typed('layer', plural(e.layers.length, 'слой', 'слоя', 'слоёв')), subs && typed('sub', nSubs(subs)), mods && typed('mod', nMods(mods))].filter(Boolean).join(' · ') || 'пока пусто' };
}

const SEPARATOR = `<li aria-hidden="true">${icon('chevron-right')}</li>`;

export function pathHTML(model, id) {
  const full = id === ROOT ? [ROOT] : [ROOT, ...model.ancestors(id), id];
  const folded = full.length > 4;
  const crumb = (x, isLast) => {
    const kind = x === ROOT ? null : model.get(x).kind, cls = 'inline-flex items-center gap-1.5 min-w-0';
    const body = `${kind ? tile(kind, true) : ''}${kind ? named(kind, esc(x), 'truncate min-w-0') : `<span class="truncate min-w-0">${title(x)}</span>`}`;
    return `<li class="max-w-50 min-w-0">${isLast ? `<span class="${cls}" aria-current="page" title="${esc(title(x))}">${body}</span>`
      : `<a href="#" class="${cls}" data-crumb="${esc(x)}" title="${esc(title(x))}">${body}</a>`}</li>`;
  };
  const shown = folded ? [ROOT, ...full.slice(-2)] : full;
  const list = shown.map((x, i) => crumb(x, i === shown.length - 1));
  if (folded) list.splice(1, 0, `<li><a href="#" data-crumb="${esc(full.at(-3))}" title="${esc(full.slice(1, -2).join(' / '))}">…</a></li>`);
  return `<ol class="flex-nowrap! min-w-0">${list.join(SEPARATOR)}</ol>`;
}
