// The page side of `import dynamic` (scaffolding/host/dynamic_browser.tower).
// A program with dynamic imports links the runtime archive: the compiler front
// end, the Fast interpreter and the reload runtime. This module gives it its
// installed files, sleeps and native code. The runtime compiles an edited module
// and runs it in Fast at once; for native code it asks the page, which builds a
// WebAssembly module with the LLVM worker that runs on the program's memory and
// stack, places its data in memory it allocates from the program, adds its
// entries to the program's function table and answers.
import {TowerWASI, WASIExit} from './wasi-host.mjs';
import {platformImports, stdinReader} from './platform.mjs';
import {decodeBytes} from './host-bytes.mjs';

export const dynamicRuntimeAsset = 'dynamic-wasm32.a';
const programExports = ['tower_main', 'tower_dynamic_service', 'tower_dynamic_built', 'malloc', 'free', '__stack_pointer',
  'tower.dynamic.runtime'];
// What tower_dynamic_built did with a build.
const builtBusy = 0, builtUnused = 2;

export function linkDynamicProgram(compiler, object, runtime) {
  return compiler.linkReactor({'program.o':object, [dynamicRuntimeAsset]:runtime}, ['tower-wasm-ld', '--no-entry', '--stack-first',
    '-z', 'stack-size=4194304', '--initial-memory=16777216', '--max-memory=268435456', '--export-memory', '--export-table',
    '--growable-table', ...programExports.map(name => '--export=' + name), '--allow-undefined', 'program.o', dynamicRuntimeAsset,
    '-o', 'tower-output.bin']);
}

// The program's installation: project files at the root, language sources in
// share/tower, as the runtime finds them next to the executable at /program.
export function installedFiles(project) {
  const files = new Map();
  for (const {path, text} of project.files ?? []) if (typeof text === 'string') files.set(installedPath(path, project.library), text);
  for (const [name, text] of Object.entries(project.builtins ?? {})) {
    if (typeof text === 'string' && !files.has('share/tower/' + name + '.tower')) files.set('share/tower/' + name + '.tower', text);
  }
  return files;
}

// The installed path of a project file.
export function installedPath(path, library = '.tower') {
  return path.startsWith(library + '/') ? 'share/tower/' + path.slice(library.length + 1) : path;
}

// A module environment path for an installed path.
function environmentPath(path) {
  const relative = path.replace(/^\/+/, '');
  return relative.startsWith('share/tower/') ? '.tower/' + relative.slice('share/tower/'.length) : relative;
}

export function parseBuildRequest(bytes) {
  const decoder = new TextDecoder();
  let at = 0;
  const line = () => {
    const end = bytes.indexOf(10, at);
    if (end < 0) throw new Error('Invalid dynamic build request');
    const text = decoder.decode(bytes.subarray(at, end));
    at = end + 1;
    return text;
  };
  if (line() !== 'tower-dynamic-build 1') throw new Error('Unsupported dynamic build request');
  const request = {globals:[], entries:[], files:[]};
  for (;;) {
    const text = line();
    if (text === 'manifest') { request.manifest = decoder.decode(bytes.subarray(at)); break; }
    const [kind, first, second] = text.split(' ');
    if (kind === 'global') request.globals.push({name:first, address:Number(second)});
    else if (kind === 'entry') request.entries.push({name:first, slot:second});
    else if (kind === 'file') {
      const size = Number(first), path = text.slice(kind.length + first.length + 2);
      request.files.push({path, text:decoder.decode(bytes.subarray(at, at + size))});
      at += size + 1;
    } else if (kind === 'module') request.module = first;
    else request[kind] = Number(first);
  }
  return request;
}

// The lowest and highest addresses a module's active data segments write, and
// whether it has a function table of its own.
function dataExtent(wasm) {
  let at = 8, low = Infinity, high = 0, table = false;
  const unsigned = () => { let value = 0, shift = 0, byte; do { byte = wasm[at++]; value += (byte & 127) * 2 ** shift; shift += 7; } while (byte & 128); return value; };
  const signed = () => {
    let value = 0n, shift = 0n, byte;
    do { byte = wasm[at++]; value |= BigInt(byte & 127) << shift; shift += 7n; } while (byte & 128);
    return Number(byte & 64 ? value - (1n << shift) : value);
  };
  while (at < wasm.length) {
    const id = wasm[at++], size = unsigned(), end = at + size;
    if (id === 4 || id === 9) table = true;
    if (id === 11) {
      for (let count = unsigned(); count > 0; count--) {
        const flags = unsigned();
        if (flags === 1) { at += unsigned(); continue; }
        if (flags === 2) unsigned();
        if (wasm[at++] !== 0x41) throw new Error('Unexpected data segment offset in native module');
        const offset = signed(); at++;
        const length = unsigned();
        low = Math.min(low, offset); high = Math.max(high, offset + length); at += length;
      }
    }
    at = end;
  }
  return {low, high, table};
}

