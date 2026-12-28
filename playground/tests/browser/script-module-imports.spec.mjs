import {readFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';
import {newProject} from '../../src/projects.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {saveExamples, savedProject} from './project-helpers.mjs';

for (const selection of ['bundled', 'standard']) {
  test(`one ${selection} analysis worker follows resolved script edges across project edits`, {tag:selection === 'standard' ? '@desktop-only' : '@mobile-only'}, async ({page}) => {
    if (selection === 'standard' && process.env.TOWER_TEST_WASM) {
      await page.route('**/tower.wasm', route => route.fulfill({path:process.env.TOWER_TEST_WASM, contentType:'application/wasm'}));
    }
    await page.goto('/bedrock.tower');
    const rows = await page.evaluate(async selection => {
      const worker = new Worker('./worker.js', {type:'module'});
      const compiler = selection === 'standard'
        ? {revision:1, tower:await (await fetch('./tower.wasm')).arrayBuffer()}
        : undefined;
      const builtins = Object.fromEntries(await Promise.all((await (await fetch('./builtins.json')).json())
        .map(async name => [name, await (await fetch('./'+name+'.tower')).text()])));
      const entry = {path:'main.tower',text:'import tower; import layers.host; print(total());'};
      const host = {path:'layers/host.tower',text:'import tower; import script "./tasks/Order.FILE" as rules; fn total(): i32 { return rules.amount(); }'};
      const script = {path:'layers/tasks/Order.FILE',text:'import tower; import value; fn amount(): i32 { return number(); }'};
      const leaf = {path:'layers/tasks/value.tower',text:'import tower; fn number(): i32 { return 42; }'};
      const files = [entry, host, script, leaf,
        {path:'tasks/Order.FILE',text:'import tower; fn amount(): i32 { return 99; }'}];
      let id = 0;
      const results = [];
      async function request(active = entry) {
        const reply = await new Promise((resolve,reject) => {
          worker.onmessage = ({data}) => data.error ? reject(new Error(data.error)) : resolve(data.result);
          worker.onerror = event => reject(new Error(event.message));
          worker.postMessage({id:++id, projectId:'ordinary-import-check', compiler, files, entry:entry.path,
            activePath:active.path, source:active.text, builtins});
        });
        results.push({roots:reply.scriptRoots, marked:reply.scriptFiles, receipt:reply.script?.receipt, used:reply.dependencies, end:reply.end.status, error:reply.end.error});
      }
      try {
        await request();
        await request(leaf);
        script.path = 'layers/tasks/order.tower';
        await request();
        host.text = 'import tower; import script tasks.order; fn total(): i32 { return order.amount(); }';
        await request();
        leaf.path = 'layers/tasks/renamed.tower';
        await request();
        script.text = script.text.replace('import value;', 'import renamed;');
        await request();
        host.text = host.text.replace('import script tasks.order;', 'import tasks.order as order;');
        await request();
        return results;
      } finally { worker.terminate(); }
    }, selection);
    expect(rows.map(row => row.roots)).toEqual([['layers/tasks/Order.FILE'], ['layers/tasks/Order.FILE'], [],
      ['layers/tasks/order.tower'], [], ['layers/tasks/order.tower'], []]);
    expect(rows.map(row => row.marked)).toEqual([
      ['layers/tasks/Order.FILE','layers/tasks/value.tower'], ['layers/tasks/Order.FILE','layers/tasks/value.tower'], [],
      ['layers/tasks/order.tower','layers/tasks/value.tower'], [], ['layers/tasks/order.tower','layers/tasks/renamed.tower'], [],
    ]);
    expect(rows.every(row => !row.receipt)).toBe(true);
    expect(rows.map(row => row.end)).toEqual(['done','done','error','done','error','done','done']);
    expect(rows[2].error).toContain('Order.FILE');
    expect(rows[4].error).toContain('value');
    expect(rows[5].used).toContain('layers/tasks/renamed.tower');
    expect(rows[5].used).not.toContain('layers/tasks/value.tower');
  });
}

for (const grammar of ['ordinary', 'legacy']) {
  test(`the editor marks both ${grammar} script closures before startup and across selection and edits`, {tag:grammar === 'ordinary' ? '@desktop-only' : '@mobile-only'}, async ({page}, info) => {
    test.setTimeout(90000);
    await page.goto('/playground/');
    const legacy = grammar === 'legacy';
    await page.locator('#file-tree button').first().waitFor({state:'visible'});
    if (!legacy) {
      await test.step('the editable script example calls its imported function', async () => {
        await page.locator('#project-kind').selectOption('example:script_import');
        await expect(page.locator('#execution-output')).toHaveText('1\n20\n4\n99\n');
        await expect(page.locator('#fast-output')).toHaveText('1\n20\n4\n99\n');
        await expect(page.locator('#llvm-output')).toHaveText('1\n20\n4\n99\n');
        await expect(page.locator('#script-controls')).toBeHidden();
      });
    }
    const fixture = new URL('../fixtures/script_closure/', import.meta.url);
    const builtins = (await savedProject(page)).builtins;
    if (legacy) builtins.bedrock = await readFile(new URL('../../../scaffolding/tests/script_project_legacy/bedrock.tower', import.meta.url), 'utf8');
    const pathsInProject = ['main.tower','scripts/score.tower','scripts/divider.tower','scripts/offset.tower','scripts/bonus.tower','static_only.tower'];
    const files = await Promise.all(pathsInProject.map(async path => ({
      path, text: await readFile(new URL(legacy && path === 'main.tower' ? 'legacy.tower' : path, fixture), 'utf8'),
    })));
    const host = files[0].text;
    const project = newProject('Two scripts', builtins, files);
    project.stdin = 'P0';
    await page.evaluate(() => {
      const send = Worker.prototype.postMessage;
      window.scriptLaunches = [];
      Worker.prototype.postMessage = function(request, ...rest) {
        if (request.scriptCommand?.action === 'load') {
          window.scriptLaunches.push(request.scriptCommand.path);
          if (window.scriptLaunches.length === 1) {
            window.releaseLaunch = () => send.call(this, request, ...rest);
            return;
          }
        }
        return send.call(this, request, ...rest);
      };
    });
    const marked = page.locator('#file-tree button').filter({has:page.getByText('script',{exact:true})});
    const paths = () => marked.evaluateAll(buttons => buttons.map(b=>b.dataset.path).sort());
    const all = ['scripts/bonus.tower','scripts/divider.tower','scripts/offset.tower','scripts/score.tower'];
    const choices = page.locator('#script-path option');
    const service = page.getByText('Script compiler services',{exact:false});
    try {
      await page.locator('#file').setInputFiles({name:'two.zip',mimeType:'application/zip',
        buffer:Buffer.from(await exportProject(project).arrayBuffer())});
      if (legacy) await expect.poll(() => page.evaluate(() => window.scriptLaunches)).toEqual(['scripts/score.tower']);
      await expect(page.locator('#script-result')).toBeEmpty();
      await expect.poll(paths).toEqual(all);
      await expect(choices).toHaveText(legacy ? ['scripts/score.tower','scripts/bonus.tower'] : []);
      await expect(service).toHaveCount(1);
      await page.locator('#file-tree').scrollIntoViewIfNeeded();
      await page.screenshot({path:info.outputPath('before-guest.png')});
    } finally { await page.evaluate(() => window.releaseLaunch?.()); }
    if (legacy) {
      await expect(page.locator('#script-result')).toContainText('value 21');
      await page.locator('#timing-details').evaluate(el => { el.open = true; });
      await page.locator('#script-path').selectOption('scripts/bonus.tower');
      await expect(page.locator('#script-result')).toContainText('Refused');
    } else {
      await expect(page.locator('#script-controls')).toBeHidden();
      await expect(page.locator('#execution-error')).toContainText('scalar parameters');
      await page.locator('#build-targets summary').click();
      await page.locator('#record-script').uncheck();
      await page.locator('#build-targets summary').click();
    }
    await expect.poll(paths).toEqual(all);
    for (const id of ['execution','fast','llvm']) await expect(page.locator('#'+id+'-output')).toHaveText('42\n');
    async function edit(text) {
      await page.locator('#editor .cm-content').click();
      await page.keyboard.press('ControlOrMeta+a');
      await page.keyboard.insertText(text);
    }
    const score = files.find(file => file.path === 'scripts/score.tower').text;
    await page.locator('#file-tree button[data-path="scripts/score.tower"]').click();
    await edit(score.replace('import divider;', '').replace('return divided();', 'return 10;'));
    await expect.poll(paths).toEqual(['scripts/bonus.tower','scripts/offset.tower','scripts/score.tower']);
    await edit(score);
    await expect.poll(paths).toEqual(all);
    await page.locator('#file-tree button[data-path="main.tower"]').click();
    const one = legacy ? host.replace('script import "scripts/score.tower" as score;', '')
      : host.replace('import script scripts.score;', 'import scripts.score as score;');
    await edit(one);
    await expect.poll(paths).toEqual(['scripts/bonus.tower','scripts/offset.tower']);
    await expect(choices).toHaveText(legacy ? ['scripts/bonus.tower'] : []);
    await edit(legacy ? one.replace('script import "scripts/bonus.tower" as bonus;', '')
      : one.replace('import script scripts.bonus;', 'import scripts.bonus as bonus;'));
    await expect.poll(paths).toEqual([]);
    await expect(choices).toHaveCount(0);
    await expect(service).toHaveCount(0);
    expect(await page.evaluate(() => window.scriptLaunches)).toEqual(legacy ? ['scripts/score.tower','scripts/bonus.tower'] : []);
    for (const id of ['execution','fast','llvm']) await expect(page.locator('#'+id+'-output')).toHaveText('42\n');
  });
}
test('unchanged saved example upgrades and an edited stdin project survives reopening', {tag:'@mobile-only'}, async ({page}, info) => {
  test.setTimeout(90000);
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  const legacy = new URL('../../../scaffolding/examples/script_import/', import.meta.url);
  const files = await Promise.all(['browser_host.tower','scripts/score.tower','scripts/offset.tower'].map(async path =>
    ({path,text:await readFile(new URL(path,legacy),'utf8')})));
  await saveExamples(page, 'example:script_import');
  const seed = async () => {
    await page.evaluate(files => new Promise((resolve,reject) => {
      const open = indexedDB.open('tower-projects',1);
      open.onerror = () => reject(open.error);
      open.onsuccess = () => {
        const db = open.result, tx = db.transaction('projects','readwrite'), store = tx.objectStore('projects');
        const id = 'example:script_import', request = store.get(id);
        request.onsuccess = () => store.put({...request.result, files, stdin:'P0', active:files[0].path});
        tx.oncomplete = () => { db.close(); localStorage.setItem('tower-project-selected-v1',id); resolve(); };
        tx.onabort = () => { db.close(); reject(tx.error); };
      };
    }),files);
    await page.reload();
  };
  await seed();
  await expect(page.locator('#execution-output')).toHaveText('1\n20\n4\n99\n');
  await expect(page.locator('#filename')).toHaveText('main.tower');
  files[2].text = files[2].text.replace('+ 5','+ 8');
  const start = Date.now();
  await seed();
  await expect(page.locator('#execution-output')).toHaveText('1\n20\n4\n99\n');
  await page.locator('#project-kind').selectOption({label:'Editable script (saved copy)'});
  for (const pane of ['execution-error','fast-error','llvm-error'])
    await expect(page.locator('#'+pane)).toContainText('stdin');
  await info.attach('cold stdin refusal', {body:JSON.stringify({wallMs:Date.now()-start, error:await page.locator('#execution-error').textContent()})});
  await expect(page.locator('#script-controls')).toBeHidden();
  await page.locator('#build-targets summary').click();
  await page.locator('#record-script').uncheck();
  await page.locator('#build-targets summary').click();
  for (const pane of ['execution-output','fast-output','llvm-output']) await expect(page.locator('#'+pane)).toHaveText('24\n');
  await page.locator('#program-input').fill('Q0');
  for (const pane of ['execution-output','fast-output','llvm-output']) await expect(page.locator('#'+pane)).toHaveText('25\n');
  expect((await savedProject(page)).files).toEqual(files);
});
