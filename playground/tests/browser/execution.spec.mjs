import { outputText } from './output-text.mjs';
import {selectDocument, savedSource, setSource} from './project-helpers.mjs';
import { test, expect } from './tower_checks.mjs';
const grammar = 'import foundation;'; // These fixtures exercise basic operations.
test.beforeEach(async ({ page }) => {
  await page.goto('/'); await expect(page.locator('#status')).toContainText('Complete');
});


test('initializer inference shows explicit checked types and clear dependency errors', async ({observations, page},info) => {
  const observe = observations("execution_inference", page);
  await selectDocument(page, 'inference.tower');
  await observe.locator("#execution-status", {timeout:30000});
  for (const id of ['execution-output', 'fast-output', 'llvm-output']) {
    await observe("runner output", page.locator('#' + id));
  }
  await observe("textbox", page.getByRole('textbox',{name:'Tower source'}));
  // Shared-node lowering may name intermediate values. The UI contract is
  // explicit inferred types; matching execution above checks their values.
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await page.screenshot({path:`../build/inference-${info.project.name}.png`});
  await setSource(page,'import tower; var a = b;\nvar b = a;');
  await observe.locator("#execution-status");
  await observe.locator(".tw-inline-error-message");
  await page.screenshot({path:`../build/inference-cycle-${info.project.name}.png`});
  await setSource(page,'import tower; var answer = 42; print(answer);');
  await observe.locator("#execution-status");
  await observe.locator(".tw-inline-error");
  await observe.locator("#execution-output");
});

test('replacement errors explain the required syntax inline and recover after correction', async ({observations, page }, info) => {
  const observe = observations("execution_replacement_error", page);
  const source = "import foundation; parse Statement |= 'fart' $name:Identifier ';'\n    => replace { $name - $name; };\n\nvar value: i32 = 5;\nfart value;\nprint(value);";
  await setSource(page, source);
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-error-range");
  await observe.locator(".tw-inline-error-heading", {reference:`Error${await page.locator('#filename').innerText()}:2:24`});
  await page.locator('#editor-error').click();
  await observe("el.scrollWidth", await page.locator('.tw-inline-error-card').evaluate(el => el.scrollWidth <= el.clientWidth));
  await page.screenshot({ path: `../build/playground-replacement-error-${info.project.name}.png` });
  await setSource(page, source.replace('$name - $name;', '$name = $name - $name;'));
  await observe.locator(".tw-inline-error");
  await observe.locator("#execution-output");
  await observe.locator("#execution-status", {timeout: 30000});
});

test('extra semicolons have concise context and increment demonstrates both returned values', async ({observations, page},info) => {
  const observe = observations("execution_increment", page);
  await setSource(page,'import foundation; // Aliases share the same typed storage.\nvar alias: i32*;;');
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-inline-error-heading", {reference:`Error${await page.locator('#filename').innerText()}:2:17`});
  await observe.locator(".tw-error-range");
  await observe("el.scrollWidth", await page.locator('.tw-inline-error-card').evaluate(el=>el.scrollWidth<=el.clientWidth));
  await page.locator('#editor').screenshot({path:`../build/extra-semicolon-${info.project.name}.png`});
  await setSource(page,'import foundation; var answer: i32 = 42\nprint(answer);');
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-error-point");
  await selectDocument(page, 'increment.tower');
  await observe.locator("#filename");
  await observe.locator("#execution-status", {timeout:30000});
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await observe.locator(".tw-inline-error");
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("llvm-after", ()=>outputText(page,'llvm-after'));
  await observe.locator("#tree");
  await page.screenshot({path:`../build/increment-${info.project.name}.png`});
  const source=await savedSource(page); // CodeMirror renders only its viewport.
    await observe("source", source);
    await observe("source", source);
    await observe("source", source);
  await setSource(page,source+'\nvalue++;\nprint(value++);');
  await observe.locator("#execution-output");
  await observe.locator("#execution-status");
  await setSource(page,'import foundation; fn forever(): i32 { loop {} } print(forever());');
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe.locator("#execution-status");
  await page.locator('#cancel-execution').click();
  await observe.locator("#execution-status");
  await setSource(page,'import tower; print(42);');
  await observe.locator("#execution-status");
});

