import {loadLLVM} from './llvm-host.mjs';
import {fetchBytes} from './fetch-bytes.mjs';
import {byteOffsets} from './offsets.mjs';
import {verifiedShaderModules} from './shader-package.mjs';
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

export async function projectShaderCompiler({compiler, files, builtins, entry, library}) {
  const bytes = compiler?.llvm ?? await fetchBytes('./tower-llvm.wasm.gz');
  const backend = await loadLLVM(bytes, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins});
  backend.configureModules({files, builtins, entry, library, replaceBuiltins:true});
  return backend;
}

export function shaderRequests(files) {
  return files.filter(file => file.path.endsWith(suffix)).map(manifest => {
    const path = manifest.path.slice(0, -suffix.length) + '.wgsl';
    let descriptor;
    try { descriptor = JSON.parse(manifest.text); }
    catch (error) { throw Error(manifest.path + ': ' + error.message); }
    // Older hosts ignore unknown stage fields in a bare array. They reject the
    // versioned envelope before they can dispatch a tiled shader as scalar.
    const gridProfile = descriptor?.version === 2;
    const specs = gridProfile ? descriptor.stages : descriptor;
    if (!Array.isArray(specs) || !specs.length) throw Error('Expected shader stages in ' + manifest.path);
    const entries = new Set();
    const stages = specs.map(spec => {
      if (!files.some(f => f.path === spec?.source && f.path.endsWith('.tower')))
        throw Error(manifest.path + ': missing Tower shader ' + spec?.source);
      const {source, stage, entry, deviceEntry = 'main', binding = 0, flipY = true} = spec;
      if (spec.workgroupSize !== undefined && !gridProfile)
        throw Error(manifest.path + ': explicit workgroupSize requires a version 2 shader manifest');
      if (entries.has(deviceEntry)) throw Error(manifest.path + ': duplicate device entry ' + deviceEntry);
      entries.add(deviceEntry);
      return {source, stage, entry, deviceEntry, binding, flipY,
        ...(spec.workgroupSize !== undefined && {workgroupSize:spec.workgroupSize})};
    });
    return {path, stages};
  });
}

export async function resolveShaderAssets(project, backend) {
  const requests = shaderRequests(project.files);
  if (!requests.length) return [];
  return await verifiedShaderModules(project, requests) ??
    compileShaderAssets(backend ?? await projectShaderCompiler(project), project, requests);
}

export function compileShaderAssets(backend, project, requests = shaderRequests(project.files)) {
  const {files, builtins, entry} = project;
  const byPath = new Map(files.map(file => [file.path, file]));
  const generated = [];
  try {
    for (const {path, stages} of requests) {
      const parts = [], varyings = [];
      for (const spec of stages) {
        const input = byPath.get(spec.source);
        const {deviceEntry} = spec;
        backend.configureModules({entry:input.path});
        const identity = spec.stage + ' ' + spec.entry + ' → ' + path + '/' + deviceEntry;
        let result;
        try { result = backend.compileShader(input.text, spec); }
        catch (error) { throw Error(input.path + ' (' + identity + '): ' + error.message); }
        if (result.status === 'error') {
          const file = result.errorFile || input.path;
          const source = byPath.get(file)?.text ?? builtins[file.replace(/^\.tower\//,'').replace(/\.tower$/, '')] ?? '';
          const offset = result.errorOffset ?? 0;
          const prefix = source.slice(0, byteOffsets(source)[offset]).split('\n');
          throw Object.assign(Error(sourceLocation(file, prefix.length, [...prefix.at(-1)].length + 1) +
            ' (' + identity + '): ' + result.error), {errorFile:file, errorOffset:offset});
        }
        parts.push(result.wgsl);
        if (result.varying !== undefined) varyings.push([deviceEntry,result.varying]);
      }
      generated.push({path, wgsl:parts.join('\n'), ...(varyings.length && {varyings})});
    }
  } finally { backend.configureModules({entry}); }
  return generated;
}
