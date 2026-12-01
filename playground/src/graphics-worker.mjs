import {loadLLVM, executeWasm} from './llvm-host.mjs';
import {fetchBytes} from './fetch-bytes.mjs';
import {graphicsEntry, openGraphics} from './graphics-imports.mjs';

let retiring = false;
self.onmessage = async ({data}) => {
  if (data.command === 'retireGraphics') {
    retiring = true;
    postMessage({draining:true});
    return;
  }
  const {files, builtins, library, entry, compiler, stdin, inputs} = data;
  try {
    const root = graphicsEntry(files, entry);
    const bytes = compiler?.llvm ?? await fetchBytes('./tower-llvm.wasm.gz');
    const backend = await loadLLVM(bytes, undefined, builtins.foundation, undefined, builtins.bedrock,
      {tower:builtins.tower, builtins});
    backend.configureModules({files, builtins, library, entry:root.path, replaceBuiltins:true});
    if (retiring) throw Error('Graphics run cancelled');
    const compiled = backend.compile(root.text, {inputs});
    if (compiled.status === 'error') throw Object.assign(Error(compiled.error), compiled);
    const gpu = await openGraphics(files);
    let result, frame;
    try {
      if (retiring) throw Error('Graphics run cancelled');
      result = await executeWasm(compiled, undefined, {stdin, imports:gpu.imports});
    }
    finally {
      postMessage({draining:true});
      frame = await gpu.finish(result?.status === 'done');
    }
    if (result.status === 'error') throw Object.assign(Error(result.error), result);
    if (!frame) throw Error('The program finished without submitting a WebGPU frame');
    postMessage({...frame, output:result.output, outputTruncated:result.outputTruncated}, [frame.bitmap]);
  } catch (error) {
    postMessage({error:error.message, errorFile:error.errorFile, errorOffset:error.errorOffset});
  }
};
