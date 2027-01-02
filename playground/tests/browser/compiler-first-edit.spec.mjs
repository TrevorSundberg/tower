import {test, expect} from './worker-lifecycle.mjs';
import {openCompilerProject} from './project-helpers.mjs';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {build} from 'esbuild';
import {compilerResources} from '../../src/compiler-build.mjs';

// A complete build of the compiler takes minutes. So only one of the builds here compiles every
// unit. All others reuse objects, or end as soon as it is clear that they would compile every unit.
test.describe.configure({mode:"parallel"});

const sourcePath = 'compiler/interpreter.tower';
const interpreterReader = 'units/compiler_interpreter.tower';
const optional = '/compiler/first-edit/';
const indexPath = 'compiler/first-edit/index.json';

async function replaceSource(page, original, replacement) {
  await page.locator('#editor .cm-content').evaluate((element, [original, replacement]) => {
    const view = element.cmView.rootView.view;
    const text = view.state.doc.toString();
    const from = original === null ? 0 : text.indexOf(original);
    if (from < 0 || (original !== null && from !== text.lastIndexOf(original)))
      throw new Error('Expected one occurrence of ' + original);
    view.dispatch({changes:{from, to:original === null ? text.length : from + original.length, insert:replacement}});
  }, [original, replacement]);
}

