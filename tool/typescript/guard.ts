import fs from 'node:fs'
import path from 'node:path'
import {createHash} from 'node:crypto'
import {registerHooks, syncBuiltinESMExports} from 'node:module'
import child from 'node:child_process'

const request = JSON.parse(fs.readFileSync(0, 'utf8'))
const {root, phase, limit, output, indexLimit, resultLimit} = request
const entry = './' + phase + '.cjs'
const entryPath = path.join(__dirname, entry)
const original: Record<string, Function> = {...fs} as any
const rows = new Map<string, {payload: string, conflict: number}>()
let remaining = limit
let ok = true

function deny(): never {
  ok = false
  throw new Error('Refused guarded operation')
}

function record(key: string, resolved: string, hops: string[][], value: unknown) {
  const payload = JSON.stringify([resolved, hops, value])
  const prior = rows.get(key)
  if (prior) {
    if (prior.payload !== payload) {
      prior.conflict = 1
      deny()
    }
    return
  }
  // Both delimiters, two commas, one conflict digit and the line feed.
  const cost = Buffer.byteLength(key) + Buffer.byteLength(payload) + 6
  if (cost > remaining) deny()
  remaining -= cost
  rows.set(key, {payload, conflict: 0})
}

const attributes: Record<string, Record<string, unknown>> = {
  existsSync: {}, accessSync: {mode: 0},
  statSync: {throwIfNoEntry: true}, lstatSync: {throwIfNoEntry: true},
  readdirSync: {encoding: 'utf8', withFileTypes: false},
  realpathSync: {encoding: 'utf8'}, native: {encoding: 'utf8'},
  readlinkSync: {encoding: 'utf8'}, readFileSync: {encoding: null}
}

function optionsFor(op: string, arg: unknown) {
  const options = {...attributes[op]}
  if (arg === undefined) return options
  if (op === 'accessSync' && (arg === 0 || arg === fs.constants.R_OK)) return {mode: arg}
  if (typeof arg === 'string') arg = {encoding: arg}
  if (!arg || typeof arg !== 'object' || Object.getPrototypeOf(arg) !== Object.prototype) deny()
  for (const [key, value] of Object.entries(arg)) {
    if (!Object.hasOwn(options,key)) deny()
    if (key === 'encoding') {
      if (value !== 'utf8' && value !== 'utf-8' && !(value === null && op === 'readFileSync')) deny()
      options.encoding = value ? 'utf8' : null
    } else if (typeof value === 'boolean' && key !== 'mode') options[key] = value
    else deny()
  }
  return options
}

// Tools can also use forward slashes on Windows.
function nativeSeparators(file: string) {
  return path.sep === '\\' ? file.replaceAll('/', path.sep) : file
}

function within(base: string, file: string) {
  return file === base || file.startsWith(base + path.sep)
}

// Stat probes report a synthetic miss for ancestors of the inspected root
// and for adapter-listed suffixes below them. Local paths still require replay.
function closedSearch(file: string) {
  if (within(root,file)) return false
  if (file === path.parse(root).root || root.startsWith(file + path.sep)) return true
  return request.closedSearchSuffixes.some((suffix: string) =>
    file.endsWith(path.sep + suffix) && root.startsWith(file.slice(0, -suffix.length)))
}

function kind(item: fs.Stats | fs.Dirent) {
  if (item.isFile()) return 'file'
  if (item.isDirectory()) return 'directory'
  if (item.isSymbolicLink()) return 'link'
  return deny()
}

// On Windows Dart FileStat adds execute bits by kind and extension.
// libuv supplies only the read/write bits of the same attributes.
function replayMode(info: fs.Stats, resolved: string) {
  const mode = info.mode & 0o777
  if (path.sep === '\\' && (info.isDirectory() || /\.(exe|com|bat|cmd)$/i.test(resolved))) {
    return mode | 0o111
  }
  return mode
}

// FileStat uses whole milliseconds. Node 26 keeps the exact fraction in
// mtimeInstant, but derives its seconds from a possibly rounded-up mtimeMs.
// Choose the second nearest the reported time with that exact fraction.
function modifiedMillis(info: fs.Stats) {
  const instant = info.mtimeInstant as {epochMilliseconds: number}
  const fraction = instant.epochMilliseconds % 1000
  return Math.round((info.mtimeMs - fraction) / 1000) * 1000 + fraction
}

