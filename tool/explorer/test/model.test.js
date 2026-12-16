import test from 'node:test';
import assert from 'node:assert/strict';
import { ROOT, failedModel } from '#explorer/model.js';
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
