import {test} from './worker-lifecycle.mjs';

test('the static playground establishes isolation and loads the threaded compiler', async ({observations, page}) => {
  test.setTimeout(120000);
  const observe = observations("compiler_threads_isolated");
  const errors = [];
  const requests = [];
  page.on('pageerror', error => errors.push(error.message));
  page.on('request', request => requests.push(request.url()));
  await page.goto('/');
  await observe("#status", page.locator('#status'), {timeout:90000});
  await observe("crossOriginIsolated", await page.evaluate(() => crossOriginIsolated));
  await observe("requests", requests.map(url => new URL(url).href.split("/").at(-1)));
  await observe("workers.length", () => page.workers().filter(worker => worker.url().endsWith('/compiler-thread-worker.js')).length);
  await observe("errors", errors);
  await page.locator('#auto-execute').uncheck();
  await page.locator('#build-targets summary').click();
  await page.locator('#target-wasm').uncheck();
  await page.locator('#build-targets summary').click();
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await page.locator('#editor').click({position:{x:80, y:20}});
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText('import tower; fn twice(n:i32):decltype(n) { return n * 2; } var answer = comptime(twice(21)); print(answer);');
  await page.locator('#execute').click();
  await observe("#execution-output", page.locator('#execution-output'), {timeout:60000});
  await test.info().attach('staged output', {body:await page.locator('#execution-output').textContent(), contentType:'text/plain'});
  await page.reload();
  await observe("#status", page.locator('#status'), {timeout:90000});
  await observe("crossOriginIsolated", await page.evaluate(() => crossOriginIsolated));
  await observe("errors", errors);
});

test('blocking isolation retains the portable compiler', async ({observations, browser, baseURL}) => {
  test.setTimeout(120000);
  const observe = observations("compiler_threads_portable");
  const context = await browser.newContext({serviceWorkers:'block'});
  try {
    const page = await context.newPage();
    const requests = [];
    page.on('request', request => requests.push(request.url()));
    await page.goto(baseURL);
    await observe("#status", page.locator('#status'), {timeout:90000});
    await observe("crossOriginIsolated", await page.evaluate(() => crossOriginIsolated));
    await observe("requests", requests.map(url => new URL(url).href.split("/").at(-1)));
    await observe("requests", requests.map(url => new URL(url).href.split("/").at(-1)));
    await observe("workers", page.workers().filter(worker => worker.url().endsWith('/compiler-thread-worker.js')));
  } finally { await context.close(); }
});
