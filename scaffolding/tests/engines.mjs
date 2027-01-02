// Runs the WebAssembly modules that engines.tower has linked, and prints what they do. What they
// have to do is in the same file, NAME.runs, and the check compares both. Modules that count their
// instructions have a run "<fast", and LIST gets the counts for engines_list.tower. With the word
// "time" it gets microseconds instead. benchmarks.tower asks for one run at a time.
// Usage: node engines.mjs FOLDER/NAME.runs [LIST [time]]
import {readFile, writeFile} from 'node:fs/promises';
import {basename, dirname} from 'node:path';
import {executeWasm} from '../../playground/src/llvm-host.mjs';
const [plan, list, time] = process.argv.slice(2), parameters = ['u32', 'u8*', 'usize'], counts = [];
for (const part of (await readFile(plan, 'utf8')).split(/^(?== )/m)) {
  const end = part.indexOf('\n'), name = part.slice(2, end);
  const wasm = await readFile(`${dirname(plan)}/${name}`);
  process.stdout.write(`= ${name}\n`);
  let first, counted;
  for (const run of part.slice(end + 1).split(/^(?=<(?:fast)? )/m)) {
    const mark = /^<(?:fast)? /.exec(run)?.[0] ?? '', input = mark && run.slice(mark.length, run.indexOf('\n') + 1);
    let text = mark + input, count;
    const begin = performance.now();
    const result = await executeWasm({wasm, signatures: {platform_read: parameters, platform_write: parameters}},
      more => { text += more.output; }, {stdin: input, onInstance: instance => { count = instance.exports.instructions?.value; }});
    if (result.status !== 'done') text += `! ${result.errorOffset} ${result.error}\n`;
    process.stdout.write(text);
    if (time) count = Math.round((performance.now() - begin) * 1000);
    first ??= count;
    if (mark === '<fast ') counts.push(counted = count - first);
  }
  if (counted === undefined) counts.push(first);
}
// Those of the modules that Tower has written itself stand in a line of their own. LLVM has no part in them.
const unit = `${basename(plan, '.runs')}\t${time ? 'microseconds' : 'instructions'} of wasm32`;
if (list) await writeFile(list, `${unit}\t${counts.slice(0, 2).join('\t')}\n${counts.length > 2 ? `${unit} from rows\t${counts[2]}\t${counts[4]}\n` : ''}`);