async function checkRetainedCompiler(page) {
  const receipt = await page.evaluate(async () => {
    const recipe = await fetch('./compiler/project.json').then(r => r.json());
    const build = async (request,retained) => {
      const worker = new window.PlainWorker('./compiler-build-worker.js',{type:'module'});
      try {
        const reply = new Promise((resolve,reject) => {
          worker.onerror = event => reject(new Error(event.message));
          worker.onmessageerror = () => reject(new Error('Cannot read compiler Build reply'));
          worker.onmessage = ({data}) => { if (data.id === 1 && !data.phase) resolve(data); };
        });
        const buffers = [...(retained?.objects ?? []), ...(retained?.receipts ?? [])
          .filter(Boolean).map(receipt => receipt.reads)].map(bytes => bytes.buffer);
        worker.postMessage({id:1,files:editedFiles,...request,retained},buffers);
        if (buffers.some(b => b.byteLength)) throw new Error('Build did not take object ownership');
        return await reply;
      } finally { worker.terminate(); }
    };
    const editedFiles = recipe.files.map(file => {
      if (file.path !== 'compiler/interpreter.tower') return file;
      const text = file.text.replace('Shared scalar semantics','Shared scalar behavior!');
      if (text === file.text || text.length !== file.text.length) throw new Error('Interpreter comment fixture changed');
      return {...file,text};
    });
    const files = recipe.files;
    const cold = window.convergedCompilerBuild;
    if (!cold?.retained) throw new Error('Missing verified compiler objects from the playground');
    const successor = (result,revision) => ({compiler:{...result.modules,revision},
      previousLinks:{revision,generator:result.program,reactors:result.links,verification:result.verification}});
    let result = cold;
    const warm = [];
    for (const [revision,buildWorkers] of [[2,'4'],[3,'1']]) {
      if (!result.retained) throw new Error('Missing converged compiler objects');
      result = await build({...successor(result,revision),buildWorkers},result.retained);
      if (result.error) throw new Error(result.error);
      warm.push({links:result.linkStats.calls,verifiedEarlier:result.linkStats.verificationReused,
        workers:result.stats.workers,hits:result.stats.objectHits,compiles:result.stats.timings.length,hashes:result.hashes});
    }
    const supportsReads = WebAssembly.Module.exports(result.modules.llvm).some(({name}) => name === 'frontend_object_reads');
    // Without its list of files a unit is compiled after every edit. So the compiler that was built
    // here goes over all of its own units, and no object is made again if it writes the same LLVM text
    // as the compiler before it.
    result.retained.receipts.fill(undefined);
    result = await build({...successor(result,4),files,buildWorkers:'2'},result.retained);
    if (result.error) throw new Error(result.error);
    const whole = {links:result.linkStats.calls,hashes:result.hashes,
      equalIR:result.stats.timings.filter(unit => unit.irHit).map(unit => unit.entry)};
    result = await build(successor(result,5),result.retained);
    if (result.error) throw new Error(result.error);
    const comment = {links:result.linkStats.calls,verifiedEarlier:result.linkStats.verificationReused,hashes:result.hashes, hits:result.stats.objectHits,
      compiled:result.stats.timings.map(unit => unit.entry),
      equalIR:result.stats.timings.filter(unit => unit.irHit).map(unit => unit.entry)};
    const batchFiles = editedFiles.map(file => {
      if (file.path !== 'compiler/utf8.tower') return file;
      const text = file.text.replace('Compiler UTF-8 utilities','Compiler UTF-8 functions');
      if (text === file.text || text.length !== file.text.length) throw new Error('UTF-8 comment fixture changed');
      return {...file,text};
    });
    // Neither unit reads the comments. An absent list or a prefix ending at
    // a complete filename still requires a real compilation entry. Without
    // the digest of its text, its object is made again, too.
    if (supportsReads) {
      const receiptAt = entry => recipe.units.findIndex(unit => unit.entry === entry);
      const {receipts,texts} = result.retained;
      receipts[receiptAt('units/compiler_ide.tower')] = undefined;
      texts[receiptAt('units/compiler_ide.tower')] = undefined;
      const truncated = receipts[receiptAt('units/compiler_bytes.tower')];
      const prefix = truncated.reads.indexOf(0) + 1;
      if (!prefix || prefix === truncated.reads.length) throw new Error('Expected multiple resolved names');
      truncated.reads = truncated.reads.slice(0,prefix);
      texts[receiptAt('units/compiler_bytes.tower')] = undefined;
    }
    result = await build({...successor(result,6),files:batchFiles},result.retained);
    if (result.error) throw new Error(result.error);
    const batch = {links:result.linkStats.calls,hashes:result.hashes,hits:result.stats.objectHits,
      emitted:result.stats.timings.filter(unit => !unit.irHit).map(unit => unit.entry),
      compiled:result.stats.timings.map(unit => unit.entry)};
    const shadow = {path:'units/tower.tower',text:'import missing_shadow_dependency;'};
    const failed = await build({...successor(result,7),files:[...batchFiles,shadow]},result.retained);
    const repaired = await build({...successor(result,7),files:batchFiles},failed.returnedInputs);
    if (repaired.error) throw new Error(repaired.error);
    // Retry the same importing source after the missing root arrives. Its own
    // unresolved import distinguishes entering that module from a stale object.
    const requiring = batchFiles.map(f => f.path === 'compiler/utf8.tower'
      ? {...f,text:'import extra_resource;\n'+f.text} : f);
    const waiting = await build({...successor(repaired,8),files:requiring},repaired.retained);
    if (!waiting.error?.includes('Cannot read imported module: extra_resource') || !waiting.returnedInputs)
      throw new Error('Expected a missing root and returned compiler inputs: '+waiting.error);
    const consulted = await build({...successor(repaired,8),files:[...requiring,
      {path:'extra_resource.tower',text:'import missing_inside_resource;'}]},waiting.returnedInputs);
    if (!consulted.error?.includes('extra_resource.tower: Cannot read imported module: missing_inside_resource') ||
        consulted.modules || !consulted.returnedInputs) throw new Error('Expected the new root diagnostic: '+consulted.error);
    const root = {path:'extra_resource.tower',text:'import tower;'};
    const valid = await build({...successor(repaired,8),buildWorkers:'4',files:[...requiring,root]},
      structuredClone(consulted.returnedInputs));
    if (valid.error) throw new Error(valid.error);
    // An unused root resource is installed in the verification VFS. It
    // changes none of the linked objects, but requires a new candidate check.
    const resource = await build({...successor(repaired,8),buildWorkers:'4',files:[...batchFiles,root]},consulted.returnedInputs);
    if (resource.error) throw new Error(resource.error);
    const exports = new Set(WebAssembly.Module.exports(repaired.modules.llvm).map(item => item.name));
    const supportsLookup = ['frontend_modules_used_count','frontend_modules_used_name','frontend_object_spares',
      'frontend_object_trace_open','frontend_object_trace_reads','frontend_object_trace_close']
      .every(name => exports.has(name));
    if (supportsLookup) {
      const repeat = async (active,files,retained) => {
        if (!retained) throw new Error('Missing verified objects for the added root');
        const next = await build({...successor(active,9),buildWorkers:'4',files},retained);
        if (next.error) throw new Error(next.error);
        if (next.stats.timings.length || next.stats.objectHits !== recipe.units.length ||
            next.linkStats.calls.length || !next.linkStats.verificationReused || !next.retained ||
            JSON.stringify(next.hashes) !== JSON.stringify(active.hashes))
          throw new Error('Exact root repeat lost its verified generation: '+JSON.stringify(next.stats));
      };
      await repeat(resource,[...batchFiles,root],resource.retained);
      // Make the first serial unit read the edited root so the diagnostic
      // finishes before another unit is dispatched.
      const brokenRoot = {...root,text:'import missing_inside_edited_root;'};
      const brokenFiles = requiring.map(file => file.path === recipe.units[0].entry
        ? {...file,text:'import extra_resource;\n'+file.text} : file);
      const broken = await build({...successor(valid,9),buildWorkers:'1',files:[...brokenFiles,brokenRoot]},valid.retained);
      if (!broken.error?.includes('extra_resource.tower: Cannot read imported module: missing_inside_edited_root') ||
          broken.modules || !broken.returnedInputs) throw new Error('Expected the edited root diagnostic: '+broken.error);
      await repeat(valid,[...requiring,root],broken.returnedInputs);
    }
    return {units:recipe.units.length,hashes:cold.hashes,warm,supportsReads,supportsLookup,comment,whole,batch,
      valid:{entries:valid.stats.timings.map(unit => unit.entry),links:valid.linkStats.calls,hashes:valid.hashes,
        verifiedEarlier:valid.linkStats.verificationReused},resourceEntries:resource.stats.timings.length,
      resource:{hashes:resource.hashes,links:resource.linkStats.calls,verifiedEarlier:resource.linkStats.verificationReused},
      repair:{hits:repaired.stats.objectHits,compiles:repaired.stats.timings.length,links:repaired.linkStats.calls,hashes:repaired.hashes},
      error:failed.error,published:!!(failed.retained || failed.modules)};
  });
  for (const generation of receipt.warm) {
    expect(generation).toEqual({links:[],verifiedEarlier:true,workers:0,hits:receipt.units,compiles:0,hashes:receipt.hashes});
  }
  expect(receipt.resource).toEqual({links:[],verifiedEarlier:false,hashes:receipt.hashes});
  expect(receipt.valid.links).toEqual([]);
  expect(receipt.valid.hashes).toEqual(receipt.hashes);
  expect(receipt.valid.verifiedEarlier).toBe(false);
  if (receipt.supportsLookup) expect(receipt.valid.entries).toEqual(['units/compiler_utf8.tower']);
  else expect(receipt.valid.entries).toHaveLength(receipt.units);
  expect(receipt.resourceEntries).toBe(receipt.supportsLookup ? 0 : receipt.units);
  expect(receipt.comment.verifiedEarlier).toBe(true);
  expect(receipt.comment.links).toEqual([]);
  expect(receipt.comment.hashes).toEqual(receipt.hashes);
  expect(receipt.whole.equalIR).toHaveLength(receipt.units);
  expect(receipt.whole.links).toEqual([]);
  expect(receipt.whole.hashes).toEqual(receipt.hashes);
  expect(receipt.batch.links).toEqual([]);
  expect(receipt.batch.hashes).toEqual(receipt.hashes);
  if (receipt.supportsReads) {
    const readers = [interpreterReader];
    expect(receipt.comment.hits).toBe(receipt.units - readers.length);
    expect(receipt.comment.compiled).toEqual(readers);
    expect(receipt.comment.equalIR).toEqual(readers);
    const damaged = ['units/compiler_ide.tower','units/compiler_bytes.tower'];
    const rechecked = ['units/compiler_utf8.tower',...damaged].sort();
    expect(receipt.batch.emitted).toEqual(expect.arrayContaining(damaged));
    expect(receipt.batch.compiled.sort()).toEqual(rechecked);
    expect(receipt.batch.hits).toBe(receipt.units - rechecked.length);
  } else {
    expect(receipt.comment.compiled).toHaveLength(receipt.units);
    expect(receipt.comment.equalIR).toEqual([]);
    expect(receipt.batch.compiled).toHaveLength(receipt.units);
  }
  expect(receipt.error).toContain('missing_shadow_dependency');
  expect(receipt.published).toBe(false);
  expect(receipt.repair).toEqual({hits:receipt.units,compiles:0,links:[],hashes:receipt.hashes});
}

