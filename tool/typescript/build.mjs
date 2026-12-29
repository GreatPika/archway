import {build} from 'esbuild'
import {copyFileSync, globSync} from 'node:fs'

await build({
  entryPoints: ['guard.ts', 'index.ts', 'admission.ts', 'profile.ts'],
  platform: 'node', bundle: true, outdir: 'build',
  outExtension: {'.js': '.cjs'},
  define: {'import.meta.url': 'moduleURL'},
  banner: {js: 'const moduleURL = require("url").pathToFileURL(__filename).href;'}
})
for (const file of globSync('lib*.d.ts', {cwd: 'node_modules/typescript/lib'})) {
  copyFileSync('node_modules/typescript/lib/' + file, 'build/' + file)
}
copyFileSync('node_modules/typescript/package.json', 'build/package.json')
copyFileSync('node_modules/web-tree-sitter/tree-sitter.wasm', 'build/tree-sitter.wasm')
for (const name of ['typescript', 'tsx']) {
  const file = 'tree-sitter-' + name + '.wasm'
  copyFileSync('node_modules/tree-sitter-typescript/' + file, 'build/' + file)
}
