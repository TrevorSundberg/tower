import { outputText } from './output-text.mjs';
import {expectWorkspaceViewport, selectDocument, savedSource, revealDiagnostics, openManualEditor} from './project-helpers.mjs';
import { test, expect } from './failure-diagnostics.mjs';
import { readFile } from 'node:fs/promises';
const grammar = 'import foundation;'; // These fixtures exercise basic operations.
async function setSource(page, text) {
  const editor = page.getByRole('textbox', { name: 'Tower source' });
  // Click the visible editor viewport: the contenteditable spans the entire
  // document and its geometric center may be clipped on a short phone screen.
  await page.locator('#editor').click({ position: { x: 80, y: 20 } });
  await editor.press('ControlOrMeta+a'); await page.keyboard.insertText(text);
  await revealDiagnostics(page);
}
test.beforeEach(async ({ page, request }, info) => {
  if (info.annotations.some(note => note.type === 'ownsNavigation')) return;
  if (info.annotations.some(note => note.type === 'manualEditor')) return openManualEditor(page);
  const syntaxOnly = info.annotations.find(note => note.type === 'syntaxOnly');
  if (syntaxOnly) {
    test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
    const source = await (await request.get('/foundation.tower')).text();
    // Start on the saved document. A preceding executable project starts
    // three unrelated compilers and can populate the very cache under test.
    await page.addInitScript(({source, disabled}) => {
      localStorage.setItem('tower-playground-document-v1', JSON.stringify({source, filename:'foundation.tower', module:'foundation'}));
      if (disabled) localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:false, x86:false, arm:false}));
      else localStorage.setItem('tower-auto-execute-v1', 'true');
    }, {source, disabled:syntaxOnly.description === 'disabled'});
  }
  const project = info.annotations.find(note => note.type === 'initialProject')?.description;
  const preference = project && await page.addInitScript(id => localStorage.setItem('tower-project-selected-v1', id), project);
  await page.goto('/playground/');
  await preference?.dispose();
  // The permit fixture opens an executable project on a cold parser.
  // Wait for its first matching execution before inspecting the status.
  if (project) await expect(page.locator('#execution-status')).toContainText('backends match', {timeout:30000});
  await expect(page.locator('#status')).toContainText('Complete');
});

test('initializer inference shows explicit checked types and clear dependency errors', {tag:'@desktop-only'}, async ({page},info) => {
  await selectDocument(page, 'inference.tower');
  await expect(page.locator('#execution-status')).toHaveText('Finished \u00b7 backends match',{timeout:30000});
  for (const id of ['execution-output', 'fast-output', 'llvm-output']) {
    await expect(page.locator('#' + id)).toHaveJSProperty('textContent', '42\ntrue\n43\n42\n');
  }
  await expect(page.getByRole('textbox',{name:'Tower source'})).toContainText('var answer = add_one(41);');
  // Shared-node lowering may name intermediate values. The UI contract is
  // explicit inferred types; matching execution above checks their values.
  await expect.poll(()=>outputText(page,'core-instructions')).toContain('var i32: type = integer_type(32, 1);');
  await expect.poll(()=>outputText(page,'core-instructions')).toContain('var answer: i32 =');
  await expect.poll(()=>outputText(page,'core-instructions')).toContain('var pointer: i32* =');
  await page.screenshot({path:`../build/inference-${info.project.name}.png`});
  await setSource(page,'import tower; var a = b;\nvar b = a;');
  await expect(page.locator('#execution-status')).toHaveText('Failed · backends match');
  await expect(page.locator('.tw-inline-error-message')).toHaveText("Cannot infer the type of 'a': initializer dependency cycle a -> b -> a; add an explicit type annotation");
  await page.screenshot({path:`../build/inference-cycle-${info.project.name}.png`});
  await setSource(page,'import tower; var answer = 42; print(answer);');
  await expect(page.locator('#execution-status')).toHaveText('Finished \u00b7 backends match');
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
  await expect(page.locator('#execution-output')).toHaveJSProperty('textContent', '42\n');
});

