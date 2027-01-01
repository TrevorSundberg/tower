import {test, expect} from './failure-diagnostics.mjs';
import {openCompilerProject} from './project-helpers.mjs';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {build} from 'esbuild';
import {compilerResources} from '../../src/compiler-build.mjs';

// Each scenario owns its contexts and build workers. A complete build of the
// compiler in the browser takes about a minute, so no case repeats another's:
//   operation  shipped objects give the bytes of a complete build (one)
//   comment    generations reproduce themselves and retain their objects, also
//              under an edit of the shader emitter. A second page makes the same
//              edit with shipped objects at hand (four or five)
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
          .flatMap(receipt => [receipt?.reads,receipt?.raw].filter(Boolean))].map(bytes => bytes.buffer);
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
      previousLinks:{revision,generator:result.hashes.llvm,reactors:result.links,verification:result.verification}});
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
    result = await build({...successor(result,4),files},result.retained);
    if (result.error) throw new Error(result.error);
    const comment = {links:result.linkStats.calls,verifiedEarlier:result.linkStats.verificationReused,hashes:result.hashes, hits:result.stats.objectHits,
      compiled:result.stats.timings.map(unit => unit.entry),
      equalIR:result.stats.timings.filter(unit => unit.irHit).map(unit => unit.entry)};
    const batchFiles = files.map(file => {
      if (file.path !== 'compiler/utf8.tower') return file;
      const text = file.text.replace('Compiler UTF-8 utilities','Compiler UTF-8 functions');
      if (text === file.text || text.length !== file.text.length) throw new Error('UTF-8 comment fixture changed');
      return {...file,text};
    });
    // Neither unit reads the comments. An absent list or a prefix ending at
    // a complete filename still requires a real compilation entry.
    if (supportsReads) {
      const receiptAt = entry => recipe.units.findIndex(unit => unit.entry === entry);
      const receipts = result.retained.receipts;
      receipts[receiptAt('units/compiler_ide.tower')] = undefined;
      const truncated = receipts[receiptAt('units/compiler_bytes.tower')];
      const prefix = truncated.reads.indexOf(0) + 1;
      if (!prefix || prefix === truncated.reads.length) throw new Error('Expected multiple resolved names');
      truncated.reads = truncated.reads.slice(0,prefix);
      // Force object emission even when this small unit fits the retained IR budget.
      truncated.raw = undefined;
    }
    result = await build({...successor(result,5),files:batchFiles},result.retained);
    if (result.error) throw new Error(result.error);
    const batch = {links:result.linkStats.calls,hashes:result.hashes,hits:result.stats.objectHits,
      emitted:result.stats.timings.filter(unit => !unit.irHit).map(unit => unit.entry),
      compiled:result.stats.timings.map(unit => unit.entry)};
    const shadow = {path:'units/tower.tower',text:'import missing_shadow_dependency;'};
    const failed = await build({...successor(result,6),files:[...batchFiles,shadow]},result.retained);
    const repaired = await build({...successor(result,6),files:batchFiles},failed.returnedInputs);
    if (repaired.error) throw new Error(repaired.error);
    // Retry the same importing source after the missing root arrives. Its own
    // unresolved import distinguishes entering that module from a stale object.
    const requiring = batchFiles.map(f => f.path === 'compiler/utf8.tower'
      ? {...f,text:'import extra_resource;\n'+f.text} : f);
    const waiting = await build({...successor(repaired,7),files:requiring},repaired.retained);
    if (!waiting.error?.includes('Cannot read imported module: extra_resource') || !waiting.returnedInputs)
      throw new Error('Expected a missing root and returned compiler inputs: '+waiting.error);
    const consulted = await build({...successor(repaired,7),files:[...requiring,
      {path:'extra_resource.tower',text:'import missing_inside_resource;'}]},waiting.returnedInputs);
    if (!consulted.error?.includes('extra_resource.tower: Cannot read imported module: missing_inside_resource') ||
        consulted.modules || !consulted.returnedInputs) throw new Error('Expected the new root diagnostic: '+consulted.error);
    const root = {path:'extra_resource.tower',text:'import tower;'};
    const valid = await build({...successor(repaired,7),buildWorkers:'4',files:[...requiring,root]},
      structuredClone(consulted.returnedInputs));
    if (valid.error) throw new Error(valid.error);
    // An unused root resource is installed in the verification VFS. It
    // changes none of the linked objects, but requires a new candidate check.
    const resource = await build({...successor(repaired,7),buildWorkers:'4',files:[...batchFiles,root]},consulted.returnedInputs);
    if (resource.error) throw new Error(resource.error);
    const exports = new Set(WebAssembly.Module.exports(repaired.modules.llvm).map(item => item.name));
    const supportsLookup = ['frontend_modules_used_count','frontend_modules_used_name','frontend_object_spares',
      'frontend_object_trace_open','frontend_object_trace_reads','frontend_object_trace_close']
      .every(name => exports.has(name));
    if (supportsLookup) {
      const repeat = async (active,files,retained) => {
        if (!retained) throw new Error('Missing verified objects for the added root');
        const next = await build({...successor(active,8),buildWorkers:'4',files},retained);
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
      const broken = await build({...successor(valid,8),buildWorkers:'1',files:[...brokenFiles,brokenRoot]},valid.retained);
      if (!broken.error?.includes('extra_resource.tower: Cannot read imported module: missing_inside_edited_root') ||
          broken.modules || !broken.returnedInputs) throw new Error('Expected the edited root diagnostic: '+broken.error);
      await repeat(valid,[...requiring,root],broken.returnedInputs);
    }
    return {units:recipe.units.length,hashes:cold.hashes,warm,supportsReads,supportsLookup,comment,batch,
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
          // Only the independent generation-two link needs the submitted workspace.
          // Capture before transfer, since subsequent edits mutate the editor's files.
          if (window.captureLinkInputs) {
            window.captureLinkInputs = false;
            window.buildInputs = structuredClone({files:data.files,generator:data.compiler?.llvm});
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
  return {units, manifest, rows, reactors:Object.keys(reactors), entries:units.map(unit => unit.entry)};
}

// The edited unit is compiled and all others are downloaded. Without shipped
// objects everything is compiled. Both must give the same compiler.
test('first compiler operation edit matches a full build without shipped objects', {tag:'@desktop-only'}, async ({browser, request}, info) => {
  const {units, manifest, rows, reactors, entries} = await readCompilerFacts(request);
  const readers = rows.filter(row => Buffer.from(row.reads,'base64').toString().split('\0').includes(sourcePath));
  expect(units.filter(unit => readers.some(row => row.name === unit.object)).map(unit => unit.entry)).toEqual([interpreterReader]);
  let reference;
  for (const transport of ['healthy', '503']) {
    const healthy = transport === 'healthy';
    const context = await browser.newContext();
    try {
      const page = await context.newPage();
      const deliveries = [], requests = [], manifestStatuses = [];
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
      if (!healthy) await context.route('**/deployment-manifest.json', route => route.fulfill({status:503, body:'Unavailable'}));
      await openCompiler(page);
      await openCompilerSource(page, sourcePath);
      await replaceSource(page, 'return x ^ y;', 'return x | y;');
      expect(requests).toEqual([]);
      const start = performance.now();
      const result = await rebuild(page, 1);
      const wallMs = performance.now() - start;
      const delivered = await Promise.all(deliveries);
      expect(result.stats.timings.map(t => t.entry)).toEqual(healthy ? [interpreterReader] : entries);
      expect(result.stats.objectHits).toBe(healthy ? units.length - 1 : 0);
      expect(result.links).toEqual(reactors);
      expect(manifestStatuses).toEqual([healthy ? 200 : 503]);
      expect(result.fallbacks).toEqual(healthy ? [] :
        ['Optional compiler objects unavailable: Compiler manifest HTTP 503. Running full build.']);
      expect(delivered.map(row => row.path).sort()).toEqual(healthy ? [indexPath,...rows.filter(row => !readers.includes(row))
        .map(row => 'compiler/first-edit/'+row.hash+'.o')].sort() : []);
      for (const asset of delivered) {
        expect(asset.status).toBe(200);
        expect(asset.sha256).toBe(manifest.assets[asset.path]);
      }
      for (const reactor of result.links) {
        expect(result.hashes[reactor]).toMatch(/^[0-9a-f]{64}$/);
        expect(result.sizes[reactor]).toBeGreaterThan(0);
      }
      if (reference) {
        expect(result.hashes).toEqual(reference.hashes);
        expect(result.sizes).toEqual(reference.sizes);
      }
      reference = result;
      await page.locator('#project-kind').selectOption('example:execution');
      await page.locator('#auto-execute').uncheck();
      await replaceSource(page,null,'import tower; print(comptime(7 ^ 3));');
      await page.locator('#execute').click();
      await expect(page.locator('#execution-output')).toHaveJSProperty('textContent','7\n');
      await expect(page.locator('#llvm-output')).toHaveJSProperty('textContent','7\n');
      await info.attach('operation-'+transport,{body:JSON.stringify({wallMs,manifestStatuses,delivered,...result}),contentType:'application/json'});
    } finally { await context.close(); }
  }
});

const shaderPath = 'host/llvm_worker_shader.tower';
const emitter = 'return emit_parameter_shader(program, selected, result, stage, ShaderProfile.WebGPU, offset, options, *local, indexed, null, null, null, infer_storage, false);';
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
    import {linkCompiler} from './compiler-build.mjs';
    import {fetchBytes} from './fetch-bytes.mjs';
    window.shaderHost = {...host,executeWasm,linkCompiler,fetchBytes};`,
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

// Every unit is compiled again, whichever objects the editor had, and both
// compilers with a shader emitter then use the edit.
async function rebuildShaderEmitter(page, probe, generation, entries, retained) {
  await openCompilerSource(page, shaderPath);
  await replaceSource(page, emitter, 'return "first-edit checked emitter probe";');
  await refuseTemporal(page, retained);
  const result = await rebuild(page, generation);
  expect(await page.evaluate(() => window.offeredReads)).toBe(retained);
  expect(result.stats.objectHits).toBe(0);
  expect(result.stats.timings.map(row => row.entry)).toEqual(entries);
  expect(result.stats.timings.some(row => row.irHit)).toBe(false);
  expect(result.links.sort()).toEqual(['cross','llvm','tower']);
  const {shaders, runs} = await probe(generation);
  expect(shaders).toEqual({llvm:refusal,cross:refusal});
  expect(runs).toEqual(Array(2).fill({status:'done',output:'4\n'}));
  return result;
}

// The packager already compiled every pristine source with the shipped compiler.
// Read its objects independently of the editor and link them with the tested generator.
async function checkPackagedLinks(page, request, {units, rows, manifest}, candidate) {
  expect(rows.map(row => row.name)).toEqual(units.map(unit => unit.object));
  const objects = await Promise.all(rows.map(async row => {
    const path = 'compiler/first-edit/'+row.hash+'.o';
    const bytes = await (await request.get('/'+path)).body();
    expect(bytes.length).toBe(row.size);
    expect(createHash('sha256').update(bytes).digest('hex')).toBe(row.hash);
    expect(row.hash).toBe(manifest.assets[path]);
    return [row.name,bytes.toString('base64')];
  }));
  const reference = await page.evaluate(async objects => {
    const {linkCompiler,fetchBytes,loadCompilerWithBuiltins} = window.shaderHost;
    const {files,generator} = window.buildInputs;
    delete window.buildInputs;
    const recipe = await (await fetch('./compiler/project.json')).json();
    const compiler = await loadCompilerWithBuiltins(generator ?? fetchBytes('./tower-llvm.wasm.gz'));
    const inputs = Object.fromEntries(objects.map(([name,text]) => [name,Uint8Array.fromBase64(text)]));
    const {hashes,sizes,linkStats} = await linkCompiler({compiler,recipe,files,inputs,
      support:name => fetchBytes('./compiler/'+name)});
    return {hashes,sizes,links:linkStats.calls};
  },objects);
  expect(reference.links.sort()).toEqual(['cross','llvm','tower']);
  expect(candidate.hashes).toEqual(reference.hashes);
  expect(candidate.sizes).toEqual(reference.sizes);
}

async function openCommentEdit(page) {
  await openCompiler(page);
  await openCompilerSource(page, sourcePath);
  await replaceSource(page, 'Shared scalar semantics', 'Shared scalar behavior!');
  return shaderProbe(page);
}

// The shipped compiler and its objects, none of which may be used.
async function editShippedShaderEmitter(browser, entries) {
  const context = await browser.newContext(), downloads = [];
  try {
    context.on('request', req => { if (req.url().includes(optional)) downloads.push(req.url()); });
    const page = await context.newPage(), probe = await openCommentEdit(page);
    const {shaders} = await probe(0);
    const edited = await rebuildShaderEmitter(page, probe, 1, entries, 0);
    expect(downloads).toEqual([]);
    return {shaders, edited};
  } finally { await context.close(); }
}

async function editConvergedCompiler(page, request, info, facts) {
  const {units, entries} = facts;
  const probe = await openCommentEdit(page);
  let previous = await rebuild(page, 1), sameGeneratorVerified = false, generation = 2;
  expect(previous.stats.timings.map(t => t.entry)).toEqual([interpreterReader]);
  // The shipped generator can differ from the first self-built one.
  // The receipt becomes eligible after the selected generator reproduces itself.
  for (;; generation++) {
    expect(generation).toBeLessThan(5);
    if (generation === 2) await page.evaluate(() => { window.captureLinkInputs = true; });
    const start = performance.now();
    const warm = await rebuild(page, generation);
    await info.attach('unchanged-'+generation,{body:JSON.stringify({...warm,wallMs:performance.now()-start}),contentType:'application/json'});
    if (generation === 2) {
      expect(warm.stats.timings.map(t => t.entry)).toEqual(entries);
      await checkPackagedLinks(page, request, facts, warm);
    }
    expect(warm.verificationReused).toBe(sameGeneratorVerified);
    if (sameGeneratorVerified) {
      expect(warm.stats.timings).toEqual([]);
      expect(warm.stats.workers).toBe(0);
      expect(warm.stats.objectHits).toBe(units.length);
      expect(warm.links).toEqual([]);
      expect(warm.hashes).toEqual(previous.hashes);
      break;
    }
    sameGeneratorVerified = warm.hashes.llvm === previous.hashes.llvm;
    previous = warm;
  }
  await expect(page.locator('#compiler-build-status')).toContainText('Reused compiler checks');
  const {shaders} = await probe(generation);
  expect(shaders.llvm.status).toBe('ready');
  expect(shaders.cross).toEqual(shaders.llvm);
  // The small builds take over the objects that they get, so they get a copy.
  await page.evaluate(() => { window.convergedCompilerBuild = structuredClone(window.verifiedCompilerBuild); });
  await checkRetainedCompiler(page);
  await page.evaluate(() => { delete window.convergedCompilerBuild; });
  return {shaders, edited:await rebuildShaderEmitter(page, probe, generation + 1, entries, units.length)};
}

test('compiler generations reproduce themselves and retain their objects until the shader emitter changes', {tag:'@desktop-only'}, async ({browser, page, request}, info) => {
  const facts = await readCompilerFacts(request);
  // One page after the other. Both at once need twice the memory, too much for a computer with 8 GB.
  const shipped = await editShippedShaderEmitter(browser, facts.entries);
  const converged = await editConvergedCompiler(page, request, info, facts);
  expect(converged.shaders).toEqual(shipped.shaders);
  expect(converged.edited.hashes).toEqual(shipped.edited.hashes);
  expect(converged.edited.sizes).toEqual(shipped.edited.sizes);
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
  for (const [mode, producing, expected] of [
    ['503',true,/Compiler manifest HTTP 503/],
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
    const result = await page.evaluate(async ({mode,producing,entry,projectFiles}) => {
      // Each worker receives its own structured clone of the source list.
      const files = producing ? projectFiles : projectFiles.map(file => file.path === entry
        ? {...file, text:file.text + (mode === 'reject' || mode === 'missing-index'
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
    },{mode,producing,entry,projectFiles});
    expect(result.error).toMatch(expected);
    expect(optionalRequests.map(url => new URL(url).pathname)).toEqual(mode === 'missing-index' ? ['/'+indexPath] : []);
    if (mode === 'reject') await expect.poll(() => failedManifest.length).toBe(1);
    if (!producing && (mode === 'reject' || mode === 'missing-index')) {
      expect(result.phases[0]).toMatch(mode === 'reject' ? /Optional compiler objects unavailable: .*fetch.*Running full build/i :
        /Optional compiler objects unavailable: compiler\/first-edit\/index\.json HTTP 404\. Running full build/);
      expect(result.phases).toContain('Compiling '+entry+' (1 worker)');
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
