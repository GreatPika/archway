import { ROOT } from '#explorer/model.js';

export const NAME = { sub: 'Subsystem', layer: 'Layer', mod: 'Module', file: 'File', pub: 'Public file' };
export const HINT = { sub: 'A group of modules or subsystems.', layer: 'An ordered group in a subsystem. Dependencies can point to the same layer or a lower layer.',
  mod: 'A unit of code that owns files and directories.', file: 'A file or directory owned by a module.', pub: 'A file exposed to other modules subject to the dependency policy.' };
export const plural = (n, one, many = one + 's') => `${n} ${n === 1 ? one : many}`;
export const nPub = n => plural(n, 'public file'), nLinks = n => plural(n, 'link');
export const nMods = n => plural(n, 'module'), nSubs = n => plural(n, 'subsystem');
export function ownsText(e) {
  const d = e.owns.filter(o => o.endsWith('/')).length, f = e.owns.length - d;
  const parts = [d && plural(d, 'directory', 'directories'), f && plural(f, 'file')].filter(Boolean);
  return parts.length ? parts.join(' and ') : 'No owned paths';
}
export const title = id => id === ROOT ? 'Entire project' : id;
export const baseName = path => path.replace(/\/$/, '').split('/').pop() + (path.endsWith('/') ? '/' : '');