// Records what the editor asks of its build workers and what they answer.
async function observeBuilds(page) {
  await page.evaluate(() => {
    const Original = window.PlainWorker = window.Worker;
    window.Worker = class extends Original {
      constructor(url, options) {
        super(url, options);
        this.isBuild = new URL(url,document.baseURI).pathname.endsWith('/compiler-build-worker.js');
        const fallbacks = [];
        if (this.isBuild) this.addEventListener('message', ({data}) => {
          if (data.phase) window.buildPhases.push(data.phase);
          if (data.phase?.startsWith('Optional compiler objects unavailable:')) fallbacks.push(data.phase);
          if (data.modules) window.lastModules = data.modules;
          if (data.retained) window.verifiedCompilerBuild = data;
          if (data.stats) window.lastBuild = {fallbacks,hashes:data.hashes,sizes:data.sizes,stats:data.stats,
            links:data.linkStats.calls,verificationReused:data.linkStats.verificationReused};
        });
      }
      postMessage(data, transfer) {
        if (this.isBuild && data.files && !data.type) {
          // Only linkShaderEmitter needs the submitted files. Later edits change the editor's own ones.
          if (window.captureBuildInputs) {
            window.captureBuildInputs = false;
            window.buildInputs = structuredClone(data.files);
          }
          window.buildPhases = [];
          window.offeredReads = data.retained?.receipts.filter(row => row?.lookupVersion === 1).length ?? 0;
          if (window.temporalBuild) data = {...data,wholeProgramTemporal:true};
        }
        super.postMessage(data, transfer);
      }
    };
  });
}