// Build one requested version of a dynamic module: LLVM compiles it for the
// running program, then Tower's linker places its data in memory from
// request.allocate(size), which the build gives back with request.release when
// it fails.
export function buildDynamicModule(compiler, request) {
  const started = performance.now();
  const files = request.files.map(({path, text}) => ({path:environmentPath(path), text}));
  const entry = environmentPath(request.module);
  const root = files.find(file => file.path === entry);
  if (!root) throw new Error('The build request has no source for ' + request.module);
  const compiled = compiler.compileDynamicModule({entry, files, builtins:{}, library:'.tower'}, root.text, {manifest:request.manifest,
    key:request.module, globals:request.globals.map(({name, address}) => name + ' ' + address + '\n').join(''), optimize:request.optimize === 1});
  if (compiled.status === 'error') return {error:compiled.error, errorFile:compiled.errorFile, errorOffset:compiled.errorOffset};
  const link = base => compiler.linkReactor({'module.o':compiled.object}, ['tower-wasm-ld', '--no-entry', '--import-memory',
    '--import-stack-pointer', '--global-base=' + base, ...request.entries.map(({name}) => '--export=' + name), '--allow-undefined',
    'module.o', '-o', 'tower-output.bin']);
  // Measure the data at a scratch base, then place it in memory of that size.
  let wasm = link(1024), extent = dataExtent(wasm), region = 0;
  // Its function values would index its own table, not the program's.
  if (extent.table) return {error:'Native code for ' + request.module + ' cannot call function values yet; it runs in the Fast interpreter'};
  if (extent.high > extent.low) {
    const size = extent.high - extent.low;
    region = request.allocate(size + 16);
    if (!region) return {error:'Out of memory for native code of ' + request.module};
    try {
      wasm = link(Math.ceil(region / 16) * 16);
      extent = dataExtent(wasm);
      if (extent.low < region || extent.high > region + size + 16)
        throw new Error('Native code for ' + request.module + ' moved its data');
    } catch (error) {
      request.release(region);
      return {error:error.message};
    }
  }
  return {wasm, region, entries:request.entries.map(({name}) => name), milliseconds:performance.now() - started};
}

// Sleeps the program asks for through WASI poll_oneoff, as one clock wait.
function pollDuration(view, input, count) {
  let wait = 0;
  for (let i = 0; i < count; i++) {
    const at = input + i * 48;
    if (view.getUint8(at + 8) !== 0) continue;
    const timeout = Number(view.getBigUint64(at + 24, true)) / 1e6, absolute = view.getUint16(at + 40, true) & 1;
    wait = Math.max(wait, absolute ? timeout - (view.getUint32(at + 16, true) === 0 ? Date.now() : performance.now()) : timeout);
  }
  return wait;
}

function pollEvents(view, input, output, count, events) {
  let written = 0;
  for (let i = 0; i < count; i++) {
    const from = input + i * 48, to = output + written * 32;
    for (let b = 0; b < 32; b++) view.setUint8(to + b, 0);
    view.setBigUint64(to, view.getBigUint64(from, true), true);
    view.setUint8(to + 10, view.getUint8(from + 8));
    written++;
  }
  view.setUint32(events, written, true);
}

const blocker = typeof SharedArrayBuffer === 'function' ? new Int32Array(new SharedArrayBuffer(4)) : undefined;

