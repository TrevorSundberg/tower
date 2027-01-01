// Runs the WebAssembly modules that engines.tower has linked, and prints what they do. What they
// have to do is in the same file, NAME.runs, and the check compares both. Modules that count their
// instructions have a run "<fast", and LIST gets the counts for engines_list.tower.
// Usage: node engines.mjs FOLDER/NAME.runs [LIST]
import {readFile, writeFile} from 'node:fs/promises';
import {basename, dirname} from 'node:path';
import {executeWasm} from '../../playground/src/llvm-host.mjs';
const [plan, list] = process.argv.slice(2), parameters = ['u32', 'u8*', 'usize'], counts = [];
for (const part of (await readFile(plan, 'utf8')).split(/^(?== )/m)) {
  const end = part.indexOf('\n'), name = part.slice(2, end);
  const wasm = await readFile(`${dirname(plan)}/${name}`);
  process.stdout.write(`= ${name}\n`);
  let first;
  for (const run of part.slice(end + 1).split(/^(?=<(?:fast)? )/m)) {
    const mark = /^<(?:fast)? /.exec(run)?.[0] ?? '', input = mark && run.slice(mark.length, run.indexOf('\n') + 1);
    let text = mark + input, count;
    const result = await executeWasm({wasm, signatures: {platform_read: parameters, platform_write: parameters}},
      more => { text += more.output; }, {stdin: input, onInstance: instance => { count = instance.exports.instructions?.value; }});
    if (result.status !== 'done') text += `! ${result.errorOffset} ${result.error}\n`;
    process.stdout.write(text);
    first ??= count;
    if (mark === '<fast ') counts.push(count - first);
  }
}
if (list) await writeFile(list, `${basename(plan, '.runs')}\tinstructions of wasm32\t${counts.join('\t')}\n`);
