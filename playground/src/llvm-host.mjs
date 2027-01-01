import { decodeBytes } from './host-bytes.mjs';
import { TowerWASI } from './wasi-host.mjs';
import { configureBedrock } from './bootstrap.mjs';
import { foreignArgument, invokeForeign } from './foreign.mjs';
import { platformImports, stdinReader } from './platform.mjs';
import { moduleInputs, moduleDiagnostic } from './module-inputs.mjs';

export const maxRawBytes = 8 * 1024 * 1024;

// LLVM and LLD run in their own WASM instance, with only an in-memory filesystem.
export async function loadLLVM(bytes, log = () => {}, bootstrap, foundation, bedrock,
    {tower, builtins = {}, wasi = new TowerWASI({log})} = {}) {
  const module = bytes instanceof WebAssembly.Module ? bytes : await WebAssembly.compile(bytes);
  const instance = await WebAssembly.instantiate(module, { wasi_snapshot_preview1: wasi.wasiImport });
  wasi.initialize(instance);
  const modules = moduleInputs(instance.exports, {...builtins, bedrock, foundation:foundation ?? bootstrap, tower});
  if (bedrock !== undefined) configureBedrock(instance.exports, bedrock);
  modules.installFoundation(foundation ?? bootstrap);
  const e = instance.exports, decoder = new TextDecoder();
  const canTrace = e.frontend_object_trace_open && e.frontend_object_trace_reads && e.frontend_object_trace_close;
  function string(pointer) {
    const memory = new Uint8Array(e.memory.buffer), end = memory.indexOf(0, pointer);
    if (!pointer || end < 0) throw new Error('Invalid LLVM compiler response');
    return decodeBytes(decoder, memory.subarray(pointer, end));
  }
  function withBytes(bytes, action) {
    const p = e.malloc(bytes.length || 1);
    if (!p) throw new Error('Unable to allocate compiler input');
    try { new Uint8Array(e.memory.buffer).set(bytes, p); return action(p); }
    finally { e.free(p); }
  }
  function objectReceipt(trace, includeRaw = true, captureLargeRaw) {
    if (!e.frontend_object_reads || !e.tw_llvm_check_library_object) return undefined;
    const read = trace ? e.frontend_object_trace_reads : e.frontend_object_reads;
    const owner = trace || modules.environment;
    const size = read(owner,0,0);
    if (!size || size > 64 * 1024) return undefined;
    const p = e.malloc(size);
    if (!p) throw new Error('Unable to allocate compiler read receipt');
    try {
      if (read(owner,p,size) !== size) throw new Error('Compiler read receipt changed');
      const memory = new Uint8Array(e.memory.buffer);
      const reads = memory.slice(p,p+size);
      if (!includeRaw) return {reads, readSize:size, lookupVersion:trace ? 1 : undefined};
      const raw = e.tw_llvm_before();
      const end = memory.indexOf(0,raw);
      if (!raw || end < raw) throw new Error('Missing verified LLVM IR');
      const text = memory.subarray(raw,end+1);
      return {reads,readSize:size,lookupVersion:trace ? 1 : undefined,
        raw:end === raw ? undefined : text.length <= maxRawBytes ? text.slice() : captureLargeRaw?.(text)};
    } finally { e.free(p); }
  }
  const host = {
    module,
    memoryCapacityBytes: () => e.memory.buffer.byteLength,
    configureModules: modules.configure,
    compileTemporalFoundation(project, source, optimize, target) {
      return this.compileTemporalProject(project, source, optimize, 'foundation', target);
    },
    // An object uses the generic temporal profile, whose host reruns a changed
    // decision's code to its join and schedules guest threads itself. A call
    // it cannot track is a compile error; there is no other object profile.
    // Foundation keeps the checked top-level profile the interpreters read.
    compileTemporalProject(project, source, optimize, emit = 'object', target, inputs = {}, executionProfile) {
      const compile = profile => modules.withProject(project,() => this.compile(source,{emit,target,optimize,inputs,executionProfile:profile}));
      if (executionProfile !== undefined) return compile(executionProfile);
      return compile(emit === 'object' ? 'tower.temporal.opcodes.v2' : 'tower.temporal.opcodes.v1');
    },
    // A program with dynamic imports, as an object with reload slots and the
    // manifest its runtime starts from.
    compileDynamicProject(project, source, optimize = true) {
      if (!e.tw_llvm_compile_dynamic) throw new Error('Selected compiler cannot compile dynamic imports');
      return modules.withProject(project, () => this.compile(source, {emit:'object', optimize, dynamic:{}}));
    },
    // One version of a dynamic module for a running program: the manifest the
    // program started with, the module's key and the address of each shared
    // module variable as "name address" lines.
    compileDynamicModule(project, source, {manifest, key, globals, optimize = true}) {
      if (!e.tw_llvm_compile_dynamic_module) throw new Error('Selected compiler cannot compile dynamic imports');
      return modules.withProject(project, () => this.compile(source, {emit:'object', optimize, dynamic:{manifest, key, globals}}));
    },
    dependencies: e.frontend_modules_used_count && e.frontend_modules_used_name ? modules.dependencies : undefined,
    scriptRoots: modules.scriptRoots,
    objectReceipt:() => objectReceipt(),
    sparesObject(receipt,paths,namespaceChanged = false) {
      // A prefix ending at a name boundary is still a syntactically valid list.
      if ((namespaceChanged && (!canTrace || receipt?.lookupVersion !== 1)) || !receipt?.reads || receipt.reads.byteLength !== receipt.readSize || !e.frontend_object_spares) return false;
      const encoder = new TextEncoder();
      return withBytes(receipt.reads,p => paths.every(path =>
        withBytes(encoder.encode(path+'\0'),n => !!e.frontend_object_spares(p,receipt.readSize,n))));
    },
    // The coordinator and ticket validation are Tower code. This object owns
    // only its host handle; artifacts stay in the transport until acceptance.
    createWork(units, workers, revision, profile) {
      const handle = e.compiler_work_create?.(units,workers,revision,profile);
      if (!handle) throw new Error('Unable to create Tower compiler work coordinator');
      let live = handle;
      const requireLive = () => { if (!live) throw new Error('Compiler work is closed'); return live; };
      return {
        next:() => e.compiler_work_next(requireLive()),
        accept:(unit,success) => !!e.compiler_work_accept(requireLive(),unit,revision,profile,success),
        done:() => !!e.compiler_work_done(requireLive()),
        failed:() => e.compiler_work_failed(requireLive()),
        peak:() => e.compiler_work_peak(requireLive()),
        cancel:() => { if (live) e.compiler_work_cancel(live); },
        close:() => { if (live) e.compiler_work_close(live); live = 0; },
      };
    },
    // Link an explicit reactor recipe using Tower's own LLD service. The browser
    // supplies bytes and arguments; language/link policy remains in Tower.
    linkReactor(inputs, args) {
      if (!e.backend_reactor_link) throw new Error('This compiler does not support reactor builds');
      const link = e.backend_link_create();
      if (!link) throw new Error('Unable to allocate reactor linker');
      const text = value => new TextEncoder().encode(value + '\0');
      try {
        for (const [name, data] of Object.entries(inputs)) withBytes(text(name), n => withBytes(data, p => {
          if (!e.backend_link_add_input(link, n, p, data.length)) throw new Error('Invalid reactor input: ' + name);
        }));
        for (const arg of args) withBytes(text(arg), p => e.backend_reactor_argument(link, p));
        if (!e.backend_reactor_link(link)) throw new Error(string(e.backend_reactor_error(link)));
        return new Uint8Array(e.memory.buffer, e.backend_reactor_bytes(link), e.backend_reactor_size(link)).slice();
      } finally { e.backend_link_close(link); }
    },
    compileComputeSymbol(source, {symbol, indexedStorage, locate = false}) {
      if (!e.tw_llvm_compute_symbol) throw Error('Selected compiler lacks checked compute declaration requests');
      const encoder = new TextEncoder(), text = encoder.encode(source);
      const result = withBytes(text, p => withBytes(encoder.encode(symbol + '\0'), n =>
        JSON.parse(string(e.tw_llvm_compute_symbol(p, text.length, modules.environment, n,
          indexedStorage.group, indexedStorage.binding)))));
      if (locate && result.status !== 'error') {
        const {files} = modules.sourceMap();
        const owner = offset => files.find(f => offset >= f.base && offset <= f.base + f.length)?.path;
        return {...result, selectorFile:owner(result.selectorOffset), declarationFile:owner(result.declarationOffset)};
      }
      if (result.status !== 'error') return result;
      if (result.errorOffset === 0xffffffff) return {...result, errorFile:modules.entry, errorOffset:0};
      return moduleDiagnostic(result, modules.sourceMap());
    },
    compileShader(source, {symbol, entry = symbol, stage, deviceEntry = 'main', binding = 0, flipY = true, workgroupSize, indexedStorage, locate = false}) {
      if (!e.tw_llvm_wgsl) throw Error('Selected compiler has no checked WGSL target');
      const explicit = workgroupSize !== undefined;
      if (explicit && (stage !== 'compute' || !Array.isArray(workgroupSize) || workgroupSize.length !== 3 ||
          !Array.from(workgroupSize).every(n => Number.isInteger(n) && n >= 0 && n <= 0xffffffff)))
        throw Error('Expected three unsigned compute workgroup dimensions');
      const indexed = indexedStorage !== undefined;
      if (indexed && (!indexedStorage || !explicit || ![indexedStorage.group, indexedStorage.binding].every(
          n => Number.isInteger(n) && n >= 0 && n <= 0xffffffff)))
        throw Error('Invalid indexed storage descriptor');
      if (indexed && !e.tw_llvm_wgsl_indexed) throw Error('Selected compiler lacks indexed word storage support');
      if (symbol && (explicit || indexed || !e.tw_llvm_graphics_symbol))
        throw Error('Selected compiler lacks the requested graphics declaration profile');
      const emit = symbol ? e.tw_llvm_graphics_symbol : indexed ? e.tw_llvm_wgsl_indexed : explicit ? e.tw_llvm_wgsl_grid : e.tw_llvm_wgsl;
      if (!emit) throw Error('Selected compiler lacks explicit compute workgroup size support');
      const stages = ['compute', 'fragment', 'vertex'];
      if (!stages.includes(stage) || typeof entry !== 'string' || !entry.length || entry.includes('\0') ||
          typeof deviceEntry !== 'string' || deviceEntry.includes('\0') || typeof flipY !== 'boolean' ||
          !Number.isInteger(binding) || binding < 0 || binding > 0xffffffff) throw Error('Invalid WebGPU stage descriptor');
      const encoder = new TextEncoder(), text = encoder.encode(source);
      const result = withBytes(text, p => withBytes(encoder.encode(entry + '\0'), n =>
        withBytes(encoder.encode(deviceEntry + '\0'), d => JSON.parse(string(
          emit(p, text.length, modules.environment, n, stages.indexOf(stage), d, indexed ? indexedStorage.binding : binding, flipY,
            ...(explicit ? workgroupSize : []), ...(indexed ? [indexedStorage.group] : [])))))));
      if (locate && result.status !== 'error') {
        const file = modules.sourceMap().files.find(f => result.declarationOffset >= f.base && result.declarationOffset <= f.base + f.length);
        return {...result,declarationFile:file?.path};
      }
      if (result.status !== 'error') return result;
      if (result.errorOffset === 0xffffffff) return {...result, errorFile:modules.entry, errorOffset:0};
      return moduleDiagnostic(result, modules.sourceMap());
    },
    compile(source, { inputs = {}, driverArgs, emit = 'wasm', library = false, optimize = true, liveIndexedCompute = false, temporal = false, executionProfile = temporal ? (emit === 'object' ? 'tower.temporal.opcodes.v2' : 'tower.temporal.opcodes.v1') : undefined, previousRaw, captureLargeRaw, collect = false, inspect = true, diagnosticLocation = false, target = 'wasm32-unknown-unknown', dynamic } = {}) {
      if (!['wasm', 'object', 'executable', 'foundation'].includes(emit)) throw new Error('Unknown output format: ' + emit);
      if (executionProfile !== undefined && (!['tower.temporal.opcodes.v1','tower.temporal.opcodes.v2'].includes(executionProfile) || !['object','foundation'].includes(emit) || library || liveIndexedCompute))
        throw new Error('Temporal opcodes require a top-level object or Foundation');
      // The checked top-level profile is the Foundation request; an object records with the generic profile.
      if (emit === 'object' && executionProfile === 'tower.temporal.opcodes.v1')
        throw new Error('A temporal object uses tower.temporal.opcodes.v2; tower.temporal.opcodes.v1 requests Foundation');
      const triple = new TextEncoder().encode(target + '\0'), triplePointer = e.malloc(triple.length);
      if (!triplePointer) throw new Error('Unable to allocate target name');
      try {
        new Uint8Array(e.memory.buffer).set(triple, triplePointer);
        if (e.tw_llvm_set_target ? !e.tw_llvm_set_target(triplePointer) : target !== 'wasm32-unknown-unknown') throw new Error('Target is unavailable in this compiler module');
      }
      finally { e.free(triplePointer); }
      e.tw_llvm_clear_inputs();
      for (const [name, data] of Object.entries(inputs)) {
        const filename = new TextEncoder().encode(name + '\0'), bytes = new Uint8Array(data);
        const n = e.malloc(filename.length), p = e.malloc(bytes.length || 1);
        if (!n || !p) { if (n) e.free(n); if (p) e.free(p); throw new Error('Unable to allocate link input'); }
        try {
          new Uint8Array(e.memory.buffer).set(filename, n); new Uint8Array(e.memory.buffer).set(bytes, p);
          if (!e.tw_llvm_add_input(n, p, bytes.length)) throw new Error('Invalid or oversized link input: ' + name);
        } finally { e.free(n); e.free(p); }
      }
      const text = new TextEncoder().encode(source);
      const pointer = e.malloc(text.length || 1);
      if (!pointer) throw new Error('Unable to allocate foundation source memory');
      let trace;
      try {
        new Uint8Array(e.memory.buffer).set(text, pointer);
        const flags = (emit === 'object' ? 1 : 0) | (library ? 2 : 0) | (emit === 'foundation' ? 4 : 0) | (optimize ? 0 : 8) | (liveIndexedCompute ? 16 : 0) | (executionProfile ? 32 : 0) | (executionProfile === 'tower.temporal.opcodes.v2' ? 64 : 0);
        const collectObject = collect && flags === 3 && target === 'wasm32-unknown-unknown';
        if (collectObject && canTrace) trace = e.frontend_object_trace_open(modules.environment);
        let response;
        if (driverArgs) {
          // Copy the offline command's UTF-8 argv after its pointer table.
          const argv = driverArgs.map(arg => new TextEncoder().encode(arg + '\0'));
          const bytes = argv.reduce((size, arg) => size + 4 + arg.length, 0);
          response = withBytes(new Uint8Array(bytes), p => {
            const addresses = new Uint32Array(e.memory.buffer, p, argv.length);
            const memory = new Uint8Array(e.memory.buffer);
            let at = p + addresses.byteLength;
            for (const [index, arg] of argv.entries()) {
              addresses[index] = at;
              memory.set(arg, at);
              at += arg.length;
            }
            return e.tw_llvm_compile_driver(pointer, text.length, modules.environment, argv.length, p);
          });
        } else if (previousRaw && e.tw_llvm_check_library_object && flags === 3 && target === 'wasm32-unknown-unknown') {
          if (!previousRaw.length || previousRaw.at(-1) !== 0) throw new Error('Invalid retained LLVM text');
          response = withBytes(previousRaw,p => e.tw_llvm_check_library_object(pointer,text.length,modules.environment,p));
        } else if (dynamic?.key !== undefined) {
          const encoder = new TextEncoder();
          response = withBytes(encoder.encode(dynamic.manifest + '\0'), m => withBytes(encoder.encode(dynamic.key + '\0'), k =>
            withBytes(encoder.encode(dynamic.globals + '\0'), g => e.tw_llvm_compile_dynamic_module(pointer,text.length,flags,modules.environment,m,k,g))));
        } else if (dynamic) response = e.tw_llvm_compile_dynamic(pointer,text.length,flags,modules.environment);
        else response = e.tw_llvm_compile_options(pointer,text.length,flags,modules.environment);
        const result = JSON.parse(string(response));
        // A Foundation request maps source ranges; only an object carries the selected lowering.
        if (executionProfile && result.status !== 'error' && result.executionProfile !== (emit === 'foundation' ? 'tower.temporal.opcodes.v1' : executionProfile))
          throw new Error('Selected compiler did not emit the requested temporal profile');
        if (result.status === 'reuse-object') return {...result,receipt:collectObject ? objectReceipt(trace,false) : undefined};
        // The native CLI asks Tower for one-based Unicode columns before the
        // joined byte offset is translated to a file-relative editor offset.
        if (result.status === 'error' && diagnosticLocation) return withBytes(new Uint8Array(12), p => {
          const file = string(e.frontend_modules_source_location(modules.environment, result.errorOffset, p, p+4, p+8));
          const [offset, line, column] = new Uint32Array(e.memory.buffer, p, 3);
          return {...result, errorFile:file, errorOffset:offset, errorLine:line, errorColumn:column};
        });
        if (result.status === 'error') return moduleDiagnostic(result, modules.sourceMap());
        if (emit === 'foundation') return {...result, foundation:string(e.tw_llvm_foundation()), before:string(e.tw_llvm_before()), after:string(e.tw_llvm_after())};
        const receipt = collectObject ? objectReceipt(trace, collect !== 'reads', captureLargeRaw) : undefined;
        const inspection = inspect ? {sourceMap:modules.sourceMap(), before:string(e.tw_llvm_before()),
          after:string(e.tw_llvm_after()), disassembly:e.tw_llvm_disassembly ? string(e.tw_llvm_disassembly()) : ''} : undefined;
        return {...result, receipt, ...inspection,
          [result.format === 'object' ? 'object' : result.format === 'wasm' ? 'wasm' : 'binary']: new Uint8Array(e.memory.buffer, e.tw_llvm_bytes(), e.tw_llvm_size()).slice() };
      } finally { if (trace) e.frontend_object_trace_close(trace); e.free(pointer); }
    },
  };
  for (const [name, method] of Object.entries(host)) {
    if (typeof method !== 'function') continue;
    host[name] = (...args) => { try { return method.apply(host, args); } finally { modules.report(); } };
  }
  return host;
}

