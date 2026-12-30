// One checked module environment and Wasm application own the device across
// Execute requests. Only the script root reported by the compiler may change.
import {executeWasm} from './llvm-host.mjs';
import {projectShaderCompiler} from './shader-assets.mjs';
import {openGraphics} from './graphics-imports.mjs';

function guestString(memory, pointer) {
  const end = memory.indexOf(0,pointer);
  if (pointer <= 0 || end < 0) throw Error('Invalid guest compute string');
  return new TextDecoder().decode(memory.subarray(pointer,end));
}

// Capture the application's script roots while its checked graph is current.
// Copy only the checked identities needed after the application graph closes.
export function computeScriptBinding(backend, files, entry, legacyPath, application = {}) {
  const roots = backend.scriptRoots();
  const legacy = legacyPath !== undefined;
  let selector = legacy ? legacyPath : entry;
  if (!files.some(file => file.path === selector)) throw Error('Missing compute selector ' + selector);
  if (legacy && (roots.length !== 1 || !files.some(file => file.path === roots[0])))
    throw Error('Expected one editable compute dynamic import');
  const keys = application.computeProducers?.map(({offset,symbol}) => {
    const file = application.sourceMap.files.find(f => offset >= f.base && offset <= f.base + f.length);
    if (!file || !roots.includes(file.path) || !files.some(f => f.path === file.path))
      throw Error('Expected a compute producer from an editable dynamic import');
    return {path:file.path,symbol};
  });
  let root = legacy ? roots[0] : undefined;
  return {
    get root() { return root; },
    compileIndexed(drive, key, group, binding) {
      const producer = keys?.[key - 1];
      if (!producer) return {status:'error',error:'Unknown application compute producer key',errorFile:entry,errorOffset:0};
      backend.configureModules({entry:producer.path, files:drive});
      const source = drive.find(file => file.path === producer.path).text;
      const result = backend.compileShader(source, {entry:producer.symbol, stage:'compute', workgroupSize:[1,1,1],
        indexedStorage:{group,binding}, locate:true});
      if (result.status === 'error') {
        if (result.error === 'exported function not found')
          return {...result,error:`Missing indexed compute producer '${producer.symbol}' in ${producer.path}`};
        return result;
      }
      if (result.declarationFile !== producer.path)
        return {status:'error',error:'Indexed compute producer changed module',errorFile:producer.path,errorOffset:0};
      root = producer.path;
      return result;
    },
    compile(drive, context, pointer, group, binding) {
      if (keys) throw Error('Expected the checked compute request ABI');
      if (!legacy && pointer !== 0) throw Error('Application compute selector requires a null name');
      // Profile-only PR 120 saves used a null argument for this export.
      const symbol = legacy ? guestString(context.memory(),pointer) : 'selected_compute';
      backend.configureModules({entry:selector, files:drive});
      const source = drive.find(file => file.path === selector).text;
      const result = backend.compileComputeSymbol(source, {symbol, indexedStorage:{group,binding}, locate:!legacy});
      if (result.status === 'error') return result;
      const selected = backend.scriptRoots();
      if (legacy) {
        if (selected.length !== 1 || selected[0] !== root) throw Error('Compute selector resolved a different script');
      } else {
        if (!drive.some(file => file.path === result.selectorFile) ||
            !roots.includes(result.declarationFile) || !selected.includes(result.declarationFile))
          return {status:'error',error:'Expected an application selector returning a function from an editable dynamic import',
            errorFile:entry, errorOffset:0};
        root = result.declarationFile;
        if (result.selectorFile !== root) selector = result.selectorFile;
      }
      return result;
    },
  };
}

