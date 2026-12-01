import {createStreamHistory} from './stream-history.mjs';
import { executeWasm } from './llvm-host.mjs';
import {compileShaderAssets, projectShaderCompiler, requireTowerShaderSources} from './shader-assets.mjs';
import {graphicsEntry, openGraphics} from './graphics-imports.mjs';
import { originalDiagnostic } from './foundation-source.mjs';
import { getTower, getCanonicalTower, getCompiler, warmCompiler, useCompiler } from './compiler-runtime.mjs';
import {projectDiagnostic} from './projects.mjs';

// Compilation is coalesced across edits. The UI grants execution explicitly,
// after which edits/cancellation can terminate the worker and an infinite loop.
let desired, executionPermit, wasmProduct, download, streamHistory, retiring = false;
async function permitExecution(event, graphics) {
  if (desired !== event) return false;
  return new Promise(resolve => {
    executionPermit = {id:event.data.id,resolve};
    postMessage({id:event.data.id,backend:event.data.backend,ready:true,graphics});
  });
}
async function receive(event) {
  const {command, id, source, foundation, bedrock, backend, stdin, testMode, testSuffix, pointerBytes=4, inputs={}, files, drive=[], builtins={}, entry='input.tower', bytecode, optimize=true, comments=true, compiler, library='.tower'} = event.data;
  if (useCompiler(compiler)) { download = undefined; wasmProduct = undefined; streamHistory?.close(); streamHistory = undefined; }
  const streamKey = event.data.streamKey;
  if (command !== 'warm' && streamHistory && streamHistory.key !== streamKey) {
    streamHistory.close(); streamHistory = undefined;
  }
  if (command === 'warm') {
    try { await warmCompiler('./tower-llvm.wasm.gz'); postMessage({warm:true}); }
    catch (error) { postMessage({warm:true,error:error.message}); }
    return;
  }
  let tower, handle, testCount, gpu;
  const timings = {};
  let admitted = false, recording = false;
  let fullRunReason = 'no eligible byte-group instrumentation';
  function finishStream(result) {
    if (result.status === 'done' && streamKey !== undefined && !admitted)
      return {streamStatus:'Full run · ' + (event.data.trace ? 'tracing original Graph source' : fullRunReason)};
    if (!recording || result.status !== 'done' || result.outputTruncated) return {};
    const stream = streamHistory.finish();
    recording = false;
    return {stream};
  }
  async function beginStream(source) {
    if (!admitted) return;
    if (streamHistory && streamHistory.source !== source) { streamHistory.close(); streamHistory = undefined; }
    streamHistory ??= await createStreamHistory(streamKey, source);
    recording = true;
    streamHistory.begin();
  }
  const send = data => postMessage({ id, backend, ...(testMode ? {testCount} : {}), ...data,
    ...(data.result ? {result:projectDiagnostic(data.result, files)} : {}) }, data.graphicsFrame ? [data.graphicsFrame.bitmap] : []);
  async function openProjectGraphics() {
    if (!drive.some(file => file.path.endsWith('.shader.json'))) return openGraphics([]);
    const project = {files:drive, builtins:{...builtins, foundation, bedrock}, library, entry, compiler};
    const backend = await projectShaderCompiler(project);
    return openGraphics(compileShaderAssets(backend, project));
  }
  async function finishGraphics(result) {
    if (!gpu) return;
    send({draining:true});
    const owner = gpu; gpu = undefined;
    return owner.finish(result?.status === 'done');
  }
  try {
    requireTowerShaderSources(drive);
    send({ phase: 'Loading…' });
    let formatted = backend === 'interpreter' ? undefined : event.data.formatted;
    if (!formatted) {
      if (command === 'disassemble') {
        ({tower} = await getCanonicalTower());
        handle = tower.loadBytecode(bytecode);
        send({disassembly:tower.foundation(handle).source, pointerBytes:new DataView(bytecode.buffer,bytecode.byteOffset).getUint32(20,true)});
        return;
      }
      const frontend = await getTower(foundation, bedrock, {entry, files:drive, builtins, library});
      tower = frontend.tower;
      timings.compilerInputs = frontend.compilerInputs;
      timings.load = frontend.loadMs; timings.loadCached = frontend.cached;
      let at = performance.now();
      tower.mountFiles(drive);
      handle = testMode ? tower.compileTests({pointerBytes, suffix:testSuffix}) : tower.compile(files?.[0]?.text ?? source,{pointerBytes});
      const graphics = !testMode && tower.dependencies().some(path => path.endsWith('/library/graphics/gpu.tower'));
      if (graphics) {
        const root = graphicsEntry(drive, entry);
        tower.destroyExecution(handle); handle = undefined;
        tower.configureModules({entry:root.path});
        handle = tower.compile(root.text, {pointerBytes});
      }
      if (testMode) testCount = tower.testCount(handle);
      timings.tower = performance.now() - at;
      const checked = tower.execute(handle, 0);
      if (checked.status === 'error') { send({ result: checked, timings }); return; }
      if (!testMode) {
        at = performance.now();
        if (!comments) tower.stripComments(handle);
        formatted = tower.foundation(handle);
        formatted.graphics = graphics;
        if (streamKey !== undefined && !graphics) {
          formatted.stream = tower.exports.tw_exec_stream_foundation
            ? tower.streamFoundation(handle)
            : {admitted:false, reason:'selected compiler has no stream instrumentation'};
        }
        timings.instructions = performance.now() - at;
      }
    } else {
      // The coordinator forwards only canonical text and source locations for
      // this revision/profile. Each backend retains its own compiler and memory.
      timings.frontendShared = true;
    }
    const ordinary = formatted;
    if (formatted?.stream?.reason) fullRunReason = formatted.stream.reason;
    admitted = !event.data.trace && streamKey !== undefined && formatted?.stream?.admitted === true;
    if (formatted) send({ foundation: admitted ? formatted.stream.source : formatted.source, formatted, timings });
    if (!admitted && streamHistory) { streamHistory.close(); streamHistory = undefined; }
    if (admitted) {
      formatted = formatted.stream;
      if (backend === 'interpreter') {
        tower.destroyExecution(handle); handle = undefined;
        ({tower} = await getCanonicalTower());
        tower.mountFiles(drive);
        handle = tower.compile(formatted.source,{pointerBytes});
      }
    }
    if (backend === 'interpreter' || backend === 'fast') {
      if (backend === 'fast') {
        send({phase:optimize?'Optimizing with LLVM…':'Lowering through LLVM…'});
        const llvmCompiler = await getCompiler('./tower-llvm.wasm.gz');
        const optimizationStart = performance.now();
        const compiled = llvmCompiler.compiler.compile(formatted.source,{emit:'foundation',optimize,target:pointerBytes===8?'wasm64-unknown-unknown':'wasm32-unknown-unknown'});
        timings.optimize = performance.now() - optimizationStart;
        timings.llvmLoad = llvmCompiler.loadMs; timings.llvmLoadCached = llvmCompiler.cached;
        if(compiled.status==='error'){send({result:originalDiagnostic(compiled,formatted.spans,formatted.sourceMap),timings});return;}
        const canonical = await getCanonicalTower();
        timings.canonicalLoad = canonical.loadMs; timings.canonicalLoadCached = canonical.cached;
        if (handle) tower.destroyExecution(handle); handle = undefined;
        tower = canonical.tower;
        tower.mountFiles(drive);
        const packageStart = performance.now();
        const prepared = tower.prepareFoundationPackage(compiled.foundation,{pointerBytes,optimizationProfile:compiled.optimizationProfile});
        handle = prepared.handle;
        let artifact = {bytecode:prepared.bytecode, disassembly:tower.foundation(handle).source,
          foundation:compiled.foundation,before:compiled.before,after:compiled.after,cache:tower.fastStats(handle)};
        timings.package = performance.now() - packageStart;
        if (admitted) {
          if (download?.source !== ordinary.source || download.optimize !== optimize || download.pointerBytes !== pointerBytes) {
            const standalone = llvmCompiler.compiler.compile(ordinary.source,{emit:'foundation',optimize,target:pointerBytes===8?'wasm64-unknown-unknown':'wasm32-unknown-unknown'});
            if (standalone.status === 'error') throw Error(standalone.error);
            const pack = tower.prepareFoundationPackage(standalone.foundation,{pointerBytes,optimizationProfile:standalone.optimizationProfile});
            try {
              download = {source:ordinary.source,optimize,pointerBytes,artifact:{bytecode:pack.bytecode,
                disassembly:tower.foundation(pack.handle).source,foundation:standalone.foundation,
                before:standalone.before,after:standalone.after,cache:tower.fastStats(pack.handle)}};
            }
            finally { tower.destroyExecution(pack.handle); }
          }
          artifact = download.artifact;
        }
        send({optimizedFoundation:artifact.foundation,optimizationProfile:compiled.optimizationProfile,
          fastLLVM:{before:artifact.before,after:artifact.after},timings});
        send({bytecode:artifact.bytecode,disassembly:artifact.disassembly,cache:artifact.cache,timings});
      }
      if (!await permitExecution(event, formatted?.graphics)) return;
      const tracing = backend === 'interpreter' && event.data.trace;
      if (tracing) tower.enableSourceTrace(handle, id);
      await beginStream(formatted?.source);
      tower.setStdin(handle, stdin);
      if (formatted?.graphics) {
        gpu = await openProjectGraphics();
        if (retiring) throw Error('Graphics run cancelled');
      }
      tower.setExecutionImports(handle,{...gpu?.imports,...streamHistory?.imports});
      send({ phase: 'Executing…', guestStarted:true });
      const execution = performance.now();
      let pending = '', lastUpdate = execution;
      for (;;) {
        const result = tower.execute(handle, 10000,streamHistory?.output); pending += result.output;
        const now = performance.now();
        if (result.status !== 'executing' || now - lastUpdate >= 50) {
          timings.execute = now - execution;
          const located=backend==='fast' || recording?originalDiagnostic(result,formatted.spans,formatted.sourceMap):result;
          const graphicsFrame = result.status !== 'executing' ? await finishGraphics(result) : undefined;
          send({ graphicsFrame, ...finishStream(result), result: { ...located, output: pending }, timings,
            ...(tracing && result.status !== 'executing' ? {trace:tower.sourceTrace(handle)} : {}), ...(backend === 'fast' ? {cache:tower.fastStats(handle)} : {}) }); pending = ''; lastUpdate = now;
        }
        if (result.status !== 'executing') break;
        if (!gpu) await new Promise(resolve => setTimeout(resolve, 0));
      }
    } else {
      send({ phase: 'Loading LLVM…' });
      // Canonical text uses the bundled foundation spelling, even when the
      // editable input module gives those same semantic nodes different syntax.
      const loaded = await getCompiler('./tower-llvm.wasm.gz'), compiler = loaded.compiler;
      timings.llvmLoad = loaded.loadMs; timings.llvmLoadCached = loaded.cached;
      // The backend consumes canonical Foundation in the bundled grammar.
      // Linked objects are separate inputs. Keep only the last unlinked result.
      const cacheable = Object.keys(inputs).length === 0;
      const reused = cacheable && wasmProduct?.source === formatted.source && wasmProduct.optimize === optimize;
      let compiled;
      if (reused) {
        compiled = wasmProduct.compiled;
      } else {
        wasmProduct = undefined;
        send({ phase: 'Compiling LLVM…' });
        const at = performance.now();
        compiled = compiler.compile(formatted.source,{inputs,optimize});
        timings.llvm = performance.now() - at;
        Object.assign(timings, compiled.timings);
        if (cacheable && compiled.status !== 'error') wasmProduct = {source:formatted.source,optimize,compiled};
      }
      timings.wasmBuild = reused ? 'Reused executable' : 'Invoked LLVM';
      const diagnostic = result => originalDiagnostic(result, formatted.spans, formatted.sourceMap);
      if (compiled.status === 'error') { send({ result: diagnostic(compiled), timings }); return; }
      let artifact = compiled;
      if (admitted) {
        if (download?.source !== ordinary.source || download.optimize !== optimize) {
          const standalone = compiler.compile(ordinary.source,{inputs,optimize});
          if (standalone.status === 'error') throw Error(standalone.error);
          download = {source:ordinary.source,optimize,artifact:standalone};
        }
        artifact = download.artifact;
      }
      send({ llvm: { before: artifact.before, after: artifact.after, disassembly: artifact.disassembly, wasm: artifact.wasm }, timings });
      if (!await permitExecution(event, formatted?.graphics)) return;
      if (formatted.graphics) {
        gpu = await openProjectGraphics();
        if (retiring) throw Error('Graphics run cancelled');
      }
      await beginStream(formatted.source);
      send({ phase: 'Executing…', guestStarted:true });
      const execution = performance.now();
      let terminal;
      await executeWasm(compiled, result => {
        timings.execute = performance.now() - execution;
        if (result.status === 'executing') send({ result: diagnostic(result), timings });
        else terminal = result;
      }, {stdin, onBytes:streamHistory?.output, imports:{...gpu?.imports,...streamHistory?.imports}});
      send({...finishStream(terminal),result:diagnostic(terminal), graphicsFrame:await finishGraphics(terminal), timings});
    }
  } catch (error) {
    try { await finishGraphics(); }
    catch (cleanup) { send({error:error.message + '\n' + cleanup.message,timings}); return; }
    send({ error: error.message, timings });
  } finally {
    if (recording) { streamHistory.close(); streamHistory = undefined; }
    if (handle) tower.destroyExecution(handle);
  }
}
// Source capability updates and reactor calls remain serialized. Yield once at
// admission so already queued edit messages replace obsolete pending requests.
let draining = false, warmRequest;
async function drain() {
  if (draining) return;
  draining = true;
  try {
    while (desired || warmRequest) {
      await new Promise(resolve => setTimeout(resolve,0));
      const event = desired ?? warmRequest;
      if (!event) continue;
      if (event === warmRequest) warmRequest = null;
      await receive(event);
      if (desired === event) desired = null;
    }
  } finally { draining = false; }
}
self.onmessage = event => {
  const {command,id} = event.data;
  if (command === 'retireGraphics') {
    retiring = true;
    postMessage({draining:true});
    return;
  }
  if (command === 'execute' || command === 'cancel') {
    if (command === 'cancel' && desired?.data.id === id) desired = null;
    if (executionPermit?.id === id) {
      const permit = executionPermit; executionPermit = null;
      permit.resolve(command === 'execute' && desired?.data.id === id);
    }
    return;
  }
  if (command !== 'warm') {
    if (executionPermit) { executionPermit.resolve(false); executionPermit = null; }
    desired = event;
  } else warmRequest = event;
  void drain();
};
