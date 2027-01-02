// Memory and foreign-call transport for one engine's Tower-owned recording.
import {scriptImageKey} from './script-image-inputs.mjs';
import {guestBytes} from './host-bytes.mjs';
import {loadTower} from './tower-host.mjs';
import {fetchBytes} from './fetch-bytes.mjs';
import {getCanonicalSources} from './compiler-runtime.mjs';

let service, compiled, packaged;
export async function initialScriptImage(inputs) {
  if (!packaged) {
    const response = await fetch('./script_program.json');
    if (!response.ok) throw new Error('Cannot load packaged script image (HTTP ' + response.status + ')');
    packaged = await response.json();
  }
  return await scriptImageKey(inputs,new Set(packaged.reads)) === packaged.key ? packaged : undefined;
}
export async function scriptImage(source, pointerBytes) {
  if (compiled?.source === source && compiled.pointerBytes === pointerBytes) return compiled.image;
  if (!service) {
    const builtins = await getCanonicalSources();
    // An instance of its own, because the page's programs run in the other one.
    service = await loadTower(await fetchBytes('./tower.wasm'), undefined, builtins.foundation,
      undefined, builtins.bedrock, {tower:builtins.tower, builtins});
  }
  const handle = service.compile(source, {pointerBytes});
  try {
    const checked = service.execute(handle, 0);
    if (checked.status === 'error') throw new Error(checked.error);
    const image = service.mappedScriptImage(handle);
    compiled = {source, pointerBytes, image};
    return image;
  } finally { service.destroyExecution(handle); }
}

export async function openProgramRecording() {
  const {instance} = await WebAssembly.instantiate(await fetchBytes('./script_recorder.wasm'));
  const api = instance.exports, owner = api.script_program_open();
  if (!owner) throw new Error('Cannot open program history');
  const outputLimit = api.script_program_output_limit();
  const bytes = () => new Uint8Array(api.memory.buffer);
  function upload(data, fn) {
    const pointer = data.length ? api.script_program_buffer(data.length) : 0;
    if (data.length && !pointer) throw new Error('Cannot allocate script recording input');
    try { if (data.length) bytes().set(data, pointer); return fn(pointer); }
    finally { if (pointer) api.script_program_free(pointer); }
  }
  let chunks = [], length = 0;
  return {
    close() { api.script_program_close(owner); },
    begin(fresh) {
      chunks = []; length = 0;
      if (!api.script_program_begin(owner, Number(fresh))) throw new Error('Program publication already pending');
    },
    discard() { api.script_program_discard(owner); chunks = []; },
    capture(data) {
      if (data.length > outputLimit - length) throw new Error('Script publication exceeds the output limit');
      if (data.length) { chunks.push(data.slice()); length += data.length; }
    },
    imports: {
      tower_script_code(context, id, key) {
        const identity = guestBytes(context, key, 64);
        if (!identity || !upload(identity, p => api.script_program_key(owner,id,p)))
          throw new Error('Invalid script code identity');
      },
      tower_script_enter(context, id) {
        if (!api.script_program_enter(owner,id)) throw new Error('Cannot record script call');
      },
      tower_script_row(context, id) {
        const entered = api.script_program_select(owner,id,context.outputBytes());
        if (entered < 0) throw new Error('Cannot select script output row');
        return entered;
      },
    },
    publish() {
      const output = new Uint8Array(length);
      let offset = 0;
      for (const chunk of chunks) { output.set(chunk,offset); offset += chunk.length; }
      if (!upload(output, p => api.script_program_commit(owner,p,length))) throw new Error('Cannot publish program output');
      chunks = [];
      const rows = Array.from({length:api.script_program_rows(owner)}, (_, i) => {
        const start = api.script_program_output(owner,i);
        return {bytes:bytes().slice(start,start + api.script_program_length(owner,i)),
          entries:api.script_program_entries(owner,i), reused:!!api.script_program_reused(owner,i)};
      });
      return {generation:api.script_program_generation(owner).toString(), rows};
    },
  };
}
