import test from 'node:test';
import assert from 'node:assert/strict';
import { createViewport } from '#explorer/viewport.js';

function transform(world) {
  const values = world.style.transform.match(/-?\d+(?:\.\d+)?(?:e[+-]?\d+)?/g).map(Number);
  assert.equal(values.length, 3);
  assert.ok(values.every(Number.isFinite));
  const [x, y, scale] = values;
  assert.ok(scale > 0);
  return { x, y, scale };
}

function expectInside(world, size, area) {
  const camera = transform(world);
  assert.ok(camera.x >= area.left - 1e-9, 'diagram extends beyond the left edge');
  assert.ok(camera.y >= area.top - 1e-9, 'diagram overlaps the top panel');
  assert.ok(camera.x + size.width * camera.scale <= area.right + 1e-9, 'diagram extends beyond the right edge');
  assert.ok(camera.y + size.height * camera.scale <= area.bottom + 1e-9, 'diagram overlaps the bottom panel');
  return camera;
}

function viewport({ topPanelHidden = false } = {}) {
  const document = new EventTarget();
  const area = { left: 0, top: topPanelHidden ? 0 : 40, right: 1000, bottom: 760 }, stageTop = topPanelHidden ? 48 : 0;
  const classes = () => {
    const values = new Set();
    return { add: value => values.add(value), remove: value => values.delete(value),
      toggle: (value, enabled) => enabled ? values.add(value) : values.delete(value) };
  };
  const stage = Object.assign(new EventTarget(), {
    ownerDocument: document, clientWidth: 1000, clientHeight: 800,
    classList: classes(), closest: () => null,
    getBoundingClientRect: () => ({ left: 0, top: stageTop, bottom: stageTop + 800, width: 1000, height: 800 }),
    querySelectorAll: selector => [{ getBoundingClientRect: () => selector.includes('top-4') ? { bottom: topPanelHidden ? 0 : area.top } : { top: stageTop + area.bottom } }],
    contains: target => target === stage || target === world,
    setPointerCapture() {},
  });
  const world = { style: {}, classList: classes(), contains: target => target === world };
  const clicks = [];
  const camera = createViewport(stage, world, { onMove() {}, onBackgroundClick: event => clicks.push(event) });
  camera.pan(0, 0);
  const send = (type, { outside = false, pointerId = 1, clientX = 998, clientY = 100 } = {}) => {
    const event = new Event(type, { bubbles: true });
    Object.defineProperties(event, Object.fromEntries(Object.entries({ pointerId, clientX, clientY, button: 0,
      target: outside ? document : stage }).map(([key, value]) => [key, { value }])));
    if (!outside) stage.dispatchEvent(event);
    document.dispatchEvent(event);
  };
  return { camera, world, send, clicks, area };
}

test('releasing outside the stage before capture ends the pending drag without a click', () => {
  const { world, send, clicks } = viewport();
  send('pointerdown');
  send('pointerup', { outside: true, clientX: 1001 });
  send('pointermove', { clientX: 800 });
  assert.equal(world.style.transform, 'translate(0px, 0px) scale(1)');
  assert.equal(clicks.length, 0);
});

test('another pointer cannot move, replace or finish the active drag', () => {
  const { world, send, clicks } = viewport();
  send('pointerdown', { clientX: 100 });
  send('pointermove', { pointerId: 2, clientX: 150 });
  assert.equal(world.style.transform, 'translate(0px, 0px) scale(1)');
  send('pointerdown', { pointerId: 2, clientX: 150 });
  send('pointerup', { pointerId: 2, clientX: 150 });
  send('pointermove', { clientX: 120 });
  assert.equal(world.style.transform, 'translate(20px, 0px) scale(1)');
  send('pointerup', { clientX: 120 });
  assert.equal(clicks.length, 0);
});

test('cancellation and lost capture end dragging without suppressing a later click', () => {
  const { world, send, clicks } = viewport();
  for (const type of ['pointercancel', 'lostpointercapture']) {
    send('pointerdown', { clientX: 100 });
    send('pointermove', { clientX: 110 });
    send(type, { clientX: 110 });
    const stopped = world.style.transform;
    send('pointermove', { clientX: 200 });
    assert.equal(world.style.transform, stopped, type);
    assert.equal(clicks.length, 0);
  }
  send('pointerdown');
  send('pointerup');
  assert.equal(clicks.length, 1);
});

test('a large diagram fits below ten percent and zoom keeps that fitted minimum', () => {
  const { camera, world, area } = viewport();
  const size = { width: 10000, height: 5000 };
  camera.setSize(size);
  camera.fit({ animate: false });
  const fitted = expectInside(world, size, area);
  assert.ok(fitted.scale < .1);
  camera.zoom(2);
  assert.ok(transform(world).scale > fitted.scale);
  camera.zoom(.5);
  const restored = expectInside(world, size, area);
  for (const key of ['x', 'y', 'scale']) assert.ok(Math.abs(restored[key] - fitted[key]) < 1e-9, key);
  camera.zoom(.5);
  const minimum = expectInside(world, size, area);
  assert.ok(Math.abs(minimum.scale - fitted.scale) < 1e-9);
});

test('fit leaves the requested bottom area clear for the inspector', () => {
  const { camera, world, area } = viewport();
  const size = { width: 1000, height: 1000 }, reserveBottom = 300;
  camera.setSize(size);
  camera.fit({ animate: false, reserveBottom });
  expectInside(world, size, { ...area, bottom: Math.min(area.bottom, 800 - reserveBottom) });
});

test('zoom remains usable when overlays leave no room to fit', () => {
  const { camera, world } = viewport();
  camera.setSize({ width: 1000, height: 1000 });
  camera.fit({ animate: false, reserveBottom: 900 });
  const fitted = transform(world);
  camera.zoom(2);
  assert.ok(transform(world).scale > fitted.scale);
});

test('a hidden top panel leaves the diagram inside the stage', () => {
  const { camera, world, area } = viewport({ topPanelHidden: true });
  const size = { width: 400, height: 4000 };
  camera.setSize(size);
  camera.fit();
  expectInside(world, size, area);
});