test('infinite execution stays responsive, cancels, and rejects results after edits', async ({observations, page }) => {
  const observe = observations("execution_cancellation", page);
  await page.locator('#auto-execute').uncheck();
  await setSource(page, grammar + '\nloop { print(7); }');
  await page.locator('#execute').click();
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  await page.getByRole('tab', { name: 'Active grammar' }).click();
  await observe.locator("#grammar-pane");
  await page.locator('#cancel-execution').click();
  await observe.locator("#execution-status");
  await observe.locator("#execute");
  await page.locator('#execute').click();
  await observe.locator("#execution-output");
  await setSource(page, grammar + '\nprint(42);');
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  await observe.locator("#status");
  await page.locator('#execute').click();
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
});

test('compile and runtime errors appear inline and clear after editing', async ({observations, page }, info) => {
  const observe = observations("execution_inline_errors", page);
  await page.locator('#auto-execute').uncheck();
  await setSource(page, grammar + '\nvar a: i32; var b: u32; a = b;');
  await page.locator('#execute').click();
  await observe.locator("#execution-status");
  await observe.locator(".tw-inline-error-message");
  await page.locator('#editor-error').click();
  await page.locator('#editor').screenshot({ path: `../build/playground-execution-error-${info.project.name}.png` });
  await setSource(page, grammar + '\nvar a: i32; a = 1 / 0;');
  await observe.locator("#execution-error");
  await page.locator('#execute').click();
  await observe.locator(".tw-inline-error-message");
  await setSource(page, grammar + '\nprint(1);');
  await observe.locator(".tw-inline-error");
  await page.locator('#execute').click();
  await observe.locator("#execution-output");
});

test('cancellation also stops compilation and loading', async ({observations, page }) => {
  const observe = observations("execution_compile_cancellation", page);
  await page.locator('#auto-execute').uncheck();
  // Warm workers may already exist. Hold their request transport rather than
  // assuming a new script download occurs for every execution.
  await page.evaluate(() => {
    const post = Worker.prototype.postMessage, pending = [];
    Worker.prototype.postMessage = function(data,...args) {
      if (data.backend) pending.push(() => post.call(this,data,...args));
      else return post.call(this,data,...args);
    };
    window.releaseExecutionRequests = () => {
      Worker.prototype.postMessage = post;
      for (const send of pending) send();
    };
  });
  await page.locator('#execute').click();
  await observe.locator("#execution-status");
  await page.locator('#cancel-execution').click();
  await observe.locator("#execution-status");
  await observe.locator("#execute");
  await page.evaluate(() => window.releaseExecutionRequests());
  await setSource(page, grammar + '\nprint(2);');
  await page.locator('#execute').click();
  await observe.locator("#execution-output");
});

test('auto execution follows edits, waits for valid syntax, and recovers from infinite programs', async ({observations, page }) => {
  const observe = observations("execution_automatic", page);
  await observe.locator("#auto-execute");
  await observe.locator("#execution-status");
  await observe.locator(".tw-inline-error");
  await setSource(page, grammar + '\nprint(41);');
  await observe.locator("#execution-output");
  // An unfinished edit must not execute an old program or report a semantic error.
  await setSource(page, grammar + '\nprint(');
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  await page.getByRole('textbox', { name: 'Tower source' }).press('ControlOrMeta+End');
  await page.keyboard.type('42);', { delay: 70 });
  await observe.locator("#execution-output");
  await observe("savedSource", ()=>savedSource(page));
  await setSource(page, grammar + '\nloop { print(7); }');
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  await page.locator('#cancel-execution').click();
  await observe.locator("#execution-status");
  // Re-inspection must not undo an explicit cancellation of this revision.
  await page.locator('#tokens').check();
  await page.locator('.document-root').click();
  await observe.locator("#status");
  await observe.locator("#execution-status");
  await setSource(page, grammar + '\nprint(43);');
  await observe.locator("#execution-output");
  await setSource(page, grammar + '\nloop {}');
  await observe.locator("#execution-status");
  await setSource(page, grammar + '\nprint(44);');
  await observe.locator("#execution-output");
});

test('auto execution can be disabled, persisted and enabled again', async ({observations, page }) => {
  const observe = observations("execution_auto_preference", page);
  await page.locator('#auto-execute').uncheck();
  await setSource(page, grammar + '\nprint(12);');
  await observe.locator("#status");
  await observe.locator("#execution-output");
  await page.locator('#execute').click();
  await observe.locator("#execution-output");
  await page.reload();
  await observe.locator("#auto-execute");
  await observe.locator("#status");
  await observe.locator("#execution-output");
  await page.locator('#auto-execute').check();
  await observe.locator("#execution-output");
  await setSource(page, grammar + '\nvar a: i32; a = 1 / 0;');
  await observe.locator(".tw-inline-error-message");
  await setSource(page, grammar + '\nprint(13);');
  await observe.locator("#execution-output");
  await observe.locator(".tw-inline-error");
});

