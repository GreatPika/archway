import {build} from 'esbuild'
import {resolve} from 'node:path'
import {copyFileSync, globSync} from 'node:fs'

const grammarAbi = 14
const guardBuiltins = ['buffer','url','child_process','fs','os','path','perf_hooks','crypto','events','process','util','module']
const phases = ['index', 'admission', 'profile']
const phaseFiles = new Map(phases.map(name => ['./' + name + '.js', './' + name + '.cjs']))
const {metafile} = await build({
  metafile: true,
  entryPoints: ['guard.ts', ...phases.map(name => name + '.ts')],
  // Keep each phase in its own bundle, loaded only by the guarded branch.
  plugins: [{
    name: 'guarded-phases',
    setup(builder) {
      builder.onResolve({filter: /^\.\/\w+\.js$/}, ({path, importer}) => {
        if (importer === resolve('guard.ts') && phaseFiles.has(path)) {
          return {path: phaseFiles.get(path), external: true}
        }
      })
    }
  }],
  platform: 'node', bundle: true, outdir: 'build',
  outExtension: {'.js': '.cjs'},
  define: {'import.meta.url': 'moduleURL', grammarAbi: String(grammarAbi), guardBuiltins: JSON.stringify(guardBuiltins)},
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

if (process.argv.includes('--release')) {
  const {packageRelease} = await import('./release.mjs')
  await packageRelease(metafile, grammarAbi)
}
