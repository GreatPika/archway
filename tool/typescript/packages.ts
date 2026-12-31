import { hash } from 'node:crypto'
import fs from 'node:fs'
import { isBuiltin } from 'node:module'
import path from 'node:path'
import { parse, parseAllDocuments } from 'yaml'
import ts from 'typescript'

type Fields = Record<string, unknown>
type Manifest = Fields & { name: string }
type Instance = { directory: string; manifest: Manifest; workspace: boolean }
type Resolution = { file: string; external: boolean; provider?: ts.PackageId }
type Slot = { route: string; directory: string; instance?: Instance | null }
type Lock = { npm?: string; pnpm?: string }
type Installation = { root: string; lock: Fields; storeLimit?: number; workspaceOverrides?: Fields; uncertainOverrides?: Set<string> }
type Demand = { root: string; constraints: Record<string, Record<string, { roots: string[]; entry: string }>> }
export type PackageInputs = { roots: string[]; locks?: Record<string, Lock | null> }
const sections = ['optionalDependencies', 'dependencies', 'devDependencies', 'peerDependencies']
const packageHead = /^(?:@[\w-][\w.-]*\/)?[\w-][\w.-]*(?=\/|$)/
const stat = (file: string) => fs.statSync(file, { throwIfNoEntry: false })
const relative = (root: string, file: string) => path.relative(root, file).split(path.sep).join('/')
const inside = (root: string, file: string) => file.startsWith(root + path.sep)
const mapping = (value: unknown): value is Fields => !!value && typeof value === 'object' && !Array.isArray(value)
const get = (obj: unknown, key: string) => (mapping(obj) && Object.hasOwn(obj, key) ? obj[key] : undefined)

function named(manifest: Fields | null | undefined): manifest is Manifest {
  return !!manifest && typeof manifest.name === 'string' && packageHead.exec(manifest.name)?.[0] === manifest.name
}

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

function pnpmLock(text: string) {
  const documents = parseAllDocuments(text)
  if (documents.length > 2 || documents.some(doc => doc.errors.length)) return
  const locks: unknown[] = documents.map(doc => doc.toJS({ maxAliasCount: 0 }))
  // pnpm can prefix the project lock with its own tool installation.
  // Never select between competing project importers.
  if (locks.length === 2) {
    const tools = locks[0]
    if (!mapping(tools) || tools.lockfileVersion !== '9.0' || !mapping(tools.importers)) return
    const root = get(tools.importers, '.')
    if (Object.keys(tools.importers).length !== 1 || !mapping(root) || !mapping(root.packageManagerDependencies) ||
        Object.keys(root).some(key => key !== 'packageManagerDependencies' && key !== 'configDependencies')) return
  }
  const lock = locks.at(-1)
  if (mapping(lock) && lock.lockfileVersion === '9.0' && mapping(lock.importers)) return lock
}

