import {loadLLVM} from './llvm-host.mjs';

export const objectHost = typeof TOWER_OBJECT_HOST === 'string' ? TOWER_OBJECT_HOST : undefined;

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
      const result = compiler.compile(sources.get(entry),{library:true,emit:'object',inspect:false,previousRaw:data.previousRaw,collect:data.collect});
      const end = performance.timeOrigin + performance.now();
      const error = result.status === 'error' ? (result.errorFile || entry)+': '+result.error : undefined;
      const object = result.object;
      const reused = result.status === 'reuse-object';
      const receipt = result.receipt;
      const transfer = [object,receipt?.reads,receipt?.raw].filter(Boolean).map(bytes => bytes.buffer);
      send({type:'result',unit:data.unit,revision,profile,objectHost,object,reused,receipt,error,start,end},transfer);
    } catch (error) {
      send({type:'fatal',error:error.message || String(error)});
    }
  };
}
