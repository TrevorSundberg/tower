import {readFile} from 'node:fs/promises';
import {test, expect} from './worker-lifecycle.mjs';
import {outputText} from './output-text.mjs';
import {savedProject, revealDiagnostics, expectGraphWork, expectBackendReceipts} from './project-helpers.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {newProject} from '../../src/projects.mjs';

const panes = ['execution-output','fast-output','llvm-output'];

test('picker and reopened ZIP replace script and stream receipts in each pane', async ({page}, info) => {
  await page.goto('/playground/');
  const picker = page.locator('#project-kind');
  const observations = [];
  async function checkScript() {
    for (const id of panes) {
      const pane = page.locator('#'+id);
      await expect(pane).toHaveJSProperty('textContent','1\n20\n4\n99\n');
      expect(await pane.getAttribute('data-stream')).toBeNull();
      const entries = await pane.locator(':scope > span').evaluateAll(rows => rows.map(row => Number(row.dataset.entries)));
      expect(entries).toEqual([1,5,0]);
      observations.push({id,entries});
    }
  }
  async function checkStream(text, mode) {
    for (const id of panes) {
      const pane = page.locator('#'+id);
      // The first pane also waits for the cold worker and the initial build.
      await expect(pane).toHaveJSProperty('textContent',Buffer.from(text).toString('base64'),
        observations.length ? {} : {timeout:20000});
      expect(await pane.getAttribute('data-generation')).toBeNull();
      if (id === 'execution-output') {
        const receipt = async () => JSON.parse(await pane.getAttribute('data-stream'));
        await expect.poll(receipt).toMatchObject({executionMode:mode});
        expectGraphWork(await receipt(),mode);
        observations.push({id,text,receipt:await receipt()});
      }
    }
    await expectBackendReceipts(page);
  }
  await picker.selectOption('example:base64');
  await checkStream('catdogx','fresh');
  await page.locator('#program-input').fill('catdogxy');
  await checkStream('catdogxy','repair');
  const download = page.waitForEvent('download');
  await page.locator('#save').click();
  const archive = await download;
  await picker.selectOption('example:script_import');
  await checkScript();
  await page.locator('#file').setInputFiles({name:archive.suggestedFilename(),mimeType:'application/zip',
    buffer:await readFile(await archive.path())});
  await checkStream('catdogxy','fresh');
  await page.locator('#execute').click();
  await checkStream('catdogxy','noop');
  await picker.selectOption('example:script_import');
  await checkScript();
  await info.attach('protocols.json',{body:JSON.stringify(observations),contentType:'application/json'});
});

test('editing an imported helper replays only rows that called it', {tag:'@mobile-only'}, async ({page}, info) => {
  test.setTimeout(60000);
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  const base = new URL('../../../scaffolding/tests/script_program/', import.meta.url);
  const paths = ['program.tower','imports/first.tower','imports/second.tower','imports/bonus.tower','imports/dormant.tower'];
  const files = await Promise.all(paths.map(async path => ({path,text:await readFile(new URL(path,base),'utf8')})));
  files[0].text = files[0].text.replace('import imports.second;', 'import dynamic imports.second;')
    .replace(' + second(i)', ' + second.second(i)');
  const project = newProject('Helper reads',(await savedProject(page)).builtins,files);
  project.temporalInput = true; // An archived stdin project can acquire a dynamic import.
  await page.locator('#file').setInputFiles({name:'helpers.zip',mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  // Import starts a fresh run. The first pane can publish before its peers.
  await expect(page.locator('#filename')).toHaveText('program.tower');
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match',{timeout:30000});
  const results = [];
  const check = async (stdout, counts) => {
    for (const id of panes) {
      const pane = page.locator('#'+id);
      await expect(pane).toHaveJSProperty('textContent',stdout);
      const entries = () => pane.locator(':scope > span').evaluateAll(rows => rows.map(row => Number(row.dataset.entries)));
      await expect.poll(entries).toEqual(counts);
      results.push({id,stdout,counts,generation:await pane.getAttribute('data-generation')});
    }
  };
  const edit = async (path, old, next) => {
    const source = files.find(f => f.path === path).text;
    expect(source).toContain(old);
    await page.locator('#file-tree button[data-path="'+path+'"]').click();
    const editor = page.getByRole('textbox',{name:'Tower source'});
    await editor.click(); await editor.press('ControlOrMeta+a');
    await page.keyboard.insertText(source.replace(old,next));
    await revealDiagnostics(page);
  };
  await check('10\n21\n7\n9\n',[1,5,1]);
  const originalFoundation = await outputText(page,'core-instructions');
  await edit('imports/dormant.tower','x + 7','x + 5');
  // The unchanged stdout could still belong to file selection before the edit.
  await expect.poll(() => outputText(page,'core-instructions')).not.toBe(originalFoundation);
  await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  await check('10\n21\n7\n9\n',[0,0,0]);
  await edit('imports/bonus.tower','x + 2','x + 4');
  await check('10\n21\n9\n9\n',[0,5,0]);
  const targets = page.locator('#build-targets summary');
  await targets.click();
  await page.locator('#record-script').uncheck();
  await targets.click();
  for (const id of panes) {
    const pane = page.locator('#'+id);
    if (id === 'execution-output') {
      await expect(pane).toHaveAttribute('title',/^Whole-program temporal/);
      expectGraphWork(JSON.parse(await pane.getAttribute('data-stream')),'fresh');
      // All three panes can still show the recorded run's stdout during this transition.
      await expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
    }
    await expect(pane).toHaveJSProperty('textContent','10\n21\n9\n9\n');
    await expect(pane).not.toHaveAttribute('data-generation', /.*/);
  }
  await expectBackendReceipts(page);
  await targets.click();
  await page.locator('#record-script').check();
  await targets.click();
  await check('10\n21\n9\n9\n',[1,5,1]);
  for (const id of panes) expect(await page.locator('#'+id).getAttribute('title')).toBeNull();
  await info.attach('helper-reads.json',{body:JSON.stringify(results),contentType:'application/json'});
});
