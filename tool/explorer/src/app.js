import { bindActions } from '#explorer/actions.js';
import { createDiagram } from '#explorer/diagram.js';
import { breadcrumbHTML } from '#explorer/header.js';
import { inspectorHTML } from '#explorer/inspector.js';
import { translatedHTML, tile } from '#explorer/markup.js';
import { ROOT } from '#explorer/model.js';
import { createStore } from '#explorer/store.js';
import { treeHTML } from '#explorer/tree.js';
import { buildView, highlight } from '#explorer/view.js';
import { createViewport } from '#explorer/viewport.js';
import { dictionaryTypeByKind } from '#explorer/view_text.js';

const $ = selector => document.querySelector(selector);
const cardBelow = matchMedia('(max-width: 900px)');
const CARD_WIDTH = 380;
const FIT_TO_WINDOW_KEY = '0';
const FULLSCREEN_KEY = 'F';

export function createApp(translator) {
  const store = createStore();
  const diagram = createDiagram($('#world'), translator);
  const fitButton = $('#z-fit');
  const updateZoomLabel = scale => {
    const zoom = translator.text('zoom.percent', { percent: Math.round(scale * 100) });
    fitButton.textContent = zoom;
    fitButton.setAttribute('aria-label', translator.text('zoom.fitLabel', { zoom }));
  };
  updateZoomLabel(1);
  fitButton.dataset.tooltip = translator.text('zoom.fitTooltip', { shortcut: FIT_TO_WINDOW_KEY });
  const viewport = createViewport($('#stage'), $('#world'), {
    onMove: updateZoomLabel,
    onBackgroundClick: ev => { if (!ev.target.closest('#world button, #edges .hit')) store.select(null); },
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
    $('#crumbs').innerHTML = $('#crumbs-focus').innerHTML = breadcrumbHTML(store.state.model, store.state.view, translator);
    $('#btn-back').disabled = !store.canGoBack; $('#btn-fwd').disabled = !store.canGoForward;
  }
  function renderInspector() {
    $('#inspector').classList.toggle('is-empty', !store.state.sel);
    $('#inspector').innerHTML = inspectorHTML(store.state, view, translator);
    if (store.state.sel?.type === 'section') $(`#inspector [data-section="${store.state.sel.key}"]`)?.scrollIntoView();
  }
  let treeModel, filtering = false, openRows = [];
  function renderTree() {
    const tree = $('#tree'), query = $('#search').value.trim();
    // Search temporarily opens every match. Keep the unfiltered tree's branches.
    if (treeModel !== store.state.model) openRows = [];
    else if (!filtering) openRows = [...tree.querySelectorAll('details[open] > summary')].map(row => ({ ...row.dataset }));
    treeModel = store.state.model;
    filtering = !!query;
    tree.innerHTML = treeHTML(store.state, query, translator, openRows);
  }
  function renderSelection() {
    const { model, sel, dir } = store.state;
    if (scene) diagram.paint(view, highlight(view, model, sel, dir));
    for (const item of document.querySelectorAll('[data-dir]')) {
      item.setAttribute('aria-checked', item.dataset.dir === dir);
      if (item.dataset.dir === dir) $('#dir-label').textContent = item.textContent;
    }
  }

  store.subscribe(what => {
    if (what === 'model') $('#search').value = '';
    if (what === 'model' || what === 'view') { void renderDiagram(); renderHeader(); renderInspector(); renderTree(); }
    if (what === 'selection') { renderSelection(); renderInspector(); renderTree(); uncover(); }
    if (what === 'filter') renderSelection();
  });

  bindActions({ store, isOnDiagram: diagram.shows });

  function updateFullscreenLabels(active) {
    const button = $('#btn-focus');
    button.dataset.tooltip = translator.text(active ? 'fullscreen.exitTooltip' : 'fullscreen.enterTooltip', { shortcut: FULLSCREEN_KEY });
    button.setAttribute('aria-label', translator.text(active ? 'fullscreen.exitLabel' : 'fullscreen.enterLabel'));
  }
  updateFullscreenLabels(false);
  function setFullscreen(active) {
    document.body.classList.toggle('focus', active);
    $('#ic-expand').toggleAttribute('hidden', active); $('#ic-collapse').toggleAttribute('hidden', !active);
    updateFullscreenLabels(active);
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
    if ([FULLSCREEN_KEY.toLowerCase(), FULLSCREEN_KEY].includes(ev.key) || ev.code === 'KeyF') setFullscreen(!isFullscreen());
    else if (ev.key === 'Escape') { if (store.state.sel) store.select(null); else if (isFullscreen()) setFullscreen(false); }
    else if (ev.key === '/' || ev.code === 'Slash') { ev.preventDefault(); openSearch(); }
    else if (ev.key === FIT_TO_WINDOW_KEY) fit(true);
  });
  let resizing;
  new ResizeObserver(() => { clearTimeout(resizing); resizing = setTimeout(() => fit(true), 120); }).observe($('#stage'));

  $('#help-types').innerHTML = Object.entries(dictionaryTypeByKind).map(([kind, type]) =>
    `<div class="flex gap-2.5 items-start">${tile(kind)}<div class="min-w-0"><div class="k-${kind} text-sm font-medium leading-snug text-(color:--k)">${translatedHTML(translator, `type.${type}`)}</div><div class="text-xs text-muted-foreground">${translatedHTML(translator, `help.${type}`)}</div></div></div>`).join('');

  return store;
}
