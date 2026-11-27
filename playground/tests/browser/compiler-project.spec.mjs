import {readSource} from './read_source.mjs';
import {test} from './tower_checks.mjs';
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
test('compiler sources, migration comments, cancellation and persistence are available',async({observations, page},info) => {
  // The compiler-project parse assertion allows 65 seconds before the remaining
  // cancellation/persistence checks; it must fit inside the whole-test budget.
  test.setTimeout(120000);
  const observe = observations("compiler_project_project", page);
  await page.goto('/'); await observe.locator("#status");
  await page.locator('#project-kind').selectOption('tower:compiler');
  await observe.locator("#compiler-controls");
  await observe.locator("#filename");
  await observe("textbox", page.getByRole('textbox',{name:'Tower source'}));
  await observe.locator("button[data-path=\"tower.tower\"]");
  await observe.locator("button[data-path=\".tower/tower.tower\"]");
  await observe.locator("#file-tree");
  await observe.locator("#status", {timeout:65000});
  await observe("document.documentElement.scrollWidth", await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth));
  await observe("el.clientHeight", await page.locator('#file-tree').evaluate(el=>el.clientHeight));
  await page.locator('button[data-path="units/compiler_parser_nodes.tower"]').click();
  await page.screenshot({path:'../build/compiler-workbench/workbench-'+info.project.name+'.png'});
  const buildWorkersSetting = page.getByLabel('Build workers',{exact:true});
  await observe("buildWorkersSetting", buildWorkersSetting);
  await buildWorkersSetting.selectOption('4');
  const available = await page.evaluate(() => navigator.hardwareConcurrency || 1);
  const admitted = Math.min(4, available);
  await page.locator('#rebuild-compiler').click();
  await buildWorkersSetting.selectOption('1');
  await observe.locator("#cancel-compiler-build");
  await observe.locator("#compiler-build-status", {timeout:30000});
  // Cancelling the coordinator must also stop its nested compiler workers.
  const cdp = await page.context().newCDPSession(page);
  const {targetInfo} = await cdp.send('Target.getTargetInfo');
  const buildWorkers = async () => (await cdp.send('Target.getTargets')).targetInfos.filter(target =>
    target.browserContextId === targetInfo.browserContextId && target.type === 'worker' && target.url.endsWith('/compiler-build-worker.js')).length;
  await observe("buildWorkers", buildWorkers, {reference:1 + admitted});
  await page.locator('#cancel-compiler-build').click();
  await observe.locator("#compiler-build-status");
  await observe("buildWorkers", buildWorkers);
  await cdp.detach();
  await observe.locator("#active-compiler");
  await page.locator('#auto-rebuild-compiler').uncheck();
  const project = await savedProject(page);
  const file = project.files.find(f=>f.path===project.active);
  await edit(page,'// saved browser edit\n'+file.text);
  await observe.locator("#project-storage");
  await page.reload();
  await observe("textbox", page.getByRole('textbox',{name:'Tower source'}));
  await observe.locator("#active-compiler");
  await observe("buildWorkersSetting", buildWorkersSetting);
  await page.locator('#auto-rebuild-compiler').uncheck();
  await page.locator('#restore').click();
  await observe("textbox", page.getByRole('textbox',{name:'Tower source'}));
});

test('browser rebuild activates edited compiler behavior and reset recovers the original',async({observations, page},info) => {
  test.skip(info.project.name !== 'desktop','Full successor builds also run through the portable host test; mobile checks UI/cancellation.');
  test.setTimeout(600000);
  const observe = observations("compiler_project_activate", page);
  const errors=[]; page.on('pageerror',e=>errors.push(e.message));
  await page.goto('/'); await observe.locator("#status");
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
  await observe("receipt.actual", receipt.actual, {message:`Posted compiler sources: ${JSON.stringify(receipt)}`, reference:receipt.expected});
  await observe.locator("#compiler-build-status", {timeout:540000});
  await observe.locator("#compiler-build-status");
  await observe.locator("#active-compiler");
  await page.locator('#project-kind').selectOption('example:execution');
  await page.locator('#auto-execute').uncheck();
  await edit(page,readSource('inputs/compiler_project/hover_integer.tower'));await hoverValue(page);
  await observe.locator(".tw-hover-signature");
  await edit(page,readSource('inputs/compiler_project/rebuilt_comment.tower'));
  await page.locator('#build-targets summary').click();
  await page.locator('#target-c').check();
  await page.locator('#build-targets summary').click();
  await page.locator('#execute').click();
  await observe.locator("#c-download", {timeout:60000});
  await observe("c-disassembly", ()=>outputText(page,'c-disassembly'));
  await observe.locator("#execution-status");
  await page.locator('#build-targets summary').click();
  await page.locator('#target-c').uncheck();
  await page.locator('#build-targets summary').click();
  await edit(page,readSource('inputs/compiler_project/invalid_null.tower')); await page.locator('#execute').click();
  await observe.locator("#execution-error");
  await page.locator('#project-kind').selectOption('tower:compiler');
  await page.locator('#auto-rebuild-compiler').uncheck();
  await observe("savedProject.files.text", (await savedProject(page)).files.find(f=>f.path==='compiler/semantic_values.tower').text);
  await page.locator('details[data-path="units"] > summary').click();
  await page.locator('button[data-path="units/compiler_interpreter.tower"]').click();
  await edit(page,readSource('inputs/compiler_project/missing_compiler_source.tower'));
  await page.locator('#rebuild-compiler').click();
  await observe.locator("#compiler-build-status", {timeout:30000});
  await observe.locator("#active-compiler");
  await page.locator('#reset-compiler').click();
  await observe.locator("#active-compiler");
  await observe("textbox", page.getByRole('textbox',{name:'Tower source'}));
  await page.locator('#project-kind').selectOption('example:execution');
  await page.locator('#execute').click();
  await observe.locator("#execution-error");
  await observe.locator("#execution-error");
  await edit(page,readSource('inputs/compiler_project/hover_boolean.tower'));await hoverValue(page);
  await observe.locator(".tw-hover-signature");
  await observe("errors", errors);
});

