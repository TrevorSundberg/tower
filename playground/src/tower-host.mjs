import {graphInputDisplay} from './graph-input.mjs';
import {projectExecutionTrace} from './foundation-source.mjs';
import { decodeBytes } from './host-bytes.mjs';
import { compilerThreads } from './compiler-threads.mjs';
import { TowerWASI } from './wasi-host.mjs';
import { configureFoundation, configureBedrock } from './bootstrap.mjs';
import { foreignArgument, foreignResult, invokeForeign } from './foreign.mjs';
import { platformImports, stdinReader } from './platform.mjs';
import { moduleInputs, moduleDiagnostic } from './module-inputs.mjs';
import { sourceFileOffset } from './offsets.mjs';

// The trace transport owns this freshly decoded snapshot. Resolve both ends
// against the immutable module receipt from the corresponding compilation.
export function locateSourceTrace(trace, map) {
  const files = map?.files ?? [];
  const locate = span => locateSpan(span, files);
  for (const row of trace.rows) {
    row.span = locate(row.span);
    if ('body' in row) row.body = locate(row.body);
  }
  for (const call of trace.calls) call.site = locate(call.site);
  return trace;
}

function locateSpan(span, files) {
  if (!span) return null;
  const file = files.find(f => f.base <= span.start && span.end <= f.base + f.length);
  return file ? {...span,file:file.path,start:sourceFileOffset(file,span.start),end:sourceFileOffset(file,span.end)} : null;
}

