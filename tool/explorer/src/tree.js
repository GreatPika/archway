import { ROOT } from '#explorer/model.js';
import { esc, translatedHTML, named, tile } from '#explorer/markup.js';
import { englishTranslator } from '#explorer/translator.js';

const branchKey = ({ tree, sub, layerGoto }) => JSON.stringify([tree, sub, layerGoto]);

export function treeHTML(state, query, translator = englishTranslator, openRows = []) {
  const { model, view, sel } = state, selected = sel?.type === 'node' ? sel.id : null;
  const expanded = new Set(openRows.map(branchKey));
  const way = new Set([view, ...model.ancestors(view), ...model.ancestors(selected)]);
  const html = contents({ ...state, find: finder(model, query), translator, selected, way, expanded }, ROOT);
  if (html) return html;
  const message = model.error ? 'tree.noFile' : !model.source ? 'diagram.loading' : query ? 'search.noResults' : 'state.empty';
  return `<li class="px-2 py-1 text-sm text-muted-foreground">${translatedHTML(translator, message)}</li>`;
}

function finder(model, query) {
  if (!query) return { active: false, hit: () => true, owner: () => false, mark: esc };
  const q = query.toLowerCase();
  return { active: true, hit: text => text.toLowerCase().includes(q), owner: id => model.owns(id, query), mark: text => {
    const i = text.toLowerCase().indexOf(q);
    return i < 0 ? esc(text) : `${esc(text.slice(0, i))}<mark class="rounded-xs bg-foreground/30 text-inherit">${esc(text.slice(i, i + q.length))}</mark>${esc(text.slice(i + q.length))}`;
  } };
}

const branches = (context, ids) => ids.map(id => context.model.get(id).kind === 'mod' ? moduleBranch(context, id) : subsystemBranch(context, id)).join('');

const rowHTML = ({ find }, { kind, id, attrs, hit, current, open, inner }) => {
  const state = `${attrs}${hit && find.active ? ' data-hit' : ''}${current ? ' aria-current="page"' : ''}`;
  const label = `${tile(kind, true)}${named(kind, find.mark(id), 'truncate min-w-0')}`;
  return inner ? `<li><details ${find.active || open ? 'open' : ''}><summary ${state}>${label}</summary><ul>${inner}</ul></details></li>`
    : `<li><a href="#" ${state}>${label}</a></li>`;
};

function entryRow(context, kind, id, hit, inner = '') {
  if (!hit && !inner) return '';
  const { view, sel, selected, way } = context, isCardOfView = !sel || ['section', 'file'].includes(sel.type);
  return rowHTML(context, { kind, id, hit, inner, attrs: `data-tree="${esc(id)}" title="${esc(id)}"`,
    current: id === (isCardOfView ? view : selected), open: way.has(id) || context.expanded.has(branchKey({ tree: id })) });
}

function layerRow(context, sub, { id, members }) {
  const { sel, selected, way, find, translator } = context, hit = find.hit(id), inner = branches(context, members);
  if (!hit && !inner) return '';
  const current = sel?.type === 'layer' && sel.sub === sub && sel.id === id;
  const open = current || context.expanded.has(branchKey({ sub, layerGoto: id })) || members.some(member => member === selected || way.has(member));
  return rowHTML(context, { kind: 'layer', id, hit, inner, current, open,
    attrs: `data-layer-goto="${esc(id)}" data-sub="${esc(sub)}" title="${translatedHTML(translator, 'tree.layerTooltip', { id })}"` });
}

function contents(context, id) {
  const layers = context.model.layersOf(id);
  return layers ? layers.map(layer => layerRow(context, id, layer)).join('') : branches(context, context.model.childrenOf(id));
}

function subsystemBranch(context, id) {
  const { model, find } = context, e = model.get(id);
  return entryRow(context, 'sub', id, find.hit(id) || find.hit(e.resp),
    contents(context, id));
}

function moduleBranch(context, id) {
  const { model, find } = context, e = model.get(id);
  return entryRow(context, 'mod', id, [id, e.resp, ...e.owns, ...e.public].some(find.hit) || find.owner(id));
}
