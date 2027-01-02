import {openScriptCompute} from './script-compute.mjs';
import {createStreamHistory} from './stream-history.mjs';
import {scriptImageKey} from './script-image-inputs.mjs';
import {initialScriptImage, openProgramRecording, scriptImage} from './script-program.mjs';
import { executeWasm } from './llvm-host.mjs';
import {compiledDisplay, linkOpcodeGuest, opcodeHostFile, openOpcodeGuest} from './native-opcode-guest.mjs';
import {fetchBytes} from './fetch-bytes.mjs';
import {resolveShaderAssets, requireTowerShaderSources} from './shader-assets.mjs';
import {graphicsEntry, graphicsModules, openGraphics} from './graphics-imports.mjs';
import { executionSpanProjection, originalDiagnostic, projectExecutionTrace } from './foundation-source.mjs';
import { getTower, getCanonicalTower, getCompiler, warmCompiler, useCompiler } from './compiler-runtime.mjs';
import {liveComputeProject, projectDiagnostic} from './projects.mjs';
import {buildDynamicModule, dynamicRuntimeAsset, installedPath, linkDynamicProgram, openDynamicProgram} from './dynamic-program.mjs';

// Compilation is coalesced across edits. The UI grants execution explicitly,
// after which edits/cancellation can terminate the worker and an infinite loop.
let desired, executionPermit, wasmProduct, download, streamHistory, retiring = false, programRecording, recordingKey, checkedScript;
let computeSession, fastLowering, graphInput, compiledInput, compiledMath, dynamicSession, dynamicRuntime;
// A dynamic program's native builds wait this long, so the program first runs
// the edit in Fast before LLVM holds this worker.
const dynamicBuildDelayMs = 60;
// A program runs this long before messages get their turn. The pause between two turns takes up to 4 ms.
const turnMs = 20;
const compiledHosts = new Map();
async function closeCompute() {
  const owner = computeSession; computeSession = undefined;
  await owner?.close();
}
async function permitExecution(event, graphics) {
  if (desired !== event) return false;
  return new Promise(resolve => {
    executionPermit = {id:event.data.id,resolve};
    postMessage({id:event.data.id,backend:event.data.backend,ready:true,graphics});
  });
}
// Leave the last displayed stream and its write identities on the page.
function keepDisplayed(session, displayed, error) {
  if (displayed && (session.accepted?.id === displayed || session.pending?.id === displayed))
    error.graphInputRejected = {version:2,acceptedRevision:displayed,sourceRevision:session.sourceRevision};
  return error;
}
async function runCompiledInput(session,event,timings,send) {
  const {id,stdin,displayedStreamId:displayed} = event.data;
  if (session.pending) {
    try {
      if (displayed === session.pending.id) {
        if (session.accepted) session.guest.accept(displayed);
        session.accepted = session.pending;
      } else if (session.accepted) {
        session.guest.discard(session.pending.id);
      } else {
        session.guest.close();
        session.guest = undefined;
      }
      session.pending = undefined;
    } catch (error) { throw keepDisplayed(session,displayed,error); }
  }
  if (session.accepted && displayed !== session.accepted.id) throw Error('No matching displayed compiled input revision');
  session.guest ??= await openOpcodeGuest(session.binary,session.sourceMap);
  if (desired !== event) return;
  send({phase:'Executing…',guestStarted:true});
  const at = performance.now();
  try {
    const previous = session.accepted;
    const edit = event.data.stdinReplacement;
    const candidate = previous ? session.guest.prepare(previous.id,id,stdin,edit?.base === previous.id ? edit : undefined)
      : session.guest.record(id,stdin,4096,false);
    timings.execute = performance.now()-at;
    const painting = performance.now();
    const {view,reply} = compiledDisplay(session.guest,candidate,previous,id,session.sourceRevision);
    timings.outputProjection = performance.now()-painting;
    session.pending = view;
    reuseDisplayedWrites(reply,event,displayed);
    send({...reply,supportsSplice:true,timings});
  } catch (error) {
    // Keep a stopped guest attached until the program changes. Clearing
    // it would silently open a second recording on the next input edit.
    if (!session.accepted) session.guest.close();
    throw keepDisplayed(session,displayed,error);
  }
}

