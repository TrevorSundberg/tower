// Node supplies argv, file I/O and process creation. The driver is Tower Wasm.
// Compilation uses the editor's exact Wasm compiler, resources and linkers.
import {spawnSync} from 'node:child_process';
import {readFileSync, readdirSync, realpathSync, statSync, mkdtempSync, writeFileSync, renameSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {basename, dirname, isAbsolute, join, relative, resolve, sep} from 'node:path';
import {gunzipSync} from 'node:zlib';
import {loadLLVM} from './llvm-host.mjs';
import {TowerWASI} from './wasi-host.mjs';
import {targets, targetInputs, processInputs} from './targets.mjs';

// One invocation per process. Keep the paths the compiler actually reads,
// including the runtime and import libraries selected by targetInputs.
const compilerInputs = new Set();
function asset(name) {
  const file = new URL(name, import.meta.url);
  compilerInputs.add(file);
  return readFileSync(file);
}
function overlaps(file, destination) {
  const info = statSync(file, {bigint:true, throwIfNoEntry:false});
  return info && info.dev === destination.dev && info.ino === destination.ino;
}
function protectCompiler(destination) {
  const launcher = new URL(process.platform === 'win32' ? '../tower.cmd' : '../tower', import.meta.url);
  // JS imports are loaded by Node itself, outside the asset reader.
  const scripts = readdirSync(import.meta.dirname).filter(name => name.endsWith('.mjs'));
  for (const file of [launcher, new URL('../toolchain.json', import.meta.url), process.execPath, ...compilerInputs, ...scripts.map(name => join(import.meta.dirname, name))]) {
    if (overlaps(file, destination)) throw new Error('Refusing to replace the Tower compiler');
  }
}
const decoder = new TextDecoder('utf-8', {fatal:true});
async function argumentsFromTower(args) {
  let invocation, project, processes = false;
  const flags = [], links = [], resources = [];
  const string = ptr => {
    const bytes = new Uint8Array(memory.buffer);
    return decoder.decode(bytes.subarray(ptr, bytes.indexOf(0, ptr)));
  };
  const {instance} = await WebAssembly.instantiate(asset('driver.wasm'), {env:{
    message: ptr => { invocation = string(ptr); },
    argument: (name, ptr) => {
      const key = string(name), value = ptr ? string(ptr) : undefined;
      if (key === '--project-root') project = value;
      else if (key === '--process') processes = true;
      else if (key === '--unit' || key === '--link') links.push({unit:key === '--unit', path:value});
      else if (key === '--embed-text') resources.push(value);
      else { flags.push(key); if (ptr) flags.push(value); }
    },
    request: (source, output, target, run, ...args) => {
      const [emit, entry, shell, before, after] = args.map(ptr => ptr ? string(ptr) : undefined);
      const browser = string(target) === 'browser' ? {emit, entry, shell, before, after} : undefined;
      const profile = string(target);
      const machine = profile === 'wasip1' ? {...targets.wasm, triple:'wasm32-wasip1'}
        : browser ? targets.wasm : targets[profile];
      invocation = {source:string(source), output:string(output), target:machine, run, browser,
        project, processes, flags, links, resources, emit:browser ? undefined : emit};
    }
  }});
  const {memory, driver_entry} = instance.exports;
  const values = [...args, process.platform, process.arch, decoder.decode(asset('version.txt')).trim()]
    .map(value => Buffer.from(value + '\0'));
  const size = values.reduce((n, bytes) => n + 4 + bytes.length, 0);
  // One extra copy of any source argument always fits in the second half.
  const base = memory.grow(Math.ceil(2 * size / 65536)) * 65536;
  const pointers = new Uint32Array(memory.buffer, base, values.length);
  let next = base + pointers.byteLength;
  for (const [i, bytes] of values.entries()) {
    pointers[i] = next;
    new Uint8Array(memory.buffer, next, bytes.length).set(bytes);
    next += bytes.length;
  }
  const status = driver_entry(args.length, base, ...pointers.slice(args.length), next);
  if (status) throw new Error(invocation);
  return invocation;
}

// Copy just the source modules requested by the compiler into its virtual drive.
// WASI checks parent traversal. Also confine symlinks and Windows paths.
class Project extends TowerWASI {
  constructor(root) {
    super({log:console.error});
    this.root = realpathSync(root);
    this.imports = new Set();
  }
  path(...args) {
    const path = super.path(...args);
    if (this.files.has(path) || !path.endsWith('.tower') || /[\\:]/.test(path)) return path;
    try {
      const file = realpathSync(join(this.root, path));
      const local = relative(this.root, file);
      if (local === '..' || local.startsWith('..' + sep) || isAbsolute(local)) return path;
      const stat = statSync(file);
      if (!stat.isFile()) return path;
      if (stat.size > 64 * 1024 * 1024) throw new Error(path + ' exceeds the 64 MiB module limit');
      this.files.set(path, {...this.node(4), data:readFileSync(file)});
      this.imports.add(file);
    } catch (error) {
      if (error.code !== 'ENOENT' && error.code !== 'ENOTDIR') throw error;
    }
    return path;
  }
}

// Use the SDK writer compiled with its matching bridge and await runtime.
// The instance owns every allocation until one output has been written.
async function browserOutput(options, result, destination) {
  const {emit, entry, shell, before, after} = options;
  if (entry && !result.exports.includes(entry)) throw new Error('No defined export fn for browser --entry ' + entry);
  if (entry && !result.browserEntries.includes(entry))
    throw new Error('Browser --entry expects zero or one u32 parameter and a u32 or void result: ' + entry);
  const {instance} = await WebAssembly.instantiate(asset('targets/browser.wasm'));
  const e = instance.exports;
  e.tower_main();
  function put(bytes) {
    const ptr = e.browser_alloc(bytes.length);
    if (!ptr) throw new Error('Cannot allocate memory for browser output');
    new Uint8Array(e.memory.buffer, ptr, bytes.length).set(bytes);
    return ptr;
  }
  function file(path) {
    if (!path) return [0, 0];
    if (destination && overlaps(path, destination))
      throw new Error('Browser output overlaps input: ' + path);
    const data = readFileSync(path);
    if (data.includes(0)) throw new Error('NUL in browser input: ' + path);
    decoder.decode(data); // Validate UTF-8 without changing the supplied bytes.
    return [put(data), data.length];
  }
  const out = e.browser_pack(put(Buffer.from(emit + '\0')), entry ? put(Buffer.from(entry + '\0')) : 0,
    put(result.wasm), result.wasm.length, ...file(shell), ...file(before), ...file(after));
  const memory = new Uint8Array(e.memory.buffer);
  if (!out) {
    const ptr = e.browser_error();
    throw new Error(decoder.decode(memory.subarray(ptr, memory.indexOf(0, ptr))));
  }
  const [ptr, size] = new Uint32Array(e.memory.buffer, out, 2);
  return memory.subarray(ptr, ptr + size);
}

function systemInput(paths) {
  for (const path of paths) {
    try {
      const bytes = readFileSync(path);
      compilerInputs.add(path);
      return bytes;
    }
    catch (error) { if (error.code !== 'ENOENT' && error.code !== 'ENOTDIR') throw error; }
  }
  throw new Error('Missing system linker input. Tried ' + paths.join(', '));
}

// Each compilation unit owns a separate module environment and LLVM state.
// The read boundary defaults to the entry directory, even for --unit.
async function translate(module, builtins, {source, output, target, project, flags, emit}, inputs, destination) {
  const root = realpathSync(project ?? dirname(resolve(source)));
  const entry = project ? relative(root, realpathSync(source)).split(sep).join('/') : basename(source);
  if (!entry || entry === '..' || entry.startsWith('../') || isAbsolute(entry))
    throw new Error('Source is outside --project-root: ' + source);
  const text = decoder.decode(readFileSync(source));
  const wasi = new Project(root);
  const compiler = await loadLLVM(module, console.error,
    builtins.foundation, builtins.foundation, builtins.bedrock, {tower:builtins.tower, builtins, wasi});
  compiler.configureModules({entry});
  // Send every compilation through the common Tower parser. Keep the file
  // after all generated options so a leading dash always stays literal.
  const driverArgs = ['--target', target.triple, '-o', output, ...flags, '--emit', emit ?? 'executable', '--', source];
  const result = compiler.compile(text, {target:target.triple, emit:'executable', inputs, driverArgs, inspect:false, diagnosticLocation:true});
  if (result.status === 'error') {
    const file = result.errorFile || entry;
    throw new Error(join(project ?? dirname(source), file) + ':' + (result.errorLine || 1) + ':' + (result.errorColumn || 1) + ': ' + result.error);
  }
  if (destination && [...wasi.imports].some(file => overlaps(file, destination)))
    throw new Error('Refusing to replace a Tower source file');
  const [dynamic] = compiler.scriptRoots();
  if (dynamic) {
    throw new Error('The portable compiler cannot reload ' + join(project ?? dirname(source), dynamic) + '. Use the Playground or the native compiler for import dynamic.');
  }
  return result;
}

async function compile(options) {
  const {source, output, target, run, browser, flags, resources, links, processes, emit} = options;
  const destination = run ? undefined : statSync(output, {bigint:true, throwIfNoEntry:false});
  function distinct(path) {
    if (destination && overlaps(path, destination))
      throw new Error('Output overlaps input: ' + path);
  }
  distinct(source);
  const shader = emit === 'wgsl-module' || emit === 'glsl-module';
  if (!run && /\.tower$/i.test(output) && (!shader || (destination &&
      !/^\/\/ Generated by towerc? --emit (?:wgsl|glsl)-module /.test(readFileSync(output, 'utf8')))))
    throw new Error('Refusing to replace a Tower source file');
  for (const input of resources) {
    const split = input.indexOf('=');
    if (split < 1 || split === input.length - 1) throw new Error('--embed-text requires NAME=FILE');
    const path = input.slice(split + 1);
    distinct(path);
    const data = readFileSync(path);
    if (data.includes(0)) throw new Error('NUL in embedded text: ' + path);
    flags.push('--embed-text', input.slice(0, split + 1) + new TextDecoder('utf-8', {fatal:true, ignoreBOM:true}).decode(data));
  }
  const builtins = JSON.parse(decoder.decode(asset('builtin-sources.json')));
  const module = await WebAssembly.compile(gunzipSync(asset('tower-cross.wasm.gz')));
  const inputs = processes ? await processInputs(target, asset, systemInput) : emit ? {} : await targetInputs(target, asset);
  for (const [i, {unit, path}] of links.entries()) {
    distinct(path);
    const name = 'input-' + i + (unit ? '.o' : '-' + basename(path).replace(/[^a-zA-Z0-9_.-]/g, '_'));
    inputs[name] = unit ? (await translate(module, builtins, {...options, source:path, emit:'object',
      flags:[...flags, '--library']}, {}, destination)).object : readFileSync(path);
  }
  const result = await translate(module, builtins, options, inputs, destination);
  const bytes = browser ? await browserOutput(browser, result, destination)
    : result.binary ?? result.wasm ?? result.object;
  if (destination) protectCompiler(destination);
  const folder = mkdtempSync(join(run ? tmpdir() : dirname(resolve(output)), '.tower-'));
  try {
    const executable = join(folder, basename(output));
    writeFileSync(executable, bytes, {mode:browser || emit ? 0o644 : 0o755, flag:'wx'});
    if (!run) return renameSync(executable, output);
    const child = spawnSync(executable, [], {stdio:'inherit'});
    if (child.error) throw child.error;
    process.exitCode = child.status ?? 1;
  } finally {
    // Windows holds a program for a moment after its end, above all one that it translates for Arm.
    rmSync(folder, {recursive:true, force:true, maxRetries:10});
  }
}

try {
  const invocation = await argumentsFromTower(process.argv.slice(2));
  if (typeof invocation === 'string') console.log(invocation);
  else await compile(invocation);
} catch (error) {
  console.error('tower: ' + error.message);
  process.exitCode = 1;
}
