import {test, expect} from './worker-lifecycle.mjs';
import {outputText} from './output-text.mjs';

test('browsing a compiler owner and companion leaves the compiler build idle', async ({page}) => {
  test.setTimeout(90000);
  const builds = [];
  page.on('worker', worker => {
    if (worker.url().endsWith('/compiler-build-worker.js')) builds.push(worker.url());
  });
  await page.goto('/');
  await page.locator('#project-kind').selectOption('tower:compiler');
  const folder = page.locator('.file-folder[data-path="compiler"]');
  if (!await folder.evaluate(element => element.open)) await folder.locator(':scope > summary').click();
  for (const [path, text] of [
    ['compiler/generic_body_types.tower', 'struct GenericBodyCopy'],
    ['compiler/generic_body_types_test.tower', 'Generic body copy lost its registry instance'],
  ]) {
    await page.locator('#file-tree button[data-path="' + path + '"]').click();
    await expect.poll(() => outputText(page, 'editor')).toContain(text);
    await expect(page.locator('#execute')).toHaveText('Rebuild compiler');
  }
  await expect(page.locator('#auto-rebuild-compiler')).toBeChecked();
  await page.waitForTimeout(1200); // Allow any mistakenly armed rebuild debounce to fire.
  expect(builds).toEqual([]);
});
