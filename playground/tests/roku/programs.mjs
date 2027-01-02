// Runs BrightScript programs in the simulator and prints what they do. tests/engines.tower writes them. What
// they have to do is in FOLDER/NAME-brs.runs, and the check compares both.
// Usage: node programs.mjs FOLDER/NAME-brs.runs...
import {readFile} from 'node:fs/promises';
import {dirname} from 'node:path';
import {runBrightScript} from './harness.mjs';

const quoted = text => `"${text.replaceAll('"', '""')}"`;
const once = `sub once(input as string)
    bytes = createobject("roByteArray")
    bytes.fromasciistring(input)
    try
        TowerRun(invalid, 67108864, bytes)
    catch trapped
        print "! " + mid(trapped.message, len("Tower: ") + 1)
    end try
end sub
`;
for (const plan of process.argv.slice(2)) {
  for (const program of (await readFile(plan, 'utf8')).split(/^(?== )/m).filter(Boolean)) {
    const end = program.indexOf('\n'), name = program.slice(2, end);
    // All runs of a program share one start of the simulator.
    const calls = program.slice(end + 1).split(/^(?=< )/m).map(part => {
      if (!part.startsWith('< ')) return 'once("")\n';
      const input = part.slice(2, part.indexOf('\n'));
      return `print ${quoted(`< ${input}`)}\nonce(${quoted(input)} + chr(10))\n`;
    });
    const output = await runBrightScript(await readFile(`${dirname(plan)}/${name}`, 'utf8'), `sub Main()\n${calls.join('')}end sub\n${once}`);
    process.stdout.write(`= ${name}\n${output}`);
  }
}
