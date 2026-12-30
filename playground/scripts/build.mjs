import { build } from 'esbuild';
import { createHash } from 'node:crypto';
import { mkdir, copyFile, readFile, writeFile, readdir, rm } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { toolPath, tool } from './linux-tool.mjs';
import { landingPage } from './landing-page.mjs';
import { targets, targetInputs, processAssets } from '../src/targets.mjs';
const root = fileURLToPath(new URL('..', import.meta.url));
const dist = path.join(root, 'dist');
const fullDeployment = process.env.TOWER_REQUIRE_BACKENDS === '1';
const packager = process.env.TOWER_PLAYGROUND_ASSET_PACKAGER || path.posix.join(tool('bash',
  [toolPath(path.join(root, 'scripts/build-bootstrap.sh')), '--tools', 'package_playground_assets'],
  {encoding:'utf8', stdio:['ignore','pipe','inherit']}).trim(), 'package_playground_assets');
// dist is generated output. Never publish stale optional backends/target packs.
await rm(dist, { recursive: true, force: true });
await mkdir(dist, { recursive: true });
// Stamp the bundled object worker (including its WASI host, target and flags).
// Nested workers report the same stamp before their objects can be retained.
const objectHostMarker = 'TOWER_OBJECT_HOST_SHA256'.padEnd(64, '_');
await build({ define: {TOWER_OBJECT_HOST:JSON.stringify(objectHostMarker)}, absWorkingDir: root,
  entryPoints: ['src/app.mjs', 'src/worker.mjs', 'src/execution-worker.mjs', 'src/target-worker.mjs',
    'src/language-worker.mjs', 'src/compiler-build-worker.mjs', 'src/compiler-thread-worker.mjs',
    'src/compiler-isolation-worker.mjs', 'src/temporal-project-worker.mjs', 'src/graphics-worker.mjs', 'src/frame-worker.mjs',
    'src/landing.mjs', 'src/landing-worker.mjs', 'src/landing-compiler-worker.mjs'],
  outdir: dist, bundle: true, format: 'esm', target: 'es2022', minify: true,
  sourcemap: true, outExtension: { '.js': '.js' }, legalComments: 'linked' });
const workerPath = path.join(dist, 'compiler-build-worker.js');
const workerText = await readFile(workerPath, 'utf8');
if (!workerText.includes(objectHostMarker)) throw new Error('Missing compiler object host stamp');
const objectHost = createHash('sha256').update(workerText).digest('hex');
await writeFile(workerPath, workerText.replaceAll(objectHostMarker, objectHost));
// The landing page owns the site root. The playground keeps every asset at
// the root and loads them through its document base URL.
await mkdir(path.join(dist, 'playground'));
for (const [file, destination] of [['landing.css', 'landing.css'],
  ['../distribution/install.sh', 'install.sh'], ['../distribution/install.ps1', 'install.ps1'],
  ['index.html', 'playground/index.html'], ['style.css', 'style.css'], ['CNAME', 'CNAME']])
  await copyFile(path.join(root, file), path.join(dist, destination));
for (const file of ['frame-math.o','native_opcode_host.o','dynamic-wasm32.a','script_recorder.wasm','script_runtime.wasm','stream_history.wasm','script_program.json'])
  await copyFile(path.join(root, '../build/browser-wasi', file), path.join(dist, file));
await copyFile(path.join(root, '../build/browser-wasi/tower.wasm'), path.join(dist, 'tower.wasm'));
// prepare-landing-demos.mjs formats the demos with this exact reactor.
await copyFile(path.join(root, '../build/browser-wasi/landing_demos.json'), path.join(dist, 'landing-demos.json'));
if (JSON.parse(await readFile(path.join(dist, 'landing-demos.json'), 'utf8')).engineHash !==
    createHash('sha256').update(await readFile(path.join(dist, 'tower.wasm'))).digest('hex'))
  throw new Error('Landing demos belong to a different tower.wasm. Run prepare-landing-demos.mjs with the installed reactor.');
await writeFile(path.join(dist, 'index.html'), landingPage(await readFile(path.join(root, 'landing.html'), 'utf8'),
  JSON.parse(await readFile(path.join(dist, 'landing-demos.json'), 'utf8'))));
