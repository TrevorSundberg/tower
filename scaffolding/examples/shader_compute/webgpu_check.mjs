// Run the served example in a fresh Chromium process and save its actual module and readback.
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import {mkdir, mkdtemp, rm, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {tmpdir} from 'node:os';

const [url, out, mode] = process.argv.slice(2);
if (!url || !out || !['defaults', 'hardware', 'wrong-binding'].includes(mode))
  throw Error('Expected URL OUTPUT_DIRECTORY defaults|hardware|wrong-binding');
await mkdir(out, {recursive: true});
const args = ['--no-sandbox', '--disable-dev-shm-usage', '--disable-background-networking',
  '--no-first-run', '--remote-debugging-pipe', '--no-startup-window'];
if (mode !== 'defaults') args.push('--enable-unsafe-webgpu', '--enable-webgpu-developer-features',
  '--ignore-gpu-blocklist', '--enable-features=Vulkan', '--disable-vulkan-surface', '--use-angle=vulkan');
const profile = await mkdtemp(join(tmpdir(), 'tower-compute-'));
args.push('--user-data-dir=' + profile);
const executablePath = process.env.CHROMIUM;
console.log(JSON.stringify({mode, executablePath, args, icd: process.env.VK_DRIVER_FILES}));
let browser;
try {
  browser = await chromium.launch({executablePath, headless: false, ignoreDefaultArgs: true, args});
  const cdp = await browser.newBrowserCDPSession();
  const {gpu} = await cdp.send('SystemInfo.getInfo');
  await writeFile(join(out, 'gpu.json'), JSON.stringify(gpu, null, 2));
  console.log(JSON.stringify(await cdp.send('Browser.getVersion')));
  const page = await browser.newPage();
  const errors = [];
  page.on('pageerror', e => errors.push(e.message));
  await page.addInitScript(wrong => {
    if (!navigator.gpu) return;
    const module = GPUDevice.prototype.createShaderModule;
    GPUDevice.prototype.createShaderModule = function(descriptor) {
      window.consumed = descriptor.code;
      return module.call(this, descriptor);
    };
    if (wrong) {
      const group = GPUDevice.prototype.createBindGroup;
      GPUDevice.prototype.createBindGroup = function(descriptor) {
        const [entry] = descriptor.entries;
        return group.call(this, {...descriptor, entries: [{...entry, binding: 1}]});
      };
    }
  }, mode === 'wrong-binding');
  await page.goto(url);
  const result = await page.evaluate(() => window.computeResult);
  await writeFile(join(out, 'trace.json'), JSON.stringify(result, null, 2));
  const code = await page.evaluate(() => window.consumed);
  if (code !== undefined) await writeFile(join(out, 'consumed.wgsl'), code);
  console.log(JSON.stringify(result.events));
  if (errors.length) throw Error(errors.join('\n'));
  if (result.error) throw Error(result.error);
  await writeFile(join(out, 'readback.bin'), Buffer.from(result.bytes));
} finally {
  await browser?.close();
  await rm(profile, {recursive: true, force: true});
}