test('grammar and semicolon diagnostics recover into a working increment program', async ({ page }, info) => {
  test.setTimeout(60000);
  const grammarSource = "import foundation; parse Statement |= 'fart' $name:Identifier ';'\n    => replace { $name - $name; };\n\nvar value: i32 = 5;\nfart value;\nprint(value);";
  await setSource(page, grammarSource);
  await expect(page.locator('.tw-inline-error-message')).toContainText('Replacement for Statement must produce a valid Statement.');
  await expect(page.locator('.tw-inline-error-message')).toContainText('"$name - $name;" is not a valid Statement.');
  await expect(page.locator('.tw-error-range')).toHaveText('-');
  await expect(page.locator('.tw-inline-error-heading')).toHaveText(`Error${await page.locator('#filename').innerText()}:2:24`);
  await page.locator('#editor-error').click();
  expect(await page.locator('.tw-inline-error-card').evaluate(el => el.scrollWidth <= el.clientWidth)).toBe(true);
  await page.screenshot({ path: `../build/playground-replacement-error-${info.project.name}.png` });
  await setSource(page, grammarSource.replace('$name - $name;', '$name = $name - $name;'));
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
  await expect(page.locator('#execution-output')).toHaveText('0\n');
  await expect(page.locator('#execution-status')).toHaveText('Finished \u00b7 backends match', { timeout: 30000 });

  await setSource(page,'import foundation; // Aliases share the same typed storage.\nvar alias: i32*;;');
  await expect(page.locator('.tw-inline-error-message')).toHaveText("Unexpected ';'. Expected a statement or grammar declaration.");
  await expect(page.locator('.tw-inline-error-heading')).toHaveText(`Error${await page.locator('#filename').innerText()}:2:17`);
  await expect(page.locator('.tw-error-range')).toHaveText(';');
  expect(await page.locator('.tw-inline-error-card').evaluate(el=>el.scrollWidth<=el.clientWidth)).toBe(true);
  await page.locator('#editor').screenshot({path:`../build/extra-semicolon-${info.project.name}.png`});
  await setSource(page,'import foundation; var answer: i32 = 42\nprint(answer);');
  await expect(page.locator('.tw-inline-error-message')).toContainText("Possible missing ';' before 'print'.");
  await expect(page.locator('.tw-error-point')).toHaveCount(1);
  await selectDocument(page, 'increment.tower');
  await expect(page.locator('#filename')).toHaveText('increment.tower');
  await expect(page.locator('#execution-status')).toHaveText('Finished \u00b7 backends match',{timeout:30000});
  await expect(page.locator('#execution-output')).toHaveText('5\n6\n7\n7\n9\n');
  await expect(page.locator('#llvm-output')).toHaveText('5\n6\n7\n7\n9\n');
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
  await expect.poll(()=>outputText(page,'core-instructions')).toContain(' + 1;');
  await expect.poll(()=>outputText(page,'llvm-after')).not.toContain('post_increment');
  await expect(page.locator('#tree')).toContainText('post_increment');
  await page.screenshot({path:`../build/increment-${info.project.name}.png`});
  const source=await savedSource(page); // CodeMirror renders only its viewport.
    expect(source).toContain('var after: i32 = ++value;');
    expect(source).toContain('var before: i32 = value++;');
    expect(source).not.toMatch(/\+\+ value|value \+\+/);
  await setSource(page,source+'\nvalue++;\nprint(value++);');
  await expect(page.locator('#execution-output')).toHaveText('5\n6\n7\n7\n9\n11\n');
  await expect(page.locator('#execution-status')).toHaveText('Finished \u00b7 backends match');
  await setSource(page,'import foundation; fn forever(): i32 { loop {} } print(forever());');
  await expect.poll(()=>outputText(page,'core-instructions')).toContain('print(forever());');
  await expect(page.locator('#execution-status')).toContainText('Updating');
  await page.locator('#cancel-execution').click();
  await expect(page.locator('#execution-status')).toHaveText('Cancelled');
  await setSource(page,'import tower; print(42);');
  await expect(page.locator('#execution-status')).toHaveText('Finished \u00b7 backends match', {timeout:30000});
  await expect(page.locator('#execution-output')).toHaveText('42\n');
});