test('editable compiler reuses a converged object set and rejects a new shadowing import',async({observations, page},info) => {
  test.skip(info.project.name !== 'desktop','Full compiler generation runs on desktop.');
  test.setTimeout(1200000);
  const observe = observations("compiler_project_object_reuse", page);
  await page.goto('/');
  await observe.locator("#status");
  await page.exposeFunction('observeCompilerObjects', observe);
  const receipt = await page.evaluate(async shadowSource => {
    const recipe = await fetch('./compiler/project.json').then(r => r.json());
    const build = async (request,retained,buffers = []) => {
      const worker = new Worker('./compiler-build-worker.js',{type:'module'});
      try {
        const reply = new Promise((resolve,reject) => {
          worker.onerror = event => reject(new Error(event.message));
          worker.onmessageerror = () => reject(new Error('Cannot read compiler Build reply'));
          worker.onmessage = ({data}) => { if (data.id === 1 && !data.phase) resolve(data); };
        });
        worker.postMessage({id:1,files:recipe.files,...request,retained},buffers);
        const bytesAfterPost = buffers.reduce((sum, buffer) => sum + buffer.byteLength, 0);
        const [result] = await Promise.all([reply,
          window.observeCompilerObjects('bytes after postMessage', bytesAfterPost)]);
        return result;
      } finally { worker.terminate(); }
    };
    const reuse = async (request,retained) => {
      const buffers = Array.from(retained?.objects ?? [], object => object?.buffer);
      await window.observeCompilerObjects('converged objects', buffers.length, {
        present:!!retained, units:recipe.units.length,
        smallest:buffers.reduce((size, buffer) => Math.min(size, buffer?.byteLength ?? 0), Number.MAX_SAFE_INTEGER),
      });
      return build(request,retained,buffers);
    };
    // Older direct callers omit the selection to request the shipped compiler.
    const cold = await build({});
    if (cold.error) throw new Error(cold.error);
    const stockLLVM = cold.packagedGeneratorHash;
    const successor = (result,revision) => ({compiler:{...result.modules,revision},stockLLVM});
    let result = await build(successor(cold,1));
    if (result.error) throw new Error(result.error);
    const misses = result.stats.timings.length;
    const warm = [];
    for (const [revision,buildWorkers] of [[2,'4'],[3,'1']]) {
      result = await reuse({...successor(result,revision),buildWorkers},result.retained);
      if (result.error) throw new Error(result.error);
      warm.push({workers:result.stats.workers,hits:result.stats.objectHits,compiles:result.stats.timings.length,hashes:result.hashes});
    }
    const shadow = {path:'units/tower.tower',text:shadowSource};
    const failed = await reuse({...successor(result,4),files:[...recipe.files,shadow]},result.retained);
    return {units:recipe.units.length,stockLLVM,hashes:cold.hashes,misses,warm,
      error:failed.error,published:!!(failed.retained || failed.modules)};
  }, readSource('inputs/compiler_project/shadow/units/tower.tower'));
  await observe("receipt.stockLLVM", receipt.stockLLVM, {reference:receipt.hashes.llvm});
  await observe("receipt.misses", receipt.misses, {reference:receipt.units});
  for (const generation of receipt.warm) {
    await observe("workers", generation.workers);
    await observe("cache hits", generation.hits, {reference:receipt.units});
    await observe("compiled units", generation.compiles);
    await observe("hashes", generation.hashes, {reference:receipt.hashes});
    await observe("receipt fields", Object.keys(generation).sort());
  }
  await observe("receipt.error", receipt.error);
  await observe("receipt.published", receipt.published);
});
