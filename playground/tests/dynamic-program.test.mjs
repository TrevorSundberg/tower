import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {builtins, files, loadLLVM} from './compiler-fixtures.mjs';
import {dynamicRuntime, llvmWasm} from './build_files.mjs';
import {buildDynamicModule, linkDynamicProgram, openDynamicProgram} from '../src/dynamic-program.mjs';

// scaffolding/examples/dynamic_reload on the runtime the Playground links, with
// sleeps that return at once and edits saved from the sleep hook. The browser
// spec dynamic-reload.spec.mjs runs the same program live.
const root = new URL('../../', import.meta.url);
const read = path => readFile(new URL(path, root));
const example = 'scaffolding/examples/dynamic_reload/';
const [main, rules, runtime, llvmBytes] = await Promise.all([read(example + 'main.tower').then(String),
  read(example + 'rules.tower').then(String), readFile(dynamicRuntime), readFile(llvmWasm)]);
const llvm = await loadLLVM(llvmBytes, undefined, builtins.foundation);
function compile(main, rules) {
  const project = {entry:'main.tower', files:[{path:'main.tower', text:main}, {path:'rules.tower', text:rules}, ...files], builtins, library:'.tower'};
  return {project, compiled:llvm.compileDynamicProject(project, main, true)};
}
const scoring = compile(main, rules);
const original = 'return calls * 1000 + 1;';
const version = body => rules.replace(original, body);
// Data in the module, and frames that need the program's stack: native code
// runs on the program's stack and keeps its data in memory the page allocates.
const deep = rules.replace('fn score(frame: i32): i32 {', `fn depth(n: i32): i32 {
    var pad: i32[64] = default;
    pad[n % 64] = n;
    if n == 0 { return 0; }
    return depth(n - 1) + pad[n % 64] - n + 1;
}

fn score(frame: i32): i32 {`).replace(original, `var digits = "0123456789";
    return calls * 1000 + depth(600) - 600 + convert(i32, digits[6] - digits[0]);`);

// Run the program, saving edits[n] as rules.tower at its nth sleep. Each line
// records the sleeps before it.
async function run(edits, environment = {}, {project, compiled} = scoring) {
  assert.equal(compiled.status, 'compiled', compiled.error);
  const lines = [], decoder = new TextDecoder();
  let sleeps = 0;
  const session = await openDynamicProgram(linkDynamicProgram(llvm, compiled.object, runtime), {project, environment, sleep:false,
    write(stream, bytes) { for (const text of decoder.decode(bytes).split('\n').filter(Boolean)) lines.push({stream, text, sleeps}); },
    build:request => buildDynamicModule(llvm, request),
    onSleep(wait, edit) { if (edits[++sleeps]) edit('rules.tower', edits[sleeps]); }});
  const result = await session.run();
  assert.equal(result.status, 'done', result.error);
  return lines;
}
const scores = (lines, from, to = Infinity) => lines.filter(line => line.stream === 1 && line.sleeps >= from && line.sleeps < to).map(line => Number(line.text));
const reports = lines => lines.filter(line => line.stream === 2).map(line => line.text);

for (const tier of ['all', 'fast']) {
  test(`a dynamic program reloads an edited module in the browser runtime, ${tier} tiers`, async () => {
    const edits = {100:version('return calls * 1000 + 2;'), 200:version('return calls * 1000 + 3'),
      300:version('return calls * 1000 + 4;'), 400:version(original).replace('fn score(frame: i32)', 'fn score(frame: i64)'), 500:deep};
    if (tier === 'fast') edits[600] = version('if frame == 607 { trap("Invalid score", 607); } return calls * 1000 + 7;');
    const lines = await run(edits, tier === 'fast' ? {TOWER_DYNAMIC_TIER:'fast'} : {});
    const log = reports(lines);
    assert.match(log[0], /^\[tower\] rules\.tower: watching for changes; startup compile in \d+ ms$/);
    assert.deepEqual(scores(lines, 0, 100), Array.from({length:100}, (_, i) => (i + 1) * 1000 + 1));
    // The next call runs the edit, and the module counter continues.
    assert.deepEqual(scores(lines, 100, 200), Array.from({length:100}, (_, i) => (i + 101) * 1000 + 2));
    assert.ok(scores(lines, 200, 300).every(value => value % 1000 === 2), 'a compile error replaced the running code');
    assert.deepEqual(scores(lines, 300, 400), Array.from({length:100}, (_, i) => (i + 301) * 1000 + 4));
    assert.ok(scores(lines, 400, 500).every(value => value % 1000 === 4), 'a signature change replaced the running code');
    assert.deepEqual(scores(lines, 500, 600), Array.from({length:100}, (_, i) => (i + 501) * 1000 + 6));
    const at = text => log.findIndex(line => line.includes(text));
    assert.ok(at('reloaded') > 0, 'no reload reported');
    if (tier === 'all') {
      assert.ok(at('native code') > at('reloaded') && at('optimized') > at('native code'), log.join('\n'));
      // The version with data and deep frames also ran as native code.
      assert.equal(log.filter(line => line.includes(': optimized in ')).length, 3, log.join('\n'));
    }
    else {
      assert.equal(at('native code'), -1);
      // A Fast trap reports the guest string, returns zero and leaves the next call runnable.
      assert.equal(reports(lines.filter(line => line.sleeps === 607)).join(''), 'Dynamic import failed in Fast: Invalid score');
      assert.deepEqual(scores(lines, 606, 609), [607007, 0, 609007]);
    }
    assert.ok(at('compile error') > at('reloaded'));
    assert.ok(log.some(line => /^\/?rules\.tower:\d+:\d+: /.test(line)), 'no file:line:col for the compile error');
    assert.ok(at('Restart needed') > at('compile error'));
  });
}

// The new code works on the memory that the old code has filled.
test('an edit that moves the fields of a struct needs a restart in the browser runtime', async () => {
  const fighting = compile(`import tower;
import dynamic rules;
extern fn usleep(microseconds: u32): i32;
var enemy: rules.Enemy = {x: 7, health: 200};
for (var round = 0 .. 60) { print(rules.health(&enemy)); usleep(20000); }
`, `import tower;
struct Enemy { x: i32; health: i32; }
fn health(enemy: Enemy*): i32 { return enemy.health; }
`);
  const module = (fields, health) => `import tower;\nstruct Enemy { ${fields} }\nfn health(enemy: Enemy*): i32 { return ${health}; }\n`;
  const lines = await run({10:module('health: i32; x: i32;', 'enemy.health'), 30:module('x: i32; health: i32;', 'enemy.health + enemy.x')}, {}, fighting);
  assert.ok(scores(lines, 0, 30).every(value => value === 200), scores(lines, 0, 30).join(' '));
  assert.deepEqual(reports(lines.filter(line => line.sleeps >= 10 && line.sleeps < 30)),
    ["[tower] rules.tower: Restart needed: 'health' uses 'Enemy', which changed at 'x'; the running version stays in use"]);
  assert.ok(scores(lines, 30).every(value => value === 207), scores(lines, 30).join(' '));
});

test('TOWER_DYNAMIC=0 keeps the built module', async () => {
  const lines = await run({100:version('return calls * 1000 + 2;')}, {TOWER_DYNAMIC:'0'});
  assert.deepEqual(reports(lines), []);
  assert.ok(scores(lines, 0).every(value => value % 1000 === 1));
});
