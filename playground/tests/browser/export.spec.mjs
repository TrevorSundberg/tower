import {editorOperations, downloadOperations, pageObservations} from './editor_scenario.mjs';
import {outputText} from './output-text.mjs';
import {selectDocument} from './project-helpers.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';

async function runExport(entry, scenario, page, info) {
  let workers, pattern, key, href, closed;
  const targetWorkers = () => page.workers().filter(w => w.url().includes(pattern));
  const target = suffix => page.locator('#' + key + suffix);
  const downloads = downloadOperations(page);
  await scenario(entry, {
    ...editorOperations(page, info), ...pageObservations(page), ...downloads,
    widths: selector => page.locator(selector).evaluateAll(items => {
      const widths = items.map(x => x.getBoundingClientRect().width);
      return Math.max(...widths) - Math.min(...widths);
    }),
    'remember target workers': value => { pattern = value; workers = targetWorkers(); },
    workers: () => workers,
    'hold cross response': () => workers[0].evaluate(()=>{
      const fetch=self.fetch.bind(self);
      self.fetch=async(...args)=>{
        const response=await fetch(...args);
        if(new URL(response.url).pathname.endsWith('/tower-cross.wasm.gz') && response.ok){
          self.__crossResponseStatus=response.status;
          await new Promise(()=>{}); // Cancel must retire this worker while the real response is held.
        }
        return response;
      };
    }),
    __crossResponseStatus: () => () => workers[0].evaluate(() => self.__crossResponseStatus),
    'arm worker close': () => { closed = workers[0].waitForEvent('close'); },
    'await worker close': () => closed,
    'remember href': async selector => { href = await page.locator(selector).getAttribute('href'); },
    'browser state': () => page.evaluate(async url => { try { await fetch(url); return true; } catch { return false; } }, href),
    'target elements': name => { key = name; },
    '#key-error': () => target('-error'),
    '#key-column > h2 > .output-phase': () => target('-column > h2 > .output-phase'),
    '#key-column > .target-downloads': () => target('-column > .target-downloads'),
    '#key-column h2': () => target('-column h2'),
    'key-disassembly': () => () => outputText(page, key + '-disassembly'),
    'download target link': label => downloads['download link'](target('-downloads').getByRole('link', {name:label, exact:true})),
    'save browser export': extension => downloads['save download']('../build/browser-export-' + info.project.name + '.' + extension),
    'scroll target disassembly': () => target('-disassembly').scrollIntoViewIfNeeded(),
    '#key-disassembly .tw-keyword': () => target('-disassembly .tw-keyword').first(),
  }, {'same target workers': () => ({actual:targetWorkers(), reference:workers})});
}

test.beforeEach(async({page})=>{
 await page.goto('/');await waitForPlaygroundReady(page);
 await selectDocument(page, 'memory.tower');
});

test('target selection controls compilation and equal columns without stopping the interpreter', async ({scenario, page}, info) => {
  await runExport("export_selection", scenario, page, info);
});

test('native targets compile automatically, display disassembly and download platform files', async ({scenario, page}, info) => {
  test.setTimeout(180000);
  await runExport("export_downloads", scenario, page, info);
});

test('cancel stops pending native builds and edits discard stale downloads', async ({scenario, page}, info) => {
  await runExport("export_cancellation", scenario, page, info);
});