export async function openScriptCompute(request, publishArtifact) {
  const {drive:files, builtins, library, entry, compiler, shaderPackage, optimize, inputs, stdin} = request;
  const legacy = shaderPackage.scriptSelector;
  const backend = await projectShaderCompiler({files, builtins, library, entry, compiler});
  const compiled = backend.compile(files.find(file => file.path === entry).text, {optimize,inputs,liveIndexedCompute:true});
  if (compiled.status === 'error') throw Object.assign(Error(compiled.error),compiled);
  const selection = computeScriptBinding(backend, files, entry, legacy, compiled);
  const {before, after, disassembly, wasm} = compiled;
  publishArtifact({before, after, disassembly, wasm});
  const gpu = await openGraphics([]);
  let compilingFiles, guest, code, diagnostic, observedRevision, revision = 0;
  function receive(result) {
    if (result.status === 'error') { diagnostic = result; return 0; }
    code = new TextEncoder().encode(result.wgsl);
    return code.length;
  }
  try {
    const started = await executeWasm(compiled, undefined, {stdin, onInstance:instance => { guest = instance.exports; },
      imports:{...gpu.imports,
        browser_compile_compute:(...args) => receive(selection.compile(compilingFiles,...args)),
        browser_compile_indexed_compute:(_,key,group,binding) => receive(selection.compileIndexed(compilingFiles,key,group,binding)),
        browser_compute_code(context,pointer,capacity) {
          if (!code || capacity < code.length) return 0;
          context.memory().set(code,pointer);
          return code.length;
        },
      }});
    if (started.status === 'error') throw Object.assign(Error(started.error),started);
    for (const name of ['replace_compute','poll_compute','discard_compute','dispatch_compute','accepted_revision',
      'active_pipeline','pipeline_message','close_compute'])
      if (typeof guest[name] !== 'function') throw Error('Missing compute application export ' + name);
  } catch (error) { await gpu.finish(false); throw error; }

  function rejection() {
    const accepted = guest.accepted_revision();
    const hint = accepted ? '\nExecute again to dispatch accepted revision ' + accepted + '.' : '';
    return {accepted,result:{...diagnostic,status:'error',error:diagnostic.error + hint,output:''}};
  }
  return {
    matches(next) {
      // Link-input and compiler changes retire the worker at the editor. Keep
      // non-script source changes, including renames and removals, observable.
      return next.entry === entry && next.library === library && next.optimize === optimize && next.stdin === stdin &&
        next.compiler?.revision === compiler?.revision && next.shaderPackage.profile === shaderPackage.profile && next.shaderPackage.scriptSelector === legacy &&
        next.drive.length === files.length && files.every(({path,text},i) =>
          next.drive[i].path === path && (path === selection.root || next.drive[i].text === text)) &&
        Object.keys(next.builtins).length === Object.keys(builtins).length &&
        Object.entries(builtins).every(([name,text]) => next.builtins[name] === text);
    },
    async run(next, current) {
      if (next.sourceRevision !== observedRevision || (diagnostic && !guest.active_pipeline() && next.freshProgram)) {
        diagnostic = undefined;
        compilingFiles = next.drive;
        let requested;
        try { requested = guest.replace_compute(++revision); }
        finally { compilingFiles = code = undefined; }
        if (requested) {
          while (current()) {
            const status = guest.poll_compute();
            if (status === 1) break;
            if (status !== 0) {
              diagnostic = {error:guestString(new Uint8Array(guest.memory.buffer),guest.pipeline_message())};
              break;
            }
            await new Promise(resolve => setTimeout(resolve,0));
          }
          if (!current()) { guest.discard_compute(); return; }
        } else diagnostic ??= {error:'Compute replacement refused'};
        observedRevision = next.sourceRevision;
        if (diagnostic) return rejection();
      }
      if (diagnostic && (!next.freshProgram || !guest.active_pipeline()))
        return rejection();
      if (!current()) return;
      const packets = await gpu.readSubmission(() => {
        if (!guest.dispatch_compute()) throw Error('No accepted compute pipeline');
      });
      const size = packets.reduce((sum,packet) => sum + packet.length,0);
      const accepted = guest.accepted_revision();
      return {accepted, graphicsFrame:{summary:'Compute revision ' + accepted + ' · ' + size + ' mapped bytes' +
        (diagnostic ? ' · using last accepted pipeline' : '')}, result:{status:'done',output:''}};
    },
    async close() {
      try { guest.close_compute(); }
      finally { await gpu.finish(true); }
    },
  };
}
