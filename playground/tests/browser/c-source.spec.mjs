import {readSource} from './read_source.mjs';
import {test} from './tower_checks.mjs';
import {downloadOperations, editorOperations} from './editor_scenario.mjs';

test('C is optional, ordered, highlighted, downloadable and obeys shared options', async ({scenario, page}) => {
  test.setTimeout(120000);
  await scenario('c_source_options', {
    ...editorOperations(page),
    ...downloadOperations(page),
    'install optional C': path => page.addInitScript(source => {
      if (sessionStorage.getItem('c-test-initialized')) return;
      sessionStorage.setItem('c-test-initialized', '1');
      localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:true}));
      localStorage.setItem('tower-playground-source-v1', source);
    }, readSource(path)),
    'column order': selector => page.locator(selector).evaluateAll(nodes => nodes.map(node => node.id).join(' ')),
  });
});

test('increment comments survive C downloads and remain visible when scrolled into view', async ({scenario, page}) => {
  test.setTimeout(120000);
  let line;
  await scenario('c_source_comments', {
    ...editorOperations(page),
    ...downloadOperations(page),
    'install C options': () => page.addInitScript(() => {
      localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:true,c:true}));
      localStorage.setItem('tower-optimize-v1', 'false');
      localStorage.setItem('tower-comments-v1', 'true');
    }),
    'scroll to C line': async note => {
      await page.locator('#c-disassembly .cm-content').evaluate((element, note) => {
        const view = element.cmView.rootView.view;
        view.dispatch({selection:{anchor:view.state.doc.toString().indexOf(note)}, scrollIntoView:true});
      }, note);
      line = page.locator('#c-disassembly .cm-line').filter({hasText:note});
      await line.scrollIntoViewIfNeeded();
    },
    line: () => line,
    'line comments': () => async () => (await line.locator('.tw-comment').allTextContents()).join(''),
  });
});
