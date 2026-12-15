const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

export function bindActions({ store, isOnDiagram }) {
  const toggle = sel => store.select(same(store.state.sel, sel) ? null : sel);
  const show = id => store.state.view === id ? store.select(null)
    : isOnDiagram(id) ? store.select({ type: 'node', id }) : store.reveal(id);
  const showFile = (path, mod) => store.open(mod, { type: 'file', path, mod });

  const CLICKS = [
    ['[data-open]', d => store.open(d.open)],
    ['#board .file', d => toggle({ type: 'file', path: d.file, mod: d.mod })],
    ['#board .el[data-id]:not(.n-big)', d => toggle({ type: 'node', id: d.id })],
    ['[data-layer-tab]', d => toggle({ type: 'layer', sub: store.state.view, id: d.layerTab })],
    ['.elabel, #edges .edge', d => toggle({ type: 'edge', key: d.key })],
    ['[data-goto]', d => show(d.goto)],
    ['[data-layer-goto]', d => store.open(d.sub, { type: 'layer', sub: d.sub, id: d.layerGoto })],
    ['[data-file-goto]', d => store.open(d.mod, { type: 'file', path: d.fileGoto, mod: d.mod })],
    ['[data-crumb]', d => store.open(d.crumb)],
    ['[data-tree-open]', d => store.open(d.treeOpen)],
    ['[data-tree-file]', d => showFile(d.treeFile, d.mod)],
    ['[data-tree]', d => {
      const id = d.tree, { model, view, sel } = store.state;
      if (sel ? sel.type === 'node' && sel.id === id : view === id) return;
      if (model.get(id).kind === 'sub') store.open(id); else show(id);
    }],
    ['[data-close]', () => store.select(null)],
    ['[data-dir]', d => store.setDirection(d.dir)],
  ];

  let pressedOn = null;
  const strayClick = ev => ev.detail > 1 && store.state.view !== pressedOn;

  document.addEventListener('click', ev => {
    if (ev.target.closest('a[href="#"]')) ev.preventDefault();
    if (strayClick(ev)) return;
    pressedOn = store.state.view;
    if (ev.detail) document.activeElement?.closest('#world *')?.blur();
    for (const [selector, act] of CLICKS) {
      const el = ev.target.closest(selector);
      if (el) return act(el.dataset);
    }
  });
  document.addEventListener('dblclick', ev => {
    const el = ev.target.closest('#board .n[data-id]:not(.n-big)');
    if (el && !strayClick(ev)) store.open(el.dataset.id);
  });
}
