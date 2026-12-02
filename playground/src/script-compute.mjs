// One checked module environment and Wasm application own the device across
// Execute requests. Only the script root reported by the compiler may change.
import {executeWasm} from './llvm-host.mjs';
import {projectShaderCompiler} from './shader-assets.mjs';
import {openGraphics} from './graphics-imports.mjs';

export async function openScriptCompute(request, publishArtifact) {
  const {drive:files, builtins, library, entry, compiler, shaderPackage, optimize, inputs, stdin} = request;
  const legacy = shaderPackage.scriptSelector;
  let selectorPath = legacy ?? entry;
  if (!files.some(file => file.path === selectorPath)) throw Error('Missing compute selector ' + selectorPath);
  const backend = await projectShaderCompiler({files, builtins, library, entry, compiler});
  const compiled = backend.compile(files.find(file => file.path === entry).text, {optimize,inputs});
  if (compiled.status === 'error') throw Object.assign(Error(compiled.error),compiled);
  const roots = backend.scriptRoots();
  let root;
  if (legacy) {
    if (roots.length !== 1 || !files.some(file => file.path === roots[0])) throw Error('Expected one editable compute script import');
    [root] = roots;
  }
  const {before, after, disassembly, wasm} = compiled;
  publishArtifact({before, after, disassembly, wasm});
  const gpu = await openGraphics([]);
  let selector, guest, code, diagnostic, observedRevision, revision = 0;
  function string(memory, pointer) {
    const end = memory.indexOf(0,pointer);
    if (pointer <= 0 || end < pointer) throw Error('Invalid guest compute string');
    return new TextDecoder().decode(memory.subarray(pointer,end));
  }
  try {
    const started = await executeWasm(compiled, undefined, {stdin, onInstance:instance => { guest = instance.exports; },
      imports:{...gpu.imports,
        browser_compile_compute(context, pointer, group, binding) {
          const symbol = legacy ? string(context.memory(),pointer) : 'selected_compute';
          const result = backend.compileComputeSymbol(selector.text, {symbol, indexedStorage:{group,binding}, locate:!legacy});
          if (result.status === 'error') { diagnostic = result; return 0; }
          const selected = backend.scriptRoots();
          if (legacy) {
            if (selected.length !== 1 || selected[0] !== root) throw Error('Compute selector resolved a different script');
          } else {
            if (!files.some(file => file.path === result.selectorFile) ||
                !roots.includes(result.declarationFile) || !selected.includes(result.declarationFile)) {
              diagnostic = {error:'Expected an application selector returning a function from an editable script import',
                errorFile:entry, errorOffset:0};
              return 0;
            }
            root = result.declarationFile;
            // This owner came from the checked application. matches() freezes
            // its source and imports across edits to the selected script.
            if (result.selectorFile !== root) selectorPath = result.selectorFile;
          }
          code = new TextEncoder().encode(result.wgsl);
          return code.length;
        },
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
          next.drive[i].path === path && (path === root || next.drive[i].text === text)) &&
        Object.keys(next.builtins).length === Object.keys(builtins).length &&
        Object.entries(builtins).every(([name,text]) => next.builtins[name] === text);
    },
    async run(next, current) {
      if (next.sourceRevision !== observedRevision || (diagnostic && !guest.active_pipeline() && next.freshProgram)) {
        diagnostic = undefined;
        selector = next.drive.find(file => file.path === selectorPath);
        backend.configureModules({entry:selectorPath, files:next.drive});
        let requested;
        try { requested = guest.replace_compute(++revision); }
        finally { code = undefined; }
        if (requested) {
          while (current()) {
            const status = guest.poll_compute();
            if (status === 1) break;
            if (status !== 0) {
              diagnostic = {error:string(new Uint8Array(guest.memory.buffer),guest.pipeline_message())};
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
