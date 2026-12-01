// Run the distributed reactor over the catalog produced by the Tower packager.
import {readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {gunzipSync} from 'node:zlib';
import {webcrypto} from 'node:crypto';
import {compileShaderAssets, projectShaderCompiler, requireTowerShaderSources, shaderRequests} from '../src/shader-assets.mjs';
import {shaderSourceDigest, moduleKey, shaderTarget, textDigest, shaderReceiptsPath} from '../src/shader-package.mjs';
import {exportProject} from '../src/project-archive.mjs';
import {sha256} from '../src/fetch-bytes.mjs';

export async function packageShaders(dist, names) {
  globalThis.crypto ??= webcrypto;
  const builtins = Object.fromEntries(await Promise.all(names.map(async name =>
    [name, await readFile(join(dist, name + '.tower'), 'utf8')])));
  const catalogPath = join(dist, 'examples.json');
  const catalog = JSON.parse(await readFile(catalogPath));
  const compressed = await readFile(join(dist, 'tower-llvm.wasm.gz'));
  const llvm = gunzipSync(compressed);
  const compilerSha256 = await sha256(llvm);
  const registry = {target:shaderTarget, compilerSha256, compilerAssetSha256:await sha256(compressed), modules:{}};
  const compiler = {llvm:await WebAssembly.compile(llvm)};
  async function savedProject(directory, name, paths) {
    const root = new URL('../../scaffolding/examples/shader_compute/' + directory + '/', import.meta.url);
    const files = await Promise.all(paths.map(async path => ({path, text:await readFile(new URL(path, root), 'utf8')})));
    return {version:1, name, runtime:'graphics', active:'main.tower', files, builtins, links:{}};
  }
  const indexed = await savedProject('indexed', 'Indexed word storage', ['main.tower', 'words.tower', 'words.shader.json']);
  const header = await savedProject('dispatch_header', 'Indexed dispatch header', [
    'main.tower', 'words.tower', 'controls.tower', 'packet.tower', 'cases.tower', 'words.shader.json', 'controls.shader.json',
  ]);
  for (const example of [...catalog.filter(example => example.runtime === 'graphics'), indexed, header]) {
    requireTowerShaderSources(example.files);
    const requests = shaderRequests(example.files);
    if (!requests.length) throw Error(example.id + ': missing shader stage manifest');
    const project = {files:example.files, builtins, entry:example.files[0].path, library:'.tower', compiler};
    const backend = await projectShaderCompiler(project);
    const outputs = compileShaderAssets(backend, project, requests);
    const sourceSha256 = await shaderSourceDigest(project);
    const modules = [];
    for (const [i, {path, wgsl, varyings}] of outputs.entries()) {
      const {stages} = requests[i];
      const key = await moduleKey(compilerSha256, sourceSha256, path, stages);
      const hash = await textDigest(wgsl);
      registry.modules[key] = hash;
      if (varyings) (registry.varyings ??= {})[key] = varyings;
      modules.push({path, stages, key, sha256:hash, wgsl});
    }
    example.shaderPackage = {target:shaderTarget, compilerSha256, sourceSha256, modules};
  }
  for (const [name, project] of [['indexed-words.zip', indexed], ['dispatch-header.zip', header]]) {
    const archive = await exportProject(project).arrayBuffer();
    await writeFile(join(dist, name), new Uint8Array(archive));
  }
  await writeFile(catalogPath, JSON.stringify(catalog) + '\n');
  await writeFile(join(dist, shaderReceiptsPath), JSON.stringify(registry, null, 2) + '\n');
}
