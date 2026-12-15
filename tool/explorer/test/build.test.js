import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { buildPage, dartTemplate } from '../build.js';

test('the page embeds the required Basecoat components in initialization order', async () => {
  const html = await buildPage();
  const scripts = [...html.matchAll(/<script>([\s\S]*?)<\/script>/g)].map(match => match[1]);
  const paths = ['basecoat-css/dist/js/basecoat.min.js', 'basecoat-css/dist/js/sidebar.min.js',
    'basecoat-css/dist/js/dropdown-menu.min.js', 'basecoat-css/dist/js/popover.min.js',
    'elkjs/lib/elk.bundled.js'];
  assert.equal(scripts.length, paths.length);
  for (const [index, path] of paths.entries()) {
    const source = readFileSync(new URL('../node_modules/' + path, import.meta.url), 'utf8').replaceAll('\r\n', '\n');
    assert.ok(scripts[index].replace(/<\\\/(script)/gi, '</$1').replaceAll('\\x3C!--', '<!--') === source, path);
  }
});

test('the page contains all scripts, modules and styles', async () => {
  const html = await buildPage();
  assert.doesNotMatch(html, /<script[^>]*\ssrc=|<link[^>]*\shref=/);
  const { imports } = JSON.parse(html.match(/<script type="importmap">([\s\S]*?)<\/script>/)[1]);
  assert.match(html, /<script type="module">\s*import ['"]#explorer\/main\.js['"];?\s*<\/script>/);
  for (const url of Object.values(imports)) {
    assert.match(url, /^data:text\/javascript;base64,[A-Za-z0-9+/]+=*$/);
  }
  for (const [, css] of html.matchAll(/<style[^>]*>([\s\S]*?)<\/style>/g)) {
    assert.doesNotMatch(css, /@import\b/);
    for (const [, url] of css.matchAll(/url\(\s*['"]?([^'"\s)]+)/g)) {
      assert.match(url, /^(?:data:|#)/);
    }
  }
});

test('the installed template matches the sources', async () => {
  const file = new URL('../../../lib/src/cli/explorer_template.g.dart', import.meta.url);
  assert.ok(readFileSync(file, 'utf8').replaceAll('\r\n', '\n') === await dartTemplate(), 'Run npm run build');
});
