import {loadLLVM} from './llvm-host.mjs';
import {fetchBytes, sha256} from './fetch-bytes.mjs';
import {byteOffsets} from './offsets.mjs';
import {shaderTarget, packageShaderModule, verifiedShaderModules, shaderReceipts, shaderSourceDigest, textDigest} from './shader-package.mjs';
import {sourceLocation} from './source-location.mjs';

const suffix = '.shader.json';

export function requireTowerShaderSources(files) {
  const archived = files.find(file => /\.wgsl$/i.test(file.path));
  if (archived) {
    const manifest = archived.path.replace(/\.wgsl$/i, suffix);
    throw Object.assign(Error(archived.path + ': archived WGSL cannot run. Export a copy, then replace this file with Tower shader stages and ' + manifest + '.'),
      {errorFile:archived.path});
  }
}

export async function projectShaderCompiler({compiler, files, builtins, entry, library = '.tower', shaderPackage}) {
  const bytes = compiler?.llvm ?? await fetchBytes('./tower-llvm.wasm.gz');
  const backend = await loadLLVM(bytes, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins});
  backend.configureModules({files, builtins, entry, library, replaceBuiltins:true});
  if (shaderPackage?.imports || shaderPackage?.request) backend.compilerSha256 = bytes instanceof WebAssembly.Module
    ? compiler.llvmSha256 : await sha256(bytes);
  return backend;
}

export function shaderRequests(files, descriptor) {
  if (descriptor?.imports || descriptor?.profile === 'webidl-graphics-imports-v1') {
    if (descriptor.profile !== 'webidl-graphics-imports-v1') throw Error('Unsupported graphics import profile');
    if (descriptor.importAbi !== undefined && descriptor.importAbi !== 'copy-bytes')
      throw Error('Unsupported graphics import ABI');
    if (descriptor.target && JSON.stringify(descriptor.target) !== JSON.stringify(shaderTarget))
      throw Error('Graphics imports require the browser WebGPU WGSL target');
    if (!Array.isArray(descriptor.imports) || !descriptor.imports.length) throw Error('Missing graphics imports');
    const names = new Set();
    return descriptor.imports.map(({source, symbol, stage}) => {
      if (!files.some(f => f.path === source && f.path.endsWith('.tower')) ||
          typeof symbol !== 'string' || !/^[a-zA-Z_][a-zA-Z0-9_]*$/.test(symbol) || names.has(symbol) ||
          !['vertex','fragment','compute'].includes(stage)) throw Error('Invalid graphics declaration in ' + source);
      names.add(symbol);
      return {path:'tower_shader_' + symbol, stages:[{source, symbol, stage, deviceEntry:'main'}]};
    });
  }
  return files.filter(file => file.path.endsWith(suffix)).map(manifest => {
    const path = manifest.path.slice(0, -suffix.length) + '.wgsl';
    let descriptor;
    try { descriptor = JSON.parse(manifest.text); }
    catch (error) { throw Error(manifest.path + ': ' + error.message); }
    // Older hosts ignore unknown stage fields in a bare array. They reject the
    // versioned envelope before they can dispatch a tiled shader as scalar.
    const indexedProfile = descriptor?.version === 3;
    if (indexedProfile && (descriptor.applicationTarget !== shaderTarget.applicationTarget ||
        descriptor.graphicsApi !== shaderTarget.graphicsApi))
      throw Error(manifest.path + ': expected wasm32-unknown-unknown WebGPU target');
    const gridProfile = indexedProfile || descriptor?.version === 2;
    const specs = gridProfile ? descriptor.stages : descriptor;
    if (!Array.isArray(specs) || !specs.length) throw Error('Expected shader stages in ' + manifest.path);
    const entries = new Set();
    const stages = specs.map(spec => {
      if (!files.some(f => f.path === spec?.source && f.path.endsWith('.tower')))
        throw Error(manifest.path + ': missing Tower shader ' + spec?.source);
      const {source, stage, entry, deviceEntry = 'main', binding = 0, flipY = true} = spec;
      if (spec.workgroupSize !== undefined && !gridProfile)
        throw Error(manifest.path + ': explicit workgroupSize requires a version 2 shader manifest');
      if (indexedProfile || spec.indexedStorage !== undefined) {
        const storage = spec.indexedStorage;
        if (!indexedProfile || stage !== 'compute' || !storage || spec.binding !== undefined ||
            ![storage.group, storage.binding].every(n => Number.isInteger(n) && n >= 0 && n <= 0xffffffff) ||
            JSON.stringify(spec.workgroupSize) !== '[1,1,1]')
          throw Error(manifest.path + ': expected version 3 indexed compute stage with u32 group and binding and workgroupSize [1,1,1]');
      }
      if (entries.has(deviceEntry)) throw Error(manifest.path + ': duplicate device entry ' + deviceEntry);
      entries.add(deviceEntry);
      return {source, stage, entry, deviceEntry,
        ...(indexedProfile ? {indexedStorage:{group:spec.indexedStorage.group, binding:spec.indexedStorage.binding}} : {binding}), flipY,
        ...(spec.workgroupSize !== undefined && {workgroupSize:spec.workgroupSize})};
    });
    return {path, stages};
  });
}

