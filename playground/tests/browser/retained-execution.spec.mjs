import {test, expect} from './worker-lifecycle.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {newProject} from '../../src/projects.mjs';
import {revealDiagnostics, savedProject} from './project-helpers.mjs';

test('byte edits report actual callback entries and fresh runs', async ({page}, info) => {
  await page.goto('/byte_inspector/');
  const input = page.getByLabel('Text to inspect');
  const receipt = page.getByRole('status');
  const rows = page.locator('tbody tr');
  const entries = () => rows.locator('td:nth-child(3)').allTextContents();
  const values = () => rows.locator('td:nth-child(2)').allTextContents();
  async function apply(text, count) {
    await input.fill(text);
    await page.getByRole('button', {name:'Apply edit'}).click();
    await expect(receipt).toHaveText('Retained history · ' + count + ' callback entries');
  }
  await expect(receipt).toHaveText('Fresh history · 4 callback entries');
  expect(await entries()).toEqual(['1','1','1','1']);
  await apply('Q', 2);
  expect(await values()).toEqual(['81','1','1','1']);
  expect(await entries()).toEqual(['2','2','1','1']);
  expect(await rows.locator('td:last-child').allTextContents()).toEqual([
    'Replayed · changed', 'Replayed · same value', 'Skipped', 'Skipped']);
  await page.screenshot({path:info.outputPath('same-value-cutoff.png')});
  await input.fill('X'.repeat(33));
  await page.getByRole('button', {name:'Apply edit'}).click();
  await expect(receipt).toContainText('Input exceeds the byte limit');
  await apply('Q', 0);
  expect(await entries()).toEqual(['2','2','1','1']);
  await apply('Zé', 4);
  expect(await values()).toEqual(['90','10','A','3']);
  expect(await entries()).toEqual(['3','3','2','2']);
  await page.emulateMedia({reducedMotion:'reduce'});
  await page.getByRole('button',{name:'Run fresh'}).click();
  await expect(receipt).toHaveText('Fresh history · 4 callback entries');
  expect(await entries()).toEqual(['1','1','1','1']);
  expect(await values()).toEqual(['90','10','A','3']);
  expect(await rows.first().evaluate(row => getComputedStyle(row).animationName)).toBe('none');
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
});

