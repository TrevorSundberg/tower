import {fetchBytes} from './fetch-bytes.mjs';
import {loadLLVM} from './llvm-host.mjs';
import {platformImports, stdinReader} from './platform.mjs';

const maxProjectRows = 256;

// Compile the entry in its editable module environment, just as for a compiler
// project unit. Executable mode links the normal runtime and explicit exports.
export async function lowerTemporalProject({files, builtins, library}, llvm) {
  const entry = files.find(file => file.path.endsWith('.tower'));
  if (!entry) throw new Error('Missing temporal project entry');
  const compiler = await loadLLVM(llvm ?? await fetchBytes('./tower-llvm.wasm.gz'), undefined,
    builtins.foundation, undefined, builtins.bedrock, {tower:builtins.tower, builtins});
  compiler.configureModules({entry:entry.path, files, builtins, library, replaceBuiltins:true});
  const product = compiler.compile(entry.text, {optimize:false});
  if (product.status === 'error') {
    const {errorFile, errorOffset} = product;
    const message = errorFile && !product.error.startsWith(errorFile + ':')
      ? errorFile + ' (byte ' + errorOffset + '): ' + product.error : product.error;
    throw Object.assign(new Error(message), {errorFile, errorOffset});
  }
  return WebAssembly.compile(product.wasm);
}

// All reads of the borrowed Wasm memory happen synchronously. Only copied text
// and scalar receipt fields cross the worker boundary.
export async function openTemporalGuest(wasm) {
  let api, owner = 0, accepted = false, receipt, decoder;
  const encoder = new TextEncoder();
  const memory = () => new Uint8Array(api.memory.buffer);
  const context = {memory};
  function string(pointer) {
    const bytes = memory(), start = pointer >>> 0;
    const end = bytes.indexOf(0, start);
    if (!start || end < 0) throw new Error('Invalid temporal guest string');
    return new TextDecoder().decode(bytes.subarray(start, end));
  }
  function write(stream, bytes, newline = false) {
    const length = bytes.length + Number(newline);
    if (receipt.outputBytes + length > 65536) throw new Error('Temporal guest output exceeds 65536 bytes');
    receipt.outputBytes += length;
    receipt.outputWrites++;
    receipt.output += decoder.decode(bytes, {stream:!newline});
    if (newline) receipt.output += '\n';
  }
  const platform = platformImports((stream, bytes) => write(stream, bytes));
  const env = {
    abort:platform.abort.wasm,
    platform_read:(...args) => platform.platform_read(context, ...args),
    platform_write:(...args) => platform.platform_write(context, ...args),
  };
  const tower = {
    trap(message, offset) { throw new Error(string(message) + ' at byte ' + (offset >>> 0)); },
    print(kind, bits, width) {
      // The runtime formats floating point as a counted UTF-8 span (tag 256).
      if (kind === 256) {
        write(1, new Uint8Array(api.memory.buffer, Number(bits), width), true);
        return;
      }
      const signed = {0:32, 6:64, 12:8, 13:16};
      const value = kind === 2 ? (bits ? 'true' : 'false')
        : kind === 3 ? '0x' + BigInt.asUintN(width * 8, bits).toString(16).padStart(width * 2, '0')
        : signed[kind] ? BigInt.asIntN(signed[kind], bits) : BigInt.asUintN(64, bits);
      write(1, encoder.encode(String(value) + '\n'));
    },
  };
  const module = wasm instanceof WebAssembly.Module ? wasm : await WebAssembly.compile(wasm);
  api = (await WebAssembly.instantiate(module, {env, tower})).exports;
  for (const name of ['tower_main', 'project_open', 'project_apply', 'project_close',
    'project_rows', 'project_label', 'project_value', 'project_entries']) {
    if (typeof api[name] !== 'function') throw new Error('Temporal project is missing export ' + name);
  }
  let closed = false;
  return {
    apply(stdin) {
      if (closed) throw new Error('Temporal project is closed');
      receipt = {rows:[], callbackEntries:0, output:'', outputBytes:0, outputWrites:0, retained:accepted};
      decoder = new TextDecoder();
      context.stdin = stdinReader(stdin);
      try {
        if (!owner) {
          api.tower_main();
          owner = api.project_open();
          if (!owner) throw new Error('Could not open temporal project history');
        }
        const error = api.project_apply(owner, encoder.encode(stdin).length);
        if (error) throw Object.assign(new Error(string(error)), {inputRejected:true});
        const count = api.project_rows() >>> 0;
        if (count > maxProjectRows) throw new Error('Temporal project requested ' + count
          + ' rows. The receipt limit is ' + maxProjectRows + '.');
        for (let i = 0; i < count; i++) {
          const label = string(api.project_label(i)), value = api.project_value(owner, i) >>> 0;
          const entries = api.project_entries(owner, i) >>> 0;
          receipt.rows.push({label, value, entries});
          receipt.callbackEntries += entries;
        }
        accepted = true;
        receipt.output += decoder.decode();
        return receipt;
      } finally { context.stdin = receipt = decoder = undefined; }
    },
    close() {
      if (!closed && owner) api.project_close(owner);
      closed = true;
      owner = 0;
    },
  };
}

export function temporalProjectMessages(send) {
  let guest;
  return async data => {
    try {
      if (data.action === 'compile') {
        guest = await openTemporalGuest(await lowerTemporalProject(data.project, data.llvm));
        send({action:'ready'});
      } else if (data.action === 'apply') {
        send({action:'result', id:data.id, result:guest.apply(data.stdin)});
      } else {
        throw new Error('Unknown temporal project request');
      }
    } catch (error) {
      send({id:data.id, error:error.message, diagnostic:{errorFile:error.errorFile,
        errorOffset:error.errorOffset, inputRejected:!!error.inputRejected}, fatal:!error.inputRejected});
    }
  };
}

if (typeof self !== 'undefined' && typeof document === 'undefined') {
  const receive = temporalProjectMessages(data => self.postMessage(data));
  self.onmessage = ({data}) => receive(data);
}
