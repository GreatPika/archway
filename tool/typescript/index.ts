const {indexCommand} = require('@sourcegraph/scip-typescript')

export function run({root, data: config, output}: {root: string, data: string, output: string}) {
  // The stock non-bar mode writes dots to protocol stdout. The bar uses stderr.
  indexCommand([config], {cwd: root, output, progressBar: true, globalCaches: true})
}