function reuseDisplayedWrites(reply,event,displayed) {
  // Both fields refer to the same table. Only omit it if the receiver
  // still owns the exact revision confirmed by the replay session.
  if (displayed != null && event.data.retainedWriteTable === displayed &&
      reply.opcodeReceipt.writeBase === displayed) {
    delete reply.opcodeReceipt.writes;
    delete reply.stream.effects;
  }
}

async function runGraphInput(session,event,displayed,timings,send) {
  const {id,stdin} = event.data;
  try {
    const start = performance.now();
    session.begin(stdin,id,displayed,event.data.stdinReplacement);
    send({phase:'Executing…',guestStarted:true});
    while (desired === event) {
      const reply = session.step(id,10000);
      if (reply) {
        timings.execute = performance.now() - start;
        reuseDisplayedWrites(reply,event,displayed);
        send({...reply,supportsSplice:session.supportsSplice,timings});
        break;
      }
      await new Promise(resolve => setTimeout(resolve,0));
    }
  } finally { session.discardRunning(); }
}

// A displayed source revision identifies the immutable checked program in this
// worker. The host can submit a splice without transferring that program again.
async function repairInput(event) {
  const {id,backend,streamKey,sourceRevision,displayedStreamId:displayed,stdinReplacement:edit} = event.data;
  const compiled = backend === 'llvm';
  const owner = compiled ? compiledInput : graphInput;
  const send = data => postMessage({id,backend,...data});
  const timings = compiled ? {reusedCompiledFrontend:true,wasmBuild:'Reused executable'} : {reusedGraphFrontend:true};
  try {
    if (!owner || owner.backend !== backend || owner.streamKey !== streamKey || sourceRevision !== owner.sourceRevision ||
        displayed == null || event.data.graphTemporalVersion !== 2 || event.data.wholeProgramTemporal !== true)
      throw Error('No matching retained temporal program');
    const matches = compiled ? displayed === owner.pending?.id || displayed === owner.accepted?.id : owner.session.matches(displayed);
    if (!matches) throw Error('No matching displayed temporal input revision');
    const byteCount = n => Number.isInteger(n) && n >= 0 && n <= 0xffffffff;
    if (edit ? edit.base !== displayed || typeof edit.text !== 'string' || !byteCount(edit.offset) ||
        !byteCount(edit.removed) || (!compiled && !owner.session.supportsSplice) : typeof event.data.stdin !== 'string')
      throw Object.assign(Error('Invalid temporal input edit for the displayed revision'),
        {graphInputRejected:{version:2,sourceRevision,acceptedRevision:displayed}});
    if (!await permitExecution(event,false)) return;
    if (compiled) await runCompiledInput(owner,event,timings,send);
    else await runGraphInput(owner.session,event,displayed,timings,send);
  } catch (error) { send({error:error.message,graphInputRejected:error.graphInputRejected,timings}); }
}

