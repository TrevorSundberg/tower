import {loadLLVM} from './llvm-host.mjs';
import {fetchBytes} from './fetch-bytes.mjs';
import {byteOffsets} from './offsets.mjs';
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

// Manifests describe the shader handles and entry points the guest requests.
// Compile from this invocation's project snapshot before the guest can submit.
export function compileShaderAssets(backend, project) {
  const {files, builtins, entry} = project;
  const byPath = new Map(files.map(file => [file.path, file]));
  const generated = [];
  const manifests = files.filter(file => file.path.endsWith(suffix));
  if (!manifests.length) return generated;
  try {
    for (const manifest of manifests) {
      const path = manifest.path.slice(0, -suffix.length) + '.wgsl';
      let stages;
      try { stages = JSON.parse(manifest.text); }
      catch (error) { throw Error(manifest.path + ': ' + error.message); }
      if (!Array.isArray(stages) || !stages.length) throw Error('Expected shader stages in ' + manifest.path);
      const entries = new Set(), parts = [];
      for (const spec of stages) {
        const input = byPath.get(spec?.source);
        if (!input || !input.path.endsWith('.tower')) throw Error(manifest.path + ': missing Tower shader ' + spec?.source);
        const deviceEntry = spec.deviceEntry ?? 'main';
        if (entries.has(deviceEntry)) throw Error(manifest.path + ': duplicate device entry ' + deviceEntry);
        entries.add(deviceEntry);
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
      }
      generated.push({path, wgsl:parts.join('\n')});
    }
  } finally { backend.configureModules({entry}); }
  return generated;
}
