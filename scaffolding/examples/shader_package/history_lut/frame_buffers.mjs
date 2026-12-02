// Marshal the exact checked Tower frame bytes for the WebGPU queue.
import {readFile, writeFile} from 'node:fs/promises';
const {instance} = await WebAssembly.instantiate(await readFile('frame_reference.wasm'),
  {env:{fmaxf:Math.max,fminf:Math.min,log2f:Math.log2},tower:{trap(){throw Error('CPU frame trapped');}}});
const ref = instance.exports;
ref.tower_main();
for (const [biased,path] of ['zero.bin','bias.bin','bias_swapped.bin'].entries()) {
  const offset = ref.reference_frame(biased !== 0);
  if (biased === 2) ref.swap_reference_bias(offset);
  await writeFile(path,new Uint8Array(ref.memory.buffer,offset,ref.reference_frame_bytes()));
}
