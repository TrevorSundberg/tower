import { test, expect } from '@playwright/test';
import { readFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';

test('desktop game links deliver the packaged archives', async ({ page, request }, info) => {
  await page.goto('/');
  await page.getByRole('link', { name: 'Desktop game downloads' }).click();
  await expect(page.getByRole('heading', { name: 'Desktop game downloads' })).toBeVisible();
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  const manifest = await request.get('/deployment-manifest.json');
  expect(manifest.ok()).toBe(true);
  const { assets } = await manifest.json();

  for (const name of ['Download the macOS shader window', 'Download the Linux x86-64 castle']) {
    const link = page.getByRole('link', { name });
    await expect(link).toBeInViewport();
    const received = page.waitForEvent('download');
    await link.click();
    const download = await received;
    const path = new URL(download.url()).pathname.slice(1);
    const bytes = await readFile(await download.path());
    const sha256 = createHash('sha256').update(bytes).digest('hex');
    expect(sha256).toBe(assets[path]);
    if (name.includes('macOS')) {
      expect(download.suggestedFilename()).toBe('Tower-Shader-Window-macOS-universal.tar.gz');
      expect(bytes.length).toBe(6373626);
      expect(sha256).toBe('b561ce0cebdbda65f76bc2762782b185afc8523d5d0abf5a08536c9b73dcf837');
    }
    await info.attach(download.suggestedFilename() + '.json', {
      body: JSON.stringify({ path, bytes: bytes.length, sha256 }), contentType: 'application/json',
    });
  }
  await page.screenshot({ path: info.outputPath('downloads.png'), fullPage: true });
});
