import {dispatch} from './halo_webgpu.mjs';

export async function capture() {
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  const device = await adapter.requestDevice();
  try {
    device.pushErrorScope('validation');
    const runs = [];
    for (const name of ['ordinary','color_edit','depth_edit','swap','alternate','border']) {
      const prefix = name + '/';
      runs.push(await dispatch(device, prefix + 'neighborhood.wgsl', 'expected.bin', 13, 11, prefix,
        {secondSlot: name === 'alternate' ? 173 : 164, swap: name === 'swap'}));
    }
    const error = await device.popErrorScope();
    if (error) throw Error(error.message);
    const {vendor, device:id, architecture, description, isFallbackAdapter} = adapter.info;
    return {vendor,id,architecture,description,isFallbackAdapter,runs};
  } finally { device.destroy(); }
}