let threads = false;
try {
  await copyFile(path.join(root, '../build/browser-wasi-threads/tower.wasm'), path.join(dist, 'tower-threads.wasm'));
  threads = true;
} catch (error) { if (error.code !== 'ENOENT') throw error; }
if (process.env.TOWER_REQUIRE_THREADS === '1' && !threads)
  throw new Error('Threaded deployment requires build-threads.sh.');
const builtinModules = (await readFile(path.join(root, '../scaffolding/builtin_modules.txt'), 'utf8'))
  .trimEnd().split(/\r?\n/).map(file => file.slice(0, -path.extname(file).length));
for (const name of builtinModules) {
  const destination = path.join(dist, name + '.tower');
  await mkdir(path.dirname(destination), {recursive:true});
  await copyFile(path.join(root, '../scaffolding', name + '.tower'), destination);
}
await writeFile(path.join(dist, 'builtins.json'), JSON.stringify(builtinModules));
let llvm = false;
try {
  await copyFile(path.join(root, '../build/browser-wasi-llvm/tower-llvm.wasm'), path.join(dist, 'tower-llvm.wasm'));
  llvm = true;
} catch (error) { if (error.code !== 'ENOENT') throw error; }
let cross = false;
const imagePath = path.join(dist,'script_program.json');
const image = JSON.parse(await readFile(imagePath,'utf8'));
for (const [file, hash] of [['tower.wasm',image.graphHash],['script_runtime.wasm',image.runtimeHash],
  ['script_recorder.wasm',image.recorderHash]]) {
  if (hash !== createHash('sha256').update(await readFile(path.join(dist,file))).digest('hex'))
    throw new Error('Packaged script image runtime mismatch for ' + file + '. Rebuild the script image.');
}
if (image.compilerHash && (!llvm || image.compilerHash !== createHash('sha256')
    .update(await readFile(path.join(dist,'tower-llvm.wasm'))).digest('hex'))) {
  throw new Error('Packaged script image belongs to a different LLVM compiler. Run prepare-script-image.mjs with the installed reactors.');
}
let crossBytes;
try { crossBytes = await readFile(path.join(root, '../build/browser-wasi-llvm/tower-cross.wasm')); }
catch (error) { if (error.code !== 'ENOENT') throw error; }
if (crossBytes) {
  // A present compiler with missing support files is a broken build, not an
  // absent optional feature. Copy exactly the inputs declared by each target.
  await mkdir(path.join(dist, 'targets'), {recursive:true});
  for (const target of Object.values(targets)) {
    const inputs = await targetInputs(target, name => readFile(path.join(root, '../build', name)));
    for (const [name, bytes] of Object.entries(inputs)) await writeFile(path.join(dist, 'targets', name), bytes);
  }
  if (fullDeployment) {
    // The verified site also supplies the installed driver. Keep its files
    // out of browser startup and outside the editable compiler project.
    const packs = path.join(dist, 'targets');
    for (const file of ['browser.wasm', ...Object.values(targets).flatMap(processAssets)])
      await copyFile(path.join(root, '../build/targets', file), path.join(packs, file));
    const sdk = path.join(packs, 'sdk');
    await mkdir(path.join(sdk, 'library/js'), {recursive:true});
    for (const name of ['runtime-wasm32.ll', 'runtime-wasip1.ll', 'runtime-host-linux-x64.ll'])
      await copyFile(path.join(root, '../build/native/share/tower', name), path.join(sdk, name));
    for (const name of ['await.mjs', 'bridge.mjs', 'fibers.mjs', 'packed.mjs', 'worker.mjs'])
      await copyFile(path.join(root, '../scaffolding/library/js', name), path.join(sdk, 'library/js', name));
  }
  await writeFile(path.join(dist, 'tower-cross.wasm'), crossBytes);
  cross = true;
}
await writeFile(path.join(dist, 'capabilities.json'), JSON.stringify({ llvm, cross, threads }));
if (fullDeployment && (!llvm || !cross))
  throw new Error('Full deployment requires both LLVM reactors and target support packs.');