async function receive(event) {
  if (event.data.command === 'repairInput') return repairInput(event);
  const {command, id, source, foundation, bedrock, backend, stdin, testMode, testSuffix, pointerBytes=4, inputs={}, files, drive=[], builtins={}, entry='input.tower', bytecode, optimize=true, comments=true, compiler, library='.tower', modules} = event.data;
  if (command === 'closeCompute') {
    try { await closeCompute(); postMessage({closedCompute:true}); }
    catch (error) { postMessage({closedCompute:true,error:error.message}); }
    finally { self.close(); }
    return;
  }
  // Per-call recording comes first. A program it cannot replay runs again
  // without it, in whole-program Temporal when that is requested too.
  const temporal = event.data.scriptProgram;
  const whole = event.data.wholeProgramTemporal === true && !temporal;
  const opcodeInput = whole && (backend === 'interpreter' || backend === 'fast' || backend === 'llvm');
  const graphVersion = event.data.graphTemporalVersion ?? 2;
  if (opcodeInput && graphVersion !== 2) {
    postMessage({id,backend,error:'Unsupported Graph temporal version'});
    return;
  }
  const changedCompiler = useCompiler(compiler);
  const streamKey = event.data.wholeProgramTemporal === false || temporal ? undefined : event.data.streamKey;
  const graphKey = opcodeInput && streamKey !== undefined
    ? JSON.stringify([streamKey, backend, graphVersion, entry, library, pointerBytes, optimize, comments, files?.[0]?.text ?? source, drive, builtins, foundation, bedrock]) : null;
  if (!changedCompiler && graphInput?.key === graphKey && !graphInput.session.matches(event.data.displayedStreamId)) {
    postMessage({id,backend,error:'No matching displayed Graph input revision'});
    return;
  }
  if (graphInput && (changedCompiler || (command !== 'warm' && graphInput.key !== graphKey))) {
    graphInput.tower.destroyExecution(graphInput.handle);
    graphInput = undefined;
  }
  if (compiledInput && (changedCompiler || (command !== 'warm' && compiledInput.key !== graphKey))) {
    compiledInput.guest?.close();
    compiledInput = undefined;
  }
  if (changedCompiler) { download = undefined; wasmProduct = undefined; fastLowering = undefined; }
  if (changedCompiler || (command !== 'warm' && streamHistory && streamHistory.key !== streamKey)) {
    streamHistory?.close(); streamHistory = undefined;
  }
  const key = temporal && JSON.stringify([temporal,backend,pointerBytes,optimize]);
  if (changedCompiler || recordingKey !== key) {
    programRecording?.close(); programRecording = undefined; checkedScript = undefined; recordingKey = key;
  }
  if (command === 'warm') {
    try {
      const module = await warmCompiler('./tower-llvm.wasm.gz');
      postMessage({warm:true, module});
    }
    catch (error) { postMessage({warm:true,error:error.message}); }
    return;
  }
  let tower, handle, testCount, gpu;
  const timings = {};
  let admitted = false, recording = false;
  let fullRunReason = 'no eligible byte-group instrumentation';
  function finishStream(result) {
    if (result.status === 'done' && streamKey !== undefined && !admitted)
      return {streamStatus:'Full run · ' + (fullRunReason)};
    if (!recording || result.status !== 'done' || result.outputTruncated) return {};
    const stream = streamHistory.finish(id);
    recording = false;
    return {stream};
  }
  async function beginStream(source, traceWrites = false) {
    if (!admitted) return;
    if (streamHistory && streamHistory.source !== source) { streamHistory.close(); streamHistory = undefined; }
    streamHistory ??= await createStreamHistory(streamKey, source);
    recording = true;
    streamHistory.begin(traceWrites, event.data.displayedStreamId);
  }
  const send = data => postMessage({ id, backend, ...(testMode ? {testCount} : {}), ...data,
    ...(data.result ? {result:projectDiagnostic(data.result, files)} : {}) }, data.graphicsFrame?.bitmap ? [data.graphicsFrame.bitmap] : []);
  let declaration;
  async function openProjectGraphics() {
    const project = {files:drive, builtins:{...builtins, foundation, bedrock}, library, entry, compiler, shaderPackage:event.data.shaderPackage, checkedShader:event.data.checkedShader};
    const shaders = await resolveShaderAssets(project);
    declaration = shaders[0]?.declaration;
    return openGraphics(shaders);
  }
  async function finishGraphics(result) {
    if (!gpu) return;
    send({draining:true});
    const owner = gpu; gpu = undefined;
    const frame = await owner.finish(result?.status === 'done');
    if (frame && declaration && result?.status === 'done') frame.declaration = declaration;
    return frame;
  }
  try {
    if (whole && (temporal || testMode || Object.keys(inputs).length || liveComputeProject(event.data.shaderPackage)))
      throw Error('Whole-program temporal stdin requires an ordinary source program without external devices or objects');
    if (opcodeInput && graphKey === null) throw Error('Missing temporal program identity');
    requireTowerShaderSources(drive);
    if (liveComputeProject(event.data.shaderPackage)) {
      if (backend !== 'llvm' || temporal) throw Error('Editable compute imports require WebAssembly with script recording off');
      if (!await permitExecution(event,true)) return;
      if (computeSession && !computeSession.matches(event.data)) await closeCompute();
      const warm = !!computeSession;
      computeSession ??= await openScriptCompute(event.data, llvm => send({llvm}));
      if (desired !== event) return;
      const start = performance.now();
      send({phase:'Executing…',guestStarted:true});
      const receipt = await computeSession.run(event.data, () => desired === event);
      if (receipt) send({...receipt,timings:{execute:performance.now()-start,wasmBuild:warm ? 'Retained application' : 'Invoked LLVM'}});
      return;
    }
    send({ phase: 'Loading…' });
    let formatted = backend === 'interpreter' ? undefined : event.data.formatted;
    let bundle, reads, traceStages, projectSpan;
    const projectInputs = {entry,files:drive,builtins,library,pointerBytes,comments};
    if (temporal && !formatted && checkedScript && checkedScript.key === await scriptImageKey(projectInputs,checkedScript.reads)) {
      formatted = checkedScript.formatted;
      timings.reusedScriptFrontend = true;
    }
    if (temporal && !compiler?.tower && !compiler?.llvm && Object.keys(inputs).length === 0) {
      bundle = await initialScriptImage(projectInputs);
      if (bundle) { formatted ??= bundle.formatted; timings.packagedProgram = true; }
    }
    if (graphKey !== null && graphInput?.key === graphKey) {
      ({tower,handle,formatted} = graphInput);
      timings.reusedGraphFrontend = true;
    }
    if (graphKey !== null && compiledInput?.key === graphKey) {
      formatted = compiledInput.formatted;
      timings.reusedCompiledFrontend = true;
    }
    if (!formatted) {
      if (command === 'disassemble') {
        ({tower} = await getCanonicalTower());
        handle = tower.loadBytecode(bytecode);
        send({disassembly:tower.foundation(handle).source, pointerBytes:new DataView(bytecode.buffer,bytecode.byteOffset).getUint32(16,true)});
        return;
      }
      const frontend = await getTower(foundation, bedrock, {entry, files:drive, builtins, library});
      tower = frontend.tower;
      timings.compilerInputs = frontend.compilerInputs;
      timings.load = frontend.loadMs; timings.loadCached = frontend.cached;
      let at = performance.now();
      tower.mountFiles(drive);
      // A program that draws gets a root with the browser's provider. The page has parsed this revision and knows its
      // modules. Without that answer the program compiles once more, to find them.
      let drawing = testMode ? undefined : graphicsModules(modules);
      if (!drawing) {
        handle = testMode ? tower.compileTests({pointerBytes, suffix:testSuffix}) : tower.compile(files?.[0]?.text ?? source,{pointerBytes});
        if (!testMode) drawing = graphicsModules(tower.dependencies());
      }
      const graphics = !!drawing, stageArtifacts = drawing?.stageArtifacts;
      if (graphics) {
        const root = graphicsEntry(drive, entry, stageArtifacts);
        if (handle) tower.destroyExecution(handle);
        handle = undefined;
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
        formatted = stageArtifacts || graphics && tower.exports.tw_exec_webgpu_foundation ? tower.webgpuFoundation(handle) : tower.foundation(handle,!!temporal);
        if (stageArtifacts && backend === 'interpreter') {
          tower.destroyExecution(handle); handle = undefined;
          ({tower} = await getCanonicalTower());
          handle = tower.compile(formatted.source,{pointerBytes});
          traceStages = [formatted];
        }
        formatted.graphics = graphics;
        if (whole && graphics) throw Error('Graphics effects are unsupported in whole-program temporal stdin');
        if (!whole && streamKey !== undefined && !graphics) {
          formatted.stream = tower.exports.tw_exec_stream_foundation
            ? tower.streamFoundation(handle)
            : {admitted:false, reason:'selected compiler has no stream instrumentation'};
        }
        if (temporal) reads = new Set([entry,...tower.dependencies()]);
        timings.instructions = performance.now() - at;
      }
    } else {
      // The coordinator forwards only canonical text and source locations for
      // this revision/profile. Each backend retains its own compiler and memory.
      timings.frontendShared = true;
    }
    const ordinary = formatted;
    if (formatted?.stream?.reason) fullRunReason = formatted.stream.reason;
    admitted = !whole && !temporal && streamKey !== undefined && formatted?.stream?.admitted === true;
    if (formatted && !temporal) send({ foundation: formatted.source, formatted, timings });
    if (!admitted && streamHistory) { streamHistory.close(); streamHistory = undefined; }
    if (admitted) {
      formatted = formatted.stream;
      if (formatted.executionRanges) traceStages = [formatted];
      if (backend === 'interpreter') {
        tower.destroyExecution(handle); handle = undefined;
        ({tower} = await getCanonicalTower());
        tower.mountFiles(drive);
        handle = tower.compile(formatted.source,{pointerBytes});
      }
    }
    if (temporal && formatted) {
      let image;
      try { image = formatted.scriptImage ?? await scriptImage(formatted.source,pointerBytes); }
      catch (error) {
        if (!/^Script replay /.test(error.message)) throw error;
        if (handle && handle !== graphInput?.handle) { tower.destroyExecution(handle); handle = undefined; }
        const retry = {data:{...event.data,scriptProgram:undefined,formatted:undefined,recordingRefused:error.message}};
        if (desired === event) desired = retry;
        send({recordingRefused:error.message});
        try { return await receive(retry); }
        finally { if (desired === retry) desired = event; }
      }
      const source = typeof image === 'string' ? image : image.source;
      if (image.executionRanges && ordinary.executionRanges) traceStages = [image,ordinary];
      formatted = {...formatted,scriptImage:image};
      if (!reads && bundle && !event.data.formatted) reads = new Set([entry,...formatted.sourceMap.files.map(f => f.path)]);
      if (reads) checkedScript = {key:await scriptImageKey(projectInputs,reads),reads,formatted};
      send({foundation:formatted.source, formatted, timings});
      // Instrumented Foundation has its own offsets.
      formatted = {source,spans:[]};
      if (backend === 'interpreter') {
        if (handle) tower.destroyExecution(handle); handle = undefined;
        ({tower} = await getCanonicalTower());
        handle = tower.compile(source,{pointerBytes});
        const checked = tower.execute(handle,0);
        if (checked.status === 'error') { send({result:checked,timings}); return; }
      }
      programRecording ??= await openProgramRecording();
      programRecording.begin(!!event.data.freshProgram);
    }
    const finish = result => {
      if (!temporal || result.status !== 'done') return result;
      if (result.outputTruncated) throw new Error('Script publication exceeds the engine output limit');
      return {...result, script:programRecording.publish()};
    };
    if (backend === 'interpreter' || backend === 'fast') {
      // An input edit borrows the same packed execution and its displayed history.
      if (backend === 'fast' && !graphInput) {
        const prebuilt = optimize && bundle?.fast;
        // LLVM consumes canonical text in this worker's fixed builtin environment.
        // Keep its last successful lowering. Each run still owns a new machine.
        let compiled = prebuilt;
        if (!compiled && !whole && fastLowering?.source === formatted.source && fastLowering.optimize === optimize && fastLowering.pointerBytes === pointerBytes) {
          compiled = fastLowering.compiled;
          timings.reusedFastLowering = true;
        }
        if (!compiled) {
          fastLowering = undefined;
          send({phase:optimize?'Optimizing with LLVM…':'Lowering through LLVM…'});
          const loaded = await getCompiler('./tower-llvm.wasm.gz', event.data.warmedLLVM);
          timings.llvmLoad = loaded.loadMs; timings.llvmLoadCached = loaded.cached;
          const at = performance.now();
          const target = pointerBytes===8?'wasm64-unknown-unknown':'wasm32-unknown-unknown';
          compiled = whole ? loaded.compiler.compileTemporalProject({entry,files:drive,builtins:{...builtins,foundation,bedrock},library},
            files?.[0]?.text ?? source,optimize,'foundation',target) : loaded.compiler.compile(formatted.source,{emit:'foundation',optimize,target});
          timings.optimize = performance.now() - at;
          if (!whole && compiled.status !== 'error') fastLowering = {source:formatted.source,optimize,pointerBytes,compiled};
        }
        if(compiled.status==='error'){send({result:whole ? compiled : originalDiagnostic(compiled,formatted.spans,formatted.sourceMap),timings});return;}
        if (whole) projectSpan = executionSpanProjection([{source:compiled.foundation,sourceMap:compiled.sourceMap,executionRanges:compiled.executionRanges}]);
        if (handle) { tower.destroyExecution(handle); handle = undefined; }
        const canonical = await getCanonicalTower();
        if (desired !== event) return;
        timings.canonicalLoad = canonical.loadMs; timings.canonicalLoadCached = canonical.cached;
        tower = canonical.tower;
        tower.mountFiles(drive);
        const packageStart = performance.now();
        const bytes = prebuilt && Uint8Array.from(prebuilt.bytecode);
        const prepared = bytes ? {handle:tower.loadBytecode(bytes),bytecode:bytes} : tower.prepareFoundationPackage(compiled.foundation,{pointerBytes,optimizationProfile:compiled.optimizationProfile});
        handle = prepared.handle;
        let artifact = {bytecode:prepared.bytecode, disassembly:tower.foundation(handle).source,
          foundation:compiled.foundation,before:compiled.before,after:compiled.after,cache:tower.fastStats(handle)};
        timings.package = performance.now() - packageStart;
        if (admitted || temporal) {
          if (download?.source !== ordinary.source || download.optimize !== optimize || download.pointerBytes !== pointerBytes) {
            const {compiler} = await getCompiler('./tower-llvm.wasm.gz', event.data.warmedLLVM);
            const standalone = compiler.compile(ordinary.source,{emit:'foundation',optimize,target:pointerBytes===8?'wasm64-unknown-unknown':'wasm32-unknown-unknown'});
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
      if (opcodeInput) {
        const displayed = graphInput ? event.data.displayedStreamId : undefined;
        graphInput ??= {tower,handle,key:graphKey,formatted,backend,streamKey,sourceRevision:id,
          session:tower.openGraphInput(handle,id,{fast:backend === 'fast',projectSpan})};
        await runGraphInput(graphInput.session,event,displayed,timings,send);
        return;
      }
      const tracing = backend === 'interpreter' && (traceStages ? !!tower.exports.tw_exec_trace_enable :
        event.data.trace && !admitted && !temporal);
      if (tracing) tower.enableSourceTrace(handle, id);
      await beginStream(formatted?.source,tracing && !!tower.exports.tw_exec_output_count);
      tower.setStdin(handle, stdin);
      if (formatted?.graphics) {
        gpu = await openProjectGraphics();
        if (retiring) throw Error('Graphics run cancelled');
      }
      tower.setExecutionImports(handle,{...gpu?.imports,...streamHistory?.imports,...(temporal && programRecording.imports)});
      send({ phase: 'Executing…', guestStarted:true });
      const execution = performance.now();
      // Join accepted stdout writes to this Graph machine's temporal run.
      // The stream may share the displayed pane with stderr and ordinary prints.
      const writes = tracing && admitted ? new Map() : undefined;
      const capture = writes ? (data,displayStart) => {
        const start = streamHistory.output(data);
        if (displayStart !== undefined) writes.set(displayStart,{start, length:data.length});
      } : temporal ? programRecording.capture : streamHistory?.output;
      let pending = '', lastUpdate = execution, turnEnd = execution + turnMs;
      for (;;) {
        const result = tower.execute(handle, backend === 'fast' ? 100000 : 10000, capture, !!writes); pending += result.output;
        const now = performance.now();
        if (result.status !== 'executing' || now - lastUpdate >= 50) {
          timings.execute = now - execution;
          const located=backend==='fast' || recording || traceStages?originalDiagnostic(result,formatted.spans,formatted.sourceMap):result;
          const graphicsFrame = result.status !== 'executing' ? await finishGraphics(result) : undefined;
          const trace = tracing && result.status === 'done' ? tower.sourceTrace(handle) : undefined;
          if (trace && traceStages) projectExecutionTrace(trace,executionSpanProjection(traceStages));
          const streamResult = finishStream(result);
          if (streamResult.stream && trace && writes && tower.exports.tw_exec_output_count) {
            const parents = new Set(trace.calls.map(call => call.parent));
            streamResult.stream.displayBytes = tower.exports.tw_exec_output_count(handle);
            const calls = trace.calls.filter(call => call.name === 'platform_write'
              && !parents.has(call.id) && call.outputEnd > call.outputStart
              && writes.get(call.outputStart)?.length === call.outputEnd - call.outputStart);
            streamResult.stream.outputCalls = calls;
            for (const call of calls) writes.get(call.outputStart).call = call;
            const edges = streamResult.stream.stdoutEdges ?? [];
            const changes = [];
            let edge = 0;
            // Accepted platform writes outlive the source trace's row budget.
            // Use the actual write offset even when its invocation was omitted.
            for (const [displayStart,{start,length,call}] of writes) {
              while (edge < edges.length && edges[edge+1] <= start) edge += 2;
              for (let i=edge; i < edges.length && edges[i] < start+length; i+=2) {
                changes.push({id:call?.id,site:call?.site,
                  outputStart:displayStart + Math.max(0, edges[i]-start),
                  outputEnd:displayStart + Math.min(length, edges[i+1]-start)});
              }
            }
            streamResult.stream.outputChanges = changes;
          }
          send({ graphicsFrame, ...streamResult, result: { ...finish(located), output: pending }, timings, trace });
          pending = ''; lastUpdate = now;
        }
        if (result.status !== 'executing') break;
        if (gpu || now < turnEnd) continue;
        await new Promise(resolve => setTimeout(resolve, 0));
        turnEnd = performance.now() + turnMs;
      }
    } else if (event.data.dynamic === true && !whole && !temporal && !testMode && !Object.keys(inputs).length && !formatted?.graphics) {
      // import dynamic: the program keeps running and reloads edited modules.
      send({phase:'Loading LLVM…'});
      const loaded = await getCompiler('./tower-llvm.wasm.gz');
      timings.llvmLoad = loaded.loadMs; timings.llvmLoadCached = loaded.cached;
      send({phase:'Compiling LLVM…'});
      const at = performance.now();
      const project = {entry,files:drive,builtins:{...builtins,foundation,bedrock},library};
      const compiled = loaded.compiler.compileDynamicProject(project,files?.[0]?.text ?? source,optimize);
      if (compiled.status === 'error') { send({result:compiled,timings}); return; }
      dynamicRuntime ??= await fetchBytes('./' + dynamicRuntimeAsset);
      const wasm = linkDynamicProgram(loaded.compiler,compiled.object,dynamicRuntime);
      timings.llvm = performance.now() - at;
      timings.wasmBuild = 'Invoked LLVM';
      if (!await permitExecution(event,false)) return;
      const decoder = new TextDecoder();
      let pending = '', outputBytes = 0, outputTruncated = false, lastUpdate = performance.now();
      const flush = (force = false) => {
        if (!pending || (!force && performance.now() - lastUpdate < 50)) return;
        send({result:{status:'executing',output:pending,outputTruncated},timings});
        pending = ''; lastUpdate = performance.now();
      };
      const session = await openDynamicProgram(wasm,{project,environment:event.data.environment ?? {},stdin,suspend:true,
        write(stream,bytes) {
          if (outputBytes + bytes.length > 65536) { outputTruncated = true; return; }
          outputBytes += bytes.length; pending += decoder.decode(bytes,{stream:true}); flush();
        },
        build:request => new Promise(resolve => setTimeout(() => {
          try { resolve(buildDynamicModule(loaded.compiler,request)); } catch (error) { resolve({error:error.message}); }
        },dynamicBuildDelayMs))});
      dynamicSession = {id,session};
      send({phase:'Executing…',guestStarted:true,dynamic:true});
      const execution = performance.now(), timer = setInterval(() => flush(true),100);
      let terminal;
      try { terminal = await session.run(); }
      finally { clearInterval(timer); if (dynamicSession?.session === session) dynamicSession = undefined; }
      timings.execute = performance.now() - execution;
      send({result:{...terminal,output:pending,outputTruncated},timings});
    } else {
      send({ phase: 'Loading LLVM…' });
      // Canonical text uses the bundled foundation spelling, even when the
      // editable input module gives those same semantic nodes different syntax.
      const loaded = await getCompiler('./tower-llvm.wasm.gz');
      timings.llvmLoad = loaded.loadMs; timings.llvmLoadCached = loaded.cached;
      const shipped = optimize && bundle?.wasm;
      // LLVM can lower checked 64-bit products to __multi3 in both the
      // downloadable program and the separately linked replay guest.
      if (whole && !compiledMath) compiledMath = await fetchBytes('./frame-math.o');
      // The backend consumes canonical Foundation in the bundled grammar.
      // Keep one result without user link inputs. Whole-program mode also
      // links the compiler runtime, so it needs a distinct cache key.
      const cacheable = Object.keys(inputs).length === 0;
      const reused = cacheable && wasmProduct?.source === formatted.source && wasmProduct.optimize === optimize && wasmProduct.whole === whole;
      let compiled;
      if (shipped) {
        compiled = {...shipped,wasm:Uint8Array.from(shipped.wasm)};
      } else if (reused) {
        compiled = wasmProduct.compiled;
      } else {
        wasmProduct = undefined;
        send({ phase: 'Compiling LLVM…' });
        const at = performance.now();
        const linkInputs = whole ? {'frame-math.o':compiledMath} : inputs;
        compiled = loaded.compiler.compile(formatted.source,{inputs:linkInputs,optimize});
        timings.llvm = performance.now() - at;
        Object.assign(timings, compiled.timings);
        if (cacheable && compiled.status !== 'error') wasmProduct = {source:formatted.source,optimize,whole,compiled};
      }
      timings.wasmBuild = shipped ? 'Loaded packaged executable' : reused ? 'Reused executable' : 'Invoked LLVM';
      const diagnostic = result => originalDiagnostic(result, formatted.spans, formatted.sourceMap);
      if (compiled.status === 'error') { send({ result: diagnostic(compiled), timings }); return; }
      let artifact = compiled;
      if (admitted || temporal) {
        if (download?.source !== ordinary.source || download.optimize !== optimize) {
          const standalone = loaded.compiler.compile(ordinary.source,{inputs,optimize});
          if (standalone.status === 'error') throw Error(standalone.error);
          download = {source:ordinary.source,optimize,artifact:standalone};
        }
        artifact = download.artifact;
      }
      send({ llvm: { before: artifact.before, after: artifact.after, disassembly: artifact.disassembly, wasm: artifact.wasm }, timings });
      if (whole && !compiledInput) {
        send({phase:'Instrumenting LLVM…'});
        const start = performance.now();
        const object = loaded.compiler.compileTemporalProject({entry,files:drive,builtins:{...builtins,foundation,bedrock},library},
          files?.[0]?.text ?? source,optimize,'object',undefined,{'frame-math.o':compiledMath});
        if (object.status === 'error') { send({result:object,timings}); return; }
        // The object's temporal profile names the host transport it links.
        const hostFile = opcodeHostFile(object.executionProfile);
        if (!compiledHosts.has(hostFile)) compiledHosts.set(hostFile, await fetchBytes(hostFile));
        const binary = linkOpcodeGuest(loaded.compiler,object.object,compiledHosts.get(hostFile),compiledMath);
        timings.instrument = performance.now()-start;
        compiledInput = {key:graphKey,backend,streamKey,formatted,binary,sourceMap:object.sourceMap,sourceRevision:id};
      }
      if (!await permitExecution(event, formatted?.graphics)) return;
      if (whole) {
        await runCompiledInput(compiledInput,event,timings,send);
        return;
      }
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
      }, {stdin, onBytes:temporal ? programRecording.capture : streamHistory?.output, imports:{...gpu?.imports,...streamHistory?.imports,...(temporal && programRecording.imports)}});
      send({...finishStream(terminal),result:finish(diagnostic(terminal)), graphicsFrame:await finishGraphics(terminal), timings});
    }
  } catch (error) {
    try { await closeCompute(); await finishGraphics(); }
    catch (cleanup) { send({error:error.message + '\n' + cleanup.message,timings}); return; }
    if (error.errorFile) send({result:{status:'error',error:error.message,errorFile:error.errorFile,errorOffset:error.errorOffset,output:''},timings});
    else send({error:error.message,graphInputRejected:error.graphInputRejected,timings});
  } finally {
    if (temporal) programRecording?.discard();
    if (recording) { streamHistory.close(); streamHistory = undefined; }
    if (handle && handle !== graphInput?.handle) tower.destroyExecution(handle);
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
  if (command === 'inspectGraphOpcodes') {
    try {
      if (!graphInput || desired || draining) throw new Error('Graph opcode history unavailable or busy');
      postMessage({id,opcodePage:graphInput.session.inspect(event.data)});
    } catch (error) { postMessage({id,error:error.message}); }
    return;
  }
  if (command === 'dynamicEdit') {
    if (dynamicSession?.id === id) dynamicSession.session.edit(installedPath(event.data.path,event.data.library),event.data.text);
    return;
  }
  if (command === 'cancel' && dynamicSession?.id === id) dynamicSession.session.cancel();
  if (command === 'closeCompute') postMessage({closingCompute:true});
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
