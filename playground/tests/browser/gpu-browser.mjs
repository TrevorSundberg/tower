// The one place that says how the checks start their browser, which WebGPU
// adapter it has, and how two pictures of it are compared.
//   TOWER_BROWSER=PATH            this browser instead of the one that Playwright installed
//   TOWER_BROWSER_CHANNEL=chrome  an installed browser instead of the locked Chromium
//   TOWER_BROWSER_ADAPTER=software  SwiftShader, which draws on the processor of every computer
//   TOWER_BROWSER_ADAPTER=low-power or high-performance  one of the graphics cards, or an error
//   TOWER_BROWSER_ADAPTER=none    as on a computer without a graphics card, so a list has none
//   TOWER_REQUIRE_GPU=1           a software adapter is an error
// "node gpu-browser.mjs" lists the graphics cards that the browser can use, each with the
// value for TOWER_BROWSER_ADAPTER. scaffolding/tests/platform/browser_cards.tower runs a check on each.
import {fileURLToPath} from 'node:url';
import path from 'node:path';

const common = ['--enable-unsafe-webgpu', '--enable-webgpu-developer-features', '--autoplay-policy=no-user-gesture-required',
  // The pages of a site share a process, and with it the WebAssembly that it has compiled. See shared-context.mjs.
  '--process-per-site'];
const linux = process.platform === 'linux';
const card = {
  // Native Vulkan for WebGPU and for the canvas. The offscreen compositor needs no X display or window surface.
  linux: ['--ignore-gpu-blocklist', '--use-angle=vulkan', '--enable-features=Vulkan', '--disable-vulkan-surface'],
  // Without these the headless shell draws with SwiftShader.
  win32: ['--use-angle=d3d11'],
  darwin: ['--use-angle=metal'],
}[process.platform] ?? [];
const flags = {
  hardware: card,
  'low-power': [...card, '--force_low_power_gpu', '--use-webgpu-power-preference=force-low-power'],
  'high-performance': [...card, '--force_high_performance_gpu', '--use-webgpu-power-preference=force-high-performance'],
  // Chromium then draws on SwiftShader, also on a computer with cards.
  none: [...card, '--disable-gpu'],
  // Chromium's own SwiftShader for WebGPU and WebGL. The page itself is drawn without it, because that would take
  // half of the time of a test. Without --use-vulkan a page on Linux loses its device.
  software: ['--use-webgpu-adapter=swiftshader', '--use-angle=swiftshader', '--disable-gpu-compositing',
    ...linux ? ['--enable-features=Vulkan', '--use-vulkan=swiftshader'] : []],
};

// Playwright, also for checks in other folders, and the pixels of a PNG file.
export const browsers = () => import('@playwright/test');
export const readPicture = async file => (await import('pngjs')).default.PNG.sync.read(file);

// selectAdapter() decides once per run, and the test processes inherit its answer.
const kind = () => process.env.TOWER_BROWSER_ADAPTER ?? 'hardware';
export const softwareAdapter = () => kind() === 'software';
export function browserOptions(adapter = kind(), channel = process.env.TOWER_BROWSER_CHANNEL) {
  if (!flags[adapter]) throw Error('TOWER_BROWSER_ADAPTER has no value ' + adapter);
  const executablePath = channel ? undefined : process.env.TOWER_BROWSER;
  return {channel:channel || undefined, launchOptions:{timeout:0, args:[...common, ...flags[adapter]], ...executablePath && {executablePath}}};
}

async function adapterInfo(chromium, browserChannel, adapter, extraArgs = []) {
  const {channel, launchOptions} = browserOptions(adapter, browserChannel);
  const browser = await chromium.launch({channel, ...launchOptions, args:[...launchOptions.args, ...extraArgs]});
  try {
    const page = await browser.newPage();
    page.setDefaultTimeout(0);   // a slow computer is no fault
    await page.route('**/*', route => route.fulfill({contentType:'text/html', body:'<!doctype html>'}));
    await page.goto('http://127.0.0.1/');   // WebGPU needs a secure context
    const info = await page.evaluate(async () => {
      const info = (await navigator.gpu?.requestAdapter())?.info;
      return info && {software:info.isFallbackAdapter,
        name:[info.vendor, info.architecture, info.description, info.driver].filter(Boolean).join(' · ')};
    });
    return info && {...info, browser:(channel ?? 'chromium') + ' ' + browser.version()};
  } finally {
    await browser.close();
  }
}

// Only the first probe gets hardwareArgs. A browser launched without GPU
// support may report SwiftShader yet fail to create a device in that process.
export async function chooseAdapter({chromium, channel, hardwareArgs, adapter = kind(),
    required = process.env.TOWER_REQUIRE_GPU === '1'} = {}) {
  const software = adapter === 'software';
  if (software && required) throw Error('TOWER_BROWSER_ADAPTER=software conflicts with TOWER_REQUIRE_GPU=1');
  chromium ??= (await browsers()).chromium;
  const found = software ? undefined : await adapterInfo(chromium, channel, adapter, hardwareArgs);
  if (found?.software === false) return {...found, adapter};
  if (required || !software && adapter !== 'hardware' && adapter !== 'none')
    throw Error((required ? 'TOWER_REQUIRE_GPU=1' : 'TOWER_BROWSER_ADAPTER=' + adapter) + ', but the browser offers ' +
      (found ? 'only ' + found.name : 'no WebGPU adapter'));
  const info = await adapterInfo(chromium, channel, 'software');
  if (!info?.software) throw Error('The browser did not provide the requested software WebGPU adapter');
  return {...info, adapter:'software'};
}
export const usesLine = ({name, browser}) => `uses: ${name}, in ${browser}`;

export async function selectAdapter() {
  const chosen = await chooseAdapter();
  process.env.TOWER_BROWSER_ADAPTER = chosen.adapter;
  console.log(usesLine(chosen));
}

// The browser can only be asked for the card that saves power and for the fast one.
if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const {chromium} = await browsers(), names = new Set();
  for (const adapter of kind() === 'none' ? ['none'] : ['low-power', 'high-performance']) {
    const found = await adapterInfo(chromium, process.env.TOWER_BROWSER_CHANNEL, adapter);
    if (found?.software !== false || names.has(found.name)) continue;
    names.add(found.name);
    console.log(adapter + ' ' + found.name);
  }
}

// '' when both pictures are the same. Drivers round an interpolated color
// either way, so a few channels may differ by one. Of the 8192 bytes of a stored
// 64 × 32 picture, Direct3D 12 on an AMD Radeon changes 4 and SwiftShader 6.
const roundedChannels = 6;
export function pictureDifference(actual, expected) {
  if (actual.length !== expected.length) return `${actual.length} bytes instead of ${expected.length}`;
  let count = 0, largest = 0;
  for (let i = 0; i < actual.length; i++) {
    const difference = Math.abs(actual[i] - expected[i]);
    if (difference) { count++; largest = Math.max(largest, difference); }
  }
  return largest <= 1 && count <= roundedChannels ? '' : `${count} of ${actual.length} bytes differ, by up to ${largest}`;
}
