import { bindActions } from '#explorer/actions.js';
import { createDiagram } from '#explorer/diagram.js';
import { levelSummary, pathHTML } from '#explorer/header.js';
import { inspectorHTML } from '#explorer/inspector.js';
import { tile } from '#explorer/markup.js';
import { ROOT } from '#explorer/model.js';
import { createStore } from '#explorer/store.js';
import { treeHTML } from '#explorer/tree.js';
import { buildView, highlight } from '#explorer/view.js';
import { createViewport } from '#explorer/viewport.js';
import { HINT, NAME } from '#explorer/words.js';

const $ = selector => document.querySelector(selector);
const cardBelow = matchMedia('(max-width: 900px)');
const CARD_WIDTH = 380;

export function createApp() {
  const store = createStore();
  const diagram = createDiagram($('#world'));
  const viewport = createViewport($('#stage'), $('#world'), {
    onMove: k => { $('#z-fit').textContent = Math.round(k * 100) + '%'; },
    onBackgroundClick: ev => { if (!ev.target.closest('#world button, #edges .hit, .n-big')) store.select(null); },
  });
  let view = buildView(store.state.model, ROOT), scene = null;

  const isFullscreen = () => document.body.classList.contains('focus');
  const fit = animate => {
    const cardVisible = isFullscreen() && !!store.state.sel;
    viewport.fit({
      animate,
      reserve: cardVisible && !cardBelow.matches ? CARD_WIDTH : 0,
      reserveBottom: cardVisible && cardBelow.matches
        ? $('#stage').getBoundingClientRect().bottom - $('#inspector').getBoundingClientRect().top + 24 : 0,
    });
  };

  function uncover() {
    const block = isFullscreen() && store.state.sel && $('#board .sel-ring');
    if (!block) return;
    const b = block.getBoundingClientRect(), card = $('#inspector').getBoundingClientRect();
    if (b.right <= card.left || b.left >= card.right || b.bottom <= card.top || b.top >= card.bottom) return;
    if (cardBelow.matches) viewport.pan(0, card.top - 24 - b.bottom); else viewport.pan(card.left - 24 - b.right, 0);
  }

  async function renderDiagram() {
    const { model, view: id } = store.state;
    view = buildView(model, id); scene = null;
    const drawn = await diagram.draw(model, view);
    if (drawn.stale) return;
    scene = drawn.scene;
    viewport.setSize(scene);
    renderSelection();
    fit(false);
  }
  function renderHeader() {
    const { model, view: id } = store.state, level = levelSummary(model, id), path = pathHTML(model, id);
    $('#view-tag').innerHTML = level.tag;
    $('#view-title').innerHTML = level.title; $('#view-title').title = level.name;
    $('#view-sub').innerHTML = level.text;
    $('#crumbs').innerHTML = path;
    $('#crumbs-focus').innerHTML = id === ROOT ? '' : path;
    $('#btn-back').disabled = !store.canGoBack; $('#btn-fwd').disabled = !store.canGoForward;
  }
  function renderInspector() {
    $('#inspector').classList.toggle('is-empty', !store.state.sel);
    $('#inspector').innerHTML = inspectorHTML(store.state, view);
  }
  function renderTree() { $('#tree').innerHTML = treeHTML(store.state, $('#search').value.trim()); }
  function renderSelection() {
    const { model, sel, dir } = store.state;
    if (scene) diagram.paint(view, highlight(view, model, sel, dir));
    for (const item of document.querySelectorAll('[data-dir]')) {
      item.setAttribute('aria-checked', item.dataset.dir === dir);
      if (item.dataset.dir === dir) $('#dir-label').textContent = item.textContent;
    }
  }

  store.subscribe(what => {
    if (what === 'model') {
      $('#search').value = '';
      $('#src-name').textContent = $('#src-name').title = store.state.model.source || 'No data loaded';
    }
    if (what === 'model' || what === 'view') { void renderDiagram(); renderHeader(); renderInspector(); renderTree(); }
    if (what === 'selection') { renderSelection(); renderInspector(); renderTree(); uncover(); }
    if (what === 'filter') renderSelection();
  });

  bindActions({ store, isOnDiagram: diagram.shows });

  function setFullscreen(on) {
    document.body.classList.toggle('focus', on);
    $('#ic-expand').toggleAttribute('hidden', on); $('#ic-collapse').toggleAttribute('hidden', !on);
    $('#btn-focus').dataset.tooltip = on ? 'Exit full-screen view · Esc' : 'Full-screen view · F';
    $('#btn-focus').setAttribute('aria-label', on ? 'Exit full-screen diagram view' : 'Enter full-screen diagram view');
    requestAnimationFrame(() => fit(true));
  }
  function openSearch() {
    if (isFullscreen()) setFullscreen(false);
    $('#sidebar').open(); $('#search').focus();
  }
  const on = (selector, act) => $(selector).addEventListener('click', act);
  on('#z-in', () => viewport.zoom(1.2));
  on('#z-out', () => viewport.zoom(1 / 1.2));
  on('#z-fit', () => fit(true));
  on('#btn-back', store.back);
  on('#btn-fwd', store.forward);
  on('#btn-focus', () => setFullscreen(!isFullscreen()));

  $('#search').addEventListener('input', renderTree);
  $('#search').addEventListener('keydown', ev => {
    if (ev.key === 'Enter') $('#tree [data-hit]')?.click();
    if (ev.key === 'Escape') { $('#search').value = ''; renderTree(); $('#search').blur(); }
  });
  let menuOpen = false;
  document.addEventListener('keydown', () => { menuOpen = !!$('[data-popover][aria-hidden="false"]'); }, true);
  document.addEventListener('keydown', ev => {
    if (menuOpen && ev.key === 'Escape') return;
    if (ev.target.matches('input, textarea')) return;
    if (ev.metaKey || ev.ctrlKey || ev.altKey) return;
    if (['f', 'F'].includes(ev.key) || ev.code === 'KeyF') setFullscreen(!isFullscreen());
    else if (ev.key === 'Escape') { if (store.state.sel) store.select(null); else if (isFullscreen()) setFullscreen(false); }
    else if (ev.key === '/' || ev.code === 'Slash') { ev.preventDefault(); openSearch(); }
    else if (ev.key === '0') fit(true);
  });
  let resizing;
  new ResizeObserver(() => { clearTimeout(resizing); resizing = setTimeout(() => fit(true), 120); }).observe($('#stage'));

  $('#help-types').innerHTML = ['sub', 'layer', 'mod', 'file', 'pub'].map(k =>
    `<div class="flex gap-2.5 items-start">${tile(k)}<div class="min-w-0"><div class="k-${k} text-sm font-medium leading-snug text-(color:--k)">${NAME[k]}</div><div class="text-xs text-muted-foreground">${HINT[k]}</div></div></div>`).join('');

  return store;
}
