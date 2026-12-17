import { ROOT } from '#explorer/model.js';
import { esc, icon, named, tile } from '#explorer/markup.js';
import { englishTranslator } from '#explorer/translator.js';
import { viewTitle } from '#explorer/view_text.js';

const SEPARATOR = `<li aria-hidden="true">${icon('chevron-right')}</li>`;

export function breadcrumbHTML(model, id, translator = englishTranslator) {
  const full = id === ROOT ? [ROOT] : [ROOT, ...model.ancestors(id), id];
  const folded = full.length > 4;
  const crumb = (x, isLast) => {
    const kind = x === ROOT ? null : model.get(x).kind, cls = 'inline-flex items-center gap-1.5 min-w-0';
    const label = esc(viewTitle(x, translator));
    const body = kind ? tile(kind, true) + named(kind, label, 'truncate min-w-0') : `<span class="truncate min-w-0">${label}</span>`;
    return `<li class="max-w-50 min-w-0">${isLast ? `<span class="${cls}" aria-current="page" title="${label}">${body}</span>`
      : `<a href="#" class="${cls}" data-crumb="${esc(x)}" title="${label}">${body}</a>`}</li>`;
  };
  const shown = folded ? [ROOT, ...full.slice(-2)] : full;
  const list = shown.map((x, i) => crumb(x, i === shown.length - 1));
  if (folded) list.splice(1, 0, `<li><a href="#" data-crumb="${esc(full.at(-3))}" title="${esc(full.slice(1, -2).join(' / '))}">…</a></li>`);
  return `<ol class="flex-nowrap! min-w-0">${list.join(SEPARATOR)}</ol>`;
}
