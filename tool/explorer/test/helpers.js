import { readFileSync } from 'node:fs';
import { createModel } from '#explorer/model.js';

export const EXAMPLES = ['shop-app', 'archway-example', 'stress-edge-cases'];
export const example = name => createModel(JSON.parse(readFileSync(new URL(`./fixtures/${name}.json`, import.meta.url))), `${name}.json`);

export function project({ subs = [], mods = [], links = [] }) {
  const children = id => [...subs, ...mods].filter(x => x.in === id).map(x => ({ id: x.id, kind: subs.includes(x) ? 'subsystem' : 'node' }));
  return createModel({
    subsystems: subs.map(s => ({ id: s.id, responsibility: '', parent_id: s.in ?? null, children: children(s.id), layers: s.layers ?? null })),
    modules: mods.map(m => ({ id: m.id, responsibility: '', parent_id: m.in ?? null, owns: [`lib/${m.id}/`], public: m.public ?? [`lib/${m.id}.dart`], contracts: [] })),
    links: links.map(l => { const [from, to] = l.replace('!', '').split('>');
      return { from, to, decision: l.endsWith('!') ? 'denied' : 'allowed', rule_pointer: l.endsWith('!') ? '/subsystems/0/layers' : null }; }),
  }, 'test');
}
