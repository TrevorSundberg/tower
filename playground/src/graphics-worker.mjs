import {stageArtifactProfile, stageFoundation} from './stage-artifacts.mjs';
import {getTower, useCompiler} from './compiler-runtime.mjs';
import {executeWasm} from './llvm-host.mjs';
import {resolveShaderAssets, projectShaderCompiler, requireTowerShaderSources} from './shader-assets.mjs';
import {graphicsEntry, graphicsModules, openGraphics} from './graphics-imports.mjs';

let retiring = false;
async function compileProject({files, builtins, library, entry, compiler, shaderPackage, checkedShader, inputs, modules}) {
  let root = graphicsEntry(files, entry);
  if (shaderPackage?.profile === stageArtifactProfile || !shaderPackage && !files.some(file => file.path.endsWith('.shader.json'))) {
    useCompiler(compiler);
    const {tower} = await getTower(builtins.foundation, builtins.bedrock, {entry, files, builtins, library});
    let linked = shaderPackage?.profile === stageArtifactProfile || graphicsModules(modules)?.stageArtifacts;
    if (linked === undefined) {
      const check = tower.compile(files.find(file => file.path === entry).text);
      try { linked = tower.dependencies().some(path => path.endsWith('/library/graphics/stage_artifact.tower')); }
      finally { tower.destroyExecution(check); }
    }
    if (linked) root = {...root, text:stageFoundation(tower,files,entry).source};
  }
  const project = {files, builtins, library, entry:root.path, compiler, shaderPackage, checkedShader};
  const backend = await projectShaderCompiler(project);
  const shaders = await resolveShaderAssets(project, backend);
  if (retiring) throw Error('Graphics run cancelled');
  const compiled = backend.compile(root.text, {inputs});
  if (compiled.status === 'error') throw Object.assign(Error(compiled.error), compiled);
  const {wasm, signatures, sourceMap} = compiled;
  return {wasm, signatures, sourceMap, shaders};
}
self.onmessage = async ({data}) => {
  if (data.command === 'retireGraphics') {
    retiring = true;
    postMessage({draining:true});
    return;
  }
  const {files, stdin} = data;
  try {
    requireTowerShaderSources(files);
    const compiled = data.compiled ?? await compileProject(data);
    const gpu = await openGraphics(compiled.shaders);
    let result, frame;
    try {
      if (retiring) throw Error('Graphics run cancelled');
      result = await executeWasm(compiled, undefined, {stdin, imports:gpu.imports});
    } finally {
      postMessage({draining:true});
      frame = await gpu.finish(result?.status === 'done');
    }
    if (result.status === 'error') throw Object.assign(Error(result.error), result);
    if (!frame) throw Error('The program finished without submitting WebGPU commands');
    const transfers = frame.bitmap ? [frame.bitmap] : [];
    if (data.cacheable) transfers.push(compiled.wasm.buffer);
    postMessage({...frame, declaration:compiled.shaders[0]?.declaration, output:result.output, outputTruncated:result.outputTruncated,
      compiled:data.cacheable ? compiled : undefined}, transfers);
  } catch (error) {
    postMessage({error:error.message, errorFile:error.errorFile, errorOffset:error.errorOffset});
  }
};
