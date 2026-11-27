import {test} from './worker-lifecycle.mjs';
import {editorOperations, pageObservations} from './editor_scenario.mjs';

function threadOperations(page, info) {
  return {
    ...editorOperations(page, info),
    ...pageObservations(page),
    crossOriginIsolated: () => page.evaluate(() => crossOriginIsolated),
    'attach staged output': async selector => info.attach('staged output', {
      body:await page.locator(selector).textContent(), contentType:'text/plain',
    }),
  };
}

test('the static playground establishes isolation and loads the threaded compiler', async ({scenario, page}, info) => {
  test.setTimeout(120000);
  await scenario("compiler_threads_isolated", threadOperations(page, info));
});

test('blocking isolation retains the portable compiler', async ({scenario, browser, baseURL}, info) => {
  test.setTimeout(120000);
  const context = await browser.newContext({serviceWorkers:'block'});
  try {
    const page = await context.newPage();
    await scenario("compiler_threads_portable", {
      ...threadOperations(page, info),
      goto: path => page.goto(new URL(path, baseURL).href),
      '#status': () => page.locator('#status'),
    });
  } finally { await context.close(); }
});