/** The only module which knows about Wasm pointers and the C ABI. */
export async function loadTower(bytes, log = () => {}, bootstrap, foundation, bedrock, { imports = {}, tower, builtins = {}, project, moduleAliases, threads = {} } = {}) {
  const available = {...platformImports((stream, data, context) => context.output(data,stream)),...imports};
  const wasi = new TowerWASI({ log });
  const stdinReaders = new Map();
  let outputEffects, traceStdout;
  const executionImports = new Map();
  const module = bytes instanceof WebAssembly.Module ? bytes : await WebAssembly.compile(bytes);
  const foreignCall = (handle, request) => {
      try {
        const {name, args, types, pointerBytes, returnType} = JSON.parse(string(request));
        const context = {
          outputBytes() {
            if (!exports.tw_exec_output_count) throw new Error('This compiler lacks the script stdout offset service');
            return exports.tw_exec_output_count(handle);
          },
          pointerBytes,
          returnType,
          stdin: stdinReaders.get(handle),
          memory: () => new Uint8Array(exports.memory.buffer, exports.tw_exec_memory(handle), exports.tw_exec_memory_size(handle)),
          workerBuffer(pointer, length, prefix) {
            if (!exports.tw_exec_worker_memory || !Number.isSafeInteger(pointer) || !Number.isSafeInteger(length)
                || pointer < 0 || length < 0 || pointer > 0xffffffff || length > 0xffffffff) return null;
            if (prefix) length = Math.min(length, exports.tw_exec_worker_remaining(handle, pointer));
            const address = exports.tw_exec_worker_memory(handle, pointer, length) >>> 0;
            // Mapping a new range may have grown the Wasm memory.
            return address ? new Uint8Array(exports.memory.buffer, address, length) : null;
          },
          allocate: size => exports.tw_exec_allocate(handle, size),
          free: pointer => exports.tw_exec_deallocate(handle, Number(pointer)),
          output: (bytes,stream) => {
            const copy=bytes.slice(), pointer=exports.tw_alloc(copy.length || 1);
            if(!pointer)throw new Error('Unable to allocate host output');
            try {
              const capture = outputEffects && (stream === 2 || (traceStdout && stream === 1 && name === 'platform_write'));
              const first = capture && exports.tw_exec_pending_output_size(handle);
              const displayStart = capture && stream === 1 ? exports.tw_exec_output_count(handle) : undefined;
              new Uint8Array(exports.memory.buffer).set(copy,pointer);
              exports.tw_exec_output(handle,pointer,copy.length);
              if (capture) {
                const end = exports.tw_exec_pending_output_size(handle);
                if (end > first) outputEffects.push({first,end,displayStart});
              }
            } finally { exports.tw_free(pointer); }
          },
        };
        return foreignResult(invokeForeign(executionImports.get(handle) ?? available, name, context, args.map((a, i) => foreignArgument(a, types[i], pointerBytes))), returnType);
      } catch (error) {
        withSource(error.message, (pointer, length) => { exports.tw_exec_fail(handle, pointer, length); return 1; }); return 0n;
      }
    };
  const transport = await compilerThreads(module, threads);
  let instance;
  try {
    instance = await WebAssembly.instantiate(module, { wasi_snapshot_preview1: wasi.wasiImport,
      wasi: transport?.wasi, tower_host: {call: foreignCall}, env: {tw_foreign_call: foreignCall, ...transport?.env} });
    transport?.attach(instance);
    wasi.initialize(instance);
  } catch (error) { transport?.close(); throw error; }
  const exports = instance.exports;
  let modules;
  try {
    modules = moduleInputs(exports, {...builtins, bedrock, foundation:foundation ?? bootstrap, tower}, project, moduleAliases);
    if (exports.tw_abi_version() !== 3) throw new Error('Unsupported Tower IDE ABI');
    if (bedrock !== undefined) configureBedrock(exports, bedrock);
    modules.installFoundation(bootstrap);
    if (foundation !== undefined) configureFoundation(exports, foundation);
  } catch (error) { transport?.close(); throw error; }
  const decoder = new TextDecoder('utf-8', { fatal: true });
  const outputDecoders = new Map();
  const sourceMaps = new Map();
  function remember(handle) { sourceMaps.set(handle, modules.sourceMap()); return handle; }
  function string(pointer) {
    const memory = new Uint8Array(exports.memory.buffer);
    const end = memory.indexOf(0, pointer);
    if (!pointer || end === -1) throw new Error('Invalid response from Tower');
    return decodeBytes(decoder, memory.subarray(pointer, end));
  }
  function withSource(source, action, failure = Error) {
      transport?.check();
      const bytes = new TextEncoder().encode(source);
      if (bytes.length > 8 * 1024 * 1024) throw failure('Compilation source limit is 8 MiB');
      const pointer = exports.tw_alloc(bytes.length + 1);
      if (!pointer) throw failure('Unable to allocate source memory');
      try {
        new Uint8Array(exports.memory.buffer).set(bytes, pointer);
        const result = action(pointer, bytes.length);
        if (!result) throw new Error(string(exports.tw_last_error()));
        return result;
      } finally {
        if (transport?.failed()) transport.close();
        else exports.tw_free(pointer);
      }
  }
  let closed = false;
  const close = () => {
    if (closed) return;
    closed = true;
    transport?.close();
    outputDecoders.clear(); sourceMaps.clear(); stdinReaders.clear(); executionImports.clear();
  };
  const host = {
    exports,
    close,
    configureModules: modules.configure,
    inputReceipt: modules.inputReceipt,
    openGraphInput(handle, sourceRevision, {fast = false, projectSpan, traceLimit = 4096} = {}) {
      const backendName = fast ? 'Fast' : 'Graph';
      if (!exports.tw_exec_graph_temporal_preview || !exports.tw_exec_graph_temporal_trace)
        throw new Error(`Selected ${backendName} compiler lacks whole-program temporal stdin`);
      const name = fast ? 'tw_exec_fast_opcode_enable' : 'tw_exec_graph_opcode_enable';
      const enable = exports[name];
      if (!enable) throw new Error('Selected compiler lacks '+name);
      if (!enable(handle, sourceRevision))
        throw new Error('Cannot enable temporal stdin on this execution');
      let accepted, pending, running;
      function executionSite(span) {
        const located = locateSpan(span, sourceMaps.get(handle).files);
        return projectSpan ? projectSpan(located,0) ?? projectSpan(located,1) : located;
      }
      function cancel() {
        if ((running || pending) && !exports.tw_exec_graph_temporal_cancel(handle))
          throw new Error(`Cannot cancel temporal ${backendName} candidate`);
        running = undefined; pending = undefined;
      }
      function acceptDisplayed() {
        if (!exports.tw_exec_graph_temporal_accept(handle)) throw new Error('Cannot acknowledge displayed temporal result');
        accepted = pending; pending = undefined;
      }
      function rejection(message) {
        const error = new Error(message);
        if (accepted) error.graphInputRejected = {version:2,sourceRevision,acceptedRevision:accepted.id};
        return error;
      }
      function readPage(table, first, count, input) {
        const limit = table === 'rows' ? 128 : table === 'edges' || table === 'dispatches' ? 512 : 0;
        if (!limit || !Number.isInteger(first) || first < 0 || first > 0xffffffff ||
            !Number.isInteger(count) || count < 1 || count > limit) throw new Error('Invalid opcode page');
        const candidate = input !== undefined;
        const read = exports['tw_exec_graph_opcode_' + (candidate ? 'preview_' : '') + table];
        if (!read) throw new Error(`Selected ${backendName} compiler lacks opcode page ${table}`);
        const ptr = candidate ? read(handle,sourceRevision,input,first,count) : read(handle,first,count);
        if (!ptr) throw new Error('Opcode page is unavailable for the requested revision');
        const items = JSON.parse(string(ptr));
        if (table === 'rows') {
          for (const row of items) row.source = executionSite(row.source);
        }
        return items;
      }
      function matches(displayed) {
        if (displayed == null) return !accepted;
        return displayed === accepted?.id || displayed === pending?.id;
      }
      return {
        matches,
        supportsSplice:!!exports.tw_exec_graph_temporal_splice,
        inspectCandidate({sourceRevision: source, inputId, table, first, count}) {
          if (source !== sourceRevision || !pending || inputId !== pending.id)
            throw new Error('No matching prepared opcode revision');
          const items = readPage(table,first,count,inputId);
          return {version:2,sourceRevision,inputId,table,first,items};
        },
        inspect({sourceRevision: source, displayedStreamId, table, first, count}) {
          if (source !== sourceRevision || displayedStreamId == null || running || !matches(displayedStreamId))
            throw new Error('No matching displayed opcode revision');
          const input = pending?.id === displayedStreamId ? displayedStreamId : undefined;
          const items = readPage(table,first,count,input);
          return {version:2,sourceRevision,displayedStreamId,table,first,items};
        },
        begin(stdin, id, displayed, replacement) {
          if (!Number.isInteger(id) || id < 1 || id > 0xffffffff || !matches(displayed))
            throw rejection('Invalid temporal input or displayed revision');
          if (replacement) {
            const size = n => Number.isInteger(n) && n >= 0 && n <= 0xffffffff;
            if (displayed == null || replacement.base !== displayed || typeof replacement.text !== 'string' ||
                !size(replacement.offset) || (replacement.removed !== undefined && !size(replacement.removed)))
              throw rejection('Invalid byte splice for the displayed temporal revision');
            if (!exports.tw_exec_graph_temporal_splice && typeof stdin !== 'string')
              throw rejection('This compiler requires a complete stdin image');
          }
          if (pending && pending.id === displayed) acceptDisplayed();
          else cancel();
          const direct = replacement && accepted && accepted.id === replacement.base && exports.tw_exec_graph_temporal_splice;
          withSource(direct ? replacement.text : stdin ?? '', (data,size) => {
            const began = direct ? exports.tw_exec_graph_temporal_splice(handle,sourceRevision,accepted.id,id,replacement.offset,replacement.removed ?? size,data,size)
              : exports.tw_exec_graph_temporal_begin(handle,sourceRevision,id,data,size);
            if (!began)
              throw rejection(`Cannot begin temporal ${backendName} input (stale identity, input limit or allocation failure)`);
            return 1;
          }, rejection);
          running = id;
          if (!exports.tw_exec_graph_temporal_trace(handle,traceLimit)) throw rejection(`Cannot start temporal ${backendName} source trace`);
        },
        step(id, budget) {
          if (running === undefined || running !== id) throw rejection('No matching running temporal input');
          const status = exports.tw_exec_graph_temporal_step(handle,budget);
          if (status === 1) return;
          if (status === 3) {
            const message = string(exports.tw_exec_graph_temporal_error(handle));
            cancel();
            throw rejection(message);
          }
          if (status !== 2) throw new Error(`Missing temporal ${backendName} candidate`);
          const ptr = accepted && exports.tw_exec_graph_temporal_preview_changes
            ? exports.tw_exec_graph_temporal_preview_changes(handle,accepted.id)
            : exports.tw_exec_graph_temporal_preview(handle);
          if (!ptr) throw rejection(`Cannot prepare completed temporal ${backendName} receipt`);
          const receipt = JSON.parse(string(ptr));
          if (receipt.backend !== (fast ? 'fast' : 'graph')) throw rejection('Unexpected temporal interpreter');
          if (receipt.version !== 2 || receipt.revision !== sourceRevision || receipt.input !== id)
            throw rejection(`Unexpected ${backendName} opcode receipt version or revision`);
          let output, text;
          if (receipt.outputBase !== undefined) {
            if (receipt.outputBase !== accepted?.id || receipt.outputBytes !== accepted.bytes.length)
              throw rejection('Missing base for reusable temporal output');
            output = accepted.bytes; text = accepted.text;
          } else {
            const data = exports.tw_exec_graph_temporal_preview_output(handle);
            if (!data && receipt.outputBytes) throw rejection(`Missing temporal ${backendName} output`);
            output = new Uint8Array(exports.memory.buffer,data,receipt.outputBytes).slice();
            text = new TextDecoder().decode(output);
          }
          const trace = host.sourceTrace(handle);
          if (trace.revision !== id) throw rejection(`Unexpected ${backendName} opcode trace revision`);
          trace.opcodeVersion = receipt.version;
          if (projectSpan) projectExecutionTrace(trace,projectSpan);
          if (receipt.writeBase !== undefined) {
            if (receipt.writeBase !== accepted?.id) throw rejection('Missing base for reusable temporal writes');
            receipt.writes = accepted.writes;
          } else {
            for (const write of receipt.writes) write.span = executionSite(write.span);
          }
          for (const change of receipt.changes) {
            if (change.previousSpan) change.previousSpan = executionSite(change.previousSpan);
          }
          receipt.rewindSource = executionSite(receipt.rewindSource);
          const {display,stream} = graphInputDisplay(receipt,trace,output,accepted,accepted?.id,text);
          pending = {...display,id,text}; running = undefined;
          // A trap is this revision's result. The engine keeps its history,
          // so the next edit repairs from it like any other revision.
          const trap = receipt.trap;
          const result = {status:trap ? 'error' : 'done',error:trap ? trap.message : '',output:text,
            steps:receipt.reexecuted,outputTruncated:receipt.truncated};
          return {stream,trace,opcodeReceipt:receipt,
            result:trap ? moduleDiagnostic({...result,errorOffset:trap.offset},sourceMaps.get(handle)) : result};
        },
        discardRunning() { if (running) cancel(); }
      };
    },
    openScript(namespace) {
      const owner = exports.ide_script_open(namespace);
      if (!owner) throw new Error('Cannot allocate script controller');
      let sourceMap;
      const result = () => ({
        generation:exports.ide_script_generation(owner).toString(), entries:exports.ide_script_entries(owner) >>> 0,
        value:exports.ide_script_value(owner) >>> 0, compilations:exports.ide_script_compilations(owner) >>> 0,
      });
      const published = () => ({
        generation:exports.ide_script_generation(owner).toString(), value:exports.ide_script_current_value(owner) >>> 0,
        compilations:exports.ide_script_compilations(owner) >>> 0,
      });
      const invoke = action => {
        let receipt;
        try {
          action(ok => {
            receipt = result();
            if (!ok) receipt.error = string(exports.tw_last_error());
            return 1;
          });
          return receipt;
        } catch (error) { return {...published(), error:error.message}; }
      };
      return {
        published,
        beginTrace(revision) {
          if (!exports.ide_script_trace_begin && revision) throw new Error('Script runtime lacks Graph history tracing');
          exports.ide_script_trace_begin?.(owner, revision);
        },
        trace() {
          const snapshot = JSON.parse(string(exports.ide_script_trace(owner)));
          if (!snapshot) throw new Error('No Graph trace on the selected script history');
          return locateSourceTrace(snapshot, sourceMap);
        },
        close:() => exports.ide_script_close(owner),
        publish(path, source, input, traced = false) {
          const result = invoke(done => withSource(path + '\0', name =>
            withSource(source, (data, length) => withSource(input, (seed, size) =>
              done(exports.ide_script_publish(owner, modules.environment, name, data, length, seed, size))))));
          if (!result.error && result.entries) sourceMap = traced ? modules.sourceMap() : undefined;
          return result;
        },
        input:(input, fresh) => invoke(done => withSource(input, (data, length) =>
          done(exports.ide_script_input(owner, data, length, Number(fresh))))),
        reuse:() => invoke(done => done(exports.ide_script_reuse(owner))),
      };
    },
    hasAppliedBuiltins: modules.hasAppliedBuiltins,
    dependencies: modules.dependencies,
    finishScriptImports: modules.finishScriptImports,
    // A saved nominal descriptor names an independent source. The import reader
    // does not allocate IDE event JSON for each statement or start a guest.
    readScriptDependencies: source => withSource(source, (pointer, length) => {
      if (string(exports.host_source_error(pointer, length))) return [];
      const session = exports.syntax_completion_create(pointer, 0);
      if (!session) throw new Error('Cannot open the script import reader');
      try {
        exports.syntax_read_import(session);
        if (exports.syntax_session_resource_error(session)) throw new Error(string(exports.syntax_get_error(session)));
        return modules.dependencies(); // Includes imports reached before a source diagnostic.
      } finally { exports.syntax_destroy(session); }
    }),
    mountFiles: files => wasi.mountFiles(files),
    configure(source) {
      modules.installFoundation(source);
      if (!modules.hasAppliedBuiltins({foundation:source})) modules.configure({builtins:{foundation:source}});
    },
    // Reject invalid grammar before publishing its source to future imports.
    configureBedrock(source) {
      configureBedrock(exports, source);
      if (!modules.hasAppliedBuiltins({bedrock:source})) modules.configure({builtins:{bedrock:source}});
    },
    bedrockSeed: () => string(exports.tw_bedrock_seed()),
    createBedrock: source => withSource(source, (pointer, length) => exports.tw_create_bedrock(pointer, length)),
    createFoundation: source => withSource(source, (pointer, length) => exports.tw_create_foundation(pointer, length)),
    create: source => withSource(source, (pointer, length) => exports.tw_create(pointer, length)),
    reset: (handle, source) => withSource(source, (pointer, length) => exports.tw_reset(handle, pointer, length)),
    step: handle => JSON.parse(string(exports.tw_step(handle))),
    inspect: handle => JSON.parse(string(exports.tw_inspect(handle))),
    format: handle => JSON.parse(string(exports.tw_format(handle))),
    destroy: handle => exports.tw_destroy(handle),
    complete(source, cursor, {editingModule = '', files, entry} = {}) {
      if (files || entry) modules.configure({...(files ? {files} : {}), ...(entry ? {entry} : {})});
      return withSource(source, (p, n) => JSON.parse(string(exports.tw_complete(p, n, cursor,
        editingModule === 'bedrock' ? 2 : editingModule === 'foundation' ? 1 : 0, 0, 0, 0))));
    },
    inspectDocument(source,{editingModule='',files,entry,pointerBytes=4}={}) {
      if(files || entry)modules.configure({...(files?{files}:{}),...(entry?{entry}:{})});
      return withSource(source,(pointer,length)=>{
        const query=exports.language_document(pointer,length,editingModule==='bedrock'?2:editingModule==='foundation'?1:0,pointerBytes);
        if(!query)throw new Error('Invalid or unallocatable language query');
        try{return JSON.parse(string(exports.language_document_result(query)));}
        finally{exports.completion_dispose(query);}
      });
    },
    compile: (source, { pointerBytes = 4 } = {}) => remember(withSource(source, (pointer, length) => exports.tw_exec_create_target(pointer, length, pointerBytes))),
    compileTests({suffix, pointerBytes = 4} = {}) {
      transport?.check();
      const handle = modules.createTests(suffix, pointerBytes);
      if (!handle) throw new Error(string(exports.tw_last_error()));
      return remember(handle);
    },
    testCount: handle => exports.tw_exec_test_count(handle),
    mappedScriptImage(handle) {
      if (!exports.ide_script_mapped_program) return {source:host.scriptImage(handle)};
      const pointer = exports.ide_script_mapped_program(handle);
      if (!pointer) throw new Error(string(exports.tw_last_error()));
      return {...JSON.parse(string(pointer)),sourceMap:sourceMaps.get(handle)};
    },
    scriptImage(handle) {
      const pointer = exports.ide_script_program(handle);
      if (!pointer) throw new Error(string(exports.tw_last_error()));
      return string(pointer);
    },
    setExecutionImports(handle, imports) {
      if (!sourceMaps.has(handle)) throw new Error('Invalid execution handle');
      executionImports.set(handle, {...available, ...imports});
    },
    setStdin(handle, stdin) {
      if (!sourceMaps.has(handle)) throw new Error('Invalid execution handle');
      const read = stdinReader(stdin);
      if (read) stdinReaders.set(handle, read);
      else stdinReaders.delete(handle);
    },
    compileFiles(files, {pointerBytes = 4} = {}) {
      if (!files.length || files.length > 1024) throw new Error('Project needs 1?1,024 source files.');
      modules.configure({entry:files[0].path, files});
      return remember(withSource(files[0].text, (pointer, length) => exports.tw_exec_create_target(pointer, length, pointerBytes)));
    },
    execute(handle, budget = 10000, onBytes, traceWrites = false) {
      let result;
      const effects = onBytes ? [] : undefined;
      outputEffects = effects;
      traceStdout = traceWrites && !!exports.tw_exec_output_count;
      try { result=JSON.parse(string(exports.tw_exec_step(handle,budget))); }
      finally { outputEffects=undefined; traceStdout=false; }
      let outputDecoder=outputDecoders.get(handle);
      if(!outputDecoder){outputDecoder=new TextDecoder();outputDecoders.set(handle,outputDecoder);}
      const raw = new Uint8Array(result.outputBytes??[]);
      if (onBytes && raw.length) {
        let first = 0;
        for (const effect of effects) {
          if (effect.first > first) onBytes(raw.subarray(first,effect.first));
          const {end, displayStart} = effect;
          if (displayStart !== undefined) onBytes(raw.subarray(effect.first,end), displayStart);
          first=end;
        }
        if (first < raw.length) onBytes(raw.subarray(first));
      }
      result.output=decodeBytes(outputDecoder, raw,{stream:result.status==='executing'});
      delete result.outputBytes;
      if(result.status!=='executing')outputDecoders.delete(handle);
      return moduleDiagnostic(result, sourceMaps.get(handle));
    },
    enableSourceTrace(handle, revision, limit = 4096) {
      if (!exports.tw_exec_trace_enable) throw new Error('This compiler does not support Graph source tracing');
      if (!Number.isInteger(revision) || revision < 0 || revision > 0xffffffff ||
          !Number.isInteger(limit) || limit < 1 || limit > 8192 ||
          !exports.tw_exec_trace_enable(handle, revision, limit))
        throw new Error('Cannot enable Graph source trace for this session, revision or row limit');
    },
    sourceTrace(handle) {
      const trace = JSON.parse(string(exports.tw_exec_trace(handle)));
      if (!trace) throw new Error('No Graph source trace on this execution');
      return locateSourceTrace(trace, sourceMaps.get(handle));
    },
    useFast(handle) {
      if (!exports.tw_exec_fast(handle)) throw new Error('Select the fast interpreter before executing a program');
    },
    checkCandidate(handle, {fast=false, roku=false}={}) {
      if (!exports.tw_candidate_check(handle,Number(fast),Number(roku))) throw new Error(string(exports.tw_last_error()));
    },
    fastStats: handle => JSON.parse(string(exports.tw_exec_fast_stats(handle))),
    bytecode(handle, {optimizationProfile=0}={}) {
      const size = exports.tw_exec_bytecode_options(handle,optimizationProfile);
      if (!size) throw new Error(string(exports.tw_last_error()));
      try { return new Uint8Array(exports.memory.buffer, exports.tw_exec_bytecode_data(), size).slice(); }
      finally { exports.tw_exec_bytecode_release?.(); }
    },
    preparePackage(handle, {optimizationProfile=0}={}) {
      // Older editable compiler generations retain the original validated load.
      if (!exports.tw_exec_prepare_package) {
        const bytecode = host.bytecode(handle,{optimizationProfile});
        return {bytecode,handle:host.loadBytecode(bytecode)};
      }
      const canonical = exports.tw_exec_prepare_package(handle,optimizationProfile);
      if (!canonical) throw new Error(string(exports.tw_last_error()));
      try {
        const size = exports.tw_exec_bytecode_size();
        const bytecode = new Uint8Array(exports.memory.buffer,exports.tw_exec_bytecode_data(),size).slice();
        return {bytecode,handle:remember(canonical)};
      } catch (error) { exports.tw_exec_destroy(canonical); throw error; }
      finally { exports.tw_exec_bytecode_release?.(); }
    },
    prepareFoundationPackage(source, {pointerBytes=4,optimizationProfile=0}={}) {
      // Older editable generations keep their existing checked round trip.
      if (!exports.tw_exec_prepare_foundation_package) {
        const original = host.compile(source,{pointerBytes});
        try { return host.preparePackage(original,{optimizationProfile}); }
        finally { host.destroyExecution(original); }
      }
      const canonical = withSource(source,(pointer,length) =>
        exports.tw_exec_prepare_foundation_package(pointer,length,pointerBytes,optimizationProfile));
      if (!canonical) throw new Error(string(exports.tw_last_error()));
      try {
        const size = exports.tw_exec_bytecode_size();
        const bytecode = new Uint8Array(exports.memory.buffer,exports.tw_exec_bytecode_data(),size).slice();
        return {bytecode,handle:remember(canonical)};
      } catch (error) { exports.tw_exec_destroy(canonical); throw error; }
      finally { exports.tw_exec_bytecode_release?.(); }
    },
    loadBytecode(bytes) {
      if (!(bytes instanceof Uint8Array) || bytes.length > 256 * 1024 * 1024) throw new Error('Invalid .towerbc input');
      const pointer = exports.tw_alloc(bytes.length || 1);
      if (!pointer) throw new Error('Cannot allocate .towerbc input');
      try {
        new Uint8Array(exports.memory.buffer).set(bytes, pointer);
        const handle = exports.tw_exec_load_bytecode(pointer, bytes.length);
        if (!handle) throw new Error(string(exports.tw_last_error()));
        try { return remember(handle); }
        catch (error) { exports.tw_exec_destroy(handle); throw error; }
      } finally { exports.tw_free(pointer); }
    },
    compileFoundation: source => remember(withSource(source, (pointer, length) => exports.tw_exec_create_foundation(pointer, length))),
    streamFoundation(handle) {
      if (!exports.tw_exec_stream_foundation) throw new Error('This compiler lacks stream instrumentation');
      const ptr = exports.tw_exec_stream_foundation(handle);
      if (!ptr) throw new Error(string(exports.tw_last_error()) || 'Cannot instrument this checked program');
      return {...JSON.parse(string(ptr)),sourceMap:sourceMaps.get(handle)};
    },
    webgpuFoundation(handle) {
      if (!exports.tw_exec_webgpu_foundation) throw Error('Selected compiler lacks WebGPU stage artifacts');
      const sourceMap = sourceMaps.get(handle);
      const result = JSON.parse(string(exports.tw_exec_webgpu_foundation(handle)));
      if (result.status === 'error') throw Object.assign(Error(result.error), moduleDiagnostic(result, sourceMap));
      return {...result, sourceMap};
    },
    foundation(handle, mapped = false) {
      const format = mapped && exports.tw_exec_mapped_foundation || exports.tw_exec_foundation;
      return {...JSON.parse(string(format(handle))),sourceMap:sourceMaps.get(handle)};
    },
    cSource(handle, {comments=true}={}) {
      const pointer = exports.tw_exec_c(handle, comments ? 0 : 1);
      if (!pointer) throw new Error(string(exports.tw_last_error()));
      return string(pointer);
    },
    stripComments: handle => exports.tw_exec_strip_comments(handle),
    rokuSource(handle, {comments=true}={}) {
      const pointer = exports.tw_exec_roku(handle, comments ? 0 : 1);
      if (!pointer) throw new Error(string(exports.tw_last_error()));
      return string(pointer);
    },
    destroyExecution: handle => {sourceMaps.delete(handle);outputDecoders.delete(handle);stdinReaders.delete(handle);executionImports.delete(handle);exports.tw_exec_destroy(handle);},
  };
  for (const [name, method] of Object.entries(host)) {
    if (name === 'close' || typeof method !== 'function') continue;
    host[name] = (...args) => {
      // A fatal shared instance may have an interrupted allocator. Cleanup
      // after abandonment must release the host reference, not reenter Wasm.
      if ((name === 'destroy' || name === 'destroyExecution') && (closed || transport?.failed())) {
        close(); return;
      }
      if (closed) throw new Error('Tower compiler is closed');
      try { transport?.check(); return method(...args); }
      catch (error) { if (transport?.failed()) close(); throw error; }
    };
  }
  return host;
}

export function runToEnd(tower, handle, events = []) {
  for (let i = 0; i < 1024; i++) {
    const event = tower.step(handle);
    if (event.status === 'error' || event.status === 'done') return { events, end: event };
    events.push(event);
  }
  throw new Error('Playground limit: 1,024 constructs per run');
}
