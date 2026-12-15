import { ROOT } from '#explorer/model.js';

export const NAME = { sub: 'Подсистема', layer: 'Слой', mod: 'Модуль', file: 'Файл', pub: 'Вход' };
export const HINT = { sub: 'Группа модулей. Своих файлов нет.', layer: 'Этаж внутри подсистемы: верхние слои могут использовать нижние, но не наоборот.',
  mod: 'Часть кода со своими папками и файлами.', file: 'Файл или папка модуля.', pub: 'Файл модуля, который разрешено использовать другим модулям.' };
export const plural = (n, one, few, many) => { const a = n % 10, b = n % 100;
  return `${n} ${a === 1 && b !== 11 ? one : a >= 2 && a <= 4 && (b < 12 || b > 14) ? few : many}`; };
export const nPub = n => plural(n, 'вход', 'входа', 'входов'), nLinks = n => plural(n, 'связь', 'связи', 'связей');
export const nMods = n => plural(n, 'модуль', 'модуля', 'модулей'), nSubs = n => plural(n, 'подсистема', 'подсистемы', 'подсистем');
export const nBans = n => plural(n, 'запрет', 'запрета', 'запретов');
export const BANNED = 'запрещено слоями';
export function ownsText(e) {
  const d = e.owns.filter(o => o.endsWith('/')).length, f = e.owns.length - d;
  const parts = [d && plural(d, 'папка', 'папки', 'папок'), f && plural(f, 'файл', 'файла', 'файлов')].filter(Boolean);
  return parts.length ? parts.join(' и ') : 'без файлов';
}
export const title = id => id === ROOT ? 'Весь проект' : id;
export const baseName = path => path.replace(/\/$/, '').split('/').pop() + (path.endsWith('/') ? '/' : '');