test('import edits update the retained compiler and restart stdout at guest entry', async ({page}, info) => {
  test.setTimeout(90000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const helper = n => `import tower; fn fare(): i32 { return ${n}; }`;
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  const project = newProject('Import receipt', (await savedProject(page)).builtins, [
      {path:'main.tower',text:'import tower; import helper; print(fare()); print(7);'},
      {path:'helper.tower',text:helper(17)},
  ]);
  await page.locator('#file').setInputFiles({name:'import.zip',mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  const output = page.locator('#execution-output');
  const status = page.locator('#execution-status');
  const compiler = page.locator('#compiler-inputs'), guest = page.locator('#guest-run');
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

test('file tree marks only targets of checked script descriptors', async ({page}) => {
  test.setTimeout(90000);
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  const host = 'import library.script_import;\nscript import "scripts/score.tower" as score;\n';
  const project = newProject('Script imports', (await savedProject(page)).builtins, [
    {path:'main.tower',text:'import tower; import descriptors; print(42);'},
    {path:'descriptors.tower',text:host},
    {path:'scripts/score.tower',text:'import tower; export fn script_entry(bytes:u8*):usize { return 7; }'},
    {path:'score.tower',text:'import tower;'},
  ]);
  await page.locator('#file').setInputFiles({name:'script.zip',mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  const badge = path => page.locator('#file-tree button[data-path="' + path + '"] span');
  await expect(badge('scripts/score.tower')).toHaveText('script');
  await expect(badge('score.tower')).toHaveCount(0);
  await expect(page.locator('#execution-output')).toHaveText('42\n');
  const script = page.locator('#file-tree button[data-path="scripts/score.tower"]');
  await script.click();
  await expect(page.locator('#script-source-status')).toContainText('0 file updates');
  await replace(project.files[2].text.replace('return 7', 'return 9'));
  await expect(page.locator('#script-source-status')).toContainText('1 file update · 1 changed range');
  await expect(page.locator('#execution-status')).toContainText('ordinary stdout retained');
  await expect(page.locator('#execution-output')).toHaveText('42\n');
  await page.locator('#file-tree button[data-path="descriptors.tower"]').click();
  await expect(page.locator('#status')).toContainText('Complete');
  async function replace(text) {
    await page.locator('#editor').click({position:{x:50,y:15}});
    await page.keyboard.press('ControlOrMeta+a'); await page.keyboard.insertText(text);
    await revealDiagnostics(page);
  }
  await replace('import tower; var label: u8* = "scripts/score.tower";');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(badge('scripts/score.tower')).toHaveCount(0);
  await replace(host.replace('scripts/score', 'score'));
  await expect(badge('score.tower')).toHaveText('script');
  await expect(badge('scripts/score.tower')).toHaveCount(0);
});

test('checked script generations publish after VFS edits and preserve ordinary host effects', async ({page}, info) => {
  test.setTimeout(120000);
  const pageErrors = [];
  page.on('pageerror', error => pageErrors.push(error.message));
  await page.goto('/');
  await page.locator('#project-kind').selectOption('example:script_import');
  const host = page.locator('#execution-output'), guest = page.locator('#script-result');
  const input = page.getByLabel('UTF-8 input');
  const load = page.getByRole('button',{name:'Load script'});
  const apply = page.getByRole('button',{name:'Apply input'});
  const fresh = page.getByRole('button',{name:'Run script fresh'});
  await expect(host).toHaveText('Host started\n');
  await expect(page.locator('#execution-status')).toContainText('Finished');
  // Hold the actual committed text node. Replacing stdout with identical text
  // following a second ordinary host invocation must fail this check.
  await host.evaluate(el => {window.committedHostLine = el.firstChild;});
  await load.click();
  await expect(guest).toHaveText('Recorded · generation 1 · value 21 · 1 guest entry · 1 compilation');
  await load.click();
  await expect(guest).toHaveText('Reused · generation 1 · value 21 · 0 guest entries · 1 compilation');
  await input.fill('P1'); await apply.click();
  await expect(guest).toHaveText('Input repair · generation 1 · value 21 · 0 guest entries · 1 compilation');
  await input.fill('Q1'); await apply.click();
  await expect(guest).toHaveText('Input repair · generation 1 · value 22 · 1 guest entry · 1 compilation');
  await input.fill('P0'); await fresh.click();
  await expect(guest).toHaveText('Fresh · generation 1 · value 21 · 1 guest entry · 1 compilation');
  await input.fill('Q1'); await apply.click();
  await expect(guest).toHaveText('Input repair · generation 1 · value 22 · 0 guest entries · 1 compilation');
  const open = path => page.locator('#file-tree button[data-path="' + path + '"]').click();
  async function write(text) {
    await page.locator('#editor').click({position:{x:50,y:15}});
    await page.keyboard.press('ControlOrMeta+a'); await page.keyboard.insertText(text);
    await revealDiagnostics(page);
  }
  await open('scripts/offset.tower');
  const offset = n => 'import tower; fn offset(value:u8):usize { return convert(usize,value) + '+n+'; }';
  await write(offset(8));
  await expect(guest).toHaveText('Recorded · generation 2 · value 25 · 1 guest entry · 2 compilations');
  await open('scripts/score.tower');
  const score = 'import tower; import offset; export fn script_entry(bytes:u8*):usize { return offset(bytes[0] & 31); }';
  await write(score.replace('return offset','print(7); return offset'));
  await expect(guest).toContainText('Script recording refused');
  await expect(guest).toContainText('generation 2 · value 25 · 1 guest entry · 3 compilations');
  await write(score.replace('return offset','print(8); return offset'));
  await expect(guest).toContainText('Script recording refused');
  await expect(guest).toContainText('generation 2 · value 25 · 1 guest entry · 4 compilations');
  expect(await host.evaluate(el => el.firstChild === window.committedHostLine && el.childNodes.length === 1)).toBe(true);
  await expect(host).toHaveText('Host started\n');
  await input.fill('R1'); await apply.click();
  await expect(guest).toHaveText('Input repair · generation 2 · value 26 · 1 guest entry · 4 compilations');
  await write(score.replace('offset(bytes','missing(bytes'));
  await expect(guest).toContainText('missing');
  await expect(guest).toContainText('generation 2 · value 26 · 0 guest entries · 5 compilations');
  await write('import tower; export fn script_entry(bytes:u32*):usize { return 9; }');
  await expect(guest).toContainText('Expected export fn script_entry(bytes: u8*): usize');
  await expect(guest).toContainText('generation 2 · value 26 · 0 guest entries · 6 compilations');
  await write(score);
  await expect(guest).toHaveText('Reused · generation 2 · value 26 · 0 guest entries · 7 compilations');
  expect(await host.evaluate(el => el.firstChild === window.committedHostLine)).toBe(true);
  await open('scripts/offset.tower');
  const marked = note => offset(8).replace('fn offset', note + '\nfn offset');
  for (const [index,note] of ['// A','// B','// changed length and location'].entries()) {
    await write(marked(note));
    await expect(guest).toHaveText(`Reused · generation 2 · value 26 · 0 guest entries · ${8+index} compilations`);
  }
  // R & 31 is 18. Both operations give 26. On X (24), XOR gives 16.
  await write(marked('// changed length and location').replace('+ 8','^ 8'));
  await expect(guest).toHaveText('Recorded · generation 5 · value 26 · 1 guest entry · 11 compilations');
  await input.fill('X1'); await apply.click();
  await expect(guest).toHaveText('Input repair · generation 5 · value 16 · 1 guest entry · 11 compilations');
  expect(await host.evaluate(el => el.firstChild === window.committedHostLine && el.childNodes.length === 1)).toBe(true);
  await input.fill('R1'); await apply.click();
  await write(offset(8));
  await expect(guest).toHaveText('Recorded · generation 6 · value 26 · 1 guest entry · 12 compilations');
  await page.screenshot({path:info.outputPath('script-repaired.png')});
  await open('browser_host.tower');
  await write('import library.script_import; script import "scripts/score.tower" as score; print(77);');
  await expect(host).toHaveText('77\n');
  expect(await host.evaluate(el => el.firstChild === window.committedHostLine)).toBe(false);
  await write('import library.script_import; import scripts.offset; script import "scripts/score.tower" as score; print(offset(2));');
  await expect(host).toHaveText('10\n');
  await open('scripts/offset.tower');
  await write(offset(9));
  await expect(guest).toHaveText('Recorded · generation 7 · value 27 · 1 guest entry · 13 compilations');
  await expect(host).toHaveText('11\n');
  // The ordinary editor observes locations even when the guest retains its last image.
  for (const [prefix,line] of [['',2],['// moved diagnostic\n',3]]) {
    await write('import tower;\n' + prefix + '@');
    await expect(page.locator('#editor-error')).toContainText('scripts/offset.tower:' + line + ':');
  }
  expect(pageErrors).toEqual([]);
});
