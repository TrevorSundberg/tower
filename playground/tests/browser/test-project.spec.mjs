import {test} from './worker-lifecycle.mjs';
import {pageSteps} from './tower_checks.mjs';
import {editorOperations} from './editor_scenario.mjs';
import {savedProject} from './project-helpers.mjs';

for (const [width, entry] of [[1, 'test_project_portable'], [4, 'test_project_shared']]) {
  test('Tests project uses the selected modules in the editor at width ' + width, async ({checks, browser, baseURL}, info) => {
    test.setTimeout(180000);
    let context, page, resolve, worker, selection;
    try {
      await checks(entry, async step => {
        if (step.phase !== 'open context') return resolve(step);
        context = await browser.newContext({serviceWorkers:step.argument});
        page = await context.newPage();
        resolve = pageSteps(page, {
          ...editorOperations(page, info),
          'initial storage': settings => page.addInitScript(entries => {
            for (const [name, value] of Object.entries(entries)) localStorage.setItem(name, value);
          }, JSON.parse(settings)),
          goto: path => page.goto(new URL(path, baseURL).href),
          crossOriginIsolated: () => page.evaluate(() => crossOriginIsolated),
          'execution worker': suffix => worker = page.workers().find(w => w.url().endsWith(suffix)),
          'accept dialog': name => page.once('dialog', dialog => dialog.accept(name)),
          'click text': text => page.getByText(text, {exact:true}).click(),
          'fill suffix': value => page.locator('#test-suffix').fill(value),
          selection: async () => selection = await page.locator('#editor .cm-content').evaluate(element => {
            const {doc, selection} = element.cmView.rootView.view.state;
            const {from, to} = selection.main;
            return {line:doc.lineAt(from).number, column:from - doc.lineAt(from).from + 1, text:doc.sliceString(from, to)};
          }),
          'selection.text': () => selection.text,
          // Dispatch both clicks before the page can receive the queued worker reply.
          'click together': selectors => page.evaluate(list => {
            for (const selector of list) document.querySelector(selector).click();
          }, JSON.parse(selectors)),
          'saved suffix': () => async () => (await savedProject(page))?.testSuffix,
        });
      }, {workers: () => ({actual:page.workers(), reference:worker})});
    } finally {
      try {
        if (page) await info.attach('editor state', {body:JSON.stringify(await page.locator('body').innerText()), contentType:'text/plain'});
      } finally { await context?.close(); }
    }
  });
}
