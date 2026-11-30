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

  await expect(page.getByText('"Tower Vulkan Window.app/Contents/MacOS/TowerVulkanWindow" --bound-vertex --perspective --adapter 0', { exact: false })).toBeVisible();
<<<<<<< HEAD
  for (const name of ['Download the macOS shader window', 'Download the Linux x86-64 castle', 'Download the Windows x64 castle', 'Download the macOS perspective triangle', 'Download the Linux x86-64 vertex-color sample']) {
=======
  await expect(page.getByText('.\\tower_vulkan_window.exe --bound-vertex --perspective --undecorated --adapter 0 --frames 12000', { exact: true })).toBeVisible();
  for (const name of ['Download the macOS shader window', 'Download the Linux x86-64 castle', 'Download the Windows x64 castle', 'Download the Windows x64 perspective triangle', 'Download the macOS perspective triangle']) {
>>>>>>> 96d27151 (Offer the native-tested Windows perspective triangle in Playground downloads)
    const link = page.getByRole('link', { name });
    await expect(link).toBeInViewport();
    const received = page.waitForEvent('download');
    await link.click();
    const download = await received;
    const path = new URL(download.url()).pathname.slice(1);
    const bytes = await readFile(await download.path());
    const sha256 = createHash('sha256').update(bytes).digest('hex');
    expect(sha256).toBe(assets[path]);
    if (name.includes('shader window')) {
      expect(download.suggestedFilename()).toBe('Tower-Shader-Window-macOS-universal.tar.gz');
      expect(bytes.length).toBe(6377092);
      expect(sha256).toBe('7d57af55c403265ee60944223a398dc684fd36805cca7a3ec596f49cbd6e15db');
    }
    if (name.includes('macOS perspective triangle')) {
      expect(path).toBe('downloads/tower-perspective-triangle-7f8d3bbb-macos-universal.tar.gz');
      expect(download.suggestedFilename()).toBe('Tower-Bound-Vertex-macOS-universal.tar.gz');
      expect(bytes.length).toBe(6380079);
      expect(sha256).toBe('693e47adf8fbc480812487f4459791e931c6cc065476712fe98940da2db09035');
    }
    if (name.includes('Linux x86-64 castle')) {
      expect(download.suggestedFilename()).toBe('tower-vulkan-window-ad2b4b0f-linux-x64.tar.gz');
      expect(bytes.length).toBe(1298305);
      expect(sha256).toBe('d8f6b937095c1863dcd9948394d6e15b3f85f3140a14c9ca11e32d98978cd51b');
    }
<<<<<<< HEAD
    if (name.includes('vertex-color sample')) {
      expect(path).toBe('downloads/tower-vertex-color-b4f16158-linux-x64.tar.gz');
      expect(download.suggestedFilename()).toBe('tower-vertex-color-b4f16158-linux-x64.tar.gz');
      expect(bytes.length).toBe(1300623);
      expect(sha256).toBe('a4224b17192a11e506b2e4c0f48c7162b0006dcde655414e017857937a8384ec');
    }
    if (name.includes('Windows')) {
=======
    if (name.includes('Windows x64 castle')) {
>>>>>>> 96d27151 (Offer the native-tested Windows perspective triangle in Playground downloads)
      expect(download.suggestedFilename()).toBe('tower-vulkan-window-60c00e53-win64.zip');
      expect(bytes.length).toBe(1247379);
      expect(sha256).toBe('725b291c22177bb4c9a10403ba3079392a7c548171da6de41e2e0bebf8b0fcb8');
    }
    if (name.includes('Windows x64 perspective triangle')) {
      expect(path).toBe('downloads/tower-perspective-triangle-e0f2fd12-win64.zip');
      expect(download.suggestedFilename()).toBe('perspective-window-win64.zip');
      expect(bytes.length).toBe(1246470);
      expect(sha256).toBe('f513f68831b5309311c49d8237684a6af568c8f64767ffe8692abf82673e6f4a');
      await download.saveAs(info.outputPath(download.suggestedFilename()));
    }
    await info.attach(download.suggestedFilename() + '.json', {
      body: JSON.stringify({ path, bytes: bytes.length, sha256 }), contentType: 'application/json',
    });
  }
  await page.screenshot({ path: info.outputPath('downloads.png'), fullPage: true });
});
