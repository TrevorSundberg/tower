import {openGraphics} from '../../../playground/src/graphics-imports.mjs';

// Runs the common texture contract through the browser provider.
export async function checkTextureCopy(wasmURL) {
  const response = await fetch(wasmURL);
  if (!response.ok) throw Error('Texture copy fixture HTTP ' + response.status);
  const program = await WebAssembly.compile(await response.arrayBuffer());
  const gpu = await openGraphics([]);
  let guest;
  const memory = () => new Uint8Array(guest.exports.memory.buffer);
  const text = ptr => new TextDecoder().decode(memory().subarray(ptr, memory().indexOf(0, ptr)));
  const context = {memory};
  const env = Object.fromEntries(Object.entries(gpu.imports).map(([name, call]) =>
    [name, call.wasm ?? ((...args) => call(context, ...args))]));
  let success = false;
  try {
    guest = await WebAssembly.instantiate(program, {
      env,
      tower: {trap(ptr, offset) { throw Error(text(ptr) + ' at ' + offset); }},
    });
    guest.exports.tower_main();
    guest.exports.texture_copy_start();
    success = true;
  } finally {
    try { (await gpu.finish(success))?.bitmap?.close(); }
    catch (error) { throw Error('Texture copy completion failed: ' + error.message); }
  }
  if (!success) throw Error('Texture copy fixture did not complete');
}
