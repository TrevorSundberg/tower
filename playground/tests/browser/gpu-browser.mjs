// The one place that says how the checks start their browser, which WebGPU
// adapter it has, and how two pictures of it are compared.
//   TOWER_BROWSER_CHANNEL=chrome  an installed browser instead of the locked Chromium
//   TOWER_BROWSER_ADAPTER=software  exercise SwiftShader even on a GPU host
//   TOWER_REQUIRE_GPU=1           a software adapter is an error

const webgpu = ['--enable-unsafe-webgpu', '--enable-webgpu-developer-features', '--autoplay-policy=no-user-gesture-required'];
const linux = process.platform === 'linux';
const flags = {
  // Native Vulkan for WebGPU and for the canvas. The offscreen compositor needs no X display or window surface.
  hardware: linux ? ['--ignore-gpu-blocklist', '--use-angle=vulkan', '--enable-features=Vulkan', '--disable-vulkan-surface'] : [],
  // Chromium's own SwiftShader for WebGPU, WebGL and the compositor. Without
  // --use-vulkan the compositor cannot hold a canvas picture of WebGPU, and the page loses its device.
  software: ['--use-webgpu-adapter=swiftshader', '--use-angle=swiftshader',
    ...linux ? ['--enable-features=Vulkan', '--use-vulkan=swiftshader'] : []],
};

// selectAdapter() decides once per run, and the test processes inherit its answer.
const kind = () => process.env.TOWER_BROWSER_ADAPTER ?? 'hardware';
export const softwareAdapter = () => kind() === 'software';
export const browserOptions = (adapter = kind(), channel = process.env.TOWER_BROWSER_CHANNEL) => ({channel:channel || undefined,
  launchOptions:{args:[...webgpu, ...flags[adapter]]}});

async function adapterInfo(chromium, browserChannel, adapter, extraArgs = []) {
  const {channel, launchOptions} = browserOptions(adapter, browserChannel);
  const browser = await chromium.launch({channel, args:[...launchOptions.args, ...extraArgs]});
  try {
    const page = await browser.newPage();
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

// Standalone bridge checks may supply a different Playwright installation.
// Only the first probe gets hardwareArgs. A browser launched without GPU
// support may report SwiftShader yet fail to create a device in that process.
export async function chooseAdapter({chromium, channel, hardwareArgs, software = softwareAdapter(),
    required = process.env.TOWER_REQUIRE_GPU === '1'} = {}) {
  if (software && required) throw Error('TOWER_BROWSER_ADAPTER=software conflicts with TOWER_REQUIRE_GPU=1');
  chromium ??= (await import('@playwright/test')).chromium;
  const found = software ? undefined : await adapterInfo(chromium, channel, 'hardware', hardwareArgs);
  if (found?.software === false) return {...found, adapter:'hardware'};
  if (required)
    throw Error('TOWER_REQUIRE_GPU=1, but the browser offers ' + (found ? 'only ' + found.name : 'no WebGPU adapter'));
  const info = await adapterInfo(chromium, channel, 'software');
  if (!info?.software) throw Error('The browser did not provide the requested software WebGPU adapter');
  return {...info, adapter:'software'};
}

export async function selectAdapter() {
  const {adapter, name, browser} = await chooseAdapter();
  process.env.TOWER_BROWSER_ADAPTER = adapter;
  console.log(`Browser checks use the ${adapter.toUpperCase()} WebGPU adapter ${name} in ${browser}`);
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
