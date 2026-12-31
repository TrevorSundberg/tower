import {openGraphics} from '../../../playground/src/graphics-imports.mjs';

// The scene of tests/gpu_frame/texture_copy.tower: two rows of two pixels go from a buffer into
// a texture and from there into another buffer. The bytes around the pixels have to stay.
const pitch = 256, sourceOffset = 16, resultOffset = 12;
const rows = [[17, 34, 51, 255, 68, 85, 102, 255], [119, 136, 153, 255, 170, 187, 204, 255]];
const size = {width:2, height:rows.length};
const blank = (offset, value) => new Uint8Array(offset + pitch * rows.length).fill(value);
function withPixels(offset, bytes) {
  rows.forEach((row, y) => bytes.set(row, offset + y * pitch));
  return bytes;
}
const wanted = withPixels(resultOffset, blank(resultOffset, 90));

// Which bytes are not as they should be, '' if all are right.
function mistakes(bytes, right = wanted) {
  const parts = [];
  right.forEach((value, i) => {
    if (bytes[i] === value) return;
    const last = parts.at(-1);
    if (last?.end === i && last.value === bytes[i]) ++last.end;
    else parts.push({start:i, end:i + 1, value:bytes[i]});
  });
  const text = parts.slice(0, 8).map(({start, end, value}) => `bytes ${start} to ${end - 1} became ${value}`).join(', ');
  return parts.length > 8 ? text + ' and more' : text;
}

// The copy without Tower. Gives all bytes of the second buffer.
async function plainCopy() {
  const device = await (await navigator.gpu.requestAdapter()).requestDevice();
  try {
    device.pushErrorScope('validation');
    const filled = (bytes, usage) => {
      const buffer = device.createBuffer({size:bytes.length, usage, mappedAtCreation:true});
      new Uint8Array(buffer.getMappedRange()).set(bytes);
      buffer.unmap();
      return buffer;
    };
    const texture = device.createTexture({size, format:'rgba8unorm', usage:GPUTextureUsage.COPY_SRC | GPUTextureUsage.COPY_DST});
    const source = filled(withPixels(sourceOffset, blank(sourceOffset, 165)), GPUBufferUsage.COPY_SRC);
    const result = filled(blank(resultOffset, 90), GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ);
    const encoder = device.createCommandEncoder();
    encoder.copyBufferToTexture({buffer:source, offset:sourceOffset, bytesPerRow:pitch}, {texture}, size);
    encoder.copyTextureToBuffer({texture}, {buffer:result, offset:resultOffset, bytesPerRow:pitch}, size);
    device.queue.submit([encoder.finish()]);
    const error = await device.popErrorScope();
    if (error) throw Error('The copy without Tower is wrong: ' + error.message);
    await result.mapAsync(GPUMapMode.READ);
    return new Uint8Array(result.getMappedRange()).slice();
  } finally { device.destroy(); }
}

// The copy through the browser provider, which compares every byte with `expected`.
async function towerCopy(program, expected) {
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
    const address = guest.exports.texture_copy_prepare();
    const own = memory().subarray(address, address + wanted.length), other = mistakes(own);
    if (other) throw Error('Tower expects something else than this file: ' + other);
    own.set(expected);
    guest.exports.texture_copy_start();
    success = true;
  } finally {
    try { (await gpu.finish(success))?.bitmap?.close(); }
    catch (error) { throw Error('Texture copy completion failed: ' + error.message); }
  }
  if (!success) throw Error('Texture copy fixture did not complete');
}

// Every copy is made with Tower and without. A driver or a browser that makes a mistake makes it
// in both, and then Tower has to get the very same bytes. The answer says which ones are wrong.
export async function checkTextureCopy(wasmURL) {
  const response = await fetch(wasmURL);
  if (!response.ok) throw Error('Texture copy fixture HTTP ' + response.status);
  const program = await WebAssembly.compile(await response.arrayBuffer());
  const plain = await plainCopy(), mistake = mistakes(plain);
  try { await towerCopy(program, wanted); return ''; }
  catch (error) { if (!mistake) throw error; }
  await towerCopy(program, plain);
  return 'The browser or the driver makes a mistake here, also in a copy without Tower: ' + mistake;
}
