import { ROOT, emptyModel } from '#explorer/model.js';

const START = { view: ROOT, sel: null, dir: 'both' };

export function createStore() {
  let state = Object.freeze({ model: emptyModel, ...START });
  let back = [], forward = [];
  const listeners = new Set();
  const change = (what, patch) => {
    state = Object.freeze({ ...state, ...patch });
    for (const listener of listeners) listener(what, state);
  };
  const place = () => ({ view: state.view, sel: state.sel });
  const show = ({ view, sel }) => change('view', { view, sel });

  const store = {
    get state() { return state; },
    get canGoBack() { return back.length > 0; },
    get canGoForward() { return forward.length > 0; },
    subscribe(listener) { listeners.add(listener); return () => listeners.delete(listener); },

    load(model) {
      const root = model.roots.length === 1 ? model.get(model.roots[0]) : null;
      const view = root?.kind === 'sub' && root.children.length && !model.layersOf(ROOT) ? root.id : ROOT;
      back = []; forward = [];
      change('model', { model, view, sel: null });
    },
    open(id, sel = null) {
      const view = state.model.has(id) ? id : ROOT;
      if (view === state.view) return store.select(sel);
      back.push(place()); forward = [];
      show({ view, sel });
    },
    reveal(id) { store.open(state.model.get(id).parent ?? ROOT, { type: 'node', id }); },
    back() { if (back.length) { forward.push(place()); show(back.pop()); } },
    forward() { if (forward.length) { back.push(place()); show(forward.pop()); } },

    select(sel) { change('selection', { sel }); },
    setDirection(dir) { change('filter', { dir }); },
  };
  return store;
}
