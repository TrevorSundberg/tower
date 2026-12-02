import {writeFile} from 'node:fs/promises';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [url, output] = process.argv.slice(2);
if (!url || !output) throw Error('usage: node browser_check.mjs LOOPBACK_URL OUTPUT.json');
const browser = await chromium.launch({
  executablePath:process.env.CHROMIUM,
  args:['--enable-unsafe-webgpu','--enable-webgpu-developer-features','--use-angle=vulkan',
    '--enable-features=Vulkan','--disable-vulkan-surface','--ignore-gpu-blocklist'],
});
try {
  const page = await browser.newPage();
  await page.goto(url);
  const report = await page.evaluate(async () => (await import('./webgpu.mjs')).capture());
  report.chromium = browser.version();
  await writeFile(output, JSON.stringify(report,null,2)+'\n');
} finally { await browser.close(); }