test('infinite execution stays responsive, cancels, and rejects results after edits', {
  annotation:{type:'manualEditor'},
}, async ({ page }) => {
  await setSource(page, grammar + '\nloop { print(7); }');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toHaveText('Updating…');
  await expect(page.locator('#execution-output')).toContainText('7');
  await page.getByRole('tab', { name: 'Active grammar' }).click();
  await expect(page.locator('#grammar-pane')).toBeVisible();
  await page.locator('#cancel-execution').click();
  await expect(page.locator('#execution-status')).toHaveText('Cancelled');
  await expect(page.locator('#execute')).toBeEnabled();
  await page.locator('#execute').click();
  await expect(page.locator('#execution-output')).toContainText('7');
  await setSource(page, grammar + '\nprint(42);');
  await expect(page.locator('#execution-status')).toHaveText('Cancelled by edit');
  await expect(page.locator('#execution-output')).toContainText('7');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toContainText('Finished');
  await expect(page.locator('#execution-output')).toHaveText('42\n');
});

test('compile and runtime errors appear inline and clear after editing', {
  tag:'@mobile-only', annotation:{type:'manualEditor'},
}, async ({ page }, info) => {
  await setSource(page, grammar + '\nvar a: i32; var b: u32; a = b;');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-status')).toContainText('Failed');
  await expect(page.locator('.tw-inline-error-message')).toContainText('Expected i32, got u32');
  await page.locator('#editor-error').click();
  await page.locator('#editor').screenshot({ path: `../build/playground-execution-error-${info.project.name}.png` });
  await setSource(page, grammar + '\nvar a: i32; a = 1 / 0;');
  await expect(page.locator('#execution-error')).toContainText('Expected i32, got u32');
  await page.locator('#execute').click();
  await expect(page.locator('.tw-inline-error-message')).toContainText('Division by zero');
  await setSource(page, grammar + '\nprint(1);');
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
  await page.locator('#execute').click();
  await expect(page.locator('#execution-output')).toHaveText('1\n');
});

test('cancellation also stops compilation and loading', {tag:'@desktop-only'}, async ({ page }) => {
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
  await expect(page.locator('#execution-status')).toHaveText('Updating…');
  await page.locator('#cancel-execution').click();
  await expect(page.locator('#execution-status')).toHaveText('Cancelled');
  await expect(page.locator('#execute')).toBeEnabled();
  await page.evaluate(() => window.releaseExecutionRequests());
  await setSource(page, grammar + '\nprint(2);');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-output')).toHaveText('2\n');
});

test('automatic execution waits for valid edits, cancels loops and recovers from a runtime trap', async ({ page, request }) => {
  const {llvm} = await (await request.get('/capabilities.json')).json();
  await expect(page.locator('#auto-execute')).toBeChecked();
  await expect(page.locator('#execution-status')).toHaveText('Syntax only');
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
  await setSource(page, grammar + '\nprint(41);');
  await expect(page.locator('#execution-output')).toHaveText('41\n');
  // An unfinished edit must not execute an old program or report a semantic error.
  await setSource(page, grammar + '\nprint(');
  await expect(page.locator('#execution-status')).toHaveText('Waiting for valid source');
  await expect(page.locator('#execution-output')).toHaveText('41\n');
  await page.getByRole('textbox', { name: 'Tower source' }).press('ControlOrMeta+End');
  await page.keyboard.type('42);', { delay: 70 });
  await expect(page.locator('#execution-output')).toHaveText('42\n');
  await expect.poll(()=>savedSource(page)).toBe(grammar + '\nprint(42);');
  await setSource(page, grammar + '\nloop { print(7); }');
  await expect(page.locator('#execution-status')).toHaveText('Updating…');
  await expect(page.locator('#execution-output')).toContainText('7');
  await page.getByRole('tab', {name:'Active grammar'}).click();
  await expect(page.locator('#grammar-pane')).toBeVisible();
  await page.locator('#cancel-execution').click();
  await expect(page.locator('#execution-status')).toHaveText('Cancelled');
  // Re-inspection must not undo an explicit cancellation of this revision.
  await page.getByRole('tab', {name:'Parse tree'}).click();
  await page.locator('#tokens').check();
  await page.locator('.document-root').click();
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#execution-status')).toHaveText('Cancelled');
  await setSource(page, grammar + '\nvar a: i32; a = 1 / 0;');
  await expect(page.locator('.tw-inline-error-message')).toContainText('Division by zero');
  await setSource(page, grammar + '\nloop {}');
  await expect(page.locator('#execution-status')).toHaveText('Updating…');
  if (llvm) await expect(page.locator('#llvm-phase')).toHaveText('Executing…', {timeout:30000});
  await setSource(page, grammar + '\nprint(44);');
  await expect(page.locator('#execution-output')).toHaveText('44\n');
  await expect(page.locator('#execution-status')).toContainText('Finished');
  if (llvm) await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  await expect.poll(() => savedSource(page)).toBe(grammar + '\nprint(44);');
});

