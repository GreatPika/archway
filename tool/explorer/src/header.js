import { ROOT } from '#explorer/model.js';
import { esc, icon, translatedHTML, named, tagline, tile, typed } from '#explorer/markup.js';
import { englishTranslator } from '#explorer/translator.js';
import { ownedPathsSummary, viewTitle } from '#explorer/view_text.js';

export function levelSummary(model, id, translator = englishTranslator) {
  const e = id === ROOT ? null : model.get(id);
  const countLabel = (key, count) => translatedHTML(translator, key, { count });
  if (e?.kind === 'mod') return { tagHTML: tagline('mod', translator), title: id, titleHTML: named('mod', esc(id)),
    summaryHTML: `${esc(ownedPathsSummary(e, translator))} · ${countLabel('publicFiles.count', e.public.length)}` };
  const parts = model.childrenOf(id), subs = parts.filter(x => model.get(x).kind === 'sub').length, mods = parts.length - subs;
  const title = viewTitle(id, translator);
  return { tagHTML: e ? tagline('sub', translator) : '', title, titleHTML: e ? named('sub', esc(id)) : esc(title),
    summaryHTML: [e?.layers && typed('layer', countLabel('layer.count', e.layers.length)), subs && typed('sub', countLabel('subsystem.count', subs)),
      mods && typed('mod', countLabel('module.count', mods))].filter(Boolean).join(' · ') || translatedHTML(translator, 'state.empty') };
}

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
