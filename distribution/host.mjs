// Node supplies argv, file I/O and process creation. The driver is Tower Wasm.
// Compilation uses the editor's exact Wasm compiler, resources and linkers.
import {spawnSync} from 'node:child_process';
import {readFileSync, realpathSync, statSync, mkdtempSync, writeFileSync, renameSync, rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {basename, dirname, isAbsolute, join, relative, resolve, sep} from 'node:path';
import {gunzipSync} from 'node:zlib';
import {loadLLVM} from './llvm-host.mjs';
import {TowerWASI} from './wasi-host.mjs';
import {targets, targetInputs} from './targets.mjs';

const asset = name => readFileSync(new URL(name, import.meta.url));
const decoder = new TextDecoder('utf-8', {fatal:true});
async function argumentsFromTower(args) {
  let invocation;
  const string = ptr => {
    const bytes = new Uint8Array(memory.buffer);
    return decoder.decode(bytes.subarray(ptr, bytes.indexOf(0, ptr)));
  };
  const {instance} = await WebAssembly.instantiate(asset('driver.wasm'), {env:{
    message: ptr => { invocation = string(ptr); },
    request: (source, output, target, run) => {
      invocation = {source:string(source), output:string(output), target:targets[string(target)], run};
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
    } catch (error) {
      if (error.code !== 'ENOENT' && error.code !== 'ENOTDIR') throw error;
    }
    return path;
  }
}

async function compile({source, output, target, run}) {
  const entry = basename(source), root = dirname(resolve(source));
  const text = decoder.decode(readFileSync(source));
  const wasi = new Project(root);
  const builtins = JSON.parse(decoder.decode(asset('builtin-sources.json')));
  const compiler = await loadLLVM(gunzipSync(asset('tower-cross.wasm.gz')), console.error,
    builtins.foundation, builtins.foundation, builtins.bedrock, {tower:builtins.tower, builtins, wasi});
  compiler.configureModules({entry});
  const inputs = await targetInputs(target, asset);
  const result = compiler.compile(text, {target:target.triple, emit:'executable', inputs, diagnosticLocation:true});
  if (result.status === 'error') {
    const file = result.errorFile || entry;
    throw new Error(join(dirname(source), file) + ':' + (result.errorLine || 1) + ':' + (result.errorColumn || 1) + ': ' + result.error);
  }
  const [dynamic] = compiler.scriptRoots();
  if (dynamic) {
    throw new Error('The portable compiler cannot reload ' + join(dirname(source), dynamic) + '. Use the Playground or the native compiler for import dynamic.');
  }
  if (!run && (resolve(source) === resolve(output) || /\.tower$/i.test(output))) {
    throw new Error('Refusing to replace a Tower source file');
  }
  const folder = mkdtempSync(join(run ? tmpdir() : dirname(resolve(output)), '.tower-'));
  try {
    const executable = join(folder, basename(output));
    writeFileSync(executable, result.binary ?? result.wasm, {mode:0o755, flag:'wx'});
    if (!run) return renameSync(executable, output);
    const child = spawnSync(executable, [], {stdio:'inherit'});
    if (child.error) throw child.error;
    process.exitCode = child.status ?? 1;
  } finally {
    rmSync(folder, {recursive:true, force:true});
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