async function openCompilerSource(page, path) {
  const folder = page.locator('details[data-path="' + path.split('/')[0] + '"]');
  if (!await folder.evaluate(element => element.open)) await folder.locator(':scope > summary').click();
  await page.locator('button[data-path="' + path + '"]').click();
}

async function openCompiler(page) {
  await openCompilerProject(page);
  await page.locator('#auto-rebuild-compiler').uncheck();
  // Each worker needs up to a gigabyte. compiler-project.spec.mjs starts four.
  await page.getByLabel('Build workers',{exact:true}).selectOption('2');
  await observeBuilds(page);
}

async function rebuild(page, generation) {
  await page.locator('#rebuild-compiler').click();
  await expect(page.locator('#compiler-build-status')).toContainText(new RegExp('generation ' + generation + ' active|Build failed:'));
  await expect(page.locator('#active-compiler')).toHaveText('Compiler generation ' + generation);
  return page.evaluate(() => window.lastBuild);
}

async function readCompilerFacts(request) {
  const {units, reactors} = await (await request.get('/compiler/project.json')).json();
  const manifest = await (await request.get('/deployment-manifest.json')).json();
  expect(manifest.assets[indexPath]).toBeTruthy();
  const {rows} = await (await request.get('/'+indexPath)).json();
  expect(rows.map(row => row.name)).toEqual(units.map(unit => unit.object));
  const readers = path => rows.filter(row => Buffer.from(row.reads,'base64').toString().split('\0').includes(path));
  return {units, manifest, rows, readers, reactors:Object.keys(reactors), entries:units.map(unit => unit.entry)};
}