// Resolve each hop before inspecting the next segment, including dangling links.
function inspect(op: string, file: string, hops: string[][]) {
  let current = root
  const parts = path.relative(root,file).split(path.sep).filter(Boolean).reverse()
  let info
  do {
    const next = parts.pop()
    if (next) current = path.join(current,next)
    info = original.lstatSync(current, {throwIfNoEntry:false})
    if (!info) return {resolved:path.join(current,...parts.reverse()), info}
    if (info.isSymbolicLink()) {
      if (!parts.length && (op === 'readlinkSync' || op === 'lstatSync')) break
      const target = original.readlinkSync(current)
      hops.push([current,target])
      const destination = path.resolve(current,'..',target)
      // Only leading parent segments may be folded before checking links.
      const segments = nativeSeparators(target).split(path.sep)
      if (!segments.at(-1) || segments.at(-1) === '.') deny()
      while (segments[0] === '..') segments.shift()
      if (hops.length > 40 || !within(root,destination) || segments.includes('..')) deny()
      parts.push(...path.relative(root,destination).split(path.sep).filter(Boolean).reverse())
      current = root
      if (!parts.length) info = original.lstatSync(current)
    } else if (parts.length && !info.isDirectory()) deny()
  } while (parts.length)
  return {resolved:current, info}
}

let internal = false
function wholeFile(file: string) {
  internal = true
  try { return original.readFileSync(file) as Buffer }
  finally { internal = false }
}

function access(op: string, file: string, arg: unknown, ...extra: unknown[]) {
  if (typeof file !== 'string' || extra.length) deny()
  // Source reads use the same receipt and conflict checks as raw file reads.
  const sourceRead = op === 'readSource'
  if (sourceRead) op = 'readFileSync'
  file = nativeSeparators(file)
  // Record the same canonical route Dart replays. Never fold parent hops:
  // walking through a symlink can change which parent they denote.
  file = file.replaceAll(path.sep + '.' + path.sep, path.sep)
  if (!path.isAbsolute(file) || path.normalize(file) !== file) deny()
  const directory = file.endsWith(path.sep) && file !== path.parse(file).root
  if (directory) {
    if (!['statSync', 'native', 'realpathSync', 'readdirSync'].includes(op)) deny()
    file = file.slice(0, -1)
  }
  if (within(__dirname,file)) {
    if (sourceRead) deny()
    if (op === 'readFileSync') return arg ? wholeFile(file).toString('utf8') : wholeFile(file)
    return original[op](file,arg)
  }
  // A tool may detect case sensitivity by swapping the case of its own filename.
  if (op === 'statSync' && file.toLowerCase() === entryPath.toLowerCase()) {
    return original.statSync(file, {throwIfNoEntry:false})
  }
  const options = optionsFor(op,arg)
  const key = JSON.stringify([op,file,options])
  const hops: string[][] = []
  let resolved = file
  let result, value
  try {
    if (op === 'statSync' && options.throwIfNoEntry === false && closedSearch(file)) {
      record(key,file,[],'closed')
      return undefined
    }
    if (!within(root,file)) deny()
    const route = inspect(op,file,hops)
    resolved = route.resolved
    const info = route.info
    if (directory && info && !info.isDirectory()) deny()
    if (!info) {
      value = 'missing'
      result = op === 'existsSync' ? false : undefined
    } else if (op === 'readFileSync') {
      if (!info.isFile() || info.size > request.fileLimit) deny()
      const bytes = wholeFile(resolved)
      value = createHash('sha256').update(bytes).digest('hex')
      if (sourceRead) result = {text: bytes.toString('utf8'), hash: value}
      else result = options.encoding ? bytes.toString('utf8') : bytes
    } else if (op === 'readdirSync') {
      const entries: fs.Dirent[] = original.readdirSync(resolved,{withFileTypes:true})
      entries.sort((a,b)=>a.name < b.name ? -1 : a.name > b.name ? 1 : 0)
      value = entries.map(item=>[item.name,kind(item)])
      result = options.withFileTypes ? entries : entries.map(item=>item.name)
    } else if (op === 'statSync' || op === 'lstatSync') {
      result = info
      value = info.isSymbolicLink() ? ['link',original.readlinkSync(resolved)] :
        [kind(info),info.size,replayMode(info,resolved),modifiedMillis(info)]
    } else if (op === 'accessSync' || op === 'existsSync') {
      result = original[op](resolved,options.mode)
      value = kind(info)
    } else {
      result = op === 'native' ? fsRealpathNative(resolved) : original[op](resolved)
      value = op === 'readlinkSync' ? ['link',result] : result
    }
  } catch {
    record(key,resolved,hops,'refused')
    deny()
  }
  record(key,resolved,hops,value)
  if (value === 'missing' && op !== 'existsSync' && options.throwIfNoEntry !== false) {
    throw Object.assign(new Error('Missing input'),{code:'ENOENT'})
  }
  return result
}

