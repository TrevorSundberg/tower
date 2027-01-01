import { test, expect } from './failure-diagnostics.mjs';

test.use({ownContext:true});

test('the first same-tab navigation survives isolation worker activation', {tag:'@desktop-only'}, async ({ page, context }) => {
  // Hold the actual worker script until the user's navigation is in flight.
  const workerRequest = Promise.withResolvers();
  await context.route('**/compiler-isolation-worker.js', route => workerRequest.resolve(route), { times: 1 });
  await page.goto('/playground/');
  const home = page.url();
  // The playground document loads its assets from the site root.
  const site = new URL('../', home).href;
  const script = await workerRequest.promise;
  // A worker fetch for the playground means the bootstrap reloaded. A fetch for
  // builtins means it yielded to the navigation after this worker claimed the document.
  const bootstrapRequest = context.waitForEvent('request', request => request.serviceWorker() &&
    [new URL(home).pathname, '/builtin-sources.json'].includes(new URL(request.url()).pathname));
  await page.route('**/THIRD-PARTY-NOTICES.txt', async route => {
    await script.continue();
    await bootstrapRequest;
    await route.continue();
  }, { times: 1 });
  const link = page.getByRole('link', { name: 'Notices' });
  await link.evaluate(anchor => anchor.removeAttribute('target'));
  await link.click();
  expect((await bootstrapRequest).url(), 'bootstrap superseded the navigation').toBe(site + 'builtin-sources.json');
  await expect(page).toHaveURL(site + 'THIRD-PARTY-NOTICES.txt');
});
