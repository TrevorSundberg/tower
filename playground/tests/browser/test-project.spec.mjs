import {test} from './worker-lifecycle.mjs';
import {outputText} from './output-text.mjs';
import {savedProject, selectDocument} from './project-helpers.mjs';

for (const [width, serviceWorkers] of [[1, 'block'], [4, 'allow']]) {
  test('Tests project uses the selected modules in the editor at width ' + width, async ({observations, browser, baseURL}, info) => {
    test.setTimeout(180000);
  const observe = observations(width === 1 ? 'test_project_portable' : 'test_project_shared');
    const context = await browser.newContext({serviceWorkers});
    const page = await context.newPage();
    try {
      await page.addInitScript(() => {
        localStorage.setItem('tower-auto-execute-v1', 'false');
        localStorage.setItem('tower-build-targets-v3', '{"wasm":true}');
      });
      await page.goto(baseURL);
      await page.locator('#project-kind').selectOption('example:tests');
      await observe("crossOriginIsolated", await page.evaluate(() => crossOriginIsolated));
      const status = page.locator('#execution-status');
      const run = async button => {
        await page.locator(button).click();
        await observe("status", status, {timeout:45000});
      };
      const select = name => selectDocument(page, name);
      const edit = async (from, to) => {
        const text = await outputText(page, 'editor');
        await observe("text", text, {reference:from});
        const editor = page.getByRole('textbox', {name:'Tower source'});
        await editor.click(); await editor.press('ControlOrMeta+a');
        await page.keyboard.insertText(text.replace(from, to));
      };
      const rename = async name => {
        page.once('dialog', dialog => dialog.accept(name));
        await page.locator('#rename-file').click();
        await observe("#filename", page.locator('#filename'), {reference:name});
      };
      await page.locator('#build-targets summary').click();
      await page.locator('#target-wasm').uncheck();
      await page.locator('#target-fast').uncheck();
      await page.locator('#build-targets summary').click();
      await run('#execute');
      await observe("#execution-output", page.locator('#execution-output'));
      await run('#run-tests');
      const worker = page.workers().find(worker => worker.url().endsWith('/execution-worker.js'));
      await observe("worker", worker);
      await select('score.tower');
      await run('#run-tests');
      await select('score_test.tower');
      await run('#run-tests');
      await edit('per_player == 21', 'per_player == 22');
      await select('main.tower');
      await run('#run-tests');
      const location = page.locator('#test-location');
      await observe("location", location);
      await location.click();
      await observe("#filename", page.locator('#filename'));
      const selection = await page.locator('#editor .cm-content').evaluate(element => {
        const {doc, selection} = element.cmView.rootView.view.state;
        const {from, to} = selection.main;
        return {line:doc.lineAt(from).number, column:from - doc.lineAt(from).from + 1, text:doc.sliceString(from,to)};
      });
      await observe("selection", selection);
      await observe("selection.text", selection.text);
      await edit('per_player == 22', 'per_player == 21');
      await run('#run-tests');
      await observe("workers", page.workers(), {reference:worker});
      await rename('score_spec.tower');
      await select('score.tower');
      await run('#run-tests');
      await page.getByText('Test settings', {exact:true}).click();
      await page.locator('#test-suffix').fill('_spec.tower');
      await run('#run-tests');
      await select('score_spec.tower');
      await run('#run-tests');
      await select('test_points.tower');
      await rename('missing.tower');
      await select('main.tower');
      await run('#execute');
      await observe("#execution-output", page.locator('#execution-output'));
      await run('#run-tests');
      await select('missing.tower');
      await rename('test_points.tower');
      await select('main.tower');
      await run('#run-tests');
      await observe("workers", page.workers(), {reference:worker});
      // Cancel from the page before its queued worker reply can be delivered.
      await page.evaluate(() => {
        document.getElementById('run-tests').click();
        document.getElementById('cancel-execution').click();
      });
      await observe("status", status);
      await run('#run-tests');
      await observe("savedProject.testSuffix", async () => (await savedProject(page))?.testSuffix);
      await page.reload();
      await observe("#project-kind", page.locator('#project-kind'));
      await observe("#test-suffix", page.locator('#test-suffix'));
      await run('#run-tests');
    } finally {
      await info.attach('editor state', {body:JSON.stringify(await page.locator('body').innerText()), contentType:'text/plain'});
      await context.close();
    }
  });
}