// Open a linked dynamic program; run() runs it. With suspend, sleeps suspend
// the program (JavaScript promise integration), so edits and native code arrive
// while it waits. Without it, sleeps block, or return at once with sleep:
// false, and call onSleep(milliseconds, edit), which can edit files.
// build(request) returns buildDynamicModule's result, or a promise of it.
export async function openDynamicProgram(wasm, {project, environment = {}, stdin, write, imports = {}, build, suspend = false, sleep = true, onSleep}) {
  const files = installedFiles(project);
  const wasi = new TowerWASI({log:() => {}});
  wasi.mountFiles([...files].map(([path, text]) => ({path, text})));
  const encoder = new TextEncoder(), decoder = new TextDecoder();
  const environ = Object.entries(environment).map(([name, value]) => encoder.encode(name + '=' + value + '\0'));
  let instance, runtime = 0, suspended = false, pendingService = false, failure, cancelled = false, wake;
  const builds = [], results = [];
  const memory = () => new Uint8Array(instance.exports.memory.buffer);
  const view = () => new DataView(instance.exports.memory.buffer);
  const text = pointer => { const bytes = memory(), end = bytes.indexOf(0, pointer); return decodeBytes(decoder, bytes.subarray(pointer, end)); };
  const context = {stdin:stdinReader(stdin), memory, outputBytes:() => 0};
  const platform = platformImports((stream, bytes) => write(stream, bytes.slice()));
  const env = {
    platform_write: (stream, pointer, length) => platform.platform_write(context, stream, pointer, length),
    platform_read: (stream, pointer, length) => platform.platform_read(context, stream, pointer, length),
    tower_dynamic_page_started(pointer) { runtime = pointer; pendingService = true; },
    tower_dynamic_page_symbol(name) {
      const value = instance.exports[text(name)];
      return value instanceof WebAssembly.Global ? value.value : 0;
    },
    tower_dynamic_page_foreign(name, signature, words, count, result) {
      const target = foreign(text(name));
      if (!target) return 0;
      const letters = text(signature), data = view(), wide = instance.exports.memory.buffer.byteLength > 0xffffffff;
      const values = [];
      for (let i = 0; i < count; i++) {
        const word = data.getBigUint64(words + i * 8, true), letter = letters[i];
        values.push(letter === 'I' || (letter === 'p' && wide) ? BigInt.asIntN(64, word) : Number(BigInt.asIntN(32, word)));
      }
      const value = target(...values);
      data.setBigUint64(result, BigInt.asUintN(64, typeof value === 'bigint' ? value : BigInt(Math.trunc(Number(value ?? 0)))), true);
      return 1;
    },
    tower_dynamic_page_clock: () => BigInt(Math.round(performance.now() * 1e6)),
    tower_dynamic_page_build(request, length) { builds.push(memory().slice(request, request + length)); },
  };
  for (const [name, value] of Object.entries(imports)) env[name] ??= value.wasm ?? value;
  function foreign(name) {
    const exported = instance.exports[name];
    if (typeof exported === 'function') return exported;
    return typeof env[name] === 'function' && !name.startsWith('tower_dynamic_page_') ? env[name] : undefined;
  }
  const tower = {
    print(kind, bits, pointerBytes) {
      const value = kind === 256 ? decodeBytes(new TextDecoder(), memory().subarray(Number(bits), Number(bits) + pointerBytes)) :
        kind === 3 ? '0x' + BigInt.asUintN(pointerBytes * 8, bits).toString(16).padStart(pointerBytes * 2, '0') :
        kind === 2 ? bits ? 'true' : 'false' : kind === 0 ? BigInt.asIntN(32, bits) : kind === 6 ? BigInt.asIntN(64, bits) :
        kind === 12 ? BigInt.asIntN(8, bits) : kind === 13 ? BigInt.asIntN(16, bits) : BigInt.asUintN(64, bits);
      write(1, encoder.encode(String(value) + '\n'));
    },
    trap(message, offset) {
      failure = {error:text(message), errorOffset:offset >>> 0};
      throw new Error(failure.error);
    },
  };
  function arrive(request, result) {
    results.push({request, result});
    if (suspended) settle();
  }
  function dispatch() {
    while (builds.length) {
      const request = parseBuildRequest(builds.shift());
      request.allocate = size => instance.exports.malloc(size);
      request.release = region => instance.exports.free(region);
      let result;
      try { result = build(request); } catch (error) { result = {error:error.message}; }
      if (typeof result?.then === 'function') result.then(value => arrive(request, value), error => arrive(request, {error:error.message}));
      else results.push({request, result});
    }
  }
  function stage(request, result) {
    const targets = [];
    let ok = !result.error, milliseconds = result.milliseconds ?? 0;
    if (result.error) write(2, encoder.encode(`${result.errorFile ?? request.module}: ${result.error}\n`));
    else {
      try {
        const started = performance.now();
        const module = new WebAssembly.Module(result.wasm);
        const moduleImports = {env:{memory:instance.exports.memory, __stack_pointer:instance.exports.__stack_pointer}, tower};
        for (const item of WebAssembly.Module.imports(module)) {
          if (item.module === 'env' && (item.name === 'memory' || item.name === '__stack_pointer')) continue;
          const target = item.kind === 'function' ? item.module === 'tower' ? tower[item.name] : foreign(item.name) : undefined;
          if (!target) throw new Error(`native code needs ${item.module}.${item.name}, which the program does not provide`);
          (moduleImports[item.module] ??= {})[item.name] = target;
        }
        const loaded = new WebAssembly.Instance(module, moduleImports);
        const table = instance.exports.__indirect_function_table;
        for (const name of result.entries) {
          const index = table.grow(1);
          table.set(index, loaded.exports[name]);
          targets.push(index);
        }
        milliseconds += performance.now() - started;
      } catch (error) {
        write(2, encoder.encode(`${request.module}: ${error.message}\n`));
        ok = false;
      }
    }
    const words = ok ? instance.exports.malloc(Math.max(4, targets.length * 4)) : 0;
    if (words) targets.forEach((index, i) => view().setUint32(words + i * 4, index, true));
    return {targets, words, milliseconds:BigInt(Math.round(milliseconds))};
  }
  // A Fast call can delay publication. Retry only the handoff, keeping the
  // same instance, table entries and diagnostic across service calls.
  function settle() {
    while (results.length) {
      const job = results[0], {request, result} = job;
      job.staged ??= stage(request, result);
      const {targets, words, milliseconds} = job.staged;
      const used = instance.exports.tower_dynamic_built(runtime, request.build, words ? 1 : 0, words, words ? targets.length : 0, milliseconds);
      if (used === builtBusy) return;
      if (words) instance.exports.free(words);
      // DynamicBuilt.Unused means none of these new entries reached a slot.
      // Published code can still be running or have escaped as a function.
      if (used === builtUnused) {
        for (const index of targets) instance.exports.__indirect_function_table.set(index, null);
        if (result.region) request.release(result.region);
      }
      results.shift();
      // A finished build can ask for the next one.
      dispatch();
    }
  }
  function service() {
    if (!runtime) return;
    if (pendingService) pendingService = !instance.exports.tower_dynamic_service(runtime);
    dispatch();
    settle();
  }
  // Edit an installed file while the program runs. The runtime compiles it at
  // its next service: now if the program waits, else at its next sleep.
  function edit(path, value) {
    files.set(path, value);
    // A new file needs new folders, which closes the program's open files.
    if (!wasi.writeFile(path, value)) wasi.mountFiles([...files].map(([name, text]) => ({path:name, text})));
    pendingService = true;
    if (suspended) service();
  }
  const wasiImport = {...wasi.wasiImport,
    environ_sizes_get(count, size) {
      view().setUint32(count, environ.length, true);
      view().setUint32(size, environ.reduce((n, bytes) => n + bytes.length, 0), true);
      return 0;
    },
    environ_get(pointers, buffer) {
      let at = buffer;
      environ.forEach((bytes, i) => { view().setUint32(pointers + i * 4, at, true); memory().set(bytes, at); at += bytes.length; });
      return 0;
    },
    poll_oneoff(input, output, count, events) {
      const wait = pollDuration(view(), input, count);
      pollEvents(view(), input, output, count, events);
      if (cancelled) throw new Error('Execution cancelled');
      if (!suspend) {
        onSleep?.(wait, edit);
        service();
        if (sleep && wait > 0 && blocker) Atomics.wait(blocker, 0, 0, wait);
        return 0;
      }
      service();
      suspended = true;
      return new Promise((resolve, reject) => {
        const timer = setTimeout(() => { suspended = false; wake = undefined; resolve(0); }, Math.max(0, wait));
        wake = () => { clearTimeout(timer); suspended = false; wake = undefined; reject(new Error('Execution cancelled')); };
      });
    },
  };
  if (suspend) wasiImport.poll_oneoff = new WebAssembly.Suspending(wasiImport.poll_oneoff);
  const module = await WebAssembly.compile(wasm);
  instance = await WebAssembly.instantiate(module, {env, tower, wasi_snapshot_preview1:wasiImport});
  wasi.initialize(instance);
  return {
    edit,
    // Stop the program at its next sleep, or now if it waits.
    cancel() { cancelled = true; wake?.(); },
    async run() {
      let exitCode;
      try { await (suspend ? WebAssembly.promising(instance.exports.tower_main) : instance.exports.tower_main)(); }
      catch (error) {
        if (error instanceof WASIExit) exitCode = error.code;
        else failure ??= {error:error.message, errorOffset:0};
      }
      return {status:failure ? 'error' : 'done', ...failure, exitCode};
    },
  };
}