// Produced from the actual native build manifests, including each new Tower port.
// Keep parser-only development builds usable; a publication requires the recipe.
const compilerProject = path.join(root, '../build/compiler-project');
let compilerRecipe;
if (llvm && cross) {
  try { compilerRecipe = JSON.parse(await readFile(path.join(compilerProject,'project.json'),'utf8')); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
}
if (fullDeployment && !compilerRecipe)
  throw new Error('Full deployment requires the compiler project. Run build-wasm.sh and build-llvm.sh with TOWER_BROWSER_CROSS=ON.');
if (compilerRecipe) {
  await mkdir(path.join(dist,'compiler'),{recursive:true});
  for (const name of ['project.json', ...Object.values(compilerRecipe.reactors).flatMap(reactor => reactor.support)])
    await copyFile(path.join(compilerProject,name),path.join(dist,'compiler',name));
}
let licenses = 'Tower playground: third-party notices\n\n';
for (const [name, file] of [
  ['LLVM / compiler-rt (Apache 2.0 with LLVM exceptions)', '../third_party/llvm-project/llvm/LICENSE.TXT'],
  ['libc++ / libc++abi', '../third_party/llvm-project/libcxx/LICENSE.TXT'],
  ['wasi-libc (including musl)', 'licenses/wasi-libc.txt'],
  ['wasi-libc MIT license', 'licenses/wasi-libc-mit.txt'],
  ['musl', 'licenses/musl.txt'],
  ['cloudlibc', 'licenses/cloudlibc.txt'],
  ['musl-fts', 'licenses/musl-fts.txt'],
]) licenses += `\n${name}\n${await readFile(path.join(root, file), 'utf8')}\n`;
for (const name of ['@codemirror/view', '@codemirror/state', '@codemirror/commands', '@codemirror/autocomplete', '@codemirror/language', '@codemirror/streamparser',
  '@lezer/common', '@lezer/highlight', '@lezer/lr', '@marijn/find-cluster-break', 'crelt', 'style-mod', 'w3c-keyname']) {
  const dir = path.join(root, 'node_modules', name);
  for (const file of await readdir(dir)) if (/^license/i.test(file))
    licenses += `\n${name} — ${file}\n${await readFile(path.join(dir, file), 'utf8')}\n`;
}
await writeFile(path.join(dist, 'THIRD-PARTY-NOTICES.txt'), licenses);
await writeFile(path.join(dist, '.nojekyll'), '');
const vertexColor = path.join(root, '../scaffolding/examples/shader_vertex_color');
const legacyStages = await Promise.all(['vertex.shader.json','fragment.shader.json','smooth_vertex.tower','smooth_fragment.tower'].map(async name =>
  [name, await readFile(path.join(vertexColor, name.endsWith('.json') ? 'webgpu/perspective' : '', name), 'utf8')]));
await writeFile(path.join(dist, 'legacy-perspective-stages.json'), JSON.stringify(legacyStages));
const legacyBound = await Promise.all(['playground_vertex_color/draw.shader.json', 'shader_vertex_color/vertex.tower',
  'shader_indirect/shaders/flat_fragment.tower'].map(async file =>
    [path.basename(file), await readFile(path.join(root, '../scaffolding/examples', file), 'utf8')]));
await writeFile(path.join(dist, 'legacy-bound-stages.json'), JSON.stringify(legacyBound));
const prepareArgs = [toolPath(dist), toolPath(path.join(root, '../scaffolding/examples'))];
if (fullDeployment) prepareArgs.push('--first-edit');
tool(packager, prepareArgs, {stdio:'inherit'});
if (fullDeployment) {
  const {collectFirstEdit} = await import('./package-first-edit.mjs');
  const {packageShaders} = await import('./package-shaders.mjs');
  // Both consumers read the prepared reactors. The browser writes compiler
  // objects and the shader packager writes the example catalog and archives.
  const results = await Promise.allSettled([collectFirstEdit(), packageShaders(dist, builtinModules)]);
  const failures = results.filter(result => result.status === 'rejected').map(result => result.reason);
  if (failures.length) throw new AggregateError(failures, 'Could not finish packaging the site');
  tool(packager, [toolPath(dist)], {stdio:'inherit'});
}
console.log(`Static playground built: ${dist} (LLVM module ${llvm ? 'included' : 'not built'})`);
