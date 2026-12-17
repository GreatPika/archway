import { readFileSync } from 'node:fs';
import { createModel } from '#explorer/model.js';

export function project({ subs = [], mods = [], links = [], layers = null }) {
  const children = id => [...subs, ...mods].filter(x => x.in === id).map(x => ({ id: x.id, kind: subs.includes(x) ? 'subsystem' : 'node' }));
  return createModel({
    root_layers: layers,
    subsystems: subs.map(s => ({ id: s.id, responsibility: '', parent_id: s.in ?? null, children: children(s.id), layers: s.layers ?? null })),
    modules: mods.map(m => ({ id: m.id, responsibility: '', parent_id: m.in ?? null, owns: [`lib/${m.id}/`], public: m.public ?? [`lib/${m.id}.dart`], contracts: [] })),
    links: links.map(l => { const [from, to] = l.split('>');
      return { from, to }; }),
  }, 'test');
}

const page = readFileSync(new URL('../../../.dart_tool/architecture.html', import.meta.url), 'utf8');
const data = JSON.parse(page.split('id="archway-data">')[1].split('</script>')[0]);
export const archway = createModel(data, data.source.policy_path);

const layers = [{ id: 'api', members: ['Api'] }, { id: 'domain', members: ['Core'] }];
export const layered = project({
  subs: [{ id: 'Service', layers }, { id: 'Data' }, { id: 'Storage', in: 'Data' }, { id: 'UI' }],
  mods: [{ id: 'Api', in: 'Service' }, { id: 'Core', in: 'Service' }, { id: 'Reader', in: 'Data' }, { id: 'Writer', in: 'Storage' }, { id: 'Screen', in: 'UI' }],
  links: ['Api>Core', 'Api>Reader', 'Api>Writer', 'Screen>Api'],
});
export const graphs = [['Archway', archway], ['layered subsystems', layered]];
