import test from 'node:test';
import assert from 'node:assert/strict';
import { readdirSync, readFileSync } from 'node:fs';

const read = path => readFileSync(new URL(path, import.meta.url), 'utf8');
const html = read('../index.html');
const code = ['../src/'].flatMap(dir => readdirSync(new URL(dir, import.meta.url)).filter(f => f.endsWith('.js')).map(f => read(dir + f))).join('\n');

test('каждая иконка есть в наборе, и лишних в наборе нет', () => {
  const have = [...html.matchAll(/<symbol id="i-([^"]+)"/g)].map(m => m[1]);
  const used = [...html.matchAll(/href="#i-([^"]+)"/g), ...code.matchAll(/\bicon\('([^']+)'/g)].map(m => m[1]);
  assert.deepEqual([...new Set(used)].sort(), [...have].sort());
});
