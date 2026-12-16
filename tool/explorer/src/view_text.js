import { ROOT } from '#explorer/model.js';

export const dictionaryTypeByKind = Object.freeze({ sub: 'subsystem', layer: 'layer', mod: 'module', file: 'file', pub: 'publicFile' });

export function ownedPathsSummary(entry, translator) {
  const directoryCount = entry.owns.filter(path => path.endsWith('/')).length;
  const fileCount = entry.owns.length - directoryCount;
  const directories = directoryCount ? translator.text('ownership.directories', { count: directoryCount }) : '';
  const files = fileCount ? translator.text('ownership.files', { count: fileCount }) : '';
  if (directories && files) return translator.text('ownership.directoriesAndFiles', { directories, files });
  return directories || files || translator.text('ownership.empty');
}
export const viewTitle = (id, translator) => id === ROOT ? translator.text('project.title') : id;
export const baseName = path => path.replace(/\/$/, '').split('/').pop() + (path.endsWith('/') ? '/' : '');
