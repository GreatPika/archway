const {indexCommand} = require('@sourcegraph/scip-typescript')

export function run({root, config, output}: {root: string, config: string, output: string}) {
  indexCommand([config], {cwd: root, output, progressBar: false, globalCaches: true})
}
