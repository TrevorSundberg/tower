// Browser boundary for classification controls. Run from the candidate checkout root.
// Stop at requestDevice. No control creates a device or executes a clear.
import {readFile} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
const {runWebgpuRgba8} = await import(pathToFileURL(process.cwd() + '/scaffolding/library/graphics/webgpu_rgba8.mjs'));
const controls = JSON.parse(await readFile(new URL('adapter-controls.json', import.meta.url)));
const variation = controls.cases[process.argv[2]];
if (!variation) throw Error('Specify a case in adapter-controls.json');
const info = {...controls.info, ...variation.info};
const devices = variation.devices ?? [controls.device];
const stop = Error('Synthetic adapter reached requestDevice');
Object.defineProperty(navigator, 'gpu', {value: {
  async requestAdapter({forceFallbackAdapter}) {
    if (forceFallbackAdapter !== false) throw Error('Expected hardware request');
    return variation.missing ? null : {info, requestDevice() { throw stop; }};
  },
}});
console.log('synthetic=true', JSON.stringify({info, devices, missing: !!variation.missing}));
try {
  await runWebgpuRgba8(await readFile('build/webgpu_rgba8.wasm'), {getGpuDevices: async () => devices});
  throw Error('Control ran past requestDevice');
} catch (error) {
  if (error !== stop) throw error;
  console.log('synthetic=accepted at requestDevice; no device or submission');
}
