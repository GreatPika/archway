import fs from 'node:fs'
import path from 'node:path'
import {createHash} from 'node:crypto'
import ts from 'typescript'
import { Packages } from './packages'

type Request = {
  root: string, resultLimit: number,
  data: {config: string, files: string[], extensions: string[], roots: string[], demands: Parameters<Packages["declarations"]>[0][]}
}

const defaults = new Map([
  [ts.ModuleKind.NodeNext, ts.ModuleResolutionKind.NodeNext],
  [ts.ModuleKind.Node20, ts.ModuleResolutionKind.Node16],
  [ts.ModuleKind.ESNext, ts.ModuleResolutionKind.Bundler]
])

function qualify(parsed: ts.ParsedCommandLine) {
  // The config-file parser can silently omit malformed reference entries.
  const refs = parsed.projectReferences ?? []
  const declared = parsed.raw.references
  if (declared !== undefined && (!Array.isArray(declared) || declared.length !== refs.length ||
      refs.some((ref,i) => !ref.originalPath || declared[i]?.path !== ref.originalPath))) {
    throw new Error('Invalid project references')
  }
  let gap: string | null = null
  for (const {code} of parsed.errors) {
    // Unknown options and unsupported enum values preserve the enumerated roots, but their
    // effect on resolution is unproved. Other parse errors can change roots.
    if (code !== 5023 && code !== 5025 && code !== 6046) throw new Error('Invalid configuration')
    gap = 'unsupported option'
  }
  const options = parsed.options
  if (options.types?.some(name => name.includes('*'))) return 'wildcard types'
  // Materialize the qualified defaults before fingerprinting and transfer.
  const resolution = options.module === undefined ? undefined : defaults.get(options.module)
  if (resolution !== undefined) {
    options.moduleResolution ??= resolution
    // Native TypeScript removed baseUrl. Only the legacy Node10 oracle retains it.
    if (options.baseUrl !== undefined) return 'unsupported option'
    if (options.moduleResolution === resolution) return gap
  }
  if (options.module === ts.ModuleKind.ES2020 &&
      options.moduleResolution === ts.ModuleResolutionKind.Node10 &&
      !options.customConditions && !options.resolvePackageJsonExports &&
      !options.resolvePackageJsonImports) return gap
  return 'unsupported module resolution'
}

function physicalFile(route: string) {
  if (!fs.statSync(route).isFile()) throw new Error('Expected file')
  return fs.realpathSync(route)
}

export function run({root, data, resultLimit}: Request) {
  const expected = new Map<string,string>()
  for (const file of data.files) {
    const physical = physicalFile(path.resolve(root,file))
    if (expected.has(physical)) throw new Error('Ambiguous discovery')
    expected.set(physical,file)
  }
  const host: ts.ParseConfigFileHost = {
    ...ts.sys, getCurrentDirectory: () => root,
    onUnRecoverableConfigFileDiagnostic() { throw new Error('Unreadable configuration') }
  }
  const inherited = new Map<string, ts.ExtendedConfigCacheEntry>()
  const visited = new Map<string,string>()
  const active = new Set<string>()
  const rows: {descriptor:{config_path:string},config:string,options:string,
    gap:string|null,sources:string[][]}[] = []
  let remaining = resultLimit

  function visit(config: string) {
    const canonical = physicalFile(config)
    if (active.has(canonical)) throw new Error('Reference cycle')
    if (visited.has(canonical)) {
      if (visited.get(canonical) !== config) throw new Error('Ambiguous config route')
      return
    }
    active.add(canonical)
    visited.set(canonical,config)
    const parsed = ts.getParsedCommandLineOfConfigFile(config,undefined,host,inherited)
    if (!parsed) throw new Error('Missing configuration')
    const gap = qualify(parsed)
    const sources: string[][] = []
    const assigned = new Set<string>()
    for (const name of parsed.fileNames) {
      if (!data.extensions.includes(path.extname(name))) continue
      const route = path.resolve(name)
      const physical = physicalFile(route)
      const file = expected.get(physical)
      if (!file) continue
      if (assigned.has(file)) throw new Error('Ambiguous source route')
      assigned.add(file)
      sources.push([file,route,physical])
    }
    // Preserve inner paths priority while normalizing compiler option order.
    const options = JSON.stringify(Object.fromEntries(
      Object.keys(parsed.options).sort().map(key => [key,parsed.options[key]])))
    const descriptor = {
      config_path: path.relative(root,canonical).split(path.sep).join('/'),
      options_hash: 'sha256:' + createHash('sha256').update(options).digest('hex')
    }
    const row = {config,descriptor,options,gap,sources}
    remaining -= Buffer.byteLength(JSON.stringify(row)) + 1
    if (remaining < 1) throw new Error('Admission overflow')
    rows.push(row)
    for (const ref of parsed.projectReferences ?? []) {
      visit(path.resolve(ts.resolveProjectReferencePath(ref)))
    }
    active.delete(canonical)
  }
  visit(path.resolve(root,data.config))
  const packages = new Packages(root,{roots:data.roots})
  const declarations = data.demands.map(demand => packages.declarations(demand))
  return {declarations, packages:packages.inputs, contexts:rows.sort((a,b) => a.descriptor.config_path < b.descriptor.config_path ? -1 : 1)}
}