test('auto execution can be disabled, persisted and enabled again', {tag:'@mobile-only'}, async ({ page }) => {
  await page.locator('#auto-execute').uncheck();
  await setSource(page, grammar + '\nprint(12);');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#execution-output')).toHaveText('');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-output')).toHaveText('12\n');
  await page.reload();
  await expect(page.locator('#auto-execute')).not.toBeChecked();
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#execution-output')).toHaveText('');
  await page.locator('#auto-execute').check();
  await expect(page.locator('#execution-output')).toHaveText('12\n');
  await setSource(page, grammar + '\nvar a: i32; a = 1 / 0;');
  await expect(page.locator('.tw-inline-error-message')).toContainText('Division by zero');
  await setSource(page, grammar + '\nprint(13);');
  await expect(page.locator('#execution-output')).toHaveText('13\n');
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
});

test('workspace fits the viewport with output, instructions and errors', async ({ page }, info) => {
  test.setTimeout(60000);
  await test.step('executes replacements and displays typed core instructions', async () => {
    const errors = []; page.on('pageerror', error => errors.push(error.message));
    await expect(page.locator('#auto-execute')).toBeChecked();
    await selectDocument(page, 'execution.tower');
    await expect(page.locator('#filename')).toHaveText('execution.tower');
    await expect(page.locator('#execution-status')).toContainText('Finished',{timeout:45000});
    await expect(page.locator('#execution-output')).toHaveText('15\n16\n');
    await expect.poll(()=>outputText(page,'core-instructions')).toContain(' < 5;');
    await expect(page.locator('#execution-error')).toBeHidden();
    // Show executable source near the bottom, not just the editable core grammar.
    const editor = page.getByRole('textbox', { name: 'Tower source' });
    await editor.click(); await editor.press('ControlOrMeta+End');
    await page.screenshot({ path: `../build/playground-execution-${info.project.name}.png`, fullPage: true });
    expect(await page.evaluate(() => document.documentElement.scrollWidth > innerWidth)).toBe(false);
    expect(errors).toEqual([]);
  });
  const sizes = info.project.name === 'mobile' ? [[393,851],[360,640],[320,568]] : [[1440,900],[1280,720],[1024,600]];
  for (const [width, height] of sizes) {
    await page.setViewportSize({ width, height });
    const bounds = await expectWorkspaceViewport(page);
    for (const selector of ['.app-header','.source-panel','.inspector-panel','#program-input',
      '#graphics-canvas','.execution-panel','.statusbar','#execute']) {
      const panel = page.locator(selector);
      if (bounds.narrow) await panel.scrollIntoViewIfNeeded();
      await expect(panel).toBeInViewport();
      const rect = await panel.boundingBox();
      expect(rect.x, selector).toBeGreaterThanOrEqual(-1);
      expect(rect.y, selector).toBeGreaterThanOrEqual(-1);
      expect(rect.x + rect.width, selector).toBeLessThanOrEqual(width + 1);
      expect(rect.y + rect.height, selector).toBeLessThanOrEqual(height + 1);
      expect(rect.height, selector).toBeGreaterThan(15);
    }
    const editor = page.getByRole('textbox', { name: 'Tower source' });
    await page.locator('#editor').click({ position: { x: 80, y: 20 } });
    await editor.press('ControlOrMeta+End');
    await page.screenshot({ path: `../build/playground-compact-${width}x${height}.png` });
  }
  await setSource(page, grammar + '\nvar a: i32; a = true;');
  await expect(page.locator('.tw-inline-error-message')).toContainText('Expected i32');
  // Equal-width result columns scroll horizontally on narrow screens.
  await page.locator('#execution-error').scrollIntoViewIfNeeded();
  await expect(page.locator('#execution-error')).toBeInViewport();
  await expectWorkspaceViewport(page);
});

