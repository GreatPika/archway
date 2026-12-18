import { dictionaryTypeByKind } from '#explorer/view_text.js';

export const esc = s => String(s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));

export function translatedHTML(translator, key, values, trustedSlots) {
  if (!trustedSlots) return esc(translator.text(key, values));
  // Only renderer-owned markup can supply an unescaped slot.
  return translator.templateParts(key, values).map((part, index) => {
    if (index % 2 === 0) return esc(part);
    return Object.hasOwn(trustedSlots, part) ? trustedSlots[part] : esc(values[part]);
  }).join('');
}

export const icon = (name, size = 14) => `<svg width="${size}" height="${size}" aria-hidden="true"><use href="#i-${name}"/></svg>`;
export const ICON = {
  sub: icon('layout-grid'), layer: icon('layers'), mod: icon('box'), file: icon('file'), folder: icon('folder'), pub: icon('log-in'),
  open: icon('chevron-right', 16), warn: icon('triangle-alert', 12), down: icon('arrow-down', 20),
};
export const tile = (k, sm, picture = ICON[k]) => `<span class="k-${k} ${sm ? 'size-5' : 'size-6'} grid place-items-center shrink-0 rounded-sm bg-(--k)/20 text-(color:--k)">${picture}</span>`;
export const named = (k, html, cls = '') => `<span class="k-${k} font-mono text-(color:--k) ${cls}">${html}</span>`;
export const typed = (k, text) => `<span class="k-${k} text-(color:--k)">${text}</span>`;
export const tagline = (kind, translator) => `<span class="k-${kind} flex items-center gap-1.5 text-xs font-medium text-(color:--k)">${tile(kind)}${translatedHTML(translator, `type.${dictionaryTypeByKind[kind]}`)}</span>`;
export const pathTile = path => tile('file', true, path.endsWith('/') ? ICON.folder : ICON.file);
export const item = ({ fig, title, extra = '', attrs = '', cls = '', variant = 'default' }) =>
  `<${attrs ? 'a href="#"' : 'div'} ${attrs} class="item flex-nowrap! ${cls}" data-size="xs" data-variant="${variant}">
    ${fig ? `<figure>${fig}</figure>` : ''}<section class="min-w-0"><h3 class="font-mono max-w-full">${title}</h3>${extra}</section></${attrs ? 'a' : 'div'}>`;
