import {test, expect} from './failure-diagnostics.mjs';
import {test as lifecycleTest} from './worker-lifecycle.mjs';
import {createHash} from 'node:crypto';
import {openCompilerProject, savedProjectFile} from './project-helpers.mjs';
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
// Counts the workers that build the compiler for this page, with the ones that their coordinator starts.
async function buildWorkers(page) {
  const cdp = await page.context().newCDPSession(page);
  const {targetInfo} = await cdp.send('Target.getTargetInfo'), {targetInfos} = await cdp.send('Target.getTargets');
  await cdp.detach();
  return targetInfos.filter(target => target.browserContextId === targetInfo.browserContextId &&
    target.type === 'worker' && target.url.endsWith('/compiler-build-worker.js')).length;
}
lifecycleTest('browse compiler sources and tests, cancel a build and restore a saved edit',{tag:'@mobile-only'},async({page},info) => {
  const builds = [];
  const executions = [];
  page.on('worker', worker => {
    if (worker.url().endsWith('/compiler-build-worker.js')) builds.push(worker.url());
    if (/\/(execution|target)-worker\.js$/.test(worker.url())) executions.push(worker.url());
  });
  await openCompilerProject(page);
  await expect(page.locator('#filename')).toHaveText('units/compiler_parser_nodes.tower');
  await expect(page.getByRole('textbox',{name:'Tower source'})).toContainText('import tower resolves the project file tower.tower');
  await expect(page.locator('button[data-path="tower.tower"]')).toBeVisible();
  await expect(page.locator('button[data-path=".tower/tower.tower"]')).toHaveCount(0);
  await expect(page.locator('#file-tree')).toContainText('frontend_modules.tower');
  await expect(page.locator('#status')).toContainText('Complete');
  expect(await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  expect(await page.locator('#file-tree').evaluate(el=>el.clientHeight)).toBeGreaterThan(40);
  await test.step('browsing the owner and its companion leaves compilation idle', async () => {
    await page.clock.install();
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
    // A rebuild that was armed by mistake starts after a second and says so.
    await page.clock.runFor(1200);
    await expect(page.locator('#compiler-build-status')).toHaveText('Original compiler · edit source or rebuild');
    expect(builds).toEqual([]);
    expect(executions).toEqual([]);
  });
  await page.locator('button[data-path="units/compiler_parser_nodes.tower"]').click();
  await page.screenshot({path:info.outputPath('workbench.png')});
  const buildWorkersSetting = page.getByLabel('Build workers',{exact:true});
  await expect(buildWorkersSetting).toHaveValue('auto');
  await buildWorkersSetting.selectOption('4');
  const available = await page.evaluate(() => navigator.hardwareConcurrency || 1);
  const admitted = Math.min(4, available);
  await page.locator('#rebuild-compiler').click();
  await buildWorkersSetting.selectOption('1');
  await expect(page.locator('#cancel-compiler-build')).toBeEnabled();
  await expect(page.locator('#compiler-build-status')).toContainText('Compiling');
  // Cancelling the coordinator must also stop its nested compiler workers.
  await expect.poll(() => buildWorkers(page)).toBe(1 + admitted);
  await page.locator('#cancel-compiler-build').click();
  await expect(page.locator('#compiler-build-status')).toHaveText('Compiler build cancelled');
  await expect.poll(() => buildWorkers(page)).toBe(0);
  await expect(page.locator('#active-compiler')).toHaveText('Original compiler');
  await page.locator('#auto-rebuild-compiler').uncheck();
  const file = await savedProjectFile(page);
  expect(file.baseline).toBe(file.text);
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

test('browser rebuild activates edited compiler behavior and reset recovers the original',{tag:'@desktop-only'},async({page},info) => {
  const errors=[]; page.on('pageerror',e=>errors.push(e.message));
  await openCompilerProject(page);
  await page.locator('#auto-rebuild-compiler').uncheck();
  // Each worker needs up to a gigabyte. The test above starts four.
  await page.getByLabel('Build workers',{exact:true}).selectOption('2');
  await page.locator('details[data-path="compiler"] > summary').click();
  // One unit of medium size reads this file.
  const editedPath = 'compiler/interpreter.tower';
  await page.locator(`button[data-path="${editedPath}"]`).click();
  const diagnostic = 'Invalid allocation passed to free', prefix = 'Workbench says: ';
  const faulty = 'import tower; fn broken(): i32 { free("text"); return 1; } print(comptime(broken()));';
  const recipe = await (await page.request.get('/compiler/project.json')).json();
  const expected = recipe.files.map(({path,text}) => ({path,text:path === editedPath ? text.replaceAll(`"${diagnostic}"`,`"${prefix}${diagnostic}"`) : text}));
  const places = [...(await savedProjectFile(page, editedPath)).text.matchAll(`"${diagnostic}"`)].map(({index}) => index + 1);
  expect(places).not.toEqual([]);
  // Position the caret at each use of the diagnostic, the last one first, and exercise the normal typing path.
  for (const place of places.reverse()) {
    await page.locator('#editor .cm-content').evaluate((element, anchor) => {
      const view = element.cmView.rootView.view;
      view.focus();
      view.dispatch({selection:{anchor},scrollIntoView:true});
    }, place);
    await page.keyboard.insertText(prefix);
  }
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
  const submission = await page.waitForFunction(() => window.postedCompilerFiles);
  // Check the entire ordered submission. Transfer the sources only for a mismatch.
  const receipt = {
    expected:{paths:expected.length,sha256:createHash('sha256').update(JSON.stringify(expected)).digest('hex')},
    actual:await submission.evaluate(async files => {
      delete window.postedCompilerFiles;
      const bytes = new TextEncoder().encode(JSON.stringify(files));
      const digest = await crypto.subtle.digest('SHA-256',bytes);
      return {paths:files.length,sha256:new Uint8Array(digest).toHex()};
    }),
  };
  if (receipt.expected.sha256 !== receipt.actual.sha256) {
    const actual = await submission.jsonValue();
    const index = expected.findIndex((f,i) => f.path !== actual[i]?.path || f.text !== actual[i]?.text);
    const at = index === -1 ? expected.length : index;
    receipt.firstDifference = {index:at, expectedPath:expected[at]?.path, actualPath:actual[at]?.path,
      field:expected[at]?.path === actual[at]?.path ? 'text' : 'path'};
  }
  await submission.dispose();
  await info.attach('compiler-build-submission',{body:JSON.stringify(receipt),contentType:'application/json'});
  expect(receipt.actual, `Posted compiler sources: ${JSON.stringify(receipt)}`).toEqual(receipt.expected);
  await expect(page.locator('#compiler-build-status')).toContainText(/generation 1 active|Build failed:/);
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
    checked = rows.filter(row=>Buffer.from(row.reads,'base64').toString().split('\0').includes(editedPath)).length;
  }
  await expect(page.locator('#compiler-build-status')).toContainText(
    `Units checked ${checked}/${units} · Objects reused ${units-checked} · Links run ${reactors}/${reactors}`);
  await expect(page.locator('#active-compiler')).toHaveText('Compiler generation 1');
  await expect.poll(() => buildWorkers(page)).toBe(0);
  await page.locator('#project-kind').selectOption('example:execution');
  await page.locator('#auto-execute').uncheck();
  await edit(page,'import tower; var value:i32 = 42; print(value);');await hoverValue(page);
  await expect(page.locator('.tw-hover-signature')).toHaveText('var value: i32');
  await edit(page,'import tower;\n// rebuilt C note\nprint(42);');
  await page.locator('#build-targets summary').click();
  await page.locator('#target-c').check();
  await page.locator('#build-targets summary').click();
  await page.locator('#execute').click();
  await expect(page.locator('#c-download')).toHaveAttribute('href',/^blob:/);
  await expect.poll(()=>outputText(page,'c-disassembly')).toContain('rebuilt C note');
  await expect(page.locator('#execution-status')).toContainText('backends match');
  await page.locator('#build-targets summary').click();
  await page.locator('#target-c').uncheck();
  await page.locator('#build-targets summary').click();
  await edit(page,faulty); await page.locator('#execute').click();
  await expect(page.locator('#execution-error')).toContainText(prefix+diagnostic);
  await page.locator('#project-kind').selectOption('tower:compiler');
  await page.locator('#auto-rebuild-compiler').uncheck();
  expect((await savedProjectFile(page, editedPath)).text).toContain('Workbench says');
  await page.locator('details[data-path="units"] > summary').click();
  // The scheduler publishes diagnostics in recipe order. Fail the first
  // unit so unrelated successful compilations cannot delay this assertion.
  await page.locator(`button[data-path="${recipe.units[0].entry}"]`).click();
  await edit(page,'import missing_compiler_source;');
  await page.locator('#rebuild-compiler').click();
  await expect(page.locator('#compiler-build-status')).toContainText('Build failed:');
  await expect(page.locator('#active-compiler')).toHaveText('Compiler generation 1');
  await page.locator('#reset-compiler').click();
  await expect(page.locator('#active-compiler')).toHaveText('Original compiler');
  await expect(page.getByRole('textbox',{name:'Tower source'})).toContainText('missing_compiler_source');
  await page.locator('#project-kind').selectOption('example:execution');
  await page.locator('#execute').click();
  await expect(page.locator('#execution-error')).toContainText(diagnostic);
  await expect(page.locator('#execution-error')).not.toContainText('Workbench says');
  await edit(page,'import tower; var value:bool = true; print(value);');await hoverValue(page);
  await expect(page.locator('.tw-hover-signature')).toHaveText('var value: bool');
  expect(errors).toEqual([]);
});