test('workspace fits the viewport with output, instructions and errors', async ({observations, page }, info) => {
  const observe = observations("execution_viewport", page);
  const errors = []; page.on('pageerror', error => errors.push(error.message));
  await observe.locator("#auto-execute");
  await selectDocument(page, 'execution.tower');
  await observe.locator("#filename");
  await observe.locator("#execution-status");
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe.locator("#execution-error");
  await observe.locator("#execution-output");
  const sizes = info.project.name === 'mobile' ? [[393,851],[360,640],[320,568]] : [[1440,900],[1280,720],[1024,600]];
  for (const [width, height] of sizes) {
    await page.setViewportSize({ width, height });
    const bounds = await page.evaluate(() => ({
      width: innerWidth, height: innerHeight, scrollWidth: document.documentElement.scrollWidth,
      scrollHeight: document.documentElement.scrollHeight,
      panels: ['.app-header','.source-panel','.inspector-panel','.execution-panel','.statusbar','#execute'].map(selector => {
        const r = document.querySelector(selector).getBoundingClientRect();
        return { selector, x:r.x, y:r.y, right:r.right, bottom:r.bottom, height:r.height };
      }),
    }));
    await observe("bounds.scrollWidth", bounds.scrollWidth, {reference:width});
    await observe("bounds.scrollHeight", bounds.scrollHeight, {reference:height});
    for (const panel of bounds.panels) {
      await observe("panel.x", panel.x, {message:panel.selector});
      await observe("panel.y", panel.y, {message:panel.selector});
      await observe("panel.right", panel.right, {message:panel.selector, reference:width + 1});
      await observe("panel.bottom", panel.bottom, {message:panel.selector, reference:height + 1});
      await observe("panel.height", panel.height, {message:panel.selector});
    }
    const editor = page.getByRole('textbox', { name: 'Tower source' });
    await page.locator('#editor').click({ position: { x: 80, y: 20 } });
    await editor.press('ControlOrMeta+End');
    await page.screenshot({ path: `../build/playground-compact-${width}x${height}.png` });
  }
  await setSource(page, grammar + '\nvar a: i32; a = true;');
  await observe.locator(".tw-inline-error-message");
  // Equal-width result columns scroll horizontally on narrow screens.
  await page.locator('#execution-error').scrollIntoViewIfNeeded();
  await observe.locator("#execution-error");
  await observe("document.documentElement.scrollHeight", await page.evaluate(() => document.documentElement.scrollHeight <= innerHeight));
  await observe("errors", errors);
});

test('functions compile and execute off the UI thread with matching backends', async ({observations, page, request }, info) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  const observe = observations("execution_functions", page);
  const errors = []; page.on('pageerror', error => errors.push(error.message));
  // Any accidental compilation/instantiation on the UI thread fails this test.
  await page.evaluate(() => {
    WebAssembly.compile = WebAssembly.instantiate = () => { throw new Error('WASM ran on the UI thread'); };
    window.__ticks = 0; setInterval(() => ++window.__ticks, 10);
  });
  await page.locator('#auto-execute').uncheck();
  await selectDocument(page, 'functions.tower');
  await observe.locator("#status");
  await page.getByRole('button', {name:'Execute', exact:true}).click();
  await observe.locator("#llvm-download");
  await observe.locator("#llvm-download");
  await observe.locator("#execution-status", {timeout: 30000});
  for (const id of ['execution-output', 'fast-output', 'llvm-output']) {
    await observe("runner output", page.locator('#' + id));
  }
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("llvm-before", ()=>outputText(page,'llvm-before'));
  await observe("llvm-after", ()=>outputText(page,'llvm-after'));
  await observe("llvm-after", ()=>outputText(page,'llvm-after'));
  await observe.locator("#steps");
  await observe.locator("#timings");
  await observe("__ticks", await page.evaluate(() => window.__ticks));
  for (const id of ['core-instructions','fast-disassembly','llvm-before','llvm-after','wasm-disassembly']) {
    await page.locator('#'+id).scrollIntoViewIfNeeded();
    await observe("#id .tw-keyword", page.locator('#'+id+' .tw-keyword').first());
    await observe("id.length", (await outputText(page,id)).length);
  }
  await observe("errors", errors);
  await page.locator('#editor').click({ position: { x: 80, y: 20 } });
  await page.getByRole('textbox', { name: 'Tower source' }).press('ControlOrMeta+End');
  await page.screenshot({ path: `../build/playground-functions-${info.project.name}.png` });
  await observe("document.documentElement.scrollHeight", await page.evaluate(() => document.documentElement.scrollHeight <= innerHeight && document.documentElement.scrollWidth <= innerWidth));
});