function pnpmInstance(installation: Installation, owner: string, key: string, range: string, target: Instance) {
  const { root, lock } = installation
  const importer = get(lock.importers, relative(root, owner) || '.')
  const ref = mapping(importer) && dependency(importer, key)
  if (!mapping(ref) || ref.specifier !== range || typeof ref.version !== 'string') return false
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
  if (!mapping(importer) || dependency(importer, key) !== range) return false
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
  const record = workspace ? get(records, relative(root, directory)) : selected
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

function runtimeConditions(options: ts.CompilerOptions) {
  return options.moduleResolution === ts.ModuleResolutionKind.Bundler
    ? options.customConditions ?? []
    : ['node', 'node-addons', ...(process.features.require_module ? ['module-sync'] : [])]
}

// A nested condition with no match resumes its parent. A blocked or
// unsupported target stops selection, even if a later default exists.
function branchTarget(value: unknown, active: Set<string>, keys?: string[]): string | null | undefined {
  if (!mapping(value)) return typeof value === 'string' && value.startsWith('./') ? value : null
  keys ??= Object.keys(value)
  // Node rejects array-index keys in condition objects.
  if (keys.some(k => String(Number(k) >>> 0) === k && k !== '4294967295')) return null
  for (const key of keys) {
    if (!active.has(key)) continue
    const result = branchTarget(value[key], active)
    if (result !== undefined) return result
  }
}

function packageTarget(map: unknown, key: string, options: ts.CompilerOptions, requireMode: boolean) {
  const active = new Set([requireMode ? 'require' : 'import', 'default', ...runtimeConditions(options)])
  const prefix = key[0]
  if (!mapping(map)) return key === '.' ? branchTarget(map, active) : null
  const keys = Object.keys(map)
  if (!keys.some(k => k.startsWith(prefix))) return key === '.' ? branchTarget(map, active, keys) : null
  if (!keys.every(k => k.startsWith(prefix))) return null
  if (Object.hasOwn(map, key)) return branchTarget(map[key], active)
  // Node prefers the longest pattern base, then the longest matching trailer.
  const patterns = keys.filter(k => k.includes('*')).sort((a, b) =>
    b.indexOf('*') - a.indexOf('*') || b.length - a.length)
  for (const pattern of patterns) {
    const [head, tail, extra] = pattern.split('*')
    if (extra !== undefined || !key.startsWith(head) || !key.endsWith(tail) || key.length < pattern.length) continue
    const match = key.slice(head.length, key.length - tail.length)
    return branchTarget(map[pattern], active)?.replaceAll('*', () => match)
  }
}

// Reverse only a proved output path. Compiler extension substitution alone
// would also accept src/a.js when the project emits out/a.js.
function mappedSource(spec: string, scope: { dir: string; manifest: Fields },
  options: ts.CompilerOptions, requireMode: boolean) {
  const internal = spec.startsWith('#')
  const key = internal ? spec : '.' + spec.slice(String(scope.manifest.name).length)
  const target = packageTarget(internal ? scope.manifest.imports : scope.manifest.exports, key, options, requireMode)
  if (!target || /[\\?#%]/.test(target) || target.slice(2).split('/').some(s => !s || s === '.' || s === '..' || s === 'node_modules'))
    return null
  const file = path.resolve(scope.dir, target)
  if (/\.d\.[cm]?[jt]s$/.test(file)) return null
  if (/\.(?:[cm]?ts|tsx)$/.test(file)) return entry(scope.dir, target) === file ? file : null
  if (!/\.(?:[cm]?js|jsx)$/.test(file) || options.emitDeclarationOnly || options.outFile) return null
  let source = file
  if (options.outDir) {
    const outDir = path.resolve(options.outDir)
    if (!options.rootDir || !inside(outDir, file)) return null
    source = path.resolve(options.rootDir, path.relative(outDir, file))
  }
  const candidates = []
  if (!source.endsWith('.jsx')) candidates.push(source.replace(/js$/, 'ts'))
  if (source.endsWith(options.jsx === ts.JsxEmit.Preserve ? '.jsx' : '.js'))
    candidates.push(source.replace(/jsx?$/, 'tsx'))
  const matches = candidates.filter(name => inside(scope.dir, name) && stat(name)?.isFile())
  return matches.length === 1 && fs.realpathSync(matches[0]) === matches[0] ? matches[0] : null
}

function runtimeEntry(target: Instance, suffix: string, options: ts.CompilerOptions, requireMode: boolean) {
  const { directory, manifest } = target
  const file = manifest.exports === undefined
    ? suffix || (manifest.main ?? 'index.js')
    : packageTarget(manifest.exports, suffix ? './' + suffix : '.', options, requireMode)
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
      let value: unknown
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
        const lock: unknown = JSON.parse(npm)
        if (mapping(lock) && lock.lockfileVersion === 3 && mapping(lock.packages)) return { root, lock }
      } else if (pnpm !== undefined && npm === undefined) {
        const lock = pnpmLock(pnpm)
        if (lock) {
          const modules = read(path.join(root, 'node_modules', '.modules.yaml'))
          const settings: unknown = modules === undefined ? {} : parse(modules, { maxAliasCount: 0 })
          if (!mapping(settings)) return null
          const storeLimit = settings.virtualStoreDirMaxLength
          if (storeLimit !== undefined && (typeof storeLimit !== 'number' || !Number.isSafeInteger(storeLimit) || storeLimit < 1)) return null
          const workspace = read(path.join(root, 'pnpm-workspace.yaml'))
          const config: unknown = workspace === undefined ? {} : parse(workspace, { maxAliasCount: 0 }) ?? {}
          if (!mapping(config)) return null
          const workspaceOverrides = config.overrides
          if (workspaceOverrides !== undefined && !mapping(workspaceOverrides)) return null
          return { root, lock, storeLimit, workspaceOverrides }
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

  private packageScope(start: string) {
    for (let dir = start; dir === this.root || inside(this.root, dir); dir = path.dirname(dir)) {
      if (!stat(path.join(dir, 'package.json'))) continue
      const scope = this.manifest(dir)
      if (!scope) return null
      return { dir, manifest: scope }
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
    if (!named(manifest)) return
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
    if (!this.acceptsOverrides(installation, key, manifest, range)) return
    const proved =
      lock.lockfileVersion === 3
        ? npmInstance(base, lock, owner, key, start, route, range, target)
        : pnpmInstance(installation, owner, key, range, target)
    if (proved) return target
  }

  private acceptsOverrides(installation: Installation, key: string, manifest: Manifest, range: string) {
    const { root: base, lock } = installation
    const root = this.manifest(base)
    if (!root && stat(path.join(base, 'package.json'))) return false
    const npm = lock.lockfileVersion === 3
    const overrides = npm ? root?.overrides : get(root?.pnpm, 'overrides')
    if (overrides !== undefined && !mapping(overrides)) return false
    const workspace = installation.workspaceOverrides
    const declared = get(overrides, key)
    const configured = get(workspace, key)
    if (declared !== undefined && configured !== undefined && declared !== configured) return false
    const override = declared === undefined ? configured : declared
    // A version-qualified or nested override may affect a direct workspace dependency.
    // Index just the override selectors once, without solving ranges or walking packages.
    if (!installation.uncertainOverrides) {
      installation.uncertainOverrides = new Set()
      const sources = [overrides, workspace, lock.overrides]
      const pending = [...sources]
      while (pending.length) {
        const rules = pending.pop()
        if (!mapping(rules)) continue
        for (const [selector, value] of Object.entries(rules)) {
          // '>' may introduce a pnpm child selector or be a range comparator.
          // Keep every possible package head, including the one before the range.
          for (const part of npm ? [selector] : selector.split('>')) {
            const name = /^(?:@[\w.-]+\/)?[\w.-]+/.exec(part.trim())?.[0]
            if (name && (selector !== name || !sources.includes(rules))) {
              installation.uncertainOverrides.add(name)
            }
          }
          if (mapping(value)) pending.push(value)
        }
      }
    }
    if (installation.uncertainOverrides.has(key) || installation.uncertainOverrides.has(manifest.name)) return false
    if (!npm && get(lock.overrides, key) !== override) return false
    // Do not pick versions or evaluate nested manager expressions.
    if (override !== undefined && override !== range && override !== manifest.version) return false
    return true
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
      const rules = constraints[section]
      for (const [name, range] of Object.entries(values ?? {})) {
        const rule = rules && Object.hasOwn(rules, name) ? rules[name] : undefined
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

  isStaticResource(route: string, spec: string) {
    if (!/^\.\.?\//.test(spec) || !/\.(css|svg)$/.test(spec) || /[\\?#%]/.test(spec)) return false
    // Do not collapse parent steps through an intermediate alias.
    if (spec.replace(/^(?:\.\.?\/)+/, '').split('/').includes('..')) return false
    const file = path.resolve(path.dirname(route), spec)
    return inside(this.root, file) && stat(file)?.isFile() && fs.realpathSync(file) === file
  }

  private paths(file: string) {
    return [file, relative(this.root, file)]
  }

  private typeProvider(start: string, key: string, file: string, provider: ts.PackageId, entries: Set<string>) {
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
    return ['npm', provider.name, entry, selected.directory, provider.version]
  }

  resolve(
    route: string,
    spec: string,
    lookup: string,
    resolution: Resolution | null,
    typeOnly: boolean,
    options: ts.CompilerOptions,
    requireMode: boolean,
    entries: Set<string>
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
      if (!provider || !key) return null
      return this.typeProvider(start, key, file, provider, entries)
    }
    const builtin = isBuiltin(spec)
    if (spec.startsWith('node:') && !builtin) return null
    if (builtin) {
      // An explicit protocol proves the requested builtin, not the bundler's runtime.
      if (file || (!spec.startsWith('node:') &&
          (options.moduleResolution === ts.ModuleResolutionKind.Bundler || this.route(start, spec)))) return null
      return ['node', spec.replace(/^node:/, '').split('/')[0], null]
    }
    const localAlias = file && !inModules && !resolution.external
    if (!typeOnly) {
      const internal = spec.startsWith('#')
      const scope = key || internal ? this.packageScope(start) : undefined
      if (scope === null) return null
      if (internal || (scope && scope.manifest.name === key && scope.manifest.exports !== undefined)) {
        if (!scope || !file || inModules) return null
        const executable = mappedSource(spec, scope, options, requireMode)
        if (!executable || relative(this.root, executable).split('/').includes('node_modules')) return null
        return executable === file ? this.paths(file) : ['runtime', this.paths(file), this.paths(executable)]
      }
    }
    if (!key) return inModules || !file ? null : this.paths(file)
    if (localAlias && (typeOnly || options.moduleResolution === ts.ModuleResolutionKind.Bundler))
      return this.paths(file)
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
    const suffix = spec.slice(key.length + 1)
    const selected = file && inside(directory, file)
    if (workspace) {
      if (!file || (!selected && !localAlias)) return null
      if (selected && typeOnly) return this.paths(file)
      if (selected && !localAlias && !manifest.main && !manifest.exports && !/\.d\.[cm]?ts$/.test(file)) {
        return this.paths(file)
      }
      const executable = runtimeEntry(target, suffix, options, requireMode)
      if (!executable) return null
      return executable === file ? this.paths(file) : ['runtime', this.paths(file), this.paths(executable)]
    }
    if (!selected && !localAlias && (typeOnly || (file && !file.includes(path.sep + '@types' + path.sep))))
      return null
    let physical = null
    if (entries.has('npm:' + manifest.name)) {
      physical = typeOnly ? file : runtimeEntry(target, suffix, options, requireMode)
    }
    const named = ['npm', manifest.name, physical && relative(directory, physical), directory, manifest.version]
    return localAlias ? ['runtime', this.paths(file), named] : named
  }
}
