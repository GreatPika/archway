import { ROOT } from '#explorer/model.js';
import { esc, ICON, icon, item, layerNum, named, ownedItem, tagline, tile, typed } from '#explorer/markup.js';
import { BANNED, baseName, nLinks } from '#explorer/words.js';

export function inspectorHTML({ model, view: level, sel }, view) {
  return `<article class="card" data-size="sm">${cardFor(model, level, sel, view)}</article>`;
}

function cardFor(model, level, sel, view) {
  if (!model.source) return head(null, 'Нет данных', 'Здесь появится описание выбранного блока.', false);
  const c = { model, chip: id => ichip(model, id), links: (list, end) => chips(list.map(l => ichip(model, l[end], !l.ok)).join('')) };
  const about = (id, isOpen) => id === ROOT ? projectCard(c) : model.get(id).kind === 'sub' ? subsystemCard(c, model.get(id), isOpen) : moduleCard(c, model.get(id), isOpen);
  const edge = sel?.type === 'edge' && view.edges.find(e => e.key === sel.key);
  if (edge) return edgeCard(c, edge);
  if (sel?.type === 'node') return about(sel.id, false);
  if (sel?.type === 'layer') return layerCard(c, sel);
  if (sel?.type === 'file') return fileCard(c, sel);
  return about(level, true);
}

const ichip = (model, id, bad) => `<button type="button" class="badge h-6 k-${model.get(id).kind}${bad ? ' bad' : ''}" data-goto="${esc(id)}" title="${esc(id)}${bad ? ' — ' + BANNED : ''}"><i></i><span class="truncate min-w-0">${esc(id)}${bad ? ' — ' + BANNED : ''}</span></button>`;
const closeBtn = `<button type="button" class="btn card-action focus-only" data-variant="ghost" data-size="icon-sm" aria-label="Закрыть карточку" data-close>
  ${icon('x', 16)}</button>`;
const head = (k, name, desc, mono = true) => `<header${k ? ` class="k-${k}"` : ''}>
    ${k ? `<div class="col-start-1">${tagline(k)}</div>` : ''}
    <h2 class="col-start-1 text-lg! font-semibold! wrap-anywhere ${mono ? 'font-mono' : ''} ${k ? 'text-(color:--k)' : ''}">${name}</h2>
    ${desc ? `<p class="col-start-1 wrap-anywhere">${desc}</p>` : ''}${closeBtn}</header>`;
const block = (label, body, { count, key } = {}) => `<section class="border-t pt-4"><h3 class="mb-2.5 flex items-center gap-2 text-sm font-medium"${key
    ? ` title="В политике: ${key}"` : ''}>${label}${count == null ? '' : `<span class="badge tabular-nums" data-variant="secondary">${count}</span>`}</h3>${body}</section>`;
const foot = t => `<footer><p class="text-sm text-muted-foreground">${t}</p></footer>`;
const chips = ids => `<div class="flex flex-wrap gap-1.5">${ids}</div>`;
const muted = t => `<span class="text-muted-foreground">${t}</span>`;
const openBtn = (id, t) => `<section><button type="button" class="btn w-full" data-variant="outline" data-open="${esc(id)}">${t} ${ICON.open}</button></section>`;
const items = list => `<div class="item-group gap-1!">${list.join('')}</div>`;

function placeBlock(c, e) {
  if (!e.parent) return `<section>${muted('Лежит прямо в проекте, не внутри подсистемы.')}</section>`;
  const layer = c.model.layerOf(e.id);
  const row = (k, label, body) => `<span class="leading-6">${typed(k, label)}</span>${chips(body)}`;
  return `<section><div class="grid grid-cols-[auto_minmax(0,1fr)] gap-x-3 gap-y-1.5">
    ${row('sub', 'Подсистема', c.model.ancestors(e.id).map(c.chip).join('<span class="text-muted-foreground self-center">/</span>'))}
    ${layer ? row('layer', 'Слой', `<button type="button" class="badge h-6 k-layer" data-layer-goto="${esc(layer.id)}" data-sub="${esc(layer.sub)}" title="${esc(layer.id)}"><i></i><span class="truncate min-w-0">${esc(layer.id)}</span></button>`) : ''}</div></section>`;
}

function projectCard({ model, chip }) {
  return `${head(null, 'Весь проект', '', false)}
    ${model.roots.length ? block('Верхний уровень', chips(model.roots.map(chip).join(''))) : ''}
    ${foot('Схема показывает объявленные связи, без анализа импортов. Число на стрелке — сколько связей между модулями она объединяет.')}`;
}

