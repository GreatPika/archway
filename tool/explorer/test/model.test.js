import test from 'node:test';
import assert from 'node:assert/strict';
import { ROOT, createModel, failedModel } from '#explorer/model.js';
import { project } from './helpers.js';

const model = project({
  subs: [{ id: 'Shop' }, { id: 'Orders', in: 'Shop', layers: [{ id: 'api', members: ['Api'] }, { id: 'domain', members: ['Core'] }] }],
  mods: [{ id: 'Api', in: 'Orders' }, { id: 'Core', in: 'Orders' }, { id: 'Log' }],
  links: ['Api>Core', 'Api>Log'],
});

test('the hierarchy exposes roots, children, and ancestors', () => {
  assert.deepEqual(model.roots, ['Shop', 'Log']);
  assert.deepEqual(model.childrenOf(ROOT), ['Shop', 'Log']);
  assert.deepEqual(model.childrenOf('Orders'), ['Api', 'Core']);
  assert.deepEqual(model.ancestors('Core'), ['Shop', 'Orders']);
});

test('a layer is resolved from the immediate parent', () => {
  assert.deepEqual(model.layerOf('Core'), { sub: 'Orders', id: 'domain', n: 2 });
  assert.equal(model.layerOf('Orders'), null);
  assert.equal(model.layerOf('Log'), null);
});

test('a module owns its listed files and everything inside its directories', () => {
  const model = createModel({ subsystems: [], links: [], modules: [{ id: 'Pay', parent_id: null, responsibility: '', owns: ['lib/pay/', 'lib/pay.dart'], public: [] }] }, 'test');
  for (const path of ['lib/pay.dart', 'lib/pay/card.dart', 'lib/pay/internal/card.dart', 'lib/pay/', 'lib/pay']) assert.equal(model.owns('Pay', path), true, path);
  for (const path of ['lib/pay.dart2', 'lib/pay_later/card.dart', 'lib', 'pay', 'card.dart']) assert.equal(model.owns('Pay', path), false, path);
});

test('links are indexed by both endpoints', () => {
  assert.deepEqual(model.uses('Api'), [{ from: 'Api', to: 'Core' }, { from: 'Api', to: 'Log' }]);
  assert.deepEqual(model.usedBy('Core'), [{ from: 'Api', to: 'Core' }]);
});

test('constructor is a valid module identifier', () => {
  const odd = project({ mods: [{ id: 'constructor' }] });
  assert.equal(odd.has('toString'), false);
  assert.equal(odd.get('constructor').kind, 'mod');
});

test('a failed load produces an empty model with the error', () => {
  const failed = failedModel('file not found');
  assert.equal(failed.error, 'file not found');
  assert.deepEqual(failed.ids(), []);
});