// What the page asks for beside the compiler itself.
function observeDownloads(context) {
  const requests = [], manifestStatuses = [], deliveries = [];
  context.on('request', req => { if (req.url().includes(optional)) requests.push(req.url()); });
  context.on('response', response => {
    // The isolation service worker also returns a response to its client.
    if (response.fromServiceWorker()) return;
    const path = new URL(response.url()).pathname;
    if (path === '/deployment-manifest.json') manifestStatuses.push(response.status());
    if (path.includes(optional)) deliveries.push(response.body().then(bytes => ({
      path:path.slice(1), size:bytes.length, status:response.status(),
      sha256:createHash('sha256').update(bytes).digest('hex'),
    })));
  });
  return {requests, manifestStatuses, delivered:() => Promise.all(deliveries)};
}

const shaderPath = 'host/llvm_worker_shader.tower';
const emitter = 'return emit_parameter_shader(program, selected, result, stage, ShaderProfile.WebGPU, offset, options, *local, indexed, null, null, null, infer_storage, false);';
const refusingEmitter = 'return "first-edit checked emitter probe";';
const refusal = {status:'error',error:'first-edit checked emitter probe',errorOffset:0,errorFile:'branch.tower'};

// Loads the candidate reactors of the last build next to the editor. The same
// four source files go to every candidate, independently of its compiler project.
async function shaderProbe(page) {
  const files = await Promise.all(['branch','logc','camera_frame','output_channels'].map(async name => {
    const dir = name === 'branch' ? '../fixtures/shader_emitter/' : '../../../scaffolding/examples/shader_package/history_lut/';
    return {path:name+'.tower',text:await readFile(new URL(dir+name+'.tower',import.meta.url),'utf8')};
  }));
  const host = await build({stdin:{contents:`
    import * as host from './compiler-runtime.mjs';
    import {executeWasm} from './llvm-host.mjs';
    import {compileUnits, linkCompiler} from './compiler-build.mjs';
    import {fetchBytes} from './fetch-bytes.mjs';
    window.shaderHost = {...host,executeWasm,compileUnits,linkCompiler,fetchBytes};`,
    resolveDir:fileURLToPath(new URL('../../src/',import.meta.url))},bundle:true,tsconfigRaw:{},format:'esm',write:false});
  await page.addScriptTag({type:'module',content:host.outputFiles[0].text});
  // An inline module can still be pending when its script element is attached.
  await page.waitForFunction(() => typeof window.shaderHost?.useCompiler === "function");
  return generation => page.evaluate(async ({files,generation}) => {
    const {useCompiler,getCompiler,getTower,getCanonicalSources} = window.shaderHost;
    if (window.lastModules) useCompiler({...window.lastModules,revision:generation});
    const builtins = await getCanonicalSources();
    const shaders = {};
    for (const name of ['llvm','cross']) {
      const {compiler} = await getCompiler('./tower-'+name+'.wasm.gz');
      compiler.configureModules({entry:files[0].path,files,builtins,library:'.tower'});
      shaders[name] = compiler.compileShader(files[0].text,{entry:'present',stage:'fragment',flipY:false});
    }
    if (!window.lastModules) return {shaders};
    const source = 'import tower; print(comptime(7 ^ 3));';
    const probe = {entry:'probe.tower',files:[{path:'probe.tower',text:source}],builtins};
    const {tower} = await getTower(undefined,undefined,probe);
    const handle = tower.compile(source);
    try {
      const graph = tower.execute(handle);
      const {compiler} = await getCompiler('./tower-llvm.wasm.gz');
      compiler.configureModules(probe);
      const wasm = await window.shaderHost.executeWasm(compiler.compile(tower.foundation(handle).source));
      return {shaders,runs:[graph,wasm].map(({status,output}) => ({status,output}))};
    } finally { tower.destroyExecution(handle); }
  }, {files,generation});
}

