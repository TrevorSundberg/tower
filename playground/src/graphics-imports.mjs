// Synchronous Tower foreign calls. Copy both streams before returning to guest
// code, which may immediately mutate its arrays, free storage, or grow memory.
const decoder = new TextDecoder('utf-8', {fatal:true});
const word = Uint32Array.BYTES_PER_ELEMENT;

function span(memory, pointer, size, label) {
  const start = Number(pointer);
  if (!Number.isSafeInteger(start) || start <= 0 || !Number.isSafeInteger(size) ||
      size < 0 || size > memory.byteLength - start) throw Error(label + ' is outside guest memory');
  return memory.subarray(start, start + size);
}

function target(memory, shader, width, height, clearRGB) {
  const start = Number(shader);
  // Project paths are limited to 1024 UTF-16 units. UTF-8 takes at most
  // three bytes per unit plus the terminating NUL.
  span(memory, shader, 1, 'Shader path');
  const path = memory.subarray(start, start + 3073);
  const end = path.indexOf(0);
  if (end <= 0) throw Error('Expected a nonempty, NUL-terminated project shader path');
  if (!Number.isSafeInteger(width) || !Number.isSafeInteger(height) || width < 1 || height < 1)
    throw Error('Canvas width and height must be positive integers');
  if (!Number.isInteger(clearRGB) || clearRGB < 0 || clearRGB > 0xffffff)
    throw Error('Clear color must be packed RGB with red in the low byte');
  return {shader:decoder.decode(path.slice(0,end)), width, height, clearRGB};
}

export function graphicsImports(submit) {
  return {
    webgpu_draw_indirect(context, shader, width, height, clearRGB, command, flat, uniformRGB, missingIndirect) {
      const memory = context.memory();
      const frame = target(memory, shader, width, height, clearRGB);
      const words = span(memory, command, 4 * word, 'Draw command').slice();
      if (new DataView(words.buffer).getUint32(3 * word,true) !== 0)
        throw Error('Indirect firstInstance requires the indirect-first-instance device feature');
      submit({...frame, kind:'indirect', command:words, flat:!!flat, uniformRGB, missingIndirect:!!missingIndirect});
    },
    webgpu_draw_vertices(context, shader, width, height, clearRGB, positions, colors, count, swapA, swapB) {
      const memory = context.memory();
      const frame = target(memory, shader, width, height, clearRGB);
      count = Number(count); swapA = Number(swapA); swapB = Number(swapB);
      if (!Number.isSafeInteger(count) || count <= 0 || count > 0xffffffff) throw Error('Invalid vertex count');
      if (![swapA, swapB].every(i => Number.isSafeInteger(i) && i >= 0 && i < count))
        throw Error('Color swap indices must refer to vertices in the supplied streams');
      submit({...frame, kind:'vertex-color', count, swapA, swapB,
        positions:span(memory, positions, count * word, 'Position stream').slice(),
        colors:span(memory, colors, count * word, 'Color stream').slice()});
    },
  };
}