test('factorial runs off-thread, supports independent targets and reuses idle workers across edits', async ({page, isMobile}, info) => {
  test.setTimeout(60000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await test.step('functions compile and execute off the UI thread with matching backends', async () => {
    // Any accidental compilation/instantiation on the UI thread fails this test.
    const stopProbe = await page.evaluateHandle(() => {
      const {compile, instantiate} = WebAssembly;
      WebAssembly.compile = WebAssembly.instantiate = () => { throw new Error('WASM ran on the UI thread'); };
      let ticks = 0;
      const timer = setInterval(() => ++ticks, 10);
      return () => {
        clearInterval(timer);
        Object.assign(WebAssembly, {compile, instantiate});
        return ticks;
      };
    });
    await selectDocument(page, 'functions.tower');
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', { timeout: 30000 });
    for (const id of ['execution-output', 'fast-output', 'llvm-output']) {
      await expect(page.locator('#' + id)).toHaveJSProperty('textContent', '720\n721\n');
    }
    await expect.poll(()=>outputText(page,'core-instructions')).toContain('fn factorial(n: i32): i32');
    await expect.poll(()=>outputText(page,'llvm-before')).toContain('alloca');
    await expect.poll(()=>outputText(page,'llvm-after')).toContain('define void @tower_main');
    await expect.poll(()=>outputText(page,'llvm-after')).not.toContain('alloca');
    await expect(page.locator('#steps')).toContainText('steps');
    await expect(page.locator('#timings')).toContainText('LLVM optimize');
    expect(await stopProbe.evaluate(stop => stop())).toBeGreaterThan(5);
    expect(errors).toEqual([]);
    await page.locator('#editor').click({ position: { x: 80, y: 20 } });
    await page.getByRole('textbox', { name: 'Tower source' }).press('ControlOrMeta+End');
    await page.screenshot({ path: `../build/playground-functions-${info.project.name}.png` });
    await expectWorkspaceViewport(page);
  });
  await expect.poll(()=>outputText(page,'fast-disassembly')).toContain('label(');
  await test.step('real compilation highlights foundation, both LLVM forms and Wasm', async () => {
    for(const id of ['core-instructions','fast-disassembly','llvm-before','llvm-after','wasm-disassembly']) {
      await page.locator('#'+id).scrollIntoViewIfNeeded();
      await expect(page.locator('#'+id+' .tw-keyword').first()).toBeVisible();
      expect((await outputText(page,id)).length).toBeGreaterThan(10);
    }
    expect(errors).toEqual([]);
  });
  // Both profiles check the compiled panes. The phone checks the target menu
  // and downloaded bytecode. Desktop follows worker identity across edits.
  if (isMobile) {
    const download=page.waitForEvent('download');await page.locator('#fast-download').click();
    const artifact=await download, bytes=await readFile(await artifact.path());
    expect(artifact.suggestedFilename()).toMatch(/\.towerbc$/);
    expect(bytes.subarray(0,7).toString()).toBe('TOWERBC');expect(bytes.readUInt32LE(8)).toBe(1);
    expect(bytes.readUInt32LE(12)).toBe(9);expect(bytes.readUInt32LE(16)).toBe(6);expect(bytes.readUInt32LE(24)).toBe(1);
    await page.locator('#build-targets summary').click();
    await expect(page.locator('#optimize')).toBeChecked();
    await page.locator('#optimize').uncheck();
    await expect(page.locator('#execution-status')).toContainText('backends match');
    const debugDownload=page.waitForEvent('download');await page.locator('#fast-download').click();
    const debugArtifact=await debugDownload, debugBytes=await readFile(await debugArtifact.path());
    expect(debugBytes.readUInt32LE(24)).toBe(2);
    await expect.poll(()=>outputText(page,'fast-disassembly')).toContain('fn factorial');
    await page.locator('#build-targets summary').click();
    // Separate input events arrive before the user finishes picking targets.
    // Keep real workers and count the requests sent across those events.
    await page.clock.install();
    await page.clock.pauseAt(new Date(await page.evaluate(() => Date.now()+1000)));
    await page.evaluate(() => {
      window.targetRuns = [];
      const send = Worker.prototype.postMessage;
      Worker.prototype.postMessage = function (message, ...args) {
        if (message?.source && message.backend) window.targetRuns.push(message.backend);
        return send.call(this, message, ...args);
      };
    });
    await page.locator('#optimize').check();
    await page.clock.runFor(75);
    await expect(page.locator('#target-interpreter')).toBeChecked();
    await expect(page.locator('#target-fast')).toBeChecked();
    await expect.poll(()=>page.locator('.target-menu').evaluate(menu=>menu.getBoundingClientRect().top)).toBeGreaterThanOrEqual(0);
    await page.locator('#target-interpreter').uncheck();
    await page.clock.runFor(75);
    await page.locator('#target-wasm').uncheck();
    await page.clock.runFor(75);
    expect(await page.evaluate(() => window.targetRuns)).toEqual([]);
    await page.locator('#build-targets summary').click();
    await page.clock.resume();
    await expect(page.locator('#execution-status')).toHaveText('Finished');
    expect(await page.evaluate(() => window.targetRuns)).toEqual(['fast']);
    await expect(page.locator('#interpreter-column')).toBeHidden();
    await expect(page.locator('#wasm-column')).toBeHidden();
    await expect(page.locator('#fast-column')).toBeVisible();
    await expect(page.locator('#fast-output')).toHaveText('720\n721\n');
    await page.locator('#build-targets summary').click();
    await page.locator('#target-fast').uncheck();
    await page.locator('#target-interpreter').check();
    await page.locator('#build-targets summary').click();
    await expect(page.locator('#execution-status')).toHaveText('Finished');
    await expect(page.locator('#fast-column')).toBeHidden();
    await expect(page.locator('#execution-output')).toHaveText('720\n721\n');
    return;
  }
  const workers = page.workers().filter(worker => worker.url().includes('execution-worker'));
  expect(workers).toHaveLength(3);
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
  await expect(page.locator('#execution-output')).toHaveText('5\n84\n42\n');
  await expect(page.locator('#execution-status')).toContainText('backends match');
  const nextWorkers = page.workers().filter(worker => worker.url().includes('execution-worker'));
  expect(nextWorkers).toEqual(workers);
  const frontends = (await Promise.all(workers.map(worker => worker.evaluate(() => self.__frontendMessages)))).flat();
  expect([...new Set(frontends.filter(item=>!item.shared).map(item=>item.backend))]).toEqual(['interpreter']);
  expect([...new Set(frontends.filter(item=>item.shared).map(item=>item.backend))].sort()).toEqual(['fast','llvm']);
  // Focus now prewarms the independent completion compiler. Finish a language
  // query before measuring execution-worker reuse, so its first load is excluded.
  await setSource(page,'import tower; pri');await page.keyboard.press('Control+Space');
  await expect(page.getByRole('option').filter({hasText:'print'})).toBeVisible();
  await page.keyboard.press('Escape');
  requests.length = 0;
  for (const value of [42, 43]) {
    await setSource(page, `import tower; var value: i32 = ${value}; print(value);`);
    await expect(page.locator('#llvm-output')).toHaveText(value + '\n');
    await expect(page.locator('#execution-status')).toContainText('backends match');
  }
  await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+End');
  // Keep each prefix incomplete so the workers are idle until the last edit.
  // Editing after an execution permit can legitimately retire a running worker.
  await page.keyboard.insertText('\nprint(');
  await page.keyboard.type('value + 1');
  await expect(page.locator('#execution-status')).toHaveText('Waiting for valid source');
  await page.keyboard.insertText(');');
  await expect(page.locator('#execution-status')).toContainText('backends match');
  for (const id of ['execution-output','fast-output','llvm-output'])
    await expect(page.locator('#'+id)).toHaveJSProperty('textContent', '43\n44\n');
  expect(page.workers().filter(worker => worker.url().includes('execution-worker'))).toEqual(nextWorkers);
  expect(requests.filter(url => /tower(?:-llvm)?\.wasm/.test(url))).toEqual([]);
});

test('superseded compilation cannot execute while waiting for its UI permit', {
  tag:'@desktop-only', annotation:{type:'initialProject', description:'example:functions'},
}, async({page})=>{
  await expect(page.locator('#filename')).toHaveText('functions.tower');
  const workers=page.workers().filter(worker=>worker.url().includes('execution-worker'));
  expect(workers).toHaveLength(3);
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
  for(const worker of workers) await expect.poll(()=>worker.evaluate(()=>self.__readyIds.length)).toBeGreaterThan(0);
  const obsolete=await Promise.all(workers.map(worker=>worker.evaluate(()=>self.__readyIds[0])));
  await page.keyboard.insertText(' newest');
  await Promise.all(workers.map(worker=>worker.evaluate(()=>self.__sendHeldReady())));
  await expect(page.locator('#execution-status')).toContainText('backends match');
  expect(page.workers().filter(worker=>worker.url().includes('execution-worker'))).toEqual(workers);
  for(let i=0;i<workers.length;i++)expect(await workers[i].evaluate(()=>self.__executedIds)).not.toContain(obsolete[i]);
  for(const id of ['execution-output','fast-output','llvm-output'])await expect(page.locator('#'+id)).toHaveText('720\n721\n');
});

test('LLVM loading can be cancelled without obsolete results replacing a new run', {
  tag:'@mobile-only', annotation:{type:'ownsNavigation'},
}, async ({ page, context, request }) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  // Intercept the worker's first fetch, including a preload begun during navigation.
  const held = Promise.withResolvers();
  const resume = Promise.withResolvers();
  await context.route('**/tower-llvm.wasm.gz', async route => {
    held.resolve();
    await resume.promise;
    await route.continue().catch(() => {});
  });
  try {
    await openManualEditor(page);
    await setSource(page, grammar + '\nprint(12);');
    await page.locator('#execute').click();
    await held.promise;
    await expect(page.locator('#llvm-phase')).toHaveText('Loading…');
    await expect(page.locator('#execution-output')).toHaveText('12\n');
    await expect(page.locator('#interpreter-phase')).toBeHidden();
    await expect(page.locator('#cancel-execution')).toBeEnabled();
    await page.locator('#cancel-execution').click();
    await expect(page.locator('#execution-status')).toHaveText('Cancelled');
  } finally {
    resume.resolve();
    await context.unroute('**/tower-llvm.wasm.gz');
  }
  await setSource(page, grammar + '\nprint(34);');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-output')).toHaveText('34\n');
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  await expect(page.locator('#llvm-output')).toHaveText('34\n');
  await expect(page.locator('#llvm-download')).toBeVisible();
});

