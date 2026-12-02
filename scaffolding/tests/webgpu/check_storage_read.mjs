// Run in a secure browser context with an HTTP-served storage_read.tower Wasm.
import {openGraphics} from '../../../playground/src/graphics-imports.mjs';

export async function checkStorageRead(wasmURL, wrongView = false) {
  const response = await fetch(wasmURL);
  if (!response.ok) throw Error('Storage fixture HTTP ' + response.status);
  const program = await WebAssembly.compile(await response.arrayBuffer());
  const features = [...navigator.gpu.wgslLanguageFeatures].sort();
  const feature = 'readonly_and_readwrite_storage_textures';
  const gpu = await openGraphics([]);
  let guest, validation, success = false;
  const memory = () => new Uint8Array(guest.exports.memory.buffer);
  const text = ptr => new TextDecoder().decode(memory().subarray(ptr, memory().indexOf(0, ptr)));
  const context = {memory};
  const env = Object.fromEntries(Object.entries(gpu.imports).map(([name, call]) =>
    [name, call.wasm ?? ((...args) => call(context, ...args))]));
  try {
    guest = await WebAssembly.instantiate(program, {env, tower:{trap(ptr, offset) { throw Error(text(ptr) + ' at ' + offset); }}});
    guest.exports.tower_main();
    guest.exports.storage_start();
    const deadline = performance.now() + 10000;
    let status;
    while (!(status = guest.exports.storage_poll())) {
      if (performance.now() >= deadline) throw Error('Resident storage pipeline timed out');
      await new Promise(resolve => setTimeout(resolve, 0));
    }
    if (status !== 1) throw Error('Resident storage pipeline rejected (' + feature + ' advertised=' +
      features.includes(feature) + '): ' + text(guest.exports.storage_message()));
    if (!features.includes(feature)) throw Error('Browser accepted a pipeline requiring unadvertised ' + feature);
    guest.exports.storage_draw(wrongView);
    success = true;
  } finally {
    try { guest?.exports.storage_close(); }
    finally {
      try { (await gpu.finish(success))?.bitmap.close(); }
      catch (error) {
        if (!success || !wrongView || !/rgba8unorm/i.test(error.message) || !/rgba16float/i.test(error.message)
            || !/binding: 4/.test(error.message) || !/CreateBindGroup/i.test(error.message)) throw error;
        validation = error.message;
      }
    }
  }
  if (validation) return {features, validation};
  if (wrongView) throw Error('Incompatible rgba8unorm view was accepted');
  return {features, pixelsChecked:8};
}
