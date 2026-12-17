export function createViewport(stage, world, { onMove, onBackgroundClick }) {
  let k = 1, x = 0, y = 0, size = null;
  let minScale = .1;

  function apply(animate = false) {
    world.classList.toggle('anim', animate);
    world.style.transform = `translate(${x}px, ${y}px) scale(${k})`;
    onMove(k);
  }

  function fit({ animate = true, reserve = 0, reserveBottom = 0 } = {}) {
    if (!size) return;
    const box = stage.getBoundingClientRect();
    const edge = (selector, side) => [...stage.querySelectorAll(selector)].map(el => el.getBoundingClientRect()[side]);
    const top = Math.max(box.top, ...edge(':scope > .floating.top-4', 'bottom')) - box.top + 20;
    const bottom = Math.max(reserveBottom, box.bottom - Math.min(...edge(':scope > .floating.bottom-4', 'top')) + 16);
    const fitted = Math.min(1.1, (box.width - 96 - reserve) / size.width, (box.height - top - bottom) / size.height);
    k = fitted > 0 ? fitted : .1;
    minScale = Math.min(.1, k);
    x = (box.width - reserve - size.width * k) / 2;
    y = top + Math.max(0, (box.height - top - bottom - size.height * k) / 2);
    apply(animate);
  }

  function zoomAt(factor, cx, cy) {
    const next = Math.min(2.5, Math.max(minScale, k * factor));
    x = cx - (cx - x) * (next / k); y = cy - (cy - y) * (next / k); k = next;
    apply();
  }
  const zoom = factor => zoomAt(factor, stage.clientWidth / 2, stage.clientHeight / 2);

  stage.addEventListener('wheel', ev => {
    if (ev.target.closest('[data-popover]')) return;
    ev.preventDefault();
    const box = stage.getBoundingClientRect();
    if (ev.ctrlKey || ev.metaKey) zoomAt(Math.exp(-ev.deltaY * .01), ev.clientX - box.left, ev.clientY - box.top);
    else { x -= ev.deltaX; y -= ev.deltaY; apply(); }
  }, { passive: false });

  let drag = null;
  stage.addEventListener('pointerdown', ev => {
    if (drag || ev.button !== 0 || (!world.contains(ev.target) && ev.target.closest('button, a, .button-group, [data-popover]'))) return;
    drag = { pointerId: ev.pointerId, x: ev.clientX, y: ev.clientY, startX: x, startY: y, moved: false };
  });
  stage.addEventListener('pointermove', ev => {
    if (!drag || ev.pointerId !== drag.pointerId) return;
    const dx = ev.clientX - drag.x, dy = ev.clientY - drag.y;
    if (!drag.moved && Math.abs(dx) + Math.abs(dy) > 3) { drag.moved = true; stage.setPointerCapture(ev.pointerId); stage.classList.add('panning'); }
    if (!drag.moved) return;
    x = drag.startX + dx; y = drag.startY + dy; apply();
  });
  const drop = ev => {
    if (!drag || ev.pointerId !== drag.pointerId) return;
    if (ev.type === 'pointerup' && !drag.moved && stage.contains(ev.target)) onBackgroundClick(ev);
    drag = null; stage.classList.remove('panning');
  };
  stage.ownerDocument.addEventListener('pointerup', drop);
  stage.ownerDocument.addEventListener('pointercancel', drop);
  stage.addEventListener('lostpointercapture', drop);

  const pan = (dx, dy) => { x += dx; y += dy; apply(true); };

  return { fit, zoom, pan, setSize: s => { size = s; } };
}