async function refuseTemporal(page, expectedReads) {
  const active = page.locator('#active-compiler'), previous = await active.textContent();
  await page.evaluate(() => { window.temporalBuild = true; });
  await page.locator('#rebuild-compiler').click();
  await expect(page.locator('#compiler-build-status')).toContainText('Temporal compiler Build unsupported: missing checked opcode dependencies');
  await expect(active).toHaveText(previous);
  expect(await page.evaluate(() => window.buildPhases)).toEqual([]);
  expect(await page.evaluate(() => window.offeredReads)).toBe(expectedReads);
  await page.evaluate(() => { window.temporalBuild = false; });
}

// After this edit every unit is compiled again, whichever objects the editor had. The first one
// does not read the emitter. When two workers begin with the first of all units, nothing is reused.
async function startShaderEmitterBuild(page, entries, offered) {
  const active = await page.locator('#active-compiler').textContent();
  await openCompilerSource(page, shaderPath);
  await replaceSource(page, emitter, refusingEmitter);
  await refuseTemporal(page, offered);
  await page.getByLabel('Build workers',{exact:true}).selectOption('2');
  await page.locator('#rebuild-compiler').click();
  const status = page.locator('#compiler-build-status');
  await expect(status).toHaveText(/^(Compiling |Build failed:)/);
  expect(await page.evaluate(() => window.buildPhases[0])).toBe(`Compiling ${entries[0]} (1 of ${entries.length}, 2 workers)`);
  expect(await page.evaluate(() => window.offeredReads)).toBe(offered);
  await page.locator('#cancel-compiler-build').click();
  await expect(status).toHaveText('Compiler build cancelled');
  await expect(page.locator('#active-compiler')).toHaveText(active);
  await replaceSource(page, refusingEmitter, emitter);
}

// The units that read the emitter, compiled after the edit and linked with the last objects. A whole
// build does the same with every unit.
async function linkShaderEmitter(page, objects) {
  await page.evaluate(async ({objects, path, before, after}) => {
    const {getCompiler, compileUnits, linkCompiler, fetchBytes} = window.shaderHost;
    const recipe = await (await fetch('./compiler/project.json')).json();
    const files = window.buildInputs.map(file => file.path === path ? {...file, text:file.text.replace(before, after)} : file);
    delete window.buildInputs;
    const {compiler} = await getCompiler('./tower-llvm.wasm.gz');
    const {inputs} = await compileUnits({compiler, files, recipe:{units:recipe.units.filter(unit => objects.includes(unit.object))}});
    recipe.units.forEach(({object}, i) => { inputs[object] ??= window.verifiedCompilerBuild.retained.objects[i]; });
    const {modules} = await linkCompiler({compiler, recipe, files, inputs, support:name => fetchBytes('./compiler/'+name)});
    window.lastModules = modules;
  }, {objects, path:shaderPath, before:emitter, after:refusingEmitter});
}

