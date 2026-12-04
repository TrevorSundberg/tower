// Device transport. The Tower oracle compares all mapped words.
import {readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {chromium} from '../../../../../playground/node_modules/playwright/index.mjs';

const [root, ...cases] = process.argv.slice(2);
if (!cases.length) throw Error('expected packet root and at least one case directory');
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--use-angle=vulkan',
  '--enable-features=Vulkan','--disable-vulkan-surface','--ignore-gpu-blocklist']});
try {
  const page = await browser.newPage();
  await page.route('http://localhost/', route => route.fulfill({contentType:'text/html', body:''}));
  await page.route('http://localhost/transport.mjs', route => route.fulfill({
    path:new URL('../webgpu.mjs',import.meta.url).pathname, contentType:'text/javascript'}));
  await page.goto('http://localhost/');
  const adapter = await page.evaluate(async () => {
    const gpu = await navigator.gpu.requestAdapter();
    if (!gpu || gpu.info.isFallbackAdapter !== false) throw Error('Hardware adapter required');
    globalThis.device = await gpu.requestDevice();
    const {vendor, device, architecture, description, driver, backend, isFallbackAdapter} = gpu.info;
    return {vendor, device, architecture, description, driver, backend, isFallbackAdapter};
  });
  const session = await browser.newBrowserCDPSession();
  const {gpu} = await session.send('SystemInfo.getInfo');
  const runs = [];
  for (const name of cases) {
    const dir = join(root, name);
    const [code, initial] = await Promise.all(['neighborhood.wgsl','initial.bin'].map(path=>readFile(join(dir,path))));
    const output = await page.evaluate(async ([code, initial]) => {
      const {readback} = await import('/transport.mjs');
      device.pushErrorScope('validation');
      const data = await readback(device, Uint8Array.from(code), Uint8Array.from(initial), 13, 11, {secondSlot:164});
      const error = await device.popErrorScope();
      if (error) throw Error(error.message);
      return Array.from(data);
    },[Array.from(code),Array.from(initial)]);
    await writeFile(join(dir,'webgpu.bin'), Buffer.from(output));
    runs.push({name, queueCompleted:true, mappedBytes:output.length});
  }
  await writeFile(join(root,'webgpu.json'),JSON.stringify({chromium:browser.version(),adapter,devices:gpu.devices,runs},null,2)+'\n');
} finally { await browser.close(); }
