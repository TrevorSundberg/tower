import {test} from './tower_checks.mjs';
import {editorOperations} from './editor_scenario.mjs';
import {readSource} from './read_source.mjs';

test('struct milestone executes automatically in both workers and round-trips visibly', async ({scenario, page}, info) => {
  const errors = [];
  await scenario('structs_roundtrip', {
    ...editorOperations(page, info),
    'record page errors': () => page.on('pageerror', error => errors.push(error.message)),
    errors: () => errors,
    'document fits viewport': () => page.evaluate(() =>
      document.documentElement.scrollHeight <= innerHeight && document.documentElement.scrollWidth <= innerWidth),
  });
});

test('field and pointer type mistakes are inline, compared, and recover on edits', async ({scenario, page}, info) => {
  await scenario('structs_diagnostics', editorOperations(page, info));
});

test('an untouched saved baseline upgrades while a customized foundation stays in use', async ({scenario, page, request}) => {
  let bundled, recordRule, reopened;
  await scenario('structs_saved_baseline', {
    'install saved baseline': path => page.addInitScript(source => {
      if (!localStorage.getItem('foundation-upgrade-test')) {
        localStorage.setItem('tower-playground-foundation-v1', 'old bundled module');
        localStorage.setItem('tower-playground-foundation-base-v1', 'old bundled module');
        localStorage.removeItem('tower-project-migrated-v1');
        localStorage.setItem('tower-playground-source-v1', source);
        localStorage.setItem('foundation-upgrade-test', 'set');
      }
    }, readSource(path)),
    'fetch baseline': async url => { bundled = await (await request.get(url)).text(); },
    'read record rule': path => { recordRule = readSource(path); },
    'save customized baseline': path => page.evaluate(({bundled, recordRule, source}) => {
      localStorage.setItem('tower-playground-foundation-base-v1', bundled);
      localStorage.setItem('tower-playground-foundation-v1', bundled + recordRule);
      localStorage.removeItem('tower-project-migrated-v1');
      localStorage.setItem('tower-playground-source-v1', source);
      localStorage.removeItem('tower-playground-document-v1');
    }, {bundled, recordRule, source:readSource(path)}),
    // Navigating the first page would persist its open buffers on pagehide.
    'new page': async () => { reopened = await page.context().newPage(); },
    'goto new page': url => reopened.goto(url),
    'new page locator': selector => reopened.locator(selector),
    'close new page': () => reopened.close(),
  });
});
