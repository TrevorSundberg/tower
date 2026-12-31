import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { mkdir, copyFile, readFile, writeFile, rm } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { assetPackager } from './asset-packager.mjs';
import { bundleSite } from './site-bundles.mjs';
import { siteContent } from './site-content.mjs';
import { siteTargets } from './site-targets.mjs';

// The whole site in playground/dist. The complete check runs these parts as separate steps.
const root = fileURLToPath(new URL('..', import.meta.url));
const dist = path.join(root, 'dist'), made = path.join(root, '../build');
const fullDeployment = process.env.TOWER_REQUIRE_BACKENDS === '1';
const packager = assetPackager(path.join(root, '..'));
const digest = async file => createHash('sha256').update(await readFile(file)).digest('hex');
const optional = async action => {
  try { return await action(); } catch (error) { if (error.code !== 'ENOENT') throw error; }
};
const copyOptional = async (file, name) => await optional(async () => { await copyFile(path.join(made, file), path.join(dist, name)); return true; }) ?? false;
// dist is generated output. Never publish stale optional backends/target packs.
await rm(dist, { recursive: true, force: true });
await bundleSite(dist);
for (const file of ['tower.wasm','frame-math.o','native_generic_host.o','dynamic-wasm32.a','script_recorder.wasm','script_runtime.wasm','stream_history.wasm','script_program.json'])
  await copyFile(path.join(made, 'browser-wasi', file), path.join(dist, file));
const engine = await digest(path.join(dist, 'tower.wasm'));
// prepare-landing-demos.mjs formats the demos with this exact reactor.
const demos = path.join(made, 'browser-wasi/landing_demos.json');
if (JSON.parse(await readFile(demos, 'utf8')).engineHash !== engine)
  throw new Error('Landing demos belong to a different tower.wasm. Run prepare-landing-demos.mjs with the installed reactor.');
const threads = await copyOptional('browser-wasi-threads/tower.wasm', 'tower-threads.wasm');
if (process.env.TOWER_REQUIRE_THREADS === '1' && !threads)
  throw new Error('Threaded deployment requires build-threads.sh.');
const llvm = await copyOptional('browser-wasi-llvm/tower-llvm.wasm', 'tower-llvm.wasm');
const image = JSON.parse(await readFile(path.join(dist, 'script_program.json'), 'utf8'));
for (const [file, hash] of [['tower.wasm',image.graphHash],['script_runtime.wasm',image.runtimeHash],
  ['script_recorder.wasm',image.recorderHash]]) {
  if (hash !== await digest(path.join(dist, file)))
    throw new Error('Packaged script image runtime mismatch for ' + file + '. Rebuild the script image.');
}
if (image.compilerHash && (!llvm || image.compilerHash !== await digest(path.join(dist, 'tower-llvm.wasm'))))
  throw new Error('Packaged script image belongs to a different LLVM compiler. Run prepare-script-image.mjs with the installed reactors.');
const cross = await copyOptional('browser-wasi-llvm/tower-cross.wasm', 'tower-cross.wasm');
// Produced from the actual native build manifests, including each new Tower port.
// Keep parser-only development builds usable; a publication requires the recipe.
const project = path.join(made, 'compiler-project');
const recipe = llvm && cross ? await optional(async () => JSON.parse(await readFile(path.join(project, 'project.json'), 'utf8'))) : undefined;
await siteContent(dist, { demos, capabilities: { llvm, cross, threads, compiler: recipe !== undefined } });
if (cross) await siteTargets(dist, { packs: path.join(made, 'targets'), sdk: fullDeployment ? path.join(made, 'native/share/tower') : undefined });
if (fullDeployment && (!llvm || !cross))
  throw new Error('Full deployment requires both LLVM reactors and target support packs.');
if (fullDeployment && !recipe)
  throw new Error('Full deployment requires the compiler project. Run build-wasm.sh and build-llvm.sh with TOWER_BROWSER_CROSS=ON.');
if (recipe) {
  await mkdir(path.join(dist, 'compiler'), { recursive: true });
  for (const name of ['project.json', ...Object.values(recipe.reactors).flatMap(reactor => reactor.support)])
    await copyFile(path.join(project, name), path.join(dist, 'compiler', name));
}
execFileSync(packager, [dist, path.join(root, '../scaffolding/examples'), ...(fullDeployment ? ['--first-edit'] : [])], { stdio: 'inherit' });
if (fullDeployment) {
  const { collectFirstEdit } = await import('./package-first-edit.mjs');
  const { packageShaders } = await import('./package-shaders.mjs');
  // Both consumers read the prepared reactors. The browser writes compiler
  // objects and the shader packager writes the example catalog and archives.
  const results = await Promise.allSettled([collectFirstEdit(dist, dist),
    packageShaders(dist, path.join(dist, 'tower.wasm'), path.join(dist, 'tower-llvm.wasm.gz'), dist)]);
  const failures = results.filter(result => result.status === 'rejected').map(result => result.reason);
  if (failures.length) throw new AggregateError(failures, 'Could not finish packaging the site');
  execFileSync(packager, [dist], { stdio: 'inherit' });
}
console.log(`Static playground built: ${dist} (LLVM module ${llvm ? 'included' : 'not built'})`);
