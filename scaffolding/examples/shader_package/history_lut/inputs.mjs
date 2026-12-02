// Marshal the Tower fixture's exact half words for both device APIs.
import {readFile, writeFile} from 'node:fs/promises';
const {instance} = await WebAssembly.instantiate(await readFile('inputs.wasm'), {
  tower:{trap(){throw Error('history input trapped');}}
});
instance.exports.tower_main();
for (const [parity, name] of ['even','odd'].entries()) {
  const data = Buffer.alloc(3 * 4 * 2);
  for (let x=0; x<3; ++x) for (let c=0; c<4; ++c)
    data.writeUInt16LE(instance.exports.history_word(parity,x,c), (x*4+c)*2);
  await writeFile(name+'.bin', data);
}
