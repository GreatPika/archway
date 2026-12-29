import {build} from 'esbuild'
import {copyFileSync, globSync} from 'node:fs'

await build({
  entryPoints: ['guard.ts', 'index.ts', 'admission.ts'],
  platform: 'node', bundle: true, outdir: 'build',
  outExtension: {'.js': '.cjs'},
  define: {'import.meta.url': 'moduleURL'},
  banner: {js: 'const moduleURL = require("url").pathToFileURL(__filename).href;'}
})
for (const file of globSync('lib*.d.ts', {cwd: 'node_modules/typescript/lib'})) {
  copyFileSync('node_modules/typescript/lib/' + file, 'build/' + file)
}
copyFileSync('node_modules/typescript/package.json', 'build/package.json')
