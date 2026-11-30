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

  for (const name of ['Download the macOS shader window', 'Download the Linux x86-64 castle', 'Download the Windows x64 castle']) {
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
      expect(bytes.length).toBe(6373625);
      expect(sha256).toBe('4d73c6cc925b6eac7f2c67152b33be5200f3fabf563e6e3a4d7ca3ba3b4a9007');
    }
    if (name.includes('Windows')) {
      expect(download.suggestedFilename()).toBe('tower-vulkan-window-60c00e53-win64.zip');
      expect(bytes.length).toBe(1247379);
      expect(sha256).toBe('725b291c22177bb4c9a10403ba3079392a7c548171da6de41e2e0bebf8b0fcb8');
    }
    await info.attach(download.suggestedFilename() + '.json', {
      body: JSON.stringify({ path, bytes: bytes.length, sha256 }), contentType: 'application/json',
    });
  }
  await page.screenshot({ path: info.outputPath('downloads.png'), fullPage: true });
});
