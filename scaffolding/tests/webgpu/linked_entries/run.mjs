// CPU host for the linked WebIDL guest. Any device operation outside its recording double fails.
import {readFile} from 'node:fs/promises';
import {guestString} from '../../../../playground/tests/guest_text.mjs';

const env = new Proxy({}, {get: (_, name) => () => { throw Error('Unexpected WebGPU call ' + name); }});
const {instance} = await WebAssembly.instantiate(await readFile(process.argv[2]), {env, tower:{
  trap(address, offset) {
    const text = guestString({memory: () => new Uint8Array(instance.exports.memory.buffer)}, address);
    throw Error(text + ' at ' + offset);
  },
}});
instance.exports.tower_main();
console.log('Linked WebGPU package entries passed');
