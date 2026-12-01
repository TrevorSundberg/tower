import { test, expect } from '@playwright/test';
import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';

test('the first downloads navigation survives isolation worker activation', async ({ page, context, isMobile }, info) => {
  // Hold the actual worker script until the user's navigation is in flight.
  const workerRequest = Promise.withResolvers();
  await context.route('**/compiler-isolation-worker.js', route => workerRequest.resolve(route), { times: 1 });
  await page.goto('/');
  const home = page.url();
  const script = await workerRequest.promise;
  // A worker fetch for / means the bootstrap reloaded. A fetch for builtins
  // means it yielded to the navigation after this worker claimed the document.
  const bootstrapRequest = context.waitForEvent('request', request => request.serviceWorker() &&
    ['/', '/builtins.json'].includes(new URL(request.url()).pathname));
  await page.route('**/downloads/', async route => {
    await script.continue();
    await bootstrapRequest;
    await route.continue();
  }, { times: 1 });
  const link = page.getByRole('link', { name: 'Desktop game downloads' });
  if (isMobile) await link.tap();
  else await link.click();
  expect((await bootstrapRequest).url(), 'bootstrap superseded the downloads navigation').toBe(home + 'builtins.json');
  await expect(page).toHaveURL(home + 'downloads/');
  const castle = page.getByRole('link', { name: 'Download the Linux x86-64 castle' });
  const [download] = await Promise.all([page.waitForEvent('download'), castle.click()]);
  const file = download.suggestedFilename();
  expect(file).toBe('tower-vulkan-window-f1b0892a-linux-x64.tar.gz');
  await download.saveAs(info.outputPath(file));
  const bytes = await readFile(info.outputPath(file));
  expect(bytes.length).toBe(1297978);
  expect(createHash('sha256').update(bytes).digest('hex')).toBe('e4e4a86d2802a367eb1537ec57c003a2f54d01f2bff499cb38abfe0e182ca3a4');
});
