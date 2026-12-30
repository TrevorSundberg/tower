// Playwright retains its native trace for failures, including secondary contexts.
// Capture the displayed execution state while the test page is still available.
import {test as base, expect} from '@playwright/test';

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
      return {id, outputPrefix:output.slice(0,96), outputLength:output.length, streamError, error,
        revision:stream?.revision, previousRevision:stream?.previousRevision,
        executed:stream?.newSteps, reused:stream?.reusedSteps};
    }),
    workerEvents:window.executionWorkerEvents,
  };
}

export const test = base.extend({
  page:async ({page}, use, info) => {
    const started = performance.now(), errors = [];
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
