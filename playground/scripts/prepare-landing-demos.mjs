// Build boundary for the landing page's temporal demos. The Tower reactor
// checks each program, formats its canonical Foundation with execution ranges
// and classifies its source for display. The page later compiles that
// Foundation with the same reactor, so it skips the Tower surface grammar.
import {readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {sha256} from '../src/fetch-bytes.mjs';
import {loadTower, runToEnd} from '../src/tower-host.mjs';
import {splitStreams} from '../src/landing-streams.mjs';

// Each demo is an ordinary example project with its initial standard input.
// The page edits every listed file. io.tower answers read_number from stdin
// as two digits and a newline per number.
const landingDemos = [
  {id:'fruit', directory:'examples/fruit_stand', entry:'main.tower', modules:['io.tower'], stdin:'03\n04\n'},
];
// Compiling canonical Foundation needs the grammar seed and the modules that
// configure the reactor, not the libraries the original programs imported.
const landingBuiltins = ['bedrock', 'foundation_syntax', 'foundation', 'types', 'tower'];

const resources = fileURLToPath(new URL('../../scaffolding/', import.meta.url));
const [output, towerWasm] = process.argv.slice(2);
if (!towerWasm) throw new Error('Expected OUTPUT TOWER_WASM');
const engine = await readFile(towerWasm);
const names = (await readFile(join(resources, 'builtin_modules.txt'), 'utf8')).trimEnd().split(/\r?\n/);
const builtins = Object.fromEntries(await Promise.all(names.map(async name =>
  [name.slice(0, -'.tower'.length), await readFile(join(resources, name), 'utf8')])));
for (const name of landingBuiltins) if (typeof builtins[name] !== 'string') throw new Error('Missing builtin module ' + name);
const module = await WebAssembly.compile(engine);
const pointerBytes = 4, library = '.tower';
const open = (modules, project) => loadTower(module, undefined, modules.foundation, undefined, modules.bedrock,
  {tower:modules.tower, builtins:modules, project:{library, ...project, builtins:modules, replaceBuiltins:true}});

function check(tower, handle, what) {
  const checked = tower.execute(handle, 0);
  if (checked.status === 'error') throw new Error(`${what}: ${checked.error}`);
}

// Run the recorded program once. The landing page shows this first run
// before its engine starts, so keep stdout and stderr apart as well.
function record(tower, handle, stdin) {
  const session = tower.openGraphInput(handle, 1, {});
  session.begin(stdin, 1, undefined);
  let reply;
  while (!(reply = session.step(1, 1 << 20)));
  const {stdout, stderr} = splitStreams(reply.result.output, reply.stream.effects);
  return {output:reply.result.output, stdout, stderr};
}

const demos = [];
for (const demo of landingDemos) {
  const {modules, directory, ...packaged} = demo;
  packaged.path = `${directory}/${demo.entry}`;
  const files = await Promise.all([demo.entry, ...modules].map(async name =>
    ({path:name, text:await readFile(join(resources, directory, name), 'utf8')})));
  const tower = await open(builtins, {entry:demo.entry, files});
  try {
    tower.mountFiles(files);
    const handle = tower.compile(files[0].text, {pointerBytes});
    let formatted, first;
    try {
      check(tower, handle, packaged.path);
      formatted = tower.foundation(handle, true);
      if (!formatted.executionRanges?.length) throw new Error(packaged.path + ' has no execution ranges');
      first = record(tower, handle, demo.stdin);
    } finally { tower.destroyExecution(handle); }
    for (const file of files) {
      const inspected = tower.create(file.text);
      try { runToEnd(tower, inspected); file.highlights = tower.inspect(inspected).highlights.map(({start, end, kind}) => [start, end, kind]); }
      finally { tower.destroy(inspected); }
    }
    demos.push({...packaged, files, expected:first.output, stdout:first.stdout, stderr:first.stderr, foundation:formatted.source,
      executionRanges:formatted.executionRanges, sourceMap:formatted.sourceMap});
  } finally { tower.close(); }
}

// The page loads only these modules. Prove that the packaged Foundation
// compiles and records the same output with exactly that subset.
const subset = Object.fromEntries(landingBuiltins.map(name => [name, builtins[name]]));
const tower = await open(subset, {entry:'input.tower', files:[]});
try {
  for (const demo of demos) {
    const handle = tower.compile(demo.foundation, {pointerBytes});
    try {
      check(tower, handle, demo.path + ' Foundation');
      const {output} = record(tower, handle, demo.stdin);
      if (output !== demo.expected) throw new Error(`${demo.path} Foundation printed ${JSON.stringify(output)}, expected ${JSON.stringify(demo.expected)}`);
    } finally { tower.destroyExecution(handle); }
  }
} finally { tower.close(); }

await writeFile(output,
  JSON.stringify({version:1, engineHash:await sha256(engine), builtins:subset, demos}));
console.log(`Prepared landing demos ${demos.map(demo => demo.id).join(", ")} for tower.wasm`);