// Close the context that owns the cancelled compiler build before the next editor opens.
test.use({ownContext: true});
test('an edited compiler compiles itself as the site was compiled and keeps its objects until the shader emitter changes', {tag:'@desktop-only'}, async ({page, request}, info) => {
  const {units, manifest, rows, readers, reactors, entries} = await readCompilerFacts(request);
  const edited = readers(sourcePath), emitting = readers(shaderPath).map(row => row.name);
  expect(units.filter(unit => edited.some(row => row.name === unit.object)).map(unit => unit.entry)).toEqual([interpreterReader]);
  expect(emitting).not.toEqual([]);
  expect(emitting).not.toContain(units[0].object);
  const {requests, manifestStatuses, delivered} = observeDownloads(page.context());
  const build = async generation => {
    const start = performance.now(), result = await rebuild(page, generation);
    await info.attach('generation-'+generation,{body:JSON.stringify({...result,wallMs:performance.now()-start}),contentType:'application/json'});
    return result;
  };
  await openCompiler(page);
  const probe = await shaderProbe(page), shipped = await probe(0);
  expect(shipped.shaders.llvm.status).toBe('ready');
  expect(shipped.shaders.cross).toEqual(shipped.shaders.llvm);
  await startShaderEmitterBuild(page, entries, 0);

  // One unit is compiled, and the site has the objects of the others.
  await openCompilerSource(page, sourcePath);
  await replaceSource(page, 'Shared scalar semantics', 'Shared scalar behavior!');
  expect(requests).toEqual([]);
  expect(manifestStatuses).toEqual([]);
  // The edits change comments. So the units get the same LLVM text that the native compiler wrote
  // for the objects of the site.
  const compiled = build => build.stats.timings.map(({entry,text}) => ({entry,text}));
  const native = rows.map(({text},i) => ({entry:entries[i],text}));
  const first = await build(1);
  expect(compiled(first)).toEqual(native.filter(unit => unit.entry === interpreterReader));
  expect(first.stats.objectHits).toBe(units.length - 1);
  expect(first.links).toEqual(reactors);
  expect(first.fallbacks).toEqual([]);
  expect(manifestStatuses).toEqual([200]);
  const assets = await delivered();
  expect(assets.map(asset => asset.path).sort()).toEqual([indexPath,...rows.filter(row => !edited.includes(row))
    .map(row => 'compiler/first-edit/'+row.hash+'.o')].sort());
  for (const asset of assets) {
    expect(asset.status).toBe(200);
    expect(asset.sha256).toBe(manifest.assets[asset.path]);
  }
  for (const reactor of reactors) {
    expect(first.hashes[reactor]).toMatch(/^[0-9a-f]{64}$/);
    expect(first.sizes[reactor]).toBeGreaterThan(0);
  }

  // The new compiler compiles all of itself and reads the same files. The site's objects come from
  // LLVM 19 and the page has LLVM 20, which makes other bytes of the same text. When Tower writes the
  // objects itself, compare them here again: the digests of retained.objects with row.hash, and
  // second.hashes with first.hashes.
  await page.getByLabel('Build workers',{exact:true}).selectOption('1');
  const second = await build(2);
  expect(compiled(second)).toEqual(native);
  expect(second.stats.workers).toBe(1);
  expect(second.verificationReused).toBe(false);
  const reads = await page.evaluate(() => window.verifiedCompilerBuild.retained.receipts.map(
    ({reads}) => [...new Set(new TextDecoder().decode(reads).split('\0'))].sort()));
  expect(reads).toEqual(rows.map(row => [...new Set(Buffer.from(row.reads,'base64').toString().split('\0'))].sort()));

  await page.evaluate(() => { window.captureBuildInputs = true; });
  const third = await build(3);
  expect(third.stats.timings).toEqual([]);
  expect(third.stats.workers).toBe(0);
  expect(third.stats.objectHits).toBe(units.length);
  expect(third.links).toEqual([]);
  expect(third.verificationReused).toBe(true);
  expect(third.hashes).toEqual(second.hashes);
  await expect(page.locator('#compiler-build-status')).toContainText('Reused compiler checks');
  const answers = Array(2).fill({status:'done',output:'4\n'});
  expect(await probe(3)).toEqual({...shipped,runs:answers});

  await linkShaderEmitter(page, emitting);
  expect(await probe(4)).toEqual({shaders:{llvm:refusal,cross:refusal},runs:answers});
  // The small builds take over the objects that they get, so they get a copy.
  await page.evaluate(() => { window.convergedCompilerBuild = structuredClone(window.verifiedCompilerBuild); });
  await checkRetainedCompiler(page);
  await page.evaluate(() => { delete window.convergedCompilerBuild; });
  await startShaderEmitterBuild(page, entries, units.length);
});

