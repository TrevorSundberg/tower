import {test, expect} from '@playwright/test';
import {createHash} from 'node:crypto';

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

for (const [name, original, replacement, fault, output] of [
  ['comment','Shared scalar semantics','Shared scalar behavior!', '503', '4\n'],
  ['operation','return x ^ y;', 'return x | y;', 'reject', '7\n'],
]) {
  test('first compiler ' + name + ' edit matches a full build with an unavailable manifest', async ({browser, request}, info) => {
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
    const transports = name === 'operation' ? [fault, 'missing-index', 'healthy'] : [fault, 'healthy'];
    for (const transport of transports) {
      const context = await browser.newContext();
      try {
        const page = await context.newPage();
        const deliveries = [], requests = [];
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
        if (transport === fault) await context.route('**/deployment-manifest.json', route => {
          failures++;
          return transport === '503' ? route.fulfill({status:503, body:'Unavailable'}) : route.abort('failed');
        });
        await page.goto('/');
        await expect(page.locator('#status')).toContainText('Complete');
        await page.locator('#project-kind').selectOption('tower:compiler');
        await page.locator('#auto-rebuild-compiler').uncheck();
        await page.getByLabel('Build workers',{exact:true}).selectOption('4');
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
              this.addEventListener('message', ({data}) => {
                if (data.stats) window.lastBuild = {hashes:data.hashes,sizes:data.sizes,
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
        expect(result.links).toEqual(Object.keys(recipe.reactors));
        const missingIndex = transport === 'missing-index' && indexed;
        expect(failures).toBe(transport === fault || missingIndex ? 1 : 0);
        const expectedPaths = hits ? [indexPath,...index.rows.filter(row => !readers.includes(row))
          .map(row => 'compiler/first-edit/'+row.hash+'.o')] : missingIndex ? [indexPath] : [];
        expect(delivered.map(row => row.path).sort()).toEqual(expectedPaths.sort());
        for (const asset of delivered) {
          expect(asset.status).toBe(missingIndex ? 404 : 200);
          if (!missingIndex) expect(asset.sha256).toBe(manifest.assets[asset.path]);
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
        const observation = {profile:info.project.name, name, transport, wallMs, failures,
          startupRequests:0, delivered, ...result, output};
        await info.attach(name+'-'+transport,{body:JSON.stringify(observation),contentType:'application/json'});
        if (hits && name === 'comment' && info.project.name === 'desktop') {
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

test('shipped producer requires its manifest and consumers verify the advertised generator', async ({page, request}) => {
  const manifest = await (await request.get('/deployment-manifest.json')).json();
  await page.goto('/capabilities.json');
  for (const [mode, producing, expected] of [
    ['503',true,/Compiler manifest HTTP 503/],
    ['reject',true,/fetch/i],
    ['invalid',false,/Missing shipped LLVM digest/],
    ['mismatch',false,/SHA-256 mismatch loading .*tower-llvm/],
  ]) {
    const routeManifest = route => {
      if (mode === '503') return route.fulfill({status:503,body:'Unavailable'});
      if (mode === 'reject') return route.abort('failed');
      return route.fulfill({json:{assets:{...manifest.assets,
        [indexPath]:'1'.repeat(64), 'tower-llvm.wasm.gz':mode === 'invalid' ? 'invalid' : '0'.repeat(64)}}});
    };
    await page.context().route('**/deployment-manifest.json',routeManifest);
    const error = await page.evaluate(async ({producing,sourcePath}) => {
      const {files} = await (await fetch('./compiler/project.json')).json();
      if (!producing) files.find(file => file.path === sourcePath).text += '\n// first edit';
      const worker = new Worker('./compiler-build-worker.js',{type:'module'});
      try {
        return await new Promise((resolve,reject) => {
          worker.onerror = event => reject(new Error(event.message));
          worker.onmessage = ({data}) => { if (!data.phase) resolve(data.error ?? 'Unexpected build success'); };
          worker.postMessage({id:1, files, collectShipped:producing});
        });
      } finally { worker.terminate(); }
    },{producing,sourcePath});
    expect(error).toMatch(expected);
    await page.context().unroute('**/deployment-manifest.json',routeManifest);
  }
});
