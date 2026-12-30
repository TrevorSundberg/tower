import {writeFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {newProject} from '../../src/projects.mjs';
import {revealDiagnostics, savedProject} from './project-helpers.mjs';
import {expectRows, openTemporalFixture} from './temporal-rows.mjs';

async function openArchiveEditor(page) {
  await page.goto('/playground/');
  // The selected project's files and builtins are ready before its diagnostics.
  await page.locator('#file-tree button').first().waitFor({state:'visible'});
}

test('byte edits report actual callback entries and fresh runs', async ({page, isMobile}, info) => {
  test.setTimeout(150000);
  await page.goto('/playground/');
  await openTemporalFixture(page, 'byte_inspector', ['byte_project.tower','browser.tower'], 'A');
  const input = page.locator('#program-input');
  const output = page.locator('#project-output');
  const inspect = (mode, first, low, hex, size, [a,b,c,d]) => expectRows(page, mode, [
    ['First byte', first, a], ['Low four bits', low, b], ['Hex digit', hex, c, String.fromCharCode(hex)], ['Byte count', size, d],
  ]);
  await expect(input).toHaveValue('A');
  await inspect('Initial', 65, 1, 49, 1, [1,1,1,1]);
  await input.fill('Q');
  await inspect('Retained', 81, 1, 49, 1, [1,1,0,0]);
  await page.screenshot({path:info.outputPath('same-value-cutoff.png')});
  await input.fill('é'.repeat(16) + 'X');
  await expect(output).toContainText('UTF-8 byte capacity');
  await input.fill('Q');
  await inspect('Retained', 81, 1, 49, 1, [0,0,0,0]);
  await page.emulateMedia({reducedMotion:'reduce'});
  await input.fill('Zé');
  await inspect('Retained', 90, 10, 65, 3, [1,1,1,1]);
  if (isMobile) {
    await test.step('reopen the byte archive with the saved UTF-8 input', async () => {
      await page.reload();
      await expect(input).toHaveValue('Zé');
      await inspect('Initial', 90, 10, 65, 3, [1,1,1,1]);
    });
  }
  expect(await output.locator('[data-temporal-row]').first().evaluate(row => getComputedStyle(row).animationName)).toBe('none');
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
});

test('import edits update the retained compiler and restart stdout at guest entry', {tag:'@mobile-only'}, async ({page}, info) => {
  test.setTimeout(90000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const helper = n => `import tower; fn fare(): i32 { return ${n}; }`;
  await openArchiveEditor(page);
  const project = newProject('Import receipt', (await savedProject(page)).builtins, [
      {path:'main.tower',text:'import tower; import helper; print(fare()); print(7);'},
      {path:'helper.tower',text:helper(17)},
  ]);
  await page.locator('#file').setInputFiles({name:'import.zip',mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  const output = page.locator('#execution-output');
  const status = page.locator('#execution-status');
  const compiler = page.locator('#compiler-inputs'), guest = page.locator('#guest-run');
  await expect(page.locator('#filename')).toHaveText('main.tower');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(output).toHaveText('17\n7\n');
  await expect(status).toContainText('Finished');
  await page.locator('#file-tree [data-path="helper.tower"]').click();
  await expect(status).toContainText('Finished');
  async function edit(text) {
    await page.locator('#editor').click({position:{x:50,y:15}});
    await page.keyboard.press('ControlOrMeta+a'); await page.keyboard.insertText(text);
    await revealDiagnostics(page);
  }
  await edit(helper(29));
  await expect(output).toHaveText('29\n7\n');
  await expect(compiler).toContainText('retained module environment · 1 source upload');
  await expect(guest).toContainText('Guest · finished');
  await expect(status).toContainText('Finished');
  await page.locator('#execute').click();
  await expect(compiler).toContainText('0 source uploads (0 bytes)');
  await expect(page.locator('#wasm-build')).toContainText('Reused executable');
  await expect(status).toContainText('Finished');
  await expect(output).toHaveText('29\n7\n');
  await edit(helper('missing'));
  await expect(status).toContainText('Failed');
  await expect(output).toBeEmpty();
  await expect(guest).toHaveText('Guest · compile failed before entry');
  await edit(helper(42));
  await expect(output).toHaveText('42\n7\n');
  await expect(page.locator('#llvm-output')).toHaveText('42\n7\n');
  await expect(status).toContainText('backends match');
  await page.locator('#timing-details summary').click();
  await page.screenshot({path:info.outputPath('repaired-import.png')});
  expect(errors).toEqual([]);
});

test('ordinary script calls publish ordered stdout per engine', {tag:'@mobile-only'}, async ({page}, info) => {
  test.setTimeout(180000);
  await page.goto('/playground/');
  await page.locator('#project-kind').selectOption('example:script_import');
  const outputs = ['execution-output','fast-output','llvm-output'];
  const receipts = [];
  const check = async (text, entries) => {
    for (const id of outputs) {
      const out = page.locator('#' + id);
      await expect(out).toHaveText(text,{timeout:45000});
      await expect(out.locator('span').nth(1)).toHaveAttribute('data-entries', String(entries));
      receipts.push(await out.evaluate(panel => ({
        engine:panel.id,generation:panel.dataset.generation,stdout:panel.textContent,
        rows:Array.from(panel.children, row => ({...row.dataset,stdout:row.textContent})),
      })));
    }
  };
  await check('1\n20\n4\n99\n',5);
  await expect(page.locator('#wasm-build')).toContainText('Loaded packaged executable');
  const downloads = await page.evaluate(async () => {
    const bytes = async id => new Uint8Array(await (await fetch(document.getElementById(id).href)).arrayBuffer());
    const wasm = await WebAssembly.compile(await bytes('llvm-download'));
    const bytecode = await bytes('fast-download');
    return {imports:WebAssembly.Module.imports(wasm).map(x => x.name), bytecodeHasHooks:new TextDecoder().decode(bytecode).includes('tower_script_row')};
  });
  expect(downloads.imports).toContain('print');
  expect(downloads.imports.join(' ')).not.toContain('tower_script_');
  expect(downloads.bytecodeHasHooks).toBe(false);
  await page.evaluate(ids => window.originalPrints = ids.map(id => document.getElementById(id).firstChild),outputs);
  await page.locator('#file-tree button[data-path="scripts/points.tower"]').click();
  async function edit(condition, bonus) {
    await page.locator('#editor').click({position:{x:50,y:15}});
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText('import tower; fn points(round:i32):i32 { if round == '+condition+
      ' { print(20); return '+bonus+'; } return 1; }');
    await revealDiagnostics(page);
  }
  await edit(0,4); await check('1\n20\n6\n99\n',5);
  for (const id of outputs)
    await expect.poll(() => page.locator('#'+id+' mark').allTextContents()).toEqual(['20\n6\n']);
  await expect(page.locator('#editor [data-trace-start]').first()).toBeVisible();
  await expect(page.locator('#source-trace')).toBeHidden();
  await edit(9,4); await check('1\n3\n99\n',5);
  await edit(1,'missing');
  await expect(page.locator('#execution-status')).toContainText('Failed');
  await check('1\n3\n99\n',5);
  await edit(1,2); await check('1\n20\n4\n99\n',5);
  expect(await page.evaluate(ids => ids.every((id,i) =>
    document.getElementById(id).firstChild === window.originalPrints[i]),outputs)).toBe(true);
  for (const id of outputs) await expect(page.locator('#'+id+' span').first()).toHaveAttribute('data-reused','true');
  await page.locator('#execute').click();
  for (const id of outputs) await expect(page.locator('#'+id+' span').first()).toHaveAttribute('data-entries','1');
  await check('1\n20\n4\n99\n',5);
  await writeFile(info.outputPath('script-generations.json'),JSON.stringify(receipts,null,2));
});

test('script input cache tracks the imported closure of an archived project', {tag:'@desktop-only'}, async ({page}) => {
  await openArchiveEditor(page);
  const project = newProject('Invoice', (await savedProject(page)).builtins, [
    {path:'invoice.tower',text:'import tower; import dynamic cost; print(9); print(cost.cost(3));'},
    {path:'cost.tower',text:'import tower; fn cost(n:i32):i32 { return n * 2; }'},
    {path:'unused.tower',text:'import tower;'},
  ]);
  await page.locator('#file').setInputFiles({name:'invoice.zip',mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  const outputs = ['execution-output','fast-output','llvm-output'];
  const check = async (value, calls) => {
    for (const id of outputs) {
      const out = page.locator('#' + id);
      await expect(out).toHaveText('9\n' + value + '\n');
      await expect(out.locator('span').last()).toHaveAttribute('data-entries',String(calls));
    }
  };
  // ZIP selection precedes the first compilation of the imported scripts.
  await expect(page.locator('#filename')).toHaveText('invoice.tower');
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', {timeout:30000});
  await check(6,1);
  async function edit(path,text) {
    await page.locator('#file-tree button[data-path="'+path+'"]').click();
    await page.locator('#editor').click({position:{x:50,y:15}});
    await page.keyboard.press('ControlOrMeta+a'); await page.keyboard.insertText(text);
    await revealDiagnostics(page);
  }
  await edit('unused.tower','import tower; fn extra():i32 { return 7; }');
  await expect(page.locator('#compiler-inputs')).toContainText('reused checked script inputs');
  await check(6,0);
  await edit('cost.tower','import tower; fn cost(n:i32):i32 { print(88); return n / (n - 3); }');
  await expect(page.locator('#execution-status')).toContainText('Failed');
  await check(6,0);
  await edit('cost.tower','import tower; fn cost(n:i32):i32 { return n * 5; }');
  await check(15,1);
});