export async function resolveShaderAssets(project, backend) {
  if (project.shaderPackage?.request) {
    backend ??= await projectShaderCompiler(project);
    const payload = await resolveComputeDeclaration(project, backend);
    return [{wgsl:payload.wgsl, declaration:payload}];
  }
  const requests = shaderRequests(project.files, project.shaderPackage);
  if (!requests.length) return [];
  const verified = await verifiedShaderModules(project, requests, Boolean(project.shaderPackage?.imports));
  const modules = [];
  for (const [i, request] of requests.entries()) {
    if (verified?.[i]) modules.push(verified[i]);
    else {
      backend ??= await projectShaderCompiler(project);
      const [output] = compileShaderAssets(backend, project, [request]);
      if (output.symbol && backend.compilerSha256)
        output.artifact = await packageShaderModule(project, backend.compilerSha256, request, output);
      modules.push(output);
    }
  }
  if (project.shaderPackage?.importAbi === 'copy-bytes')
    for (const module of modules) module.copyBytes = true;
  return modules;
}

// A project carries a selector and its target contract. The browser target
// fixes the format, workgroup and device entry for this indexed compute profile.
export async function resolveComputeDeclaration(project, backend) {
  const {request, payload} = project.shaderPackage;
  const {source, symbol, target, hostAbi, stage, indexedStorage} = request;
  if (target !== shaderTarget.applicationTarget || hostAbi !== shaderTarget.hostAbi || stage !== 'compute')
    throw Error('Unsupported declaration target or stage');
  if (typeof symbol !== 'string' || !/^[a-zA-Z_][a-zA-Z0-9_]*$/.test(symbol) ||
      !indexedStorage || ![indexedStorage.group,indexedStorage.binding].every(n => Number.isInteger(n) && n >= 0 && n <= 0xffffffff))
    throw Error('Invalid indexed compute declaration');
  if (Object.keys(request).some(field => !['source','symbol','target','hostAbi','stage','indexedStorage'].includes(field)) ||
      Object.keys(indexedStorage).some(field => !['group','binding'].includes(field))) throw Error('Unsupported compute declaration field');
  if (!project.files.some(f => f.path === source && f.path.endsWith('.tower'))) throw Error('Missing selector module ' + source);
  const compilerSha256 = backend.compilerSha256;
  if (!/^[a-f0-9]{64}$/.test(compilerSha256)) throw Error('Missing selected compiler identity');
  // `reads` are the files that the compile of this declaration has read.
  async function identify(reads) {
    const sourceSha256 = await shaderSourceDigest(project, reads);
    const key = await textDigest(JSON.stringify(['indexed-compute-symbol-v2', shaderTarget, compilerSha256,
      sourceSha256, source, symbol, indexedStorage.group, indexedStorage.binding]));
    return {key, reads, compilerSha256, sourceSha256, target:shaderTarget};
  }
  // ZIP metadata cannot attest its own payload. Accept the installation's
  // pinned receipt or the pair retained locally after a completed execution.
  const known = Array.isArray(payload?.reads) && typeof payload.wgsl === 'string' && await identify(payload.reads);
  if (known && payload.key === known.key) {
    const {key} = known;
    let digest = project.checkedShader?.key === key && project.checkedShader.sha256;
    if (!digest && !project.compiler?.llvm) {
      const registry = await shaderReceipts();
      if (registry?.compilerSha256 === compilerSha256) digest = registry.modules[key];
    }
    if (digest && payload.sha256 === digest && await textDigest(payload.wgsl) === digest)
      return {...known, sha256:digest, wgsl:payload.wgsl};
  }
  const [compiled] = compileShaderAssets(backend, project, [{stages:[{source, symbol, stage, indexedStorage}]}]);
  return {...await identify(compiled.reads), sha256:await textDigest(compiled.wgsl), wgsl:compiled.wgsl};
}

export function compileShaderAssets(backend, project, requests = shaderRequests(project.files, project.shaderPackage)) {
  const {files, builtins, entry} = project;
  const byPath = new Map(files.map(file => [file.path, file]));
  const generated = [];
  try {
    for (const {path, stages} of requests) {
      const parts = [], varyings = [], reads = new Set(['.tower/bedrock.tower', '.tower/foundation.tower', '.tower/tower.tower']);
      for (const spec of stages) {
        const input = byPath.get(spec.source);
        reads.add(input.path);
        const {deviceEntry} = spec;
        backend.configureModules({entry:input.path});
        const computeDeclaration = spec.indexedStorage && spec.symbol;
        const identity = computeDeclaration ? 'compute declaration ' + spec.symbol : spec.stage + ' ' + (spec.symbol ?? spec.entry) + ' → ' + path + '/' + deviceEntry;
        let result;
        try { result = computeDeclaration ? backend.compileComputeSymbol(input.text, spec) : backend.compileShader(input.text, spec); }
        catch (error) { throw Error(input.path + ' (' + identity + '): ' + error.message); }
        if (result.status === 'error') {
          const file = result.errorFile || input.path;
          const source = byPath.get(file)?.text ?? builtins[file.replace(/^\.tower\//,'').replace(/\.tower$/, '')] ?? '';
          const offset = result.errorOffset ?? 0;
          const prefix = source.slice(0, byteOffsets(source)[offset]).split('\n');
          throw Object.assign(Error(sourceLocation(file, prefix.length, [...prefix.at(-1)].length + 1) +
            ' (' + identity + '): ' + result.error), {errorFile:file, errorOffset:offset});
        }
        for (const path of backend.dependencies()) reads.add(path);
        parts.push(result.wgsl);
        if (result.varying !== undefined) varyings.push([deviceEntry,result.varying]);
      }
      const symbol = stages[0].symbol;
      generated.push({path, reads:[...reads].sort(), ...(symbol && {symbol, stage:stages[0].stage}), wgsl:parts.join('\n'), ...(varyings.length && {varyings})});
    }
  } finally { backend.configureModules({entry}); }
  return generated;
}
