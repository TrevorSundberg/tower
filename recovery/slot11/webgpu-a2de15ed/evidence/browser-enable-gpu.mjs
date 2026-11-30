import {chromium} from '../tower/playground/node_modules/playwright/index.mjs';
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-gpu', '--enable-automation', '--enable-unsafe-webgpu', '--enable-webgpu-developer-features',
  '--ignore-gpu-blocklist','--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan',
  '--enable-logging=stderr', '--v=1']});
try {
  const page = await browser.newPage();
  await page.route('http://127.0.0.1/', r => r.fulfill({contentType:'text/html', body:'<!doctype html>'}));
  page.on('console', m => console.log('PAGE', m.type(), m.text()));
  await page.goto('http://127.0.0.1/');
  console.log('requestAdapter', await page.evaluate(async () => (await navigator.gpu.requestAdapter())?.info.description ?? null));
  await page.goto('chrome://gpu/');
  await page.waitForFunction(() => document.querySelector('info-view')?.shadowRoot?.textContent?.includes('ANGLE'));
  console.log(await page.evaluate(() => document.querySelector('info-view').shadowRoot.textContent));
} finally { await browser.close(); }
