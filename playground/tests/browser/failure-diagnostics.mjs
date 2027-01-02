// Playwright retains its native trace for failures, including secondary contexts.
// Capture the displayed execution state while the test page is still available.
import {test as base, expect} from '@playwright/test';
import {hearUsedParts, passOn, sharedContext} from './shared-context.mjs';

function displayedExecution() {
  const element = id => document.getElementById(id);
  return {
    path:location.pathname,
    status:element('status')?.textContent,
    executionStatus:element('execution-status')?.textContent,
    cTarget:element('target-c') && {
      selected:element('target-c').checked,
      phase:element('c-phase')?.textContent,
      download:element('c-download')?.protocol ?? null,
      error:element('c-error')?.textContent?.slice(0,200),
    },
    inputBytes:new TextEncoder().encode(element('program-input')?.value ?? '').length,
    panes:['execution-output','fast-output','llvm-output'].map(id => {
      const pane = element(id);
      if (!pane) return {id};
      const output = pane.textContent;
      let stream, streamError;
      try { stream = JSON.parse(pane.dataset.stream || 'null'); }
      catch (error) { streamError = error.message; }
      const error = pane.parentElement.querySelector('.runner-error:not([hidden])')?.textContent;
      // How many entries each row of a recorded script ran again, and which run that was.
      const entries = [...pane.querySelectorAll(':scope > span')].slice(0,16).map(row => row.dataset.entries ?? null);
      return {id, outputPrefix:output.slice(0,96), outputLength:output.length, streamError, error,
        entries, generation:pane.dataset.generation,
        revision:stream?.revision, previousRevision:stream?.previousRevision,
        executed:stream?.newSteps, reused:stream?.reusedSteps};
    }),
    workerEvents:window.executionWorkerEvents,
  };
}

// No test has a time limit, because a slow or busy computer needs longer and that is no fault.
// Only a browser that does nothing although a test still waits has hung. A page at rest with its
// blinking cursor needs 3 % of a processor, a page at work a whole one. The watch counts looks
// ten seconds apart and no time, because a computer can sleep in between. It closes the pages, and
// the test fails with the message of what it waited for. A page that never comes to rest, such as
// one with an animation, ends by the processor time that the check gives to the step.
const quietLooks = process.env.TOWER_REQUIRE_BACKENDS === '1' ? 24 : 3, lookSeconds = 10, quietShare = 0.1;

async function watch({browser, processorTime}, use) {
  let before = 0, quiet = 0;
  const timer = setInterval(async () => {
    const now = await processorTime().catch(() => Infinity);
    quiet = Math.abs(now - before) < lookSeconds * quietShare ? quiet + 1 : 0;
    before = now;
    if (quiet < quietLooks) return;
    clearInterval(timer);
    for (const page of browser.contexts().flatMap(context => context.pages())) {
      const display = await Promise.race([page.evaluate(displayedExecution).catch(error => error.message),
        new Promise(resolve => setTimeout(resolve, lookSeconds * 1000, 'the page does not answer'))]);
      console.error('Tower browser at rest ' + JSON.stringify(display));
    }
    const reason = `The browser has done nothing for ${quietLooks * lookSeconds} seconds`;
    for (const context of browser.contexts()) await context.close({reason});
  }, lookSeconds * 1000);
  await use();
  clearInterval(timer);
}

export const test = base.extend({
  ...sharedContext,
  watch:[watch, {auto:true}],
  // Seconds that the browser's processes have needed until now.
  processorTime:[async ({browser}, use) => {
    const system = await browser.newBrowserCDPSession();
    await use(async () => (await system.send('SystemInfo.getProcessInfo')).processInfo.reduce((sum, {cpuTime}) => sum + cpuTime, 0));
  }, {scope:'worker'}],
  // The page's own limits are for people. A late answer on a busy computer must not fail a test.
  browser:[async ({browser}, use) => {
    const open = browser.newContext.bind(browser), listed = !!process.env.TOWER_SITE_PARTS;
    browser.newContext = async options => {
      const context = await open(options);
      await context.addInitScript(() => { globalThis.towerPatience = 1000; });
      if (listed) await hearUsedParts(context);
      return context;
    };
    const channel = listed && passOn(process.env.TOWER_TEST_URL);
    await use(browser);
    if (channel) { await globalThis.allHeard(); channel.close(); }
  }, {scope:'worker'}],
  page:async ({page, processorTime}, use, info) => {
    const started = performance.now(), before = await processorTime(), errors = [];
    function record(kind, detail) {
      if (errors.length === 32) errors.shift();
      errors.push({ms:Math.round(performance.now()-started), kind, detail:detail.slice(0,600)});
    }
    page.on('pageerror', error => record('pageerror', error.message));
    page.on('crash', () => record('crash', 'renderer crashed'));
    page.on('console', message => {
      if (message.type() === 'error') record('console', message.text());
    });
    page.on('requestfailed', request => record('requestfailed',
      request.method()+' '+new URL(request.url()).pathname+' '+request.failure()?.errorText));
    page.on('response', response => {
      if (response.status() >= 400) record('http', response.status()+' '+new URL(response.url()).pathname);
    });
    try {
      await use(page);
    } finally {
      // skip-reporter.mjs lists what each test has cost.
      const seconds = await processorTime().catch(() => undefined) - before;
      if (seconds >= 0) info.annotations.push({type:'processor time', description:seconds.toFixed(1)});
      if (info.status !== info.expectedStatus) {
        const display = page.isClosed() ? {closed:true} :
          await page.locator('html').evaluate(displayedExecution, undefined, {timeout:1500})
            .catch(error => ({snapshotError:error.message}));
        const diagnostic = {test:info.title, project:info.project.name, errors, display};
        const body = JSON.stringify(diagnostic);
        await info.attach('browser-failure.json', {body,contentType:'application/json'});
        console.error('Tower browser failure '+body);
      }
    }
  },
});
export {expect};
