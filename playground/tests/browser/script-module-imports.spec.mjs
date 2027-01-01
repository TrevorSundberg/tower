import {readFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';
import {newProject} from '../../src/projects.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {saveExamples, savedProject} from './project-helpers.mjs';

// These pages have a worker and no editor, so nobody gives the worker threads.
for (const selection of ['bundled', 'standard']) test.describe(() => {
  test.use({ownContext: true});
  test(`one ${selection} analysis worker follows resolved script edges across project edits`, {tag:selection === 'standard' ? '@desktop-only' : '@mobile-only'}, async ({page}) => {
    if (selection === 'standard' && process.env.TOWER_TEST_WASM) {
      await page.context().route('**/tower.wasm', route => route.fulfill({path:process.env.TOWER_TEST_WASM, contentType:'application/wasm'}));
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
      const host = {path:'layers/host.tower',text:'import tower; import dynamic "./tasks/Order.FILE" as rules; fn total(): i32 { return rules.amount(); }'};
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
        host.text = 'import tower; import dynamic tasks.order; fn total(): i32 { return order.amount(); }';
        await request();
        leaf.path = 'layers/tasks/renamed.tower';
        await request();
        script.text = script.text.replace('import value;', 'import renamed;');
        await request();
        host.text = host.text.replace('import dynamic tasks.order;', 'import tasks.order as order;');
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
});

test('the editor marks dynamic import closures before startup and across selection and edits', {tag:'@desktop-only'}, async ({page}, info) => {
  await page.goto('/playground/');
  await page.locator('#file-tree button').first().waitFor({state:'visible'});
  await test.step('the editable script example calls its imported function', async () => {
    await page.locator('#project-kind').selectOption('example:script_import');
    await expect(page.locator('#execution-output')).toHaveText('1\n20\n4\n99\n');
    await expect(page.locator('#fast-output')).toHaveText('1\n20\n4\n99\n');
    await expect(page.locator('#llvm-output')).toHaveText('1\n20\n4\n99\n');
  });
  const fixture = new URL('../fixtures/script_closure/', import.meta.url);
  const builtins = (await savedProject(page)).builtins;
  const pathsInProject = ['main.tower','scripts/score.tower','scripts/divider.tower','scripts/offset.tower','scripts/bonus.tower','static_only.tower'];
  const files = await Promise.all(pathsInProject.map(async path => ({path, text: await readFile(new URL(path, fixture), 'utf8')})));
  const host = files[0].text;
  files[0].text = host.replace('import dynamic scripts.score;', 'import script scripts.score;');
  const project = newProject('Two scripts', builtins, files);
  project.stdin = 'P0';
  const marked = page.locator('#file-tree button').filter({has:page.getByText('dynamic',{exact:true})});
  const paths = () => marked.evaluateAll(buttons => buttons.map(b=>b.dataset.path).sort());
  const all = ['scripts/bonus.tower','scripts/divider.tower','scripts/offset.tower','scripts/score.tower'];
  const service = page.getByText('Script compiler services',{exact:false});
  await page.locator('#file').setInputFiles({name:'two.zip',mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect.poll(paths).toEqual(all);
  await expect(service).toHaveCount(1);
  await page.locator('#file-tree').scrollIntoViewIfNeeded();
  await page.screenshot({path:info.outputPath('before-guest.png')});
  // The recorder cannot replay a call with a pointer parameter. The program
  // runs without recording, and each pane says why.
  for (const id of ['execution','fast','llvm']) {
    await expect(page.locator('#'+id+'-output')).toHaveText('42\n');
    await expect(page.locator('#'+id+'-output')).toHaveAttribute('title',/^Calls not recorded · .*scalar parameters/);
  }
  await page.locator('#build-targets summary').click();
  await page.locator('#record-script').uncheck();
  await page.locator('#build-targets summary').click();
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
  const one = host.replace('import dynamic scripts.score;', 'import scripts.score as score;');
  await edit(one);
  await expect.poll(paths).toEqual(['scripts/bonus.tower','scripts/offset.tower']);
  await edit(one.replace('import dynamic scripts.bonus;', 'import scripts.bonus as bonus;'));
  await expect.poll(paths).toEqual([]);
  await expect(service).toHaveCount(0);
  for (const id of ['execution','fast','llvm']) await expect(page.locator('#'+id+'-output')).toHaveText('42\n');
});
test('unchanged saved example upgrades and an edited stdin project survives reopening', {tag:'@mobile-only'}, async ({page}, info) => {
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  // The stock example as browsers saved it, when its host still said
  // `import script`: its digest retires it, and loading upgrades an edited copy.
  const legacy = new URL('../../../scaffolding/examples/script_import/', import.meta.url);
  const files = await Promise.all(['browser_host.tower','scripts/score.tower','scripts/offset.tower'].map(async path =>
    ({path,text:(await readFile(new URL(path,legacy),'utf8')).replace('import dynamic scripts.score;','import script scripts.score;')})));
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
  files[2].text = files[2].text.replace('+ 5','+ 8') +
    '\n// import script keep;\ntoken Keep = /[/]import script keep;/;\nfn saved_text(): u8 { return comptime(*"import script keep;"); }\n';
  const start = Date.now();
  await seed();
  await expect(page.locator('#execution-output')).toHaveText('1\n20\n4\n99\n');
  await page.locator('#project-kind').selectOption({label:'Editable script (saved copy)'});
  // Recorded calls cannot follow stdin; the program runs without recording.
  for (const pane of ['execution-output','fast-output','llvm-output']) {
    await expect(page.locator('#'+pane)).toHaveText('24\n');
    await expect(page.locator('#'+pane)).toHaveAttribute('title',/^Calls not recorded · .*stdin/);
  }
  await info.attach('cold stdin fallback', {body:JSON.stringify({wallMs:Date.now()-start, status:await page.locator('#execution-output').getAttribute('title')})});
  await page.locator('#build-targets summary').click();
  await page.locator('#record-script').uncheck();
  await page.locator('#build-targets summary').click();
  for (const pane of ['execution-output','fast-output','llvm-output']) await expect(page.locator('#'+pane)).toHaveText('24\n');
  await page.locator('#program-input').fill('Q0');
  for (const pane of ['execution-output','fast-output','llvm-output']) await expect(page.locator('#'+pane)).toHaveText('25\n');
  files[0].text = files[0].text.replace('import script scripts.score;','import dynamic scripts.score;');
  expect((await savedProject(page)).files).toEqual(files);
});
