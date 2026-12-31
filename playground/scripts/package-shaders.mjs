import {loadTower} from '../src/tower-host.mjs';
import {stageArtifactProfile, stageFoundation} from '../src/stage-artifacts.mjs';
// Run the distributed reactor over the catalog produced by the Tower packager.
//     node scripts/package-shaders.mjs CONTENT TOWER_WASM TOWER_LLVM_WASM_GZ FOLDER
// CONTENT has the library and the catalog. FOLDER gets the catalog with its shaders and the archives.
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {pathToFileURL} from 'node:url';
import {gunzipSync} from 'node:zlib';
import {webcrypto} from 'node:crypto';
import {compileShaderAssets, projectShaderCompiler, resolveComputeDeclaration, requireTowerShaderSources, shaderRequests} from '../src/shader-assets.mjs';
import {shaderSourceDigest, packageShaderModule, shaderTarget, shaderReceiptsPath} from '../src/shader-package.mjs';
import {liveComputeProject} from '../src/projects.mjs';
import {exportProject, importProject} from '../src/project-archive.mjs';
import {sha256} from '../src/fetch-bytes.mjs';

export async function packageShaders(content, towerWasm, llvmWasm, folder) {
  globalThis.crypto ??= webcrypto;
  await mkdir(folder, {recursive:true});
  const names = JSON.parse(await readFile(join(content, 'builtins.json')));
  const builtins = Object.fromEntries(await Promise.all(names.map(async name =>
    [name, await readFile(join(content, name + '.tower'), 'utf8')])));
  const catalog = JSON.parse(await readFile(join(content, 'examples.json')));
  const archived = JSON.parse(await readFile(join(content, 'archived-examples.json')));
  const compressed = await readFile(llvmWasm);
  const llvm = gunzipSync(compressed);
  const compilerSha256 = await sha256(llvm);
  const registry = {target:shaderTarget, compilerSha256, compilerAssetSha256:await sha256(compressed), modules:{}};
  const compiler = {llvm:await WebAssembly.compile(llvm), llvmSha256:compilerSha256};
  const indexedRoot = new URL('../../scaffolding/examples/shader_compute/indexed/', import.meta.url);
  const indexedFiles = await Promise.all(['main.tower', 'words.tower', 'words.shader.json'].map(async path =>
    ({path, text:await readFile(new URL(path, indexedRoot), 'utf8')})));
  const indexed = {version:1, name:'Indexed word storage', runtime:'graphics', active:'main.tower',
    files:indexedFiles, builtins, links:{}};
  for (const example of [...catalog.filter(example => example.runtime === 'graphics'), ...archived, indexed]) {
    requireTowerShaderSources(example.files);
    if (example.shaderPackage?.profile === stageArtifactProfile) {
      const tower = await loadTower(await readFile(towerWasm), undefined, builtins.foundation,
        undefined, builtins.bedrock, {tower:builtins.tower,builtins});
      try {
        const formatted = stageFoundation(tower,example.files,example.files[0].path);
        example.shaderPackage.foundationSha256 = await sha256(new TextEncoder().encode(formatted.source));
      } finally { tower.close(); }
      continue;
    }
    if (liveComputeProject(example.shaderPackage)) {
      const editable = {...example, version:1, builtins, links:{}, active:'controls.tower'};
      await writeFile(join(folder,'editable-compute.zip'), new Uint8Array(await exportProject(editable).arrayBuffer()));
      continue;
    }
    const requests = shaderRequests(example.files, example.shaderPackage);
    if (!requests.length) throw Error(example.id + ': missing shader stage manifest');
    const project = {files:example.files, builtins, entry:example.files[0].path, library:'.tower', compiler};
    const backend = await projectShaderCompiler(project);
    const outputs = compileShaderAssets(backend, project, requests);
    const sourceSha256 = example.shaderPackage?.imports ? undefined : await shaderSourceDigest(project);
    const modules = [];
    for (const [i, output] of outputs.entries()) {
      const asset = await packageShaderModule(project, compilerSha256, requests[i], output, sourceSha256);
      registry.modules[asset.key] = asset.sha256;
      if (output.varyings) (registry.varyings ??= {})[asset.key] = output.varyings;
      modules.push(asset);
    }
    example.shaderPackage = {...example.shaderPackage, target:shaderTarget, compilerSha256, sourceSha256, modules};
  }
  const archive = await exportProject(indexed).arrayBuffer();
  await writeFile(join(folder, 'indexed-words.zip'), new Uint8Array(archive));
  await writeFile(join(folder, 'examples.json'), JSON.stringify(catalog) + '\n');
  await writeFile(join(folder, 'archived-examples.json'), JSON.stringify(archived) + '\n');
  // Issue the saved fixture's receipt with this distribution's compiler and library.
  const fixture = new URL('../tests/fixtures/checked_compute.zip', import.meta.url);
  const saved = await importProject(new Blob([await readFile(fixture)]));
  saved.builtins = builtins;
  const declaration = {...saved, compiler, entry:saved.files[0].path};
  const backend = await projectShaderCompiler(declaration);
  const payload = await resolveComputeDeclaration(declaration, backend);
  saved.shaderPackage.payload = payload;
  registry.modules[payload.key] = payload.sha256;
  await writeFile(join(folder, 'checked-compute.zip'), new Uint8Array(await exportProject(saved).arrayBuffer()));
  await writeFile(join(folder, shaderReceiptsPath), JSON.stringify(registry, null, 2) + '\n');
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  if (process.argv.length !== 6) throw new Error('Usage: node scripts/package-shaders.mjs CONTENT TOWER_WASM TOWER_LLVM_WASM_GZ FOLDER');
  await packageShaders(...process.argv.slice(2));
}
