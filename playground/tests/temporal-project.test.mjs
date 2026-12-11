import {test} from 'node:test';
import assert from 'node:assert/strict';
import {createReadStream} from 'node:fs';
import {readFile} from 'node:fs/promises';
import {Readable} from 'node:stream';
import {fileURLToPath} from 'node:url';
import {builtinModulePaths} from '../scripts/linux-tool.mjs';
import {createTemporalProjectHost} from '../src/temporal-project.mjs';
import {lowerTemporalProject, openTemporalGuest, temporalProjectMessages} from '../src/temporal-project-worker.mjs';

const root = new URL('../../scaffolding/', import.meta.url);
const read = path => readFile(new URL(path, root), 'utf8');
const paths = builtinModulePaths(fileURLToPath(root));
const builtins = Object.fromEntries(await Promise.all(paths.map(async path => [path.slice(0,-6), await read(path)])));
const reactor = process.env.TOWER_TEST_LLVM_WASM || new URL('../../build/browser-wasi-llvm/tower-llvm.wasm', import.meta.url);
let stream = Readable.toWeb(createReadStream(reactor));
if (String(reactor).endsWith('.gz')) stream = stream.pipeThrough(new DecompressionStream('gzip'));
const llvm = await WebAssembly.compileStreaming(new Response(stream, {headers:{'content-type':'application/wasm'}}));
async function project(dir, names) {
  const files = await Promise.all(names.map(async path => ({path, text:await read('examples/' + dir + '/' + path)})));
  return {files, builtins, library:'.tower'};
}

// Drive the real two message handlers. Hold delivery so a new stdin value or
// cancellation arrives at a known point without wall-clock timing assumptions.
test('compile, input, and disposal preserve source and stdin revision boundaries', async t => {
  const requests = [], replies = [], workers = [];
  function createWorker() {
    const receive = temporalProjectMessages(data => replies.push(() => worker.onmessage({data})));
    const worker = {postMessage(data) {
      requests.push(() => receive(data.action === 'compile' ? {...data, llvm} : data));
    }, terminate() { this.closed = true; }};
    workers.push(worker);
    return worker;
  }
  async function deliver() {
    await requests.shift()();
    replies.shift()();
  }
  const host = createTemporalProjectHost({createWorker});
  t.after(() => host.dispose());
  const fare = await project('temporal_receipt', ['fare_project.tower', 'meter.tower']);
  let stdin = 'invalid';
  const stdout = [];
  const run = () => host.run({...fare, stdin:() => stdin, onOutput:text => stdout.push(text)});
  const initial = run();
  stdin = '63';
  await deliver(); // compilation completes with a newer stdin
  await deliver();
  assert.equal((await initial).callbackEntries, 3);
  assert.deepEqual(stdout, ['Cars needed = 2\nPrice per car = 3\nTotal fare = 6\n']);

  stdin = '4';
  const repair = run();
  await requests.shift()(); // invalid input has reached the guest
  stdin = '73';
  replies.shift()();
  await deliver();
  assert.deepEqual((await repair).rows.map(row => row.entries), [1,0,0]);
  assert.equal(stdout.at(-1), 'Cars needed = 2\n');

  stdin = '74';
  const displaced = run();
  await requests.shift()(); // valid edit committed before the next submission
  stdin = '48';
  const newest = run();
  await assert.rejects(displaced, {name:'AbortError'});
  replies.shift()();
  await deliver();
  const receipt = await newest;
  assert.equal(receipt.retained, true);
  assert.equal(receipt.outputBytes, Buffer.byteLength(receipt.output));
  assert.equal(stdout.length, 3);
  assert.deepEqual(receipt.rows.map(row => row.value), [1,8,8]);

  const meter = fare.files[1], original = meter.text;
  meter.text = original.replace('seats_per_car: u64 = 4', 'seats_per_car: u64 = missing_seats');
  const invalid = run();
  await deliver();
  await assert.rejects(invalid, error => error.errorFile === meter.path && /missing_seats|Unknown|unknown/i.test(error.message));
  meter.text = original;
  const undo = run();
  await deliver();
  assert.equal((await undo).outputWrites, 0);
  assert.equal(stdout.length, 3);

  meter.text = original.replace('seats_per_car: u64 = 4', 'seats_per_car: u64 = 2');
  fare.files[0].text = fare.files[0].text.replace('    return null;', '    print(123);\n    return null;');
  const edit = run();
  await deliver();
  await deliver();
  const edited = await edit;
  assert.equal(edited.retained, false);
  assert.deepEqual(edited.rows.map(row => row.value), [2,8,16]);
  assert.ok(workers[0].closed);

  const extra = run();
  await deliver();
  const outputOnly = await extra;
  assert.equal(outputOnly.callbackEntries, 0);
  assert.equal(outputOnly.outputWrites, 1);
  assert.equal(outputOnly.outputBytes, 4);
  assert.equal(outputOnly.output, '123\n');

  stdin = '99';
  const stopped = run();
  await requests.shift()();
  host.dispose();
  replies.shift()();
  await assert.rejects(stopped, {name:'AbortError'});
  await assert.rejects(run(), {name:'AbortError'});
  assert.ok(workers.every(worker => worker.closed));
  assert.equal(stdout.length, 5);
});

test('browser lowerer links the editable byte inspector and retains counted UTF-8 input', async () => {
  const inspector = await project('byte_inspector', ['byte_project.tower', 'browser.tower']);
  const module = await lowerTemporalProject(inspector, llvm);
  const names = WebAssembly.Module.exports(module).map(symbol => symbol.name);
  for (const name of ['project_open','project_apply','project_close','tower_allocate','tower_deallocate']) assert.ok(names.includes(name), name);
  const imports = WebAssembly.Module.imports(module).map(({module, name}) => module + '.' + name).sort();
  assert.deepEqual(imports, ['env.platform_read','env.platform_write','tower.print','tower.trap']);
  const guest = await openTemporalGuest(module);
  try {
    assert.equal(guest.apply('A').callbackEntries, 4);
    const edit = guest.apply('Q');
    assert.deepEqual(edit.rows.map(row => row.entries), [1,1,0,0]);
    assert.throws(() => guest.apply('é'.repeat(17)), /UTF-8 byte capacity/);
    assert.equal(guest.apply('Q').outputBytes, 0);
    const unicode = guest.apply('Zé');
    assert.deepEqual(unicode.rows.map(row => row.value), [90,10,65,3]);
    assert.match(unicode.output, /Hex digit = A\n/);
    assert.equal(guest.apply('').rows.at(-1).value, 0);
  } finally { guest.close(); }
  // A source edit can return an arbitrary wasm32 word. Refuse the receipt
  // before the host tries to read rows beyond the guest's four real rows.
  const entry = inspector.files[0];
  entry.text = entry.text.replace('return row_count;', 'return 257;');
  const oversized = await openTemporalGuest(await lowerTemporalProject(inspector, llvm));
  try { assert.throws(() => oversized.apply('A'), /requested 257 rows.*limit is 256/); }
  finally { oversized.close(); }
});
