// One owner for the compiler VFS, running Tower instance and WebGPU device.
import {computeScriptBinding} from '../../../../../playground/src/script-compute.mjs';
import {loadLLVM} from '../../../../../playground/src/llvm-host.mjs';
import {openGraphics} from '../../../../../playground/src/graphics-imports.mjs';
import {fetchBytes} from '../../../../../playground/src/fetch-bytes.mjs';

async function open() {
  const text = async url => {
    const response = await fetch(url);
    if (!response.ok) throw Error(url + ' HTTP ' + response.status);
    return response.text();
  };
  const library = '../../../../';
  const paths = (await text(library + 'builtin_modules.txt')).trim().split(/\s+/);
  const builtins = Object.fromEntries(await Promise.all(paths.map(async path =>
    [path.slice(0,-6), await text(library + path)])));
  const entry = 'live/app.tower', selector = 'live/select.tower';
  const files = await Promise.all([entry, selector, 'cases.tower', 'packet.tower', 'controls.tower']
    .map(async path => ({path, text:await text('../' + path)})));
  const source = path => files.find(file => file.path === path);
  const compiler = await loadLLVM(await fetchBytes('../../../../../playground/dist/tower-llvm.wasm.gz'),
    undefined, builtins.foundation, undefined, builtins.bedrock, {tower:builtins.tower,builtins});
  compiler.configureModules({entry, files});
  const program = compiler.compile(source(entry).text,{liveIndexedCompute:true});
  if (program.status === 'error') throw Object.assign(Error(program.error), program);
  const roots = compiler.scriptRoots();
  if (roots.length !== 1 || !source(roots[0])) throw Error('Expected one resolved editable shader import');
  const editable = source(roots[0]);
  const selection = computeScriptBinding(compiler, files, entry, undefined, program);
  const gpu = await openGraphics([]);
  let guest, code, observation, diagnostic;
  const context = {memory:() => new Uint8Array(guest.memory.buffer)};
  function string(ptr) {
    const bytes = context.memory(), end = bytes.indexOf(0,ptr);
    if (ptr <= 0 || end < ptr) throw Error('Unterminated guest string');
    return new TextDecoder().decode(bytes.subarray(ptr,end));
  }
  try {
    const env = Object.fromEntries(Object.entries(gpu.imports).map(([name,method]) =>
      [name, method.wasm ?? ((...args) => method(context,...args))]));
    env.browser_compile_indexed_compute = (name,group,binding) => {
      editable.text = observation;
      const result = selection.compile(files,context,name,group,binding,true);
      if (result.status === 'error') {
        diagnostic = {error:result.error, errorFile:result.errorFile, errorOffset:result.errorOffset};
        return 0;
      }
      if (selection.root !== editable.path) throw Error('Selector lost the application script binding');
      code = new TextEncoder().encode(result.wgsl);
      return code.length;
    };
    env.browser_compute_code = (pointer,capacity) => {
      if (!code || capacity < code.length) return 0;
      context.memory().set(code,pointer);
      return code.length;
    };
    const {instance} = await WebAssembly.instantiate(program.wasm, {
      env,tower:{trap(ptr,offset) { throw Error(string(ptr) + ' at byte ' + offset); }}});
    guest = instance.exports;
    guest.tower_main();
  } catch (error) { await gpu.finish(false); throw error; }
  return {
    opened:{path:editable.path, text:editable.text},
    async edit({path,text,revision}) {
      if (path !== editable.path || typeof text !== 'string' || !Number.isInteger(revision) ||
          revision < 1 || revision > 0xffffffff) throw Error('Invalid script observation');
      observation = text;
      diagnostic = undefined;
      let submitted;
      try { submitted = guest.replace_compute(revision); }
      finally { code = observation = undefined; }
      if (submitted) {
        let status;
        while (!closing && (status = guest.poll_compute()) === 0) await new Promise(resolve => setTimeout(resolve,0));
        if (closing) diagnostic = {error:'Compute session is closing'};
        else if (status !== 1) diagnostic = {error:string(guest.pipeline_message())};
      } else diagnostic ??= {error:'Tower refused the compute replacement'};
      return {...diagnostic, accepted:guest.accepted_revision(), pipeline:guest.active_pipeline()};
    },
    async dispatch() {
      const packets = await gpu.readSubmission(() => {
        if (!guest.dispatch_compute()) throw Error('No accepted compute shader');
      });
      return {accepted:guest.accepted_revision(), pipeline:guest.active_pipeline(), packets};
    },
    async close() {
      try { guest.close_compute(); }
      finally { await gpu.finish(true); }
    }
  };
}

let session, queue = Promise.resolve(), closing = false;
self.onmessage = ({data}) => {
  if (closing) return;
  if (data.command === 'close') closing = true;
  queue = queue.then(async () => {
    let result;
    if (data.command === 'open' && !session) {
      session = await open();
      result = session.opened;
    } else if (data.command === 'edit' && session) result = await session.edit(data);
    else if (data.command === 'dispatch' && session) result = await session.dispatch();
    else if (data.command === 'close') {
      try { await session?.close(); }
      finally { session = undefined; }
    } else throw Error('Invalid live compute command');
    postMessage({id:data.id,...result}, result?.packets?.map(packet => packet.buffer) ?? []);
  }).catch(error => postMessage({id:data.id,error:error.message,errorFile:error.errorFile,errorOffset:error.errorOffset}))
    .finally(() => { if (data.command === 'close') self.close(); });
};
