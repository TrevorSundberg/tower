// The same texture transport and byte comparison as the bounded neighborhood test.
import {dispatch} from './halo_webgpu.mjs';

export async function capture() {
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  const device = await adapter.requestDevice();
  try {
    device.pushErrorScope('validation');
    const runs = [];
    for (const variant of ['working', 'color_edit', 'helper_edit']) {
      runs.push(await dispatch(device, variant + '/neighborhood.wgsl', 'expected.bin', 2, 2, variant + '/'));
    }
    const error = await device.popErrorScope();
    if (error) throw Error(error.message);
    const {vendor, device: id, architecture, description, isFallbackAdapter} = adapter.info;
    return {vendor, id, architecture, description, isFallbackAdapter, runs};
  } finally { device.destroy(); }
}