// This host formats output and reports explicit Tower traps. It does not execute
// the instruction graph; tower_main is the program compiled by LLVM and LLD.
export async function executeWasm(compiled, update = () => {}, { imports = {}, stdin, onBytes, onInstance } = {}) {
  let output = '', pending = '', outputBytes = 0, outputTruncated = false, lastUpdate = performance.now();
  let failure = null;
  const decoder = new TextDecoder();
  function append(text,bytes=new TextEncoder().encode(text).length) {
    if(outputBytes+bytes<=65536){output+=text;pending+=text;outputBytes+=bytes;}else outputTruncated=true;
  }
  imports={...platformImports((stream,data)=>{
    if (stream===1 && outputBytes+data.length<=65536) onBytes?.(data);
    append(decodeBytes(decoder, data,{stream:true}),data.length);
  }),...imports};
  const module = await WebAssembly.compile(compiled.wasm);
  const allowed = new Set(['print', 'trap']);
  const env = {};
  for (const item of WebAssembly.Module.imports(module)) {
    if (item.module === 'tower' && item.kind === 'function' && allowed.has(item.name)) continue;
    if (item.module !== 'env' || item.kind !== 'function' || !Object.hasOwn(compiled.signatures ?? {}, item.name))
      throw new Error(`Unexpected compiled program import: ${item.module}.${item.name}`);
    if (!Object.hasOwn(imports, item.name)) throw new Error(`No implementation registered for external function '${item.name}'`);
    env[item.name] = imports[item.name]?.wasm ?? ((...args) => invokeForeign(imports, item.name, context, args.map((a, i) => {
      const type = compiled.signatures[item.name][i];
      return type === 'f32' || type === 'f64' ? a : foreignArgument(a, type);
    })));
  }
  const context = {
    outputBytes: () => outputBytes,
    stdin: stdinReader(stdin),
    memory: () => new Uint8Array(instance.exports.memory.buffer),
    allocate: size => instance.exports.tower_allocate(size, 1),
    free: pointer => instance.exports.tower_deallocate(pointer),
  };
  const instance = await WebAssembly.instantiate(module, { env, tower: {
    print(kind, bits, pointerBytes) {
      const runtimePrintText = 256, runtimePrintI8 = 12, runtimePrintI16 = 13;
      const value = kind === runtimePrintText ? decodeBytes(new TextDecoder(), context.memory().subarray(Number(bits), Number(bits) + pointerBytes)) :
        kind === 3 ? '0x' + BigInt.asUintN(pointerBytes * 8, bits).toString(16).padStart(pointerBytes * 2, '0') :
        kind === 2 ? bits ? 'true' : 'false' : kind === 0 ? BigInt.asIntN(32, bits) : kind === 6 ? BigInt.asIntN(64, bits) :
        kind === runtimePrintI8 ? BigInt.asIntN(8, bits) : kind === runtimePrintI16 ? BigInt.asIntN(16, bits) : BigInt.asUintN(64, bits);
      const text = String(value) + '\n';
      const raw = new TextEncoder().encode(text);
      if (outputBytes+raw.length<=65536) onBytes?.(raw);
      append(decodeBytes(decoder, raw,{stream:true}),raw.length);
      const now = performance.now();
      if (now - lastUpdate >= 50) { update({ status: 'executing', output: pending, outputTruncated }); pending = ''; lastUpdate = now; }
    },
    trap(message, offset) {
      const bytes = context.memory(), end = bytes.indexOf(0, message);
      failure = { error: end < 0 ? 'Invalid Tower trap message' : decodeBytes(new TextDecoder(), bytes.subarray(message, end)), errorOffset: offset >>> 0 };
      // This aborts the host call, not a language-level exception or WASM EH.
      throw new Error(failure.error);
    },
  } });
  try { instance.exports.tower_main(); }
  catch (error) { if (!failure) failure = { error: error.message, errorOffset: 0 }; }
  append(decodeBytes(decoder, ),0);
  // Native traps carry assembled-module offsets, like frontend errors. Localize
  // using this artifact's snapshot before the caller applies Foundation spans.
  const result = moduleDiagnostic({ status: failure ? 'error' : 'done', error: failure?.error ?? '', errorOffset: failure?.errorOffset ?? 0,
    output: pending, outputTruncated }, compiled.sourceMap);
  if (!failure) onInstance?.(instance);
  update(result);
  return { ...result, output };
}
