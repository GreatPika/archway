import fs from 'node:fs'
import path from 'node:path'
import { createHash } from 'node:crypto'
import ts from 'typescript'
import { Language, Parser } from 'web-tree-sitter'
import { Packages, type PackageInputs } from './packages'
import { inventory } from './syntax'

declare const grammarAbi: number

type Context = { id: string; options: string; gap: string | null; sources: [string, string, string][] }
type Document = { file: string; candidates: [number, number, number | null][]; callees: [number, number, string][] }
type Request = {
  root: string
  data: { packages: PackageInputs; entryFileKeys: string[]; contexts: Context[]; documents: Document[] }
  resultLimit: number
}
type Site = ReturnType<typeof inventory>[number]
type Cell = {
  id: string
  route: string
  physical: string
  options: ts.CompilerOptions
  members: Set<string>
  gap: string | null
}

function group(contexts: Context[]) {
  const files = new Map<string, Cell[]>()
  for (const { id, options, gap, sources } of contexts) {
    const parsed = JSON.parse(options)
    const members = new Set(sources.filter(([, route, physical]) => route === physical).map(([file]) => file))
    for (const [file, route, physical] of sources) {
      if (!files.has(file)) files.set(file, [])
      files.get(file)!.push({ id, route, physical, options: parsed, members, gap })
    }
  }
  return files
}

