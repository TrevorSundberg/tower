import {test, expect} from './failure-diagnostics.mjs';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {build} from 'esbuild';
import {compilerResources} from '../../src/compiler-build.mjs';

const sourcePath = 'compiler/interpreter.tower';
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

for (const [name, original, replacement, fault, output, tag, workers] of [
  ['comment','Shared scalar semantics','Shared scalar behavior!', '503', '4\n', '@desktop-only', '4'],
  ['operation','return x ^ y;', 'return x | y;', 'missing-index', '7\n', '@mobile-only', '2'],
]) {
  test('first compiler ' + name + ' edit matches a full build without shipped objects', {tag}, async ({browser, request}, info) => {
    test.setTimeout(600000);
    const recipe = await (await request.get('/compiler/project.json')).json();
    const manifest = await (await request.get('/deployment-manifest.json')).json();
    const indexed = !!manifest.assets[indexPath];
    if (process.env.TOWER_REQUIRE_BACKENDS === '1') expect(indexed).toBe(true);
    const index = indexed ? await (await request.get('/'+indexPath)).json() : undefined;
    const fullUnits = recipe.units.map(unit => unit.entry);
    const readers = index?.rows.filter(row => Buffer.from(row.reads,'base64').toString().split('\0').includes(sourcePath));
    const compiled = readers ? recipe.units.filter(unit => readers.some(row => row.name === unit.object)).map(u => u.entry) : fullUnits;
    let reference;
    for (const transport of [fault, 'healthy']) {
      const context = await browser.newContext();
      try {
        const page = await context.newPage();
        const deliveries = [], requests = [], manifestStatuses = [];
        context.on('response', response => {
          if (!response.fromServiceWorker() && new URL(response.url()).pathname === '/deployment-manifest.json')
            manifestStatuses.push(response.status());
        });
        context.on('request', req => { if (req.url().includes(optional)) requests.push(req.url()); });
        context.on('response', response => {
          // The isolation service worker also returns a response to its client.
          if (!response.fromServiceWorker() && response.url().includes(optional)) deliveries.push(response.body().then(bytes => ({
            path:new URL(response.url()).pathname.slice(1), size:bytes.length, status:response.status(),
            sha256:createHash('sha256').update(bytes).digest('hex'),
          })));
        });
        let failures = 0;
        if (transport === 'missing-index' && indexed) await context.route('**/'+indexPath, route => {
          failures++;
          return route.fulfill({status:404, body:'Missing'});
        });
        if (transport === '503') await context.route('**/deployment-manifest.json', route => {
          failures++;
          return route.fulfill({status:503, body:'Unavailable'});
        });
        await page.goto('/');
        await expect(page.locator('#status')).toContainText('Complete');
        await page.locator('#project-kind').selectOption('tower:compiler');
        await page.locator('#auto-rebuild-compiler').uncheck();
        await page.getByLabel('Build workers',{exact:true}).selectOption(workers);
        await page.locator('details[data-path="compiler"] > summary').click();
        await page.locator('button[data-path="'+sourcePath+'"]').click();
        await replaceSource(page,original,replacement);
        expect(requests).toEqual([]);
        await page.evaluate(() => {
          const Original = window.Worker;
          window.Worker = class extends Original {
            constructor(url, options) {
              super(url,options);
              if (!new URL(url,document.baseURI).pathname.endsWith('/compiler-build-worker.js')) return;
              const fallbacks = [];
              this.addEventListener('message', ({data}) => {
                if (data.phase?.startsWith('Optional compiler objects unavailable:')) fallbacks.push(data.phase);
                if (data.stats) window.lastBuild = {fallbacks,hashes:data.hashes,sizes:data.sizes,
                  stats:data.stats,links:data.linkStats.calls,verificationReused:data.linkStats.verificationReused};
              });
            }
          };
        });
        const start = performance.now();
        await page.locator('#rebuild-compiler').click();
        await expect(page.locator('#compiler-build-status')).toContainText(/generation 1 active|Build failed:/, {timeout:240000});
        await expect(page.locator('#active-compiler')).toHaveText('Compiler generation 1');
        const wallMs = performance.now() - start;
        const result = await page.evaluate(() => window.lastBuild);
        const delivered = await Promise.all(deliveries);
        const hits = transport === 'healthy' && indexed;
        expect(result.stats.timings.map(t => t.entry)).toEqual(hits ? compiled : fullUnits);
        expect(result.stats.objectHits).toBe(hits ? recipe.units.length - compiled.length : 0);
        if (hits) expect(compiled).toHaveLength(2);
        expect(result.links).toEqual(Object.keys(recipe.reactors));
        const missingIndex = transport === 'missing-index' && indexed;
        expect(failures).toBe(transport === '503' || missingIndex ? 1 : 0);
        expect(manifestStatuses).toEqual([transport === '503' ? 503 : 200]);
        const reason = transport === '503' ? 'Compiler manifest HTTP 503' : missingIndex ? indexPath+' HTTP 404' : undefined;
        expect(result.fallbacks).toEqual(reason ? ['Optional compiler objects unavailable: '+reason+'. Running full build.'] : []);
        const expectedPaths = hits ? [indexPath,...index.rows.filter(row => !readers.includes(row))
          .map(row => 'compiler/first-edit/'+row.hash+'.o')] : missingIndex ? [indexPath] : [];
        expect(delivered.map(row => row.path).sort()).toEqual(expectedPaths.sort());
        for (const asset of delivered) {
          expect(asset.status).toBe(missingIndex ? 404 : 200);
          if (!missingIndex) expect(asset.sha256).toBe(manifest.assets[asset.path]);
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
        await expect(page.locator('#execution-output')).toHaveJSProperty('textContent',output,{timeout:60000});
        await expect(page.locator('#llvm-output')).toHaveJSProperty('textContent',output,{timeout:60000});
        const observation = {profile:info.project.name, name, transport, wallMs, failures, manifestStatuses,
          startupRequests:0, delivered, ...result, output};
        await info.attach(name+'-'+transport,{body:JSON.stringify(observation),contentType:'application/json'});
        if (hits && name === 'comment') {
          await page.locator('#project-kind').selectOption('tower:compiler');
          // The shipped generator can differ from the first self-built one.
          // The receipt becomes eligible after the selected generator reproduces itself.
          let previous = result, sameGeneratorVerified = false;
          for (const generation of [2,3,4]) {
            const warmStart = performance.now();
            await page.locator('#rebuild-compiler').click();
            await expect(page.locator('#active-compiler')).toHaveText('Compiler generation '+generation,{timeout:240000});
            const warm = await page.evaluate(() => window.lastBuild);
            await info.attach('unchanged-'+generation,{body:JSON.stringify({...warm,generation,
              wallMs:performance.now()-warmStart}),contentType:'application/json'});
            expect(warm.verificationReused).toBe(sameGeneratorVerified);
            if (sameGeneratorVerified) {
              expect(warm.stats.timings).toEqual([]);
              expect(warm.stats.workers).toBe(0);
              expect(warm.stats.objectHits).toBe(recipe.units.length);
              expect(warm.links).toEqual([]);
              expect(warm.hashes).toEqual(previous.hashes);
              break;
            }
            sameGeneratorVerified = warm.hashes.llvm === previous.hashes.llvm;
            previous = warm;
          }
          await expect(page.locator('#compiler-build-status')).toContainText('Reused compiler checks');
        }
      } finally { await context.close(); }
    }
  });
}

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
  ]) {
    const optionalRequests = [], failedManifest = [];
    const observeRequest = req => { if (req.url().includes(optional)) optionalRequests.push(req.url()); };
    const observeFailure = req => {
      if (new URL(req.url()).pathname === '/deployment-manifest.json') failedManifest.push(req.failure().errorText);
    };
    page.context().on('request',observeRequest);
    page.context().on('requestfailed',observeFailure);
    const routeManifest = route => {
      if (mode === '503') return route.fulfill({status:503,body:'Unavailable'});
      if (mode === 'reject') return route.abort('failed');
      return route.fulfill({json:{assets:{...manifest.assets,
        [indexPath]:'1'.repeat(64), 'tower-llvm.wasm.gz':mode === 'invalid' ? 'invalid' : '0'.repeat(64)}}});
    };
    await page.context().route('**/deployment-manifest.json',routeManifest);
    const result = await page.evaluate(async ({mode,producing,entry,projectFiles}) => {
      // Each worker receives its own structured clone of the source list.
      const files = producing ? projectFiles : projectFiles.map(file => file.path === entry
        ? {...file, text:file.text + (mode === 'reject'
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
    expect(optionalRequests).toEqual([]);
    if (mode === 'reject') await expect.poll(() => failedManifest.length).toBe(1);
    if (!producing && mode === 'reject') {
      expect(result.phases[0]).toMatch(/Optional compiler objects unavailable: .*fetch.*Running full build/i);
      expect(result.phases).toContain('Compiling '+entry+' (1 worker)');
    }
    await info.attach(mode+'-'+(producing ? 'producer' : 'consumer'),{
      body:JSON.stringify({failedManifest,optionalRequests,...result}),contentType:'application/json',
    });
    page.context().off('request',observeRequest);
    page.context().off('requestfailed',observeFailure);
    await page.context().unroute('**/deployment-manifest.json',routeManifest);
  }
});

test('shader emitter edit requires fresh objects with both shipped and retained reads', {tag:'@desktop-only'}, async ({page, request}, info) => {
  test.setTimeout(600000);
  const {units} = await (await request.get('/compiler/project.json')).json();
  const entries = units.map(unit => unit.entry);
  const manifest = await (await request.get('/deployment-manifest.json')).json();
  if (process.env.TOWER_REQUIRE_BACKENDS === '1') expect(manifest.assets[indexPath]).toBeTruthy();

  // The same four source files go to every candidate, independently of its compiler project.
  const shaderFiles = await Promise.all(['branch','logc','camera_frame','output_channels'].map(async name => {
    const dir = name === 'branch' ? '../fixtures/shader_emitter/' : '../../../scaffolding/examples/shader_package/history_lut/';
    return {path:name+'.tower',text:await readFile(new URL(dir+name+'.tower',import.meta.url),'utf8')};
  }));
  const host = await build({stdin:{contents:`
    import * as host from './compiler-runtime.mjs';
    import {executeWasm} from './llvm-host.mjs';
    import {buildCompiler,linkCompiler} from './compiler-build.mjs';
    import {fetchBytes} from './fetch-bytes.mjs';
    window.shaderHost = {...host,executeWasm,buildCompiler,linkCompiler,fetchBytes};`,
    resolveDir:fileURLToPath(new URL('../../src/',import.meta.url))},bundle:true,format:'esm',write:false});
  const downloads = [];
  page.context().on('request', req => { if (req.url().includes(optional)) downloads.push(req.url()); });
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#project-kind').selectOption('tower:compiler');
  await page.locator('#auto-rebuild-compiler').uncheck();
  await page.getByLabel('Build workers',{exact:true}).selectOption('4');
  await page.locator('details[data-path="host"] > summary').click();
  await page.locator('button[data-path="host/llvm_worker_shader.tower"]').click();
  await page.addScriptTag({type:'module',content:host.outputFiles[0].text});
  await page.evaluate(() => {
    const Original = window.Worker;
    window.Worker = class extends Original {
      constructor(url, options) {
        super(url, options);
        this.isBuild = new URL(url,document.baseURI).pathname.endsWith('/compiler-build-worker.js');
        if (this.isBuild) this.addEventListener('message', ({data}) => {
          if (data.modules) window.candidate = {modules:data.modules, hashes:data.hashes, sizes:data.sizes, stats:data.stats,
            retainedCount:data.retained?.objects.length, calls:data.linkStats.calls};
          if (data.phase) window.buildPhases.push(data.phase);
        });
      }
      postMessage(data, transfer) {
        if (this.isBuild && data.files && !data.type) {
          window.buildInputs = {files:data.files,generator:data.compiler?.llvm};
          window.buildPhases = [];
          window.offeredReads = data.retained?.receipts.filter(row => row?.lookupVersion === 1).length ?? 0;
          if (window.temporalBuild) data = {...data,wholeProgramTemporal:true};
        }
        super.postMessage(data, transfer);
      }
    };
  });
  const original = 'return emit_parameter_shader(program, selected, result, stage, ShaderProfile.WebGPU, offset, options, *local, indexed, null, null, null, infer_storage, false);';
  const edit = 'return "first-edit checked emitter probe";';
  const button = page.locator('#rebuild-compiler');
  const active = page.locator('#active-compiler');
  let generation = 0;
  async function refuseTemporal(expectedReads) {
    const previous = await active.textContent();
    await page.evaluate(() => { window.temporalBuild = true; });
    await button.click();
    await expect(page.locator('#compiler-build-status')).toContainText('Temporal compiler Build unsupported: missing checked opcode dependencies');
    await expect(active).toHaveText(previous);
    expect(await page.evaluate(() => window.buildPhases)).toEqual([]);
    expect(await page.evaluate(() => window.offeredReads)).toBe(expectedReads);
    await page.evaluate(() => { window.temporalBuild = false; });
  }
  function observeCandidate() {
    return page.evaluate(async ({files,generation}) => {
      const {useCompiler,getCompiler,getTower,getCanonicalSources} = window.shaderHost;
      const {modules,hashes,sizes,stats,retainedCount,calls} = window.candidate ?? {};
      useCompiler({...modules,revision:generation});
      const builtins = await getCanonicalSources();
      const shaders = {};
      for (const name of ['llvm','cross']) {
        const {compiler} = await getCompiler('./tower-'+name+'.wasm.gz');
        compiler.configureModules({entry:files[0].path,files,builtins,library:'.tower'});
        shaders[name] = compiler.compileShader(files[0].text,{entry:'present',stage:'fragment',flipY:false});
      }
      let graph, wasm;
      if (modules) {
        const source = 'import tower; print(comptime(7 ^ 3));';
        const probe = {entry:'probe.tower',files:[{path:'probe.tower',text:source}],builtins};
        const {tower} = await getTower(undefined,undefined,probe);
        const handle = tower.compile(source);
        try {
          graph = tower.execute(handle);
          const {compiler} = await getCompiler('./tower-llvm.wasm.gz');
          compiler.configureModules(probe);
          wasm = await window.shaderHost.executeWasm(compiler.compile(tower.foundation(handle).source));
        } finally { tower.destroyExecution(handle); }
      }
      return {hashes,sizes,stats,retainedCount,calls,shaders,graph,wasm,offeredReads:window.offeredReads};
    }, {files:shaderFiles,generation});
  }
  async function checkFreshLinks(candidate) {
    const fresh = await page.evaluate(async () => {
      const {files,generator} = window.buildInputs;
      const {buildCompiler,fetchBytes,loadCompilerWithBuiltins} = window.shaderHost;
      const recipe = await (await fetch('./compiler/project.json')).json();
      const compiler = await loadCompilerWithBuiltins(generator ?? fetchBytes('./tower-llvm.wasm.gz'));
      const {hashes,sizes,stats,linkStats} = await buildCompiler({compiler,recipe,files,
        workers:Math.min(4,navigator.hardwareConcurrency || 1,recipe.units.length),
        createWorker:() => new Worker('./compiler-build-worker.js',{type:'module'}),
        support:name => fetchBytes('./compiler/'+name)});
      return {hashes,sizes,entries:stats.timings.map(row => row.entry),links:linkStats.calls};
    });
    await info.attach('all-object-'+generation,{body:JSON.stringify(fresh),contentType:'application/json'});
    expect(fresh.entries).toEqual(entries);
    expect(fresh.links.sort()).toEqual(['cross','llvm','tower']);
    expect(candidate.hashes).toEqual(fresh.hashes);
    expect(candidate.sizes).toEqual(fresh.sizes);
  }
  async function checkPackagedLinks(candidate) {
    if (!manifest.assets[indexPath]) return checkFreshLinks(candidate);
    // The packager already compiled every pristine source with the shipped compiler.
    // Read its objects independently of the editor and link with the tested generator.
    const index = await (await request.get('/'+indexPath)).body();
    expect(createHash('sha256').update(index).digest('hex')).toBe(manifest.assets[indexPath]);
    const {rows} = JSON.parse(index);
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
      const {files,generator} = window.buildInputs;
      const {linkCompiler,fetchBytes,loadCompilerWithBuiltins} = window.shaderHost;
      const recipe = await (await fetch('./compiler/project.json')).json();
      const compiler = await loadCompilerWithBuiltins(generator ?? fetchBytes('./tower-llvm.wasm.gz'));
      const inputs = Object.fromEntries(objects.map(([name,text]) => [name,Uint8Array.fromBase64(text)]));
      const {hashes,sizes,linkStats} = await linkCompiler({compiler,recipe,files,inputs,
        support:name => fetchBytes('./compiler/'+name)});
      return {hashes,sizes,links:linkStats.calls};
    },objects);
    await info.attach('pristine-object-links',{body:JSON.stringify(reference),contentType:'application/json'});
    expect(reference.links.sort()).toEqual(['cross','llvm','tower']);
    expect(candidate.hashes).toEqual(reference.hashes);
    expect(candidate.sizes).toEqual(reference.sizes);
  }
  async function ordinaryBuild() {
    await button.click();
    await expect(active).toHaveText('Compiler generation '+(++generation),{timeout:240000});
    const result = await observeCandidate();
    for (const execution of [result.graph,result.wasm])
      expect(execution).toMatchObject({status:'done',output:'4\n'});
    await info.attach('generation-'+generation,{body:JSON.stringify(result),contentType:'application/json'});
    expect(result.stats.objectHits).toBe(0);
    expect(result.stats.timings.map(row => row.entry)).toEqual(entries);
    expect(result.stats.timings.some(row => row.irHit)).toBe(false);
    expect(downloads).toEqual([]);
    return result;
  }

  const clean = await observeCandidate();
  expect(clean.shaders.llvm.status).toBe('ready');
  expect(clean.shaders.cross).toEqual(clean.shaders.llvm);
  await replaceSource(page,original,edit);
  await refuseTemporal(0);
  const edited = await ordinaryBuild();
  expect(edited.calls.sort()).toEqual(['cross','llvm','tower']);
  await checkFreshLinks(edited);
  for (const shader of Object.values(edited.shaders))
    expect(shader).toEqual({status:'error',error:'first-edit checked emitter probe',errorOffset:0,errorFile:'branch.tower'});

  await replaceSource(page,edit,original);
  const restored = await ordinaryBuild();
  expect(restored.shaders).toEqual(clean.shaders);
  await checkPackagedLinks(restored);

  // The restored generator must reproduce itself to offer an actual retained set.
  const repeated = await ordinaryBuild();
  expect(repeated.hashes).toEqual(restored.hashes);
  expect(repeated.sizes).toEqual(restored.sizes);
  expect(repeated.shaders).toEqual(restored.shaders);
  expect(repeated.retainedCount).toBe(entries.length);
  await replaceSource(page,original,edit);
  await refuseTemporal(entries.length);
  const fromRetained = await ordinaryBuild();
  expect(fromRetained.offeredReads).toBe(entries.length);
  expect(fromRetained.hashes).toEqual(edited.hashes);
  expect(fromRetained.sizes).toEqual(edited.sizes);
  expect(fromRetained.shaders).toEqual(edited.shaders);
});
