import {test, expect} from './failure-diagnostics.mjs';
import {test as lifecycleTest} from './worker-lifecycle.mjs';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {savedProject} from './project-helpers.mjs';
import {outputText} from './output-text.mjs';
async function edit(page,text) {
  const editor = page.getByRole('textbox',{name:'Tower source'});
  await page.locator('#editor').click({position:{x:80,y:20}});
  await editor.press('ControlOrMeta+a'); await page.keyboard.insertText(text);
}
async function hoverValue(page) {
  const position=await page.getByRole('textbox',{name:'Tower source'}).evaluate(editor=>{
    const walker=document.createTreeWalker(editor,NodeFilter.SHOW_TEXT);let node;
    while(walker.nextNode())if(walker.currentNode.textContent.includes('value'))node=walker.currentNode;
    const at=node.textContent.lastIndexOf('value'),range=document.createRange();
    range.setStart(node,at);range.setEnd(node,at+5);const box=range.getBoundingClientRect();
    return {x:box.x+box.width/2,y:box.y+box.height/2};
  });
  await page.mouse.move(position.x,position.y);
}
lifecycleTest('browse compiler sources and tests, cancel a build and restore a saved edit',async({page},info) => {
  // The compiler-project parse assertion allows 65 seconds before the remaining
  // cancellation/persistence checks; it must fit inside the whole-test budget.
  lifecycleTest.setTimeout(120000);
  const builds = [];
  page.on('worker', worker => {
    if (worker.url().endsWith('/compiler-build-worker.js')) builds.push(worker.url());
  });
  await page.goto('/'); await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#project-kind').selectOption('tower:compiler');
  await expect(page.locator('#compiler-controls')).toBeVisible();
  await expect(page.locator('#filename')).toHaveText('units/compiler_parser_nodes.tower');
  await expect(page.getByRole('textbox',{name:'Tower source'})).toContainText('import tower resolves the project file tower.tower');
  await expect(page.locator('button[data-path="tower.tower"]')).toBeVisible();
  await expect(page.locator('button[data-path=".tower/tower.tower"]')).toHaveCount(0);
  await expect(page.locator('#file-tree')).toContainText('frontend_modules.tower');
  await expect(page.locator('#status')).toContainText('Complete',{timeout:65000});
  expect(await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  expect(await page.locator('#file-tree').evaluate(el=>el.clientHeight)).toBeGreaterThan(40);
  await test.step('browsing the owner and its companion leaves compilation idle', async () => {
    const folder = page.locator('.file-folder[data-path="compiler"]');
    if (!await folder.evaluate(element => element.open)) await folder.locator(':scope > summary').click();
    for (const [path, text] of [
      ['compiler/generic_body_types.tower', 'struct GenericBodyCopy'],
      ['compiler/generic_body_types_test.tower', 'Generic body copy lost its registry instance'],
    ]) {
      await page.locator('#file-tree button[data-path="' + path + '"]').click();
      await expect.poll(() => outputText(page, 'editor')).toContain(text);
      await expect(page.locator('#execute')).toHaveText('Rebuild compiler');
    }
    await expect(page.locator('#auto-rebuild-compiler')).toBeChecked();
    await page.waitForTimeout(1200); // Allow any mistakenly armed rebuild debounce to fire.
    expect(builds).toEqual([]);
  });
  await page.locator('button[data-path="units/compiler_parser_nodes.tower"]').click();
  await page.screenshot({path:'../build/compiler-workbench/workbench-'+info.project.name+'.png'});
  const buildWorkersSetting = page.getByLabel('Build workers',{exact:true});
  await expect(buildWorkersSetting).toHaveValue('auto');
  await buildWorkersSetting.selectOption('4');
  const available = await page.evaluate(() => navigator.hardwareConcurrency || 1);
  const admitted = Math.min(4, available);
  await page.locator('#rebuild-compiler').click();
  await buildWorkersSetting.selectOption('1');
  await expect(page.locator('#cancel-compiler-build')).toBeEnabled();
  await expect(page.locator('#compiler-build-status')).toContainText('Compiling',{timeout:30000});
  // Cancelling the coordinator must also stop its nested compiler workers.
  const cdp = await page.context().newCDPSession(page);
  const {targetInfo} = await cdp.send('Target.getTargetInfo');
  const buildWorkers = async () => (await cdp.send('Target.getTargets')).targetInfos.filter(target =>
    target.browserContextId === targetInfo.browserContextId && target.type === 'worker' && target.url.endsWith('/compiler-build-worker.js')).length;
  await expect.poll(buildWorkers).toBe(1 + admitted);
  await page.locator('#cancel-compiler-build').click();
  await expect(page.locator('#compiler-build-status')).toHaveText('Compiler build cancelled');
  await expect.poll(buildWorkers).toBe(0);
  await cdp.detach();
  await expect(page.locator('#active-compiler')).toHaveText('Original compiler');
  await page.locator('#auto-rebuild-compiler').uncheck();
  const project = await savedProject(page);
  const file = project.files.find(f=>f.path===project.active);
  await edit(page,'// saved browser edit\n'+file.text);
  await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
  await page.reload();
  await expect(page.getByRole('textbox',{name:'Tower source'})).toContainText('saved browser edit');
  await expect(page.locator('#active-compiler')).toHaveText('Original compiler');
  await expect(buildWorkersSetting).toHaveValue('auto');
  await page.locator('#auto-rebuild-compiler').uncheck();
  await page.locator('#restore').click();
  await expect(page.getByRole('textbox',{name:'Tower source'})).not.toContainText('saved browser edit');
});

test('browser rebuild activates edited compiler behavior and reset recovers the original',async({page},info) => {
  test.skip(info.project.name !== 'desktop','Full successor builds also run through the portable host test; mobile checks UI/cancellation.');
  test.setTimeout(600000);
  const errors=[]; page.on('pageerror',e=>errors.push(e.message));
  await page.goto('/'); await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#project-kind').selectOption('tower:compiler');
  await page.locator('#auto-rebuild-compiler').uncheck();
  await page.getByLabel('Build workers',{exact:true}).selectOption('4');
  await page.locator('details[data-path="compiler"] > summary').click();
  const valuesPath = 'compiler/semantic_values.tower';
  await page.locator(`button[data-path="${valuesPath}"]`).click();
  const editDiagnostic = text => text.replace('null requires a pointer or function type','Workbench says: null requires a pointer or function type');
  const root = new URL('../../../',import.meta.url);
  const recipeDir = process.env.TOWER_TEST_COMPILER_PROJECT || 'playground/dist/compiler';
  const recipeFile = new URL(`${recipeDir.replace(/\/$/, '')}/project.json`, root);
  const recipe = JSON.parse(await readFile(recipeFile, 'utf8'));
  const expected = recipe.files.map(({path,text}) => ({path,text:path === valuesPath ? editDiagnostic(text) : text}));
  const project = await savedProject(page);
  await edit(page,editDiagnostic(project.files.find(f=>f.path===valuesPath).text));
  // Observe only the next rebuild coordinator. Its ownership handshake and
  // transfer list pass through the same native postMessage as the build.
  await page.evaluate(() => {
    const RealWorker = window.Worker;
    window.Worker = class extends RealWorker {
      constructor(url, options) {
        super(url, options);
        if (new URL(url, document.baseURI).href !== new URL('./compiler-build-worker.js', document.baseURI).href) return;
        window.Worker = RealWorker;
        const post = this.postMessage.bind(this);
        this.postMessage = (message, ...args) => {
          post(message, ...args);
          if (Array.isArray(message?.files)) {
            window.postedCompilerFiles = message.files.map(({path,text}) => ({path,text}));
            delete this.postMessage;
          }
        };
      }
    };
  });
  await page.locator('#auto-rebuild-compiler').check();
  const submission = await page.waitForFunction(() => window.postedCompilerFiles, null, {timeout:30000});
  const actual = await submission.jsonValue();
  const digest = files => createHash('sha256').update(JSON.stringify(files)).digest('hex');
  const summary = files => ({paths:files.length, sha256:digest(files)});
  const receipt = {expected:summary(expected), actual:summary(actual)};
  if (receipt.expected.sha256 !== receipt.actual.sha256) {
    const index = expected.findIndex((f,i) => f.path !== actual[i]?.path || f.text !== actual[i]?.text);
    const at = index === -1 ? expected.length : index;
    receipt.firstDifference = {index:at, expectedPath:expected[at]?.path, actualPath:actual[at]?.path,
      field:expected[at]?.path === actual[at]?.path ? 'text' : 'path'};
  }
  await info.attach('compiler-build-submission',{body:JSON.stringify(receipt),contentType:'application/json'});
  expect(receipt.actual, `Posted compiler sources: ${JSON.stringify(receipt)}`).toEqual(receipt.expected);
  await expect(page.locator('#compiler-build-status')).toContainText(/generation 1 active|Build failed:/,{timeout:540000});
  await expect(page.locator('#compiler-build-status')).toContainText('generation 1 active');
  const units = recipe.units.length, reactors = Object.keys(recipe.reactors).length;
  const manifest = await page.request.get('/deployment-manifest.json');
  const indexPath = 'compiler/first-edit/index.json';
  let checked = units;
  if (manifest.ok() && (await manifest.json()).assets[indexPath]) {
    const index = await page.request.get('/'+indexPath);
    expect(index.ok()).toBeTruthy();
    const {rows} = await index.json();
    expect(rows.map(row=>row.name)).toEqual(recipe.units.map(unit=>unit.object));
    checked = rows.filter(row=>Buffer.from(row.reads,'base64').toString().split('\0').includes(valuesPath)).length;
  }
  await expect(page.locator('#compiler-build-status')).toContainText(
    `Units checked ${checked}/${units} · Objects reused ${units-checked} · Links run ${reactors}/${reactors}`);
  await expect(page.locator('#active-compiler')).toHaveText('Compiler generation 1');
  await page.locator('#project-kind').selectOption('example:execution');
  await page.locator('#auto-execute').uncheck();
  await edit(page,'import tower; var value:i32 = 42; print(value);');await hoverValue(page);
  await expect(page.locator('.tw-hover-signature')).toHaveText('var value: i32');
  await edit(page,'import tower;\n// rebuilt C note\nprint(42);');
  await page.locator('#build-targets summary').click();
  await page.locator('#target-c').check();
  await page.locator('#build-targets summary').click();
  await page.locator('#execute').click();
  await expect(page.locator('#c-download')).toHaveAttribute('href',/^blob:/,{timeout:60000});
  await expect.poll(()=>outputText(page,'c-disassembly')).toContain('rebuilt C note');
  await expect(page.locator('#execution-status')).toContainText('backends match');
  await page.locator('#build-targets summary').click();
  await page.locator('#target-c').uncheck();
  await page.locator('#build-targets summary').click();
  await edit(page,'import tower; var value: i32 = null;'); await page.locator('#execute').click();
  await expect(page.locator('#execution-error')).toContainText('Workbench says: null requires a pointer or function type');
  await page.locator('#project-kind').selectOption('tower:compiler');
  await page.locator('#auto-rebuild-compiler').uncheck();
  expect((await savedProject(page)).files.find(f=>f.path==='compiler/semantic_values.tower').text).toContain('Workbench says');
  await page.locator('details[data-path="units"] > summary').click();
  // The driver publishes errors in unit order. Fail the first unit so an
  // unrelated predecessor cannot delay the check that generation 1 survives.
  await page.locator(`button[data-path="${recipe.units[0].entry}"]`).click();
  await edit(page,'import missing_compiler_source;');
  await page.locator('#rebuild-compiler').click();
  await expect(page.locator('#compiler-build-status')).toContainText('Build failed:',{timeout:30000});
  await expect(page.locator('#compiler-build-status')).toContainText(recipe.units[0].entry);
  await expect(page.locator('#active-compiler')).toHaveText('Compiler generation 1');
  await page.locator('#reset-compiler').click();
  await expect(page.locator('#active-compiler')).toHaveText('Original compiler');
  await expect(page.getByRole('textbox',{name:'Tower source'})).toContainText('missing_compiler_source');
  await page.locator('#project-kind').selectOption('example:execution');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-error')).toContainText('null requires a pointer or function type');
  await expect(page.locator('#execution-error')).not.toContainText('Workbench says');
  await edit(page,'import tower; var value:bool = true; print(value);');await hoverValue(page);
  await expect(page.locator('.tw-hover-signature')).toHaveText('var value: bool');
  expect(errors).toEqual([]);
});

test('editable compiler reuses a converged object set and rejects a new shadowing import',async({page},info) => {
  test.skip(info.project.name !== 'desktop','Full compiler generation runs on desktop.');
  test.setTimeout(1200000);
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  const receipt = await page.evaluate(async () => {
    const recipe = await fetch('./compiler/project.json').then(r => r.json());
    const build = async (request,retained) => {
      const worker = new Worker('./compiler-build-worker.js',{type:'module'});
      try {
        const reply = new Promise((resolve,reject) => {
          worker.onerror = event => reject(new Error(event.message));
          worker.onmessageerror = () => reject(new Error('Cannot read compiler Build reply'));
          worker.onmessage = ({data}) => { if (data.id === 1 && !data.phase) resolve(data); };
        });
        const buffers = [...(retained?.objects ?? []), ...(retained?.receipts ?? [])
          .flatMap(receipt => [receipt?.reads,receipt?.raw].filter(Boolean))].map(bytes => bytes.buffer);
        worker.postMessage({id:1,files:recipe.files,...request,retained},buffers);
        if (buffers.some(b => b.byteLength)) throw new Error('Build did not take object ownership');
        return await reply;
      } finally { worker.terminate(); }
    };
    // Older direct callers omit the selection to request the shipped compiler.
    const cold = await build({});
    if (cold.error) throw new Error(cold.error);
    const successor = (result,revision) => ({compiler:{...result.modules,revision},
      previousLinks:{revision,generator:result.hashes.llvm,reactors:result.links,verification:result.verification}});
    let result = await build({...successor(cold,1),buildWorkers:'4'});
    if (result.error) throw new Error(result.error);
    const misses = result.stats.timings.length;
    const warm = [];
    for (const [revision,buildWorkers] of [[2,'4'],[3,'1']]) {
      if (!result.retained) throw new Error('Missing converged compiler objects');
      result = await build({...successor(result,revision),buildWorkers},result.retained);
      if (result.error) throw new Error(result.error);
      warm.push({links:result.linkStats.calls,verifiedEarlier:result.linkStats.verificationReused,
        workers:result.stats.workers,hits:result.stats.objectHits,compiles:result.stats.timings.length,hashes:result.hashes});
    }
    const files = recipe.files.map(file => {
      if (file.path !== 'compiler/interpreter.tower') return file;
      const text = file.text.replace('Shared scalar semantics','Shared scalar behavior!');
      if (text === file.text || text.length !== file.text.length) throw new Error('Interpreter comment fixture changed');
      return {...file,text};
    });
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
    return {units:recipe.units.length,hashes:cold.hashes,misses,warm,supportsReads,supportsLookup,comment,batch,
      valid:{entries:valid.stats.timings.map(unit => unit.entry),links:valid.linkStats.calls,hashes:valid.hashes,
        verifiedEarlier:valid.linkStats.verificationReused},resourceEntries:resource.stats.timings.length,
      resource:{hashes:resource.hashes,links:resource.linkStats.calls,verifiedEarlier:resource.linkStats.verificationReused},
      repair:{hits:repaired.stats.objectHits,compiles:repaired.stats.timings.length,links:repaired.linkStats.calls,hashes:repaired.hashes},
      error:failed.error,published:!!(failed.retained || failed.modules)};
  });
  expect(receipt.misses).toBe(receipt.units);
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
    const readers = ['units/compiler_interpreter.tower','units/compiler_evaluation.tower'];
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
});
