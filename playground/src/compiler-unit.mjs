import {loadLLVM, maxRawBytes} from './llvm-host.mjs';

export const objectHost = typeof TOWER_OBJECT_HOST === 'string' ? TOWER_OBJECT_HOST : undefined;
export const maxReceiptBytes = 32 * 1024 * 1024;

// Snapshot the borrowed Wasm bytes before the compiler releases its trace.
// Only a unit too large to transfer as text needs a gzip payload.
function captureLargeRaw(text) {
  if (text.length <= maxReceiptBytes && typeof CompressionStream === 'function' && typeof DecompressionStream === 'function')
    return new Blob([text]);
}

// Gzip's first two bytes cannot begin UTF-8 LLVM text. Bound expansion
// before handing the exact NUL-terminated text back to the Tower comparator.
async function unpackRaw(bytes) {
  if (bytes.byteLength < 18 || bytes.byteLength > maxRawBytes) throw new Error('Invalid compressed LLVM receipt');
  const size = new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength).getUint32(bytes.byteLength-4,true);
  if (size <= maxRawBytes || size > maxReceiptBytes) throw new Error('Invalid retained LLVM size');
  const text = new Uint8Array(size);
  let at = 0;
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
  for await (const chunk of stream) {
    text.set(chunk,at);
    at += chunk.byteLength;
  }
  if (at !== size || text.indexOf(0) !== size-1) throw new Error('Invalid retained LLVM text');
  return text;
}

export function loadUnitCompiler(module, grammar) {
  return loadLLVM(module,undefined,grammar.foundation,undefined,grammar.bedrock,{tower:grammar.tower,builtins:grammar});
}

// A worker owns one complete compiler instance, allocator and in-memory FS.
// Only immutable inputs and owned output bytes cross this boundary. The parent
// controls dispatch through the Tower coordinator, not through this adapter.
export function compilerUnitMessages(send) {
  let compiler, files, grammar, sources, revision, profile;
  return async data => {
    try {
      if (data.type === 'prepare') {
        if (compiler) throw new Error('Compiler worker is already initialized');
        ({files,grammar,revision,profile} = data);
        sources = new Map(files.map(file => [file.path,file.text]));
        compiler = await loadUnitCompiler(data.module,grammar);
        send({type:'ready',revision,profile});
        return;
      }
      if (!compiler || data.revision !== revision || data.profile !== profile)
        throw new Error('Stale compiler worker ticket');
      const {entry} = data;
      if (!sources.has(entry)) throw new Error('Missing compiler entry: '+entry);
      compiler.configureModules({entry,files,builtins:grammar,library:'.'});
      const start = performance.timeOrigin + performance.now();
      let previousRaw = data.previousRaw;
      if (previousRaw?.[0] === 31 && previousRaw[1] === 139) previousRaw = await unpackRaw(previousRaw);
      const result = compiler.compile(sources.get(entry),{library:true,emit:'object',inspect:false,previousRaw,captureLargeRaw,collect:data.collect});
      const receipt = result.receipt;
      if (receipt?.raw instanceof Blob) {
        const stream = receipt.raw.stream().pipeThrough(new CompressionStream('gzip'));
        const packed = new Uint8Array(await new Response(stream).arrayBuffer());
        receipt.raw = packed.byteLength <= maxRawBytes ? packed : undefined;
      }
      const end = performance.timeOrigin + performance.now();
      const error = result.status === 'error' ? (result.errorFile || entry)+': '+result.error : undefined;
      const object = result.object;
      const reused = result.status === 'reuse-object';
      const transfer = [object,receipt?.reads,receipt?.raw].filter(Boolean).map(bytes => bytes.buffer);
      send({type:'result',unit:data.unit,revision,profile,objectHost,object,reused,receipt,error,start,end},transfer);
    } catch (error) {
      send({type:'fatal',error:error.message || String(error)});
    }
  };
}