test('projects and edits reuse idle execution workers with replaced environments', async ({observations, page, request }) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  const observe = observations("execution_workers", page);
  await selectDocument(page, 'functions.tower');
  await observe.locator("#execution-status");
  const workers = page.workers().filter(worker => worker.url().includes('execution-worker'));
  await observe("workers", workers);
  for (const worker of workers) await worker.evaluate(() => {
    self.__frontendMessages = [];
    const post = self.postMessage.bind(self);
    self.postMessage = (data,...args) => {
      if (data.foundation !== undefined) self.__frontendMessages.push({backend:data.backend,shared:data.timings.frontendShared === true});
      return post(data,...args);
    };
  });
  const requests = []; page.on('request', request => requests.push(request.url()));
  await selectDocument(page, 'memory.tower');
  await observe.locator("#execution-output");
  await observe.locator("#execution-status");
  const nextWorkers = page.workers().filter(worker => worker.url().includes('execution-worker'));
  await observe("nextWorkers", nextWorkers, {reference:workers});
  const frontends = (await Promise.all(workers.map(worker => worker.evaluate(() => self.__frontendMessages)))).flat();
  await observe("frontends", [...new Set(frontends.filter(item=>!item.shared).map(item=>item.backend))]);
  await observe("shared frontend backends", [...new Set(frontends.filter(item=>item.shared).map(item=>item.backend))].sort());
  // Focus now prewarms the independent completion compiler. Finish a language
  // query before measuring execution-worker reuse, so its first load is excluded.
  await setSource(page,'import tower; pri');await page.keyboard.press('Control+Space');
  await observe("option", page.getByRole('option').filter({hasText:'print'}));
  await page.keyboard.press('Escape');
  requests.length = 0;
  for (const value of [42, 43]) {
    await setSource(page, `import tower; var value: i32 = ${value}; print(value);`);
    await observe.locator("#llvm-output");
    await observe.locator("#execution-status");
  }
  await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+End');
  // Keep each prefix incomplete so the workers are idle until the last edit.
  // Editing after an execution permit can legitimately retire a running worker.
  await page.keyboard.insertText('\nprint(');
  await page.keyboard.type('value + 1');
  await observe.locator("#execution-status");
  await page.keyboard.insertText(');');
  await observe.locator("#execution-status");
  for (const id of ['execution-output','fast-output','llvm-output'])
    await observe("runner output", page.locator('#'+id));
  await observe("workers", page.workers().filter(worker => worker.url().includes('execution-worker')), {reference:nextWorkers});
  await observe("requests", requests.filter(url => /tower(?:-llvm)?\.wasm/.test(url)));
});

test('superseded compilation cannot execute while waiting for its UI permit',async({observations, page})=>{
  const observe = observations("execution_permit", page);
  await selectDocument(page,'functions.tower');
  await observe.locator("#execution-status");
  const workers=page.workers().filter(worker=>worker.url().includes('execution-worker'));
  for(const worker of workers) await worker.evaluate(()=>{
    const send=self.postMessage.bind(self);
    self.__readyIds=[]; self.__executedIds=[];
    self.postMessage=(data,...args)=>{
      if(data.phase?.startsWith('Executing'))self.__executedIds.push(data.id);
      if(data.ready){
        self.__readyIds.push(data.id);
        if(self.__readyIds.length===1){self.__sendHeldReady=()=>send(data,...args);return;}
      }
      send(data,...args);
    };
  });
  const editor=page.getByRole('textbox',{name:'Tower source'});
  await editor.press('ControlOrMeta+End');await page.keyboard.insertText('\n// pending');
  for(const worker of workers) await observe("__readyIds.length", ()=>worker.evaluate(()=>self.__readyIds.length));
  const obsolete=await Promise.all(workers.map(worker=>worker.evaluate(()=>self.__readyIds[0])));
  await page.keyboard.insertText(' newest');
  await Promise.all(workers.map(worker=>worker.evaluate(()=>self.__sendHeldReady())));
  await observe.locator("#execution-status");
  await observe("workers", page.workers().filter(worker=>worker.url().includes('execution-worker')), {reference:workers});
  for(let i=0;i<workers.length;i++)await observe("__executedIds", await workers[i].evaluate(()=>self.__executedIds), {reference:obsolete[i]});
  for(const id of ['execution-output','fast-output','llvm-output'])await observe("runner output", page.locator('#'+id));
});