const fsRealpathNative = fs.realpathSync.native
let index: number | undefined
let written = 0
function descriptor(op:string, args:any[]) {
  if (internal) return original[op](...args)
  if (phase !== 'index') deny()
  if (op === 'openSync' && index === undefined && args[0] === output && args[1] === 'w' && args.length === 2) {
    return index = original.openSync(output,'wx',0o600)
  }
  if (index === undefined || index < 0 || args[0] !== index) deny()
  if (op === 'close' && args.length === 1) {
    original.closeSync(index)
    index = -1
    return
  }
  if (op !== 'writeSync' || args.length !== 2 || !(args[1] instanceof Uint8Array)) deny()
  written += args[1].length
  if (written > indexLimit || original.writeSync(index,args[1]) !== args[1].length) deny()
  return args[1].length
}

// The loader admits only the selected phase bundle and these built-ins. Stock
// workspace commands import child_process, but none of its operations run.
declare const guardBuiltins: string[]
const builtin = new Set(guardBuiltins)
function disableFunctions(mod: Record<string, unknown>) {
  for (const name of Object.keys(mod)) if (typeof mod[name] === 'function') mod[name] = deny
}
disableFunctions(child)
if (builtin.has('worker_threads')) disableFunctions(process.getBuiltinModule('worker_threads'))
registerHooks({resolve(specifier,context,next) {
  if (specifier === entry) return next(entryPath, context)
  if (!builtin.has(specifier.replace(/^node:/,''))) deny()
  return next(specifier,context)
}})
for (const [name,fn] of Object.entries(original)) {
  if (typeof fn !== 'function') continue
  const handler = Object.hasOwn(attributes,name) ? access.bind(null,name) :
    ['openSync','readSync','closeSync','writeSync','close'].includes(name) ?
      (...args:unknown[])=>descriptor(name,args) : deny
  ;(fs as any)[name] = handler
}
Object.defineProperty(fs,'promises',{get:deny})
;(fs.realpathSync as any).native = access.bind(null,'native')
syncBuiltinESMExports()
process.getBuiltinModule = deny
process.dlopen = deny
globalThis.fetch = deny
process.env = {}
console.log = console.error
const send = process.stdout.write.bind(process.stdout)
process.stdout.write = deny

function runPhase() {
  switch (phase) {
    case 'admission': return require('./admission.js').run(request)
    case 'index': return require('./index.js').run(request)
    case 'profile': return require('./profile.js').run(request, access.bind(null,'readSource'))
    default: return deny()
  }
}

async function execute() {
  let encoded = 'null'
  try {
    // Indexers can start discovery at process.cwd().
    if (phase === 'index') process.chdir(root)
    const result = await runPhase()
    encoded = JSON.stringify(result ?? null)
    if (Buffer.byteLength(encoded) > resultLimit || (phase === 'index' && index !== -1)) deny()
  } catch {
    ok = false
  }
  for (const [key,{payload,conflict}] of rows) send('['+key+','+payload+','+conflict+']\n')
  send('{"receipts":'+rows.size+',"ok":'+ok+',"result":'+(ok ? encoded : 'null')+'}')
}
void execute()