const LAYER_ROW = 'items-start! px-0! py-1.5!';
const layerTitle = id => `<span class="k-layer text-(color:--k) truncate min-w-0" title="${esc(id)}">${esc(id)}</span>`;
function subsystemCard(c, e, isOpen) {
  const lay = e.layers
    ? block('Слои сверху вниз', items(e.layers.map((l, i) => item({ cls: LAYER_ROW, fig: layerNum(i + 1), title: layerTitle(l.id),
        extra: `<div class="flex flex-wrap gap-1.5 mt-1.5">${l.members.map(c.chip).join('')}</div>` }))))
    : block('Что внутри', e.children.length ? chips(e.children.map(c.chip).join('')) : muted('Пока ничего: подсистема пустая.'));
  return `${head('sub', esc(e.id), esc(e.resp))}
    ${e.parent ? placeBlock(c, e) : ''}
    ${isOpen ? '' : openBtn(e.id, 'Открыть подсистему')}
    ${lay}`;
}
function moduleCard(c, e, isOpen) {
  const out = c.model.uses(e.id), inc = c.model.usedBy(e.id);
  const contract = c => /^https?:\/\//.test(c) ? `<a class="underline underline-offset-4 break-all block" href="${esc(c)}" target="_blank" rel="noopener">${esc(c)}</a>`
    : `<div class="font-mono break-all">${esc(c)}</div>`;
  return `${head('mod', esc(e.id), esc(e.resp))}
    ${placeBlock(c, e)}
    ${isOpen ? '' : openBtn(e.id, 'Открыть модуль')}
    ${block('Входы', `${e.public.length
        ? items(e.public.map(p => item({ fig: tile('pub', true), title: `<span class="truncate min-w-0">${esc(p)}</span>`, variant: 'outline',
            attrs: `data-file-goto="${esc(p)}" data-mod="${esc(e.id)}" title="${esc(p)}"` })))
        : muted('Нет: другие модули не могут его использовать.')}`, { count: e.public.length, key: 'public' })}
    ${block('Входящие связи', inc.length ? c.links(inc, 'from') : muted('Нет'), { count: inc.length })}
    ${block('Исходящие связи', out.length ? c.links(out, 'to') : muted('Нет'), { count: out.length, key: 'allows' })}
    ${block('Папки и файлы модуля', e.owns.length ? items(e.owns.map(ownedItem)) : muted('Ничего'), { key: 'owns' })}
    ${e.contracts.length ? block('Документы-контракты', e.contracts.map(contract).join(''), { key: 'contracts' }) : ''}`;
}
function layerCard(c, { sub, id }) {
  const s = c.model.get(sub), i = s.layers.findIndex(l => l.id === id), l = s.layers[i];
  return `${head('layer', esc(id), `Слой ${i + 1} из ${s.layers.length} в подсистеме ${named('sub', esc(sub))}`)}
    ${block('Что в этом слое', chips(l.members.map(c.chip).join('')))}
    ${block('Все слои сверху вниз', items(s.layers.map((x, j) => item({ fig: layerNum(j + 1), title: layerTitle(x.id), variant: j === i ? 'muted' : 'default',
      attrs: j === i ? '' : `data-layer-goto="${esc(x.id)}" data-sub="${esc(sub)}"` }))))}`;
}
function fileCard(c, { path, mod }) {
  const users = c.model.usedBy(mod);
  return `${head('pub', esc(baseName(path)), `<span class="font-mono">${esc(path)}</span>`)}
    ${block('Модуль', chips(c.chip(mod)))}
    ${block('Входящие связи модуля', users.length ? c.links(users, 'from') : muted('Нет'), { count: users.length })}`;
}
function edgeCard(c, e) {
  const name = (id, cls) => named(c.model.get(id).kind, esc(id), cls), arrow = '<span class="text-muted-foreground">→</span>';
  const title = `${name(e.fromId)} ${arrow} ${name(e.toId)}`;
  const red = t => `<span class="text-destructive">${t}</span>`;
  const only = e.links.length === 1 && e.links[0].from === e.fromId && e.links[0].to === e.toId ? e.links[0] : null;
  if (only) return only.ok ? head(null, title, 'Разрешено') : `${head(null, title)}<section><div class="alert" data-variant="destructive">${ICON.warn}<h3>Запрещено</h3><section>Нижний слой не может использовать верхний.</section></div></section>${layersOf(c, only)}`;
  return `${head(null, title)}${block(`${nLinks(e.links.length)} между модулями`, items(e.links.map(l => item({
    attrs: `data-goto="${esc(l.from)}" title="${esc(l.from)} → ${esc(l.to)}"`, variant: 'outline',
    title: `${name(l.from, 'truncate min-w-0')}${arrow}${name(l.to, 'truncate min-w-0')}`,
    extra: l.ok ? '' : `<p>${red(BANNED)}</p>` }))))}`;
}

function layersOf(c, link) {
  const { from, to } = c.model.meeting(link);
  if (!from.layer || !to.layer) return '';
  return `<section>${items([to, from].map(({ id, part, layer }) => item({ cls: LAYER_ROW, fig: layerNum(layer.n), title: layerTitle(layer.id),
    extra: `<div class="flex flex-wrap items-center gap-1.5 mt-1.5">${c.chip(id)}${part === id ? '' : `<span class="text-muted-foreground">в</span>${c.chip(part)}`}</div>` })))}</section>`;
}