test('LLVM infinite execution cancels on edits and traps remain inline', async ({observations, page, request }) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  const observe = observations("execution_llvm_cancel", page);
  await setSource(page, grammar + '\nloop { print(7); }');
  await observe.locator("#execution-output", {timeout: 30000});
  await page.getByRole('tab', { name: 'Active grammar' }).click();
  await observe.locator("#grammar-pane");
  await page.locator('#cancel-execution').click();
  await observe.locator("#execution-status");
  await setSource(page, grammar + '\nvar a: i32; a = 1 / 0;');
  await observe.locator(".tw-inline-error-message", {timeout: 30000});
  await setSource(page, grammar + '\nloop {}');
  await observe.locator("#llvm-phase", {timeout: 30000});
  await setSource(page, grammar + '\nprint(42);');
  await observe.locator("#execution-output", {timeout: 30000});
  await observe.locator("#execution-status");
  // An error's caret/widget must never become source when replacing the document.
  await observe("savedSource", ()=>savedSource(page));
});

test('LLVM loading can be cancelled without obsolete results replacing a new run', async ({observations, page, request }) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  const observe = observations("execution_llvm_load", page);
  await page.locator('#auto-execute').uncheck();
  await page.locator('#build-targets summary').click();
  await page.locator('#target-wasm').uncheck();
  await page.locator('#build-targets summary').click();
  await setSource(page, grammar + '\nprint(12);');
  let release; const gate = new Promise(resolve => { release = resolve; });
  await page.route('**/tower-llvm.wasm.gz', async route => { await gate; await route.continue().catch(() => {}); });
  await page.locator('#build-targets summary').click();
  await page.locator('#target-wasm').check();
  await page.locator('#execute').click();
  await observe.locator("#llvm-phase");
  await observe.locator("#execution-output");
  await observe.locator("#interpreter-phase");
  await observe.locator("#cancel-execution");
  await page.locator('#cancel-execution').click();
  await observe.locator("#execution-status");
  release(); await page.unroute('**/tower-llvm.wasm.gz');
  await setSource(page, grammar + '\nprint(34);');
  await page.locator('#execute').click();
  await observe.locator("#execution-output");
  await observe.locator("#execution-status");
  await observe.locator("#llvm-output");
  await observe.locator("#llvm-download");
});

test('LLVM warms on a syntax-only document and the first program reuses that worker',async({observations, page,request})=>{
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  const observe = observations("execution_llvm_warm", page);
  const foundation=await (await request.get('/foundation.tower')).text();
  await page.addInitScript(source=>{
    localStorage.removeItem('tower-project-migrated-v1');localStorage.setItem('tower-playground-document-v1',JSON.stringify({source,filename:'foundation.tower',module:'foundation'}));
    localStorage.setItem('tower-auto-execute-v1','true');
    localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:false,x86:false,arm:false}));
  },foundation);
  await page.reload();
  await observe.locator("#execution-status");
  await observe.locator("#target-wasm");
  await observe.locator("#wasm-column");
  await observe("getEntriesByName.length", ()=>page.evaluate(()=>performance.getEntriesByName('tower-llvm-warm').length));
  await observe.locator("#execution-status");
  await observe.locator("#llvm-output");
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  const warmed=page.workers().find(worker=>worker.url().includes('execution-worker'));
  const requests=[];page.on('request',request=>requests.push(request.url()));
  await page.locator('#file-tree button[data-path="foundation.tower"]').click();
  await setSource(page, 'import tower; print(42);');
  await observe.locator("#execution-status");
  await observe("workers", page.workers(), {reference:warmed});
  // The Wasm worker is reused; the independent fast runner loads its LLVM
  // instance for the first time when there is an executable program.
  await observe("requests", requests.filter(url=>url.includes('tower-llvm.wasm')));
  await observe.locator("#timings [data-label=\"LLVM load\"]");
});
