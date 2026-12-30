import fs from 'node:fs'
import path from 'node:path'
import { createHash } from 'node:crypto'
import { Language, Parser } from 'web-tree-sitter'

declare const grammarAbi: number

// web-tree-sitter indexes JavaScript strings in UTF-16 units. SCIP joins use
// UTF-8 bytes. Measure only the requested boundaries in a single forward pass.
export function utf8Offsets(text: string, points: ReadonlySet<number>) {
  let last = 0,
    bytes = 0
  const offsets = new Map<number, number>()
  for (const point of [...points].sort((a, b) => a - b)) {
    bytes += Buffer.byteLength(text.slice(last, point))
    offsets.set(point, bytes)
    last = point
  }
  return offsets
}

// A yielded node is valid only until the consumer advances or stops the loop.
export async function* parsedSources<T>(
  documents: Iterable<T>,
  select: (doc: T) => { route: string; grammar: string }
) {
  await Parser.init({
    wasmBinary: fs.readFileSync(path.join(__dirname, 'tree-sitter.wasm'))
  } as unknown as EmscriptenModule)
  const languages = new Map<string, Language>()
  const parser = new Parser()
  try {
    for (const doc of documents) {
      const { route, grammar } = select(doc)
      let language = languages.get(grammar)
      if (!language) {
        const wasm = fs.readFileSync(path.join(__dirname, 'tree-sitter-' + grammar + '.wasm'))
        language = await Language.load(wasm)
        if (language.abiVersion !== grammarAbi) throw new Error('Unsupported grammar ABI')
        languages.set(grammar, language)
      }
      parser.setLanguage(language)
      const bytes = fs.readFileSync(route)
      const hash = createHash('sha256').update(bytes).digest('hex')
      const text = bytes.toString('utf8')
      const tree = parser.parse(text)
      if (!tree) throw new Error('Syntax parse failed')
      try {
        yield { doc, route, text, hash, node: tree.rootNode }
      } finally {
        tree.delete()
      }
    }
  } finally {
    parser.delete()
  }
}