test('shipped producer requires its manifest and consumers verify the advertised generator', {tag:'@desktop-only'}, async ({page, request}, info) => {
  const manifest = await (await request.get('/deployment-manifest.json')).json();
  const published = await (await request.get('/compiler/project.json')).json();
  const entry = 'compiler/manifest_probe.tower';
  const files = Object.entries(compilerResources(published.files)).map(([name,text]) => ({path:name+'.tower',text}));
  files.push({path:entry,text:'import tower;\n'});
  // A rejected manifest still exercises the real compiler on this unit.
  const recipe = {...published,entry,files,units:[{entry,object:'manifest-probe.o'}]};
  await page.context().route('**/compiler/project.json', route => route.fulfill({json:recipe}));
  await page.goto('/capabilities.json');
  const projectFiles = await page.evaluateHandle(async () => (await (await fetch('./compiler/project.json')).json()).files);
  // Without the shipped objects a consumer compiles the unit itself.
  const fallbacks = {
    '503':/^Optional compiler objects unavailable: Compiler manifest HTTP 503\. Running full build\.$/,
    'reject':/Optional compiler objects unavailable: .*fetch.*Running full build/i,
    'missing-index':/Optional compiler objects unavailable: compiler\/first-edit\/index\.json HTTP 404\. Running full build/,
  };
  for (const [mode, producing, expected] of [
    ['503',true,/Compiler manifest HTTP 503/],
    ['503',false,/Unknown function 'first_edit_missing'/],
    ['reject',true,/fetch/i],
    ['reject',false,/Unknown function 'first_edit_missing'/],
    ['invalid',false,/Missing shipped LLVM digest/],
    ['mismatch',false,/SHA-256 mismatch loading .*tower-llvm/],
    ['missing-index',false,/Unknown function 'first_edit_missing'/],
  ]) {
    const optionalRequests = [], failedManifest = [];
    const observeRequest = req => { if (req.url().includes(optional)) optionalRequests.push(req.url()); };
    const observeFailure = req => {
      if (new URL(req.url()).pathname === '/deployment-manifest.json') failedManifest.push(req.failure().errorText);
    };
    page.context().on('request',observeRequest);
    page.context().on('requestfailed',observeFailure);
    const routeIndex = route => route.fulfill({status:404,body:'Missing'});
    await page.context().route('**/'+indexPath,routeIndex);
    const routeManifest = route => {
      if (mode === 'missing-index') return route.fulfill({json:manifest});
      if (mode === '503') return route.fulfill({status:503,body:'Unavailable'});
      if (mode === 'reject') return route.abort('failed');
      return route.fulfill({json:{assets:{...manifest.assets,
        [indexPath]:'1'.repeat(64), 'tower-llvm.wasm.gz':mode === 'invalid' ? 'invalid' : '0'.repeat(64)}}});
    };
    await page.context().route('**/deployment-manifest.json',routeManifest);
    const result = await page.evaluate(async ({compiles,producing,entry,projectFiles}) => {
      // Each worker receives its own structured clone of the source list.
      const files = producing ? projectFiles : projectFiles.map(file => file.path === entry
        ? {...file, text:file.text + (compiles
          ? '\nfn first_edit_probe(): void { first_edit_missing(); }' : '\n// first edit')}
        : file);
      const phases = [];
      const worker = new Worker('./compiler-build-worker.js',{type:'module'});
      try {
        return await new Promise((resolve,reject) => {
          worker.onerror = event => reject(new Error(event.message));
          worker.onmessage = ({data}) => {
            if (data.phase) phases.push(data.phase);
            else resolve({error:data.error,phases});
          };
          worker.postMessage({id:1, files, buildWorkers:'1', collectShipped:producing});
        });
      } finally { worker.terminate(); }
    },{compiles:!producing && !!fallbacks[mode],producing,entry,projectFiles});
    expect(result.error).toMatch(expected);
    expect(optionalRequests.map(url => new URL(url).pathname)).toEqual(mode === 'missing-index' ? ['/'+indexPath] : []);
    if (mode === 'reject') await expect.poll(() => failedManifest.length).toBe(1);
    if (!producing && fallbacks[mode]) {
      expect(result.phases[0]).toMatch(fallbacks[mode]);
      expect(result.phases).toContain('Compiling '+entry+' (1 of 1, 1 worker)');
    }
    await info.attach(mode+'-'+(producing ? 'producer' : 'consumer'),{
      body:JSON.stringify({failedManifest,optionalRequests,...result}),contentType:'application/json',
    });
    page.context().off('request',observeRequest);
    page.context().off('requestfailed',observeFailure);
    await page.context().unroute('**/deployment-manifest.json',routeManifest);
    await page.context().unroute('**/'+indexPath,routeIndex);
  }
});