test('LLVM warms on a syntax-only document and the first program reuses that worker', {
  tag:'@desktop-only', annotation:{type:'syntaxOnly', description:'enabled'},
}, async({page})=>{
  await expect(page.locator('#execution-status')).toHaveText('Syntax only');
  await expect.poll(()=>page.evaluate(()=>performance.getEntriesByName('tower-llvm-warm').length)).toBe(1);
  await expect(page.locator('#llvm-output')).toBeEmpty();
  await expect.poll(()=>outputText(page,'core-instructions')).toBe('');
  const warmed=page.workers().find(worker=>worker.url().includes('execution-worker'));
  expect(warmed).toBeDefined();
  const requests=[];page.on('request',request=>requests.push(request.url()));
  await page.locator('#file-tree button[data-path="foundation.tower"]').click();
  // The active file is foundation.tower. Importing foundation here
  // would make this document import itself.
  await setSource(page, 'import tower; print(42);');
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', {timeout:25000});
  for (const id of ['execution-output','fast-output','llvm-output'])
    await expect(page.locator('#'+id)).toHaveJSProperty('textContent', '42\n');
  expect(page.workers()).toContain(warmed);
  // Fast instantiates the warmed module in its own worker without a second download.
  expect(requests.filter(url=>url.includes('tower-llvm.wasm'))).toHaveLength(0);
  await expect(page.locator('#timings [data-label="LLVM load"]')).toContainText('(cached)');
});

test('saved disabled Wasm is reenabled and warmed even for syntax-only source', {
  tag:'@mobile-only', annotation:{type:'syntaxOnly', description:'disabled'},
}, async({page})=>{
  await expect(page.locator('#execution-status')).toHaveText('Syntax only');
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#wasm-column')).toBeVisible();
  await expect.poll(()=>page.evaluate(()=>performance.getEntriesByName('tower-llvm-warm').length)).toBe(1);
  await expect(page.locator('#execution-status')).toHaveText('Syntax only');
  await expect(page.locator('#llvm-output')).toBeEmpty();
});
