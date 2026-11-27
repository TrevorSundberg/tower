import {readSource} from './read_source.mjs';
import {test} from './tower_checks.mjs';
import {downloadOperations, editorOperations} from './editor_scenario.mjs';

test('Roku downloads optimized BrightScript, preserves comments and clears stale results', async ({scenario, page}) => {
  test.setTimeout(120000);
  let url;
  await scenario('roku_download', {
    ...editorOperations(page),
    ...downloadOperations(page),
    'install Roku source': path => page.addInitScript(source => {
      localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:true,c:true,roku:true}));
      localStorage.setItem('tower-playground-source-v1', source);
    }, readSource(path)),
    'save download URL': async selector => { url = await page.locator(selector).getAttribute('href'); },
    'URL fetch succeeded': () => page.evaluate(async url => {
      try { await fetch(url); return true; } catch { return false; }
    }, url),
  });
});