function locations(text: string, sites: Site[]) {
  const points = new Set<number>()
  for (const site of sites) {
    points.add(site.start).add(site.end)
    if (site.callee) points.add(site.callee.getStart()).add(site.callee.end)
  }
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

function resolve(cell: Cell, kind: string, spec: string, mode: ts.ResolutionMode) {
  const { route, options } = cell
  let file: string | undefined
  let external = false
  let provider: ts.PackageId | undefined
  if (kind === 'path') {
    file = path.resolve(path.dirname(route), spec)
    if (!ts.sys.fileExists(file)) return null
  } else if (kind === 'types') {
    // Reject malformed package paths before the compiler normalizes them
    // or sends a traversal probe through the guarded filesystem.
    if (!path.isAbsolute(spec) && !/^\.\.?[\\/]/.test(spec) &&
        (spec.includes('\\') || spec.split('/').some(part => !part || part === '.' || part === '..'))) return null
    const directive = ts.resolveTypeReferenceDirective(spec, route, options, ts.sys, undefined, undefined, mode)
      .resolvedTypeReferenceDirective
    file = directive?.resolvedFileName
    external = directive?.isExternalLibraryImport === true
    provider = directive?.packageId
  } else {
    const result = ts.resolveModuleName(spec, route, options, ts.sys, undefined, undefined, mode).resolvedModule
    file = result?.resolvedFileName
    external = result?.isExternalLibraryImport === true
    provider = result?.packageId
  }
  return file ? { file: fs.realpathSync(path.normalize(file)), external, provider } : null
}

function project(
  source: ts.SourceFile,
  sites: Site[],
  cell: Cell,
  shared: boolean,
  candidates: Map<string, string | null>,
  conflicts: Set<string>,
  packages: Packages,
  entries: Set<string>,
  offsets: Map<number, number>
) {
  const { options, route } = cell
  // A source shared across cells can have both implementation and declaration routes.
  const declaration =
    route.endsWith(ts.Extension.Dmts) ||
    route.endsWith(ts.Extension.Dcts) ||
    (route.endsWith(ts.Extension.Ts) && path.basename(route).includes('.d.'))
  let modeKnown = false
  // Lifetime is one effective configuration and importer, including negative answers.
  const cache = new Map<string, ReturnType<typeof resolve>>()
  const targets = new Map<string, ReturnType<Packages['resolve']>>()
  const preserve = options.preserveConstEnums || options.isolatedModules || options.verbatimModuleSyntax
  function projectSite(site: Site) {
    const start = offsets.get(site.start)!,
      end = offsets.get(site.end)!
    const { kind, literal, reference, callee } = site
    const spec = literal?.text ?? reference?.fileName
    if (
      !spec ||
      kind === 'gap' ||
      (!preserve && site.writeWhenErased) ||
      cell.gap ||
      (callee && !site.ambientLoader && conflicts.has(offsets.get(callee.getStart()) + ':' + offsets.get(callee.end)))
    )
      return [start, end]
    const inline = !!site.markers?.length && !site.mixed && site.markers.every(Boolean)
    const typeOnly = !!(
      declaration ||
      site.ambient ||
      site.whole ||
      reference ||
      kind === 'import_type' ||
      (inline && !options.verbatimModuleSyntax)
    )
    const relation = reference ? 'import_type' : kind === 'equals' ? 'require' : kind
    const candidate = candidates.get(start + ':' + end)
    const operand = [start, end, spec, relation, typeOnly]
    if (
      !shared &&
      candidate &&
      cell.members.has(candidate) &&
      /^\.\.?\//.test(spec) &&
      route === cell.physical &&
      !reference
    )
      return [...operand, true, null]
    const lookup = reference ? kind : 'module'
    if (!modeKnown) {
      source.impliedNodeFormat = ts.getImpliedNodeFormatForFile(route, undefined, ts.sys, options)
      modeKnown = true
    }
    const mode = reference
      ? (reference.resolutionMode ?? source.impliedNodeFormat)
      : kind === 'require' || kind === 'equals'
        ? ts.ModuleKind.CommonJS
        : kind === 'dynamic_import'
          ? ts.ModuleKind.ESNext
          : ts.getModeForUsageLocation(source, literal!, options)
    const key = lookup + ':' + mode + ':' + spec
    if (!cache.has(key)) cache.set(key, resolve(cell, lookup, spec, mode))
    // Both parsers agreed on a static import. Never discard a compiler or index target.
    if (!typeOnly && kind === 'import' && !cache.get(key) && !candidates.has(start + ':' + end) &&
        packages.isStaticResource(route, spec)) return
    const facet = typeOnly + ':' + key
    if (!targets.has(facet)) {
      const indexed = cache.get(key)!
      targets.set(
        facet,
        packages.resolve(route, spec, lookup, indexed, typeOnly, options, mode === ts.ModuleKind.CommonJS, entries)
      )
    }
    return [...operand, false, targets.get(facet)]
  }
  const rows = []
  for (const site of sites) {
    if (preserve && site.constEnumShadow) continue
    const row = projectSite(site)
    if (row) rows.push(row)
  }
  return rows
}

export async function run({ root, data, resultLimit }: Request) {
  const files = group(data.contexts)
  const packages = new Packages(root, data.packages)
  const entries = new Set(data.entryFileKeys)
  const languages = new Map<string, Language>()
  const rows: unknown[] = []
  let remaining = resultLimit - 1
  await Parser.init({
    wasmBinary: fs.readFileSync(path.join(__dirname, 'tree-sitter.wasm'))
  } as unknown as EmscriptenModule)
  const parser = new Parser()
  try {
    for (const doc of data.documents) {
      const cells = files.get(doc.file)!
      const route = cells[0].route
      const name = route.endsWith('.tsx') ? 'tsx' : 'typescript'
      if (!languages.has(name)) {
        const bytes = fs.readFileSync(path.join(__dirname, 'tree-sitter-' + name + '.wasm'))
        const language = await Language.load(bytes)
        if (language.abiVersion !== grammarAbi) throw new Error('Unsupported grammar ABI')
        languages.set(name, language)
      }
      parser.setLanguage(languages.get(name)!)
      const bytes = fs.readFileSync(route)
      const hash = createHash('sha256').update(bytes).digest('hex')
      const source = ts.createSourceFile(route, bytes.toString('utf8'), ts.ScriptTarget.Latest, true)
      const sites = inventory(parser, source)
      const offsets = locations(source.text, sites)
      const candidates = new Map(doc.candidates.map(([a, b, id]) => [a + ':' + b, id === null ? null : data.documents[id].file]))
      const conflicts = new Set(
        doc.callees
          .filter(([, , symbol]) => !/^scip-typescript npm @types\/node [^ ]+ .*require\.$/.test(symbol))
          .map(([a, b]) => a + ':' + b)
      )
      for (const cell of cells) {
        if (cell.physical !== cells[0].physical || path.extname(route) !== path.extname(cell.route))
          throw new Error('Inconsistent source identity')
        const row = [
          doc.file,
          cell.id,
          hash,
          project(source, sites, cell, cells.length > 1, candidates, conflicts, packages, entries, offsets)
        ]
        remaining -= Buffer.byteLength(JSON.stringify(row)) + 1
        if (remaining < 0) throw new Error('Profile overflow')
        rows.push(row)
      }
    }
    return rows
  } finally {
    parser.delete()
  }
}
