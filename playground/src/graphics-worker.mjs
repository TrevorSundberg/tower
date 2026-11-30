import {loadLLVM, executeWasm} from './llvm-host.mjs';
import {fetchBytes} from './fetch-bytes.mjs';
import {graphicsImports} from './graphics-imports.mjs';

self.onmessage = async ({data:{files, builtins, library, entry, compiler, stdin, inputs}}) => {
  try {
    const source = files.find(file => file.path === entry);
    if (!source) throw Error('Missing Tower entry ' + entry);
    const grammar = builtins;
    const bytes = compiler?.llvm ?? await fetchBytes('./tower-llvm.wasm.gz');
    const backend = await loadLLVM(bytes, undefined, grammar.foundation, undefined, grammar.bedrock,
      {tower:grammar.tower, builtins:grammar});
    backend.configureModules({files, builtins:grammar, library, entry, replaceBuiltins:true});
    const compiled = backend.compile(source.text, {inputs});
    if (compiled.status === 'error') throw Object.assign(Error(compiled.error), compiled);
    // This single-frame playground presents the last completed submission of a
    // successful run. Earlier guest submissions never overwrite a later edit.
    let frame;
    const result = await executeWasm(compiled, undefined, {stdin, imports:graphicsImports(value => { frame = value; })});
    if (result.status === 'error') throw Object.assign(Error(result.error), result);
    if (!frame) throw Error('The program finished without submitting a WebGPU frame');
    postMessage({frame, output:result.output, outputTruncated:result.outputTruncated});
  } catch (error) {
    postMessage({error:error.message, errorFile:error.errorFile, errorOffset:error.errorOffset});
  }
};
