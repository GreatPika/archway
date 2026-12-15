import test from 'node:test';
import assert from 'node:assert/strict';
import { ROOT, failedModel } from '#explorer/model.js';
import { project } from './helpers.js';

const model = project({
  subs: [{ id: 'Shop' }, { id: 'Orders', in: 'Shop', layers: [{ id: 'api', members: ['Api'] }, { id: 'domain', members: ['Core'] }] }],
  mods: [{ id: 'Api', in: 'Orders' }, { id: 'Core', in: 'Orders' }, { id: 'Log' }],
  links: ['Api>Core', 'Core>Api!', 'Api>Log'],
});

test('иерархия: корни, дети, предки, модули внутри', () => {
  assert.deepEqual(model.roots, ['Shop', 'Log']);
  assert.deepEqual(model.childrenOf(ROOT), ['Shop', 'Log']);
  assert.deepEqual(model.childrenOf('Orders'), ['Api', 'Core']);
  assert.deepEqual(model.ancestors('Core'), ['Shop', 'Orders']);
  assert.deepEqual(model.modulesUnder('Shop'), ['Api', 'Core']);
});

test('слой берётся у непосредственного родителя', () => {
  assert.deepEqual(model.layerOf('Core'), { sub: 'Orders', id: 'domain', n: 2 });
  assert.equal(model.layerOf('Orders'), null);
  assert.equal(model.layerOf('Log'), null);
});

test('у связи видно, в каких слоях лежат её концы, даже если модули глубже', () => {
  const deep = project({ subs: [{ id: 'S', layers: [{ id: 'up', members: ['A'] }, { id: 'low', members: ['b'] }] }, { id: 'A', in: 'S' }],
    mods: [{ id: 'a', in: 'A' }, { id: 'b', in: 'S' }, { id: 'x' }], links: ['b>a!', 'x>b'] });
  assert.deepEqual(deep.meeting(deep.links[0]), { sub: 'S', from: { id: 'b', part: 'b', layer: { sub: 'S', id: 'low', n: 2 } }, to: { id: 'a', part: 'A', layer: { sub: 'S', id: 'up', n: 1 } } });
  assert.deepEqual(deep.meeting(deep.links[1]), { sub: null, from: { id: 'x', part: 'x', layer: null }, to: { id: 'b', part: 'S', layer: null } });
});

test('решение по связи — то, что прислал Archway', () => {
  assert.deepEqual(model.uses('Core'), [{ from: 'Core', to: 'Api', ok: false }]);
  assert.equal(model.usedBy('Core')[0].ok, true);
});

test('имя вроде constructor — обычный модуль, а не свойство объекта', () => {
  const odd = project({ mods: [{ id: 'constructor' }] });
  assert.equal(odd.has('toString'), false);
  assert.equal(odd.get('constructor').kind, 'mod');
});

test('при ошибке загрузки модель пустая и помнит причину', () => {
  const failed = failedModel('нет файла');
  assert.equal(failed.error, 'нет файла');
  assert.deepEqual(failed.ids(), []);
});
