import { hash } from 'node:crypto'
import fs from 'node:fs'
import { isBuiltin } from 'node:module'
import path from 'node:path'
import { parse } from 'yaml'
import ts from 'typescript'

type Fields = Record<string, any>
type Instance = { directory: string; manifest: Fields; workspace: boolean }
type Slot = { route: string; directory: string; instance?: Instance | null }
type Lock = { npm?: string; pnpm?: string }
type Installation = { root: string; lock: Fields; storeLimit?: number; uncertainOverrides?: Set<string> }
type Demand = { root: string; constraints: Record<string, Record<string, { roots: string[]; entry: string }>> }
export type PackageInputs = { roots: string[]; locks?: Record<string, Lock | null> }
const sections = ['optionalDependencies', 'dependencies', 'devDependencies', 'peerDependencies']
const packageHead = /^(?:@[\w-][\w.-]*\/)?[\w-][\w.-]*(?=\/|$)/
const stat = (file: string) => fs.statSync(file, { throwIfNoEntry: false })
const relative = (root: string, file: string) => path.relative(root, file).split(path.sep).join('/')
const inside = (root: string, file: string) => file.startsWith(root + path.sep)
const mapping = (value: unknown): value is Fields => !!value && typeof value === 'object' && !Array.isArray(value)
const get = (obj: unknown, key: string) => (mapping(obj) && Object.hasOwn(obj, key) ? obj[key] : undefined)

function read(file: string) {
  const info = fs.lstatSync(file, { throwIfNoEntry: false })
  if (!info) return
  if (!info.isFile()) throw new Error('Expected a regular package file')
  return new TextDecoder('utf-8', { fatal: true }).decode(fs.readFileSync(file))
}

function dependency(manifest: Fields, name: string) {
  for (const section of sections) {
    const value = get(manifest[section], name)
    if (value !== undefined) return value
  }
}

