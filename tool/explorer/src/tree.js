import { ROOT } from '#explorer/model.js';
import { esc, layerNum, named, pathTile, tile, typed } from '#explorer/markup.js';
import { baseName } from '#explorer/words.js';

export function treeHTML(state, query) {
  const { model } = state;
  const html = branches({ ...state, find: finder(query) }, model.roots);
  return html || `<li class="px-2 py-1 text-sm text-muted-foreground">${!model.source ? 'Файл не открыт' : query ? 'Ничего не найдено' : 'Пусто'}</li>`;
}

function finder(query) {
  if (!query) return { active: false, hit: () => true, mark: esc };
  const q = query.toLowerCase();
  return { active: true, hit: text => text.toLowerCase().includes(q), mark: text => {
    const i = text.toLowerCase().indexOf(q);
    return i < 0 ? esc(text) : `${esc(text.slice(0, i))}<mark class="rounded-xs bg-foreground/30 text-inherit">${esc(text.slice(i, i + q.length))}</mark>${esc(text.slice(i + q.length))}`;
  } };
}

const branches = (c, ids) => ids.map(id => c.model.get(id).kind === 'mod' ? moduleBranch(c, id) : subsystemBranch(c, id)).join('');

const branch = (c, id, open, hit, inner) => {
  const current = c.sel ? c.sel.type === 'node' && c.sel.id === id : c.view === id;
  const attrs = `data-tree="${esc(id)}" title="${esc(id)}"${hit && c.find.active ? ' data-hit' : ''}${current ? ' aria-current="page"' : ''}`;
  const k = c.model.get(id).kind, name = `${tile(k, true)}${named(k, c.find.mark(id), 'truncate min-w-0')}`;
  return inner ? `<li><details ${open ? 'open' : ''}><summary ${attrs}>${name}</summary><ul>${inner}</ul></details></li>`
    : `<li><a href="#" ${attrs}>${name}</a></li>`;
};

const layerGroups = (c, sub, layers) => layers.map((layer, i) => {
  const self = c.find.hit(layer.id), inner = branches(c, layer.members);
  if (!inner && !self) return '';
  const current = c.sel?.type === 'layer' && c.sel.sub === sub && c.sel.id === layer.id;
  return `<li class="tree-layer"><a href="#" class="text-xs gap-1.5! text-muted-foreground" data-layer-goto="${esc(layer.id)}" data-sub="${esc(sub)}" title="Слой ${esc(layer.id)}"${self && c.find.active ? ' data-hit' : ''}${current ? ' aria-current="page"' : ''}>
    ${layerNum(i + 1)}<span class="shrink-0">${typed('layer', 'слой')}</span>${named('layer', c.find.mark(layer.id), 'truncate min-w-0')}</a>${inner ? `<ul>${inner}</ul>` : ''}</li>`;
}).join('');

function subsystemBranch(c, id) {
  const { model, view, sel, find } = c, e = model.get(id);
  const self = find.hit(id) || find.hit(e.resp), inner = e.layers ? layerGroups(c, id, e.layers) : branches(c, e.children);
  if (!inner && !self) return '';
  const onPath = view === id || (view !== ROOT && model.ancestors(view).includes(id)) || (sel?.type === 'node' && model.ancestors(sel.id).includes(id));
  return branch(c, id, find.active || onPath, self, inner);
}

function moduleBranch(c, id) {
  const { model, view, sel, find } = c, e = model.get(id);
  const self = find.hit(id) || find.hit(e.resp), shown = p => self || find.hit(p);
  const folders = e.owns.filter(o => o.endsWith('/')).sort((a, b) => b.length - a.length);
  const home = p => folders.find(f => p.startsWith(f)) ?? null;
  const fileSelected = p => sel?.type === 'file' && sel.mod === id && (p == null || sel.path === p);
  const row = (attrs, icon, p, name, inner = '') => `<li><a href="#" ${attrs} class="text-xs" title="${esc(p)}"${find.active && find.hit(p) ? ' data-hit' : ''}>${icon}<span class="font-mono truncate min-w-0">${find.mark(name)}</span></a>${inner && `<ul>${inner}</ul>`}</li>`;

  const entries = folder => e.public.filter(p => home(p) === folder && shown(p)).map(p =>
    row(`data-tree-file="${esc(p)}" data-mod="${esc(id)}"${fileSelected(p) ? ' aria-current="page"' : ''}`, tile('pub', true), p, folder ? p.slice(folder.length) : baseName(p))).join('');
  const owned = e.owns.filter(o => !e.public.includes(o)).map(o => {
    const inside = o.endsWith('/') ? entries(o) : '';
    return inside || shown(o) ? row(`data-tree-open="${esc(id)}"`, pathTile(o), o, baseName(o), inside) : '';
  }).join('');
  const inner = owned + entries(null);
  if (!self && !inner) return '';
  const chosen = sel?.type === 'node' && sel.id === id;
  return branch(c, id, !self || view === id || chosen || fileSelected(), self, inner);
}