function pnpmInstance(installation: Installation, owner: string, key: string, range: string, target: Instance) {
  const { root, lock } = installation
  const importer = get(lock.importers, relative(root, owner) || '.')
  const ref = importer && dependency(importer, key)
  if (ref?.specifier !== range || typeof ref.version !== 'string') return false
  const {
    directory,
    manifest: { name, version }
  } = target
  if (target.workspace)
    return ref.version.startsWith('link:') && path.resolve(owner, ref.version.slice(5)) === directory
  const id = name + '@' + version
  const snapshot = name === key ? name + '@' + ref.version : ref.version
  if (snapshot !== id && !snapshot.startsWith(id + '(')) return false
  if (!mapping(get(lock.packages, id)) || !mapping(get(lock.snapshots, snapshot))) return false
  // Peer-qualified snapshots with the same base version must not be interchangeable.
  // pnpm leaves a separator for each nested closing peer group.
  let folder = snapshot.replace(/[\\/:*?"<>|#]/g, '+').replace(/\)$/, '').replace(/\)\(|[()]/g, '_')
  const limit = installation.storeLimit
  if (limit !== undefined && (folder.length > limit || folder !== folder.toLowerCase())) {
    folder = folder.slice(0, Math.max(0, limit - 33)) + '_' + hash('sha256', folder, 'hex').slice(0, 32)
  }
  return directory.endsWith(path.sep + path.join(folder, 'node_modules', name))
}

function npmInstance(
  root: string,
  lock: Fields,
  owner: string,
  key: string,
  start: string,
  route: string,
  range: string,
  target: Instance
) {
  const records = lock.packages
  const importer = get(records, relative(root, owner))
  if (!importer || dependency(importer, key) !== range) return false
  const {
    directory,
    manifest: { name, version },
    workspace
  } = target
  // A nearer recorded install contradicts the observed hoisted route.
  for (let dir = start; ; dir = path.dirname(dir)) {
    const nearer = path.join(dir, 'node_modules', key)
    if (nearer === route) break
    if (dir === root || get(records, relative(root, nearer)) !== undefined) return false
  }
  const selected = get(records, relative(root, route))
  if (!mapping(selected)) return false
  if (workspace) {
    if (selected.link !== true || selected.resolved !== relative(root, directory)) return false
  } else if (directory !== route || selected.link) return false
  const record = workspace ? get(records, selected.resolved) : selected
  return (
    mapping(record) &&
    (record.name ?? (workspace ? path.basename(directory) : key)) === name &&
    record.version === version
  )
}

function entry(directory: string, file: string) {
  const route = path.resolve(directory, file)
  if (!inside(directory, route) || !stat(route)?.isFile()) return null
  const physical = fs.realpathSync(route)
  return inside(directory, physical) ? physical : null
}

// A simple main or an exact exports branch is sufficient for a runtime entry.
// Unsupported patterns and conditions leave the entry facet unproved.
function runtimeEntry(target: Instance, suffix: string, options: ts.CompilerOptions, requireMode: boolean) {
  const { directory, manifest } = target
  let file = suffix || manifest.main || 'index.js'
  if (manifest.exports !== undefined) {
    const key = suffix ? './' + suffix : '.'
    file = manifest.exports
    if (mapping(file) && Object.keys(file).some((k) => k.startsWith('.'))) file = get(file, key)
    else if (suffix) return null
    if (mapping(file)) {
      const active = new Set([requireMode ? 'require' : 'import', 'default', ...(options.customConditions ?? [])])
      if (options.moduleResolution !== ts.ModuleResolutionKind.Bundler) {
        active.add('node').add('node-addons')
        if (process.features.require_module) active.add('module-sync')
      }
      file = file[Object.keys(file).find((k) => active.has(k)) ?? '']
    }
    if (typeof file !== 'string' || !file.startsWith('./')) return null
  }
  if (typeof file !== 'string') return null
  const executable = (name: string) =>
    /\.[cm]?js$/.test(name) || (target.workspace && /\.[cm]?ts$/.test(name) && !/\.d\.[cm]?ts$/.test(name))
  const physical = executable(file) && entry(directory, file)
  return physical && executable(physical) ? physical : null
}

export class Packages {
  private readonly manifests = new Map<string, Fields | null>()
  private readonly workspaces = new Set<string>()
  private readonly installations = new Map<string, Installation | null | undefined>()
  private readonly slots = new Map<string, Slot | null | undefined>()
  constructor(
    private readonly root: string,
    readonly inputs: PackageInputs
  ) {
    for (const name of inputs.roots) {
      const dir = path.resolve(root, name)
      if (stat(dir)?.isDirectory()) this.workspaces.add(fs.realpathSync(dir))
    }
  }

  private manifest(dir: string) {
    if (!this.manifests.has(dir)) {
      const file = path.join(dir, 'package.json')
      let value
      try {
        const text = read(file)
        if (text && fs.realpathSync(file) === file) value = JSON.parse(text)
      } catch {
        /* Malformed input cannot establish identity. */
      }
      this.manifests.set(dir, mapping(value) ? value : null)
    }
    return this.manifests.get(dir)
  }

  private readInstallation(root: string): Installation | null | undefined {
    const locks = (this.inputs.locks ??= {})
    try {
      if (!Object.hasOwn(locks, root)) {
        locks[root] = {
          npm: read(path.join(root, 'package-lock.json')),
          pnpm: read(path.join(root, 'pnpm-lock.yaml'))
        }
      }
      const input = locks[root]
      if (!input) return null
      const { npm, pnpm } = input
      if (npm === undefined && pnpm === undefined) return
      if (npm !== undefined && pnpm === undefined) {
        const lock = JSON.parse(npm)
        if (lock?.lockfileVersion === 3 && mapping(lock.packages)) return { root, lock }
      } else if (pnpm !== undefined && npm === undefined) {
        const lock = parse(pnpm, { maxAliasCount: 0 })
        if (lock?.lockfileVersion === '9.0' && mapping(lock.importers)) {
          const modules = read(path.join(root, 'node_modules', '.modules.yaml'))
          const storeLimit = modules === undefined ? undefined : parse(modules, { maxAliasCount: 0 })?.virtualStoreDirMaxLength
          if (storeLimit !== undefined && (!Number.isSafeInteger(storeLimit) || storeLimit < 1)) return null
          return { root, lock, storeLimit }
        }
      }
    } catch {
      // Carry even a decoding failure into the next process without a retry.
      locks[root] = null
    }
    return null
  }

  private installation(owner: string, route: string) {
    let selected: Installation | undefined
    for (let dir = owner; dir === this.root || inside(this.root, dir); dir = path.dirname(dir)) {
      if (!this.installations.has(dir)) this.installations.set(dir, this.readInstallation(dir))
      const candidate = this.installations.get(dir)
      if (candidate === null) return
      if (!candidate) continue
      // Never fall through an incomplete nested installation to a hoisted package.
      if (!selected) {
        if (!inside(dir, route)) return
        selected = candidate
        continue
      }
      // An independent parent installation must not claim this importer or route.
      const { lock } = candidate
      const importer = relative(dir, owner)
      if (lock.lockfileVersion === 3) {
        if (get(lock.packages, importer) !== undefined || get(lock.packages, relative(dir, route)) !== undefined)
          return
      } else if (get(lock.importers, importer) !== undefined) return
    }
    return selected
  }

  private route(start: string, key: string) {
    for (let dir = start; dir === this.root || inside(this.root, dir); dir = path.dirname(dir)) {
      const route = path.join(dir, 'node_modules', key)
      if (fs.lstatSync(route, { throwIfNoEntry: false })) return route
    }
  }

  private selfReference(start: string, key: string): Instance | null | undefined {
    for (let dir = start; dir === this.root || inside(this.root, dir); dir = path.dirname(dir)) {
      if (!stat(path.join(dir, 'package.json'))) continue
      const scope = this.manifest(dir)
      if (!scope) return null
      if (scope.name === key && scope.exports !== undefined)
        return { directory: dir, manifest: scope, workspace: true }
      return
    }
  }

  private slot(start: string, key: string) {
    const id = path.join(start, 'node_modules', key)
    if (!this.slots.has(id)) {
      const route = this.route(start, key)
      // Only an absent route permits a local fallback. An unproved installation blocks it.
      let slot
      if (!route) slot = null
      else if (stat(route)?.isDirectory()) slot = { route, directory: fs.realpathSync(route) }
      this.slots.set(id, slot)
    }
    return this.slots.get(id)
  }

  private select(start: string, key: string) {
    const slot = this.slot(start, key)
    if (!slot) return slot
    if (slot.instance === undefined) slot.instance = this.instance(start, key, slot) ?? null
    return slot.instance ?? undefined
  }

  private instance(start: string, key: string, { route, directory }: Slot) {
    const manifest = this.manifest(directory)
    if (!manifest || typeof manifest.name !== 'string' || packageHead.exec(manifest.name)?.[0] !== manifest.name)
      return
    const workspace = this.workspaces.has(directory)
    if (!workspace && (typeof manifest.version !== 'string' || !manifest.version)) return
    let owner = start
    while (!this.workspaces.has(owner)) {
      if (owner === this.root || !inside(this.root, owner) || stat(path.join(owner, 'package.json'))) return
      owner = path.dirname(owner)
    }
    const importer = this.manifest(owner)
    const range = importer && dependency(importer, key)
    if (typeof range !== 'string' || !range) return
    const alias = /^npm:((?:@[^/]+\/)?[^@]+)(?:@|$)/.exec(range)
    if ((alias?.[1] ?? key) !== manifest.name) return
    const target = { directory, manifest, workspace }
    const installation = this.installation(owner, route)
    if (!installation) return
    const { root: base, lock } = installation
    const root = this.manifest(base)
    if (!root && stat(path.join(base, 'package.json'))) return
    const npm = lock.lockfileVersion === 3
    const overrides = npm ? root?.overrides : root?.pnpm?.overrides
    const override = get(overrides, key)
    if (overrides !== undefined && !mapping(overrides)) return
    // A version-qualified or nested override may affect a direct workspace dependency.
    // Index just the override selectors once, without solving ranges or walking packages.
    if (!installation.uncertainOverrides) {
      installation.uncertainOverrides = new Set()
      const pending = [overrides, lock.overrides]
      while (pending.length) {
        const rules = pending.pop()
        if (!mapping(rules)) continue
        for (const [selector, value] of Object.entries(rules)) {
          // '>' may introduce a pnpm child selector or be a range comparator.
          // Keep every possible package head, including the one before the range.
          for (const part of npm ? [selector] : selector.split('>')) {
            const name = /^(?:@[\w.-]+\/)?[\w.-]+/.exec(part.trim())?.[0]
            if (name && (selector !== name || (rules !== overrides && rules !== lock.overrides))) {
              installation.uncertainOverrides.add(name)
            }
          }
          if (mapping(value)) pending.push(value)
        }
      }
    }
    if (installation.uncertainOverrides.has(key) || installation.uncertainOverrides.has(manifest.name)) return
    if (!npm && get(lock.overrides, key) !== override) return
    // Do not pick versions or evaluate nested manager expressions.
    if (override !== undefined && override !== range && override !== manifest.version) return
    const proved =
      lock.lockfileVersion === 3
        ? npmInstance(base, lock, owner, key, start, route, range, target)
        : pnpmInstance(installation, owner, key, range, target)
    if (proved) return target
  }

  declarations({ root, constraints }: Demand) {
    const dir = path.resolve(this.root, root)
    const directory = stat(dir)?.isDirectory() ? fs.realpathSync(dir) : null
    const manifest = directory && this.manifest(directory)
    if (!directory || !manifest) return { directory }
    const records: Fields = {}
    for (const section of sections) {
      const values = manifest[section]
      if (values !== undefined && !mapping(values)) continue
      const rows = []
      for (const [name, range] of Object.entries(values ?? {})) {
        const rule = get(constraints[section], name)
        let detail
        if (rule && packageHead.exec(name)?.[0] === name) {
          const selected = this.select(directory, name)
          if (selected) {
            const roots = rule.roots.filter((ref: string) => {
              const route = path.resolve(this.root, ref)
              return stat(route)?.isDirectory() && fs.realpathSync(route) === selected.directory
            })
            const file = entry(selected.directory, rule.entry)
            detail = {
              roots,
              manifest: this.paths(path.join(selected.directory, 'package.json')),
              entry: file && relative(this.root, file)
            }
          }
        }
        rows.push([name, range, detail])
      }
      records[section] = rows
    }
    return { directory, name: manifest.name, manifest: this.paths(path.join(directory, 'package.json')), records }
  }

  private paths(file: string) {
    return [file, relative(this.root, file)]
  }

  resolve(
    route: string,
    spec: string,
    lookup: string,
    resolution: { file: string; external: boolean; provider?: ts.PackageId } | null,
    typeOnly: boolean,
    options: ts.CompilerOptions,
    requireMode: boolean,
    entries: Set<string>,
    runtime?: { file: string; external: boolean } | null
  ) {
    const start = path.dirname(route)
    const file = resolution?.file
    const inModules = file && relative(this.root, file).split('/').includes('node_modules')
    const key = packageHead.exec(spec)?.[0]
    const typedModule = typeOnly && resolution?.provider?.name.startsWith('@types/') && !spec.startsWith('@types/')
    if (lookup === 'types' || typedModule) {
      if (!file) return null
      if (!inModules && !resolution.external) return this.paths(file)
      const provider = resolution.provider
      if (!provider || !key || (lookup === 'types' && key !== spec)) return null
      // The compiler names the physical package. The importer and lock use
      // the installation slot, which may be an npm alias or a pnpm link.
      const types = '@types/' + (key.startsWith('@') ? key.slice(1).replace('/', '__') : key)
      const matches = [types, key].filter(name => {
        const slot = this.slot(start, name)
        return slot && inside(slot.directory, file)
      })
      if (matches.length !== 1) return null
      const selected = this.select(start, matches[0])
      if (!selected || selected.manifest.name !== provider.name || selected.manifest.version !== provider.version)
        return null
      if (selected.workspace) return this.paths(file)
      const entry = entries.has('npm:' + provider.name) ? relative(selected.directory, file) : null
      return ['npm', provider.name, entry, selected.directory]
    }
    if (isBuiltin(spec)) {
      if (
        file ||
        (!spec.startsWith('node:') && this.route(start, spec)) ||
        options.moduleResolution === ts.ModuleResolutionKind.Bundler
      )
        return null
      return ['node', spec.replace(/^node:/, '').split('/')[0], null]
    }
    if (runtime !== undefined) {
      if (!file || inModules || !runtime || runtime.external ||
          relative(this.root, runtime.file).split('/').includes('node_modules')) return null
      if (runtime.file !== file) return ['runtime', this.paths(file), this.paths(runtime.file)]
    }
    if (!key) return inModules || !file ? null : this.paths(file)
    // Compiler paths do not rewrite bare Node requests in emitted JavaScript.
    const localAlias = file && !inModules && !resolution.external
    if (localAlias && (typeOnly || options.moduleResolution === ts.ModuleResolutionKind.Bundler))
      return this.paths(file)
    if (!typeOnly && options.moduleResolution !== ts.ModuleResolutionKind.Node10) {
      const self = this.selfReference(start, key)
      if (self === null) return null
      if (self) {
        const runtime = runtimeEntry(self, spec.slice(key.length + 1), options, requireMode)
        return file && runtime === file ? this.paths(file) : null
      }
    }
    const target = this.select(start, key)
    // A local compiler result can also come from baseUrl or the types condition
    // of a package self-reference, even when every paths substitution failed.
    if (
      target === null &&
      localAlias &&
      options.paths &&
      !options.baseUrl &&
      /\.(?:[cm]?ts|tsx)$/.test(file) &&
      !/\.d\.[cm]?ts$/.test(file)
    )
      return this.paths(file)
    if (!target) return null
    const { directory, manifest, workspace } = target
    const selected = file && inside(directory, file)
    if (workspace) {
      if (!file || (!selected && !localAlias)) return null
      if (selected && typeOnly) return this.paths(file)
      if (selected && !localAlias && !manifest.main && !manifest.exports && !/\.d\.[cm]?ts$/.test(file)) {
        return this.paths(file)
      }
      const executable = runtimeEntry(target, spec.slice(key.length + 1), options, requireMode)
      return executable && this.paths(executable)
    }
    if (!selected && !localAlias && (typeOnly || (file && !file.includes(path.sep + '@types' + path.sep))))
      return null
    let physical = null
    if (entries.has('npm:' + manifest.name)) {
      physical = typeOnly ? file : runtimeEntry(target, spec.slice(key.length + 1), options, requireMode)
    }
    return ['npm', manifest.name, physical && relative(directory, physical), directory]
  }
}
