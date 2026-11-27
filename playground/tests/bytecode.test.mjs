import {test} from 'node:test';
import {readFileSync, writeFileSync} from 'node:fs';
import {fixtureSource, guestString, openTower, runSelectedTest, runStandaloneTest} from './compiler_test_host.mjs';

const cases = '.tower/compiler/bytecode_package_cases/';
const directory = new URL('../../scaffolding/compiler/bytecode_package_cases/', import.meta.url);
const tower = await openTower();
const encoder = new TextEncoder();
let sample, restoreGrammar;
const handles = new Set();

function readFixture(name) {
  if (name.endsWith('.tower')) return fixtureSource(name.startsWith('.tower/') ? name : cases + name);
  if (!/^[a-z0-9_]+\.expected$/.test(name)) throw new Error('Invalid package golden ' + name);
  return readFileSync(new URL(name, directory));
}

function retain(handle) {
  handles.add(handle);
  return handle;
}

function release(handle) {
  tower.destroyExecution(handle);
  handles.delete(handle);
}

const guestBytes = (context, data, length) => context.memory().slice(Number(data), Number(data) + Number(length));

// The assertion interpreter and the compiler whose packages it opens have
// separate memories. Only counted buffers and scalar observations cross here.
function copyBytes(context, bytes) {
  const address = context.allocate(bytes.length + 1);
  if (!address) throw new Error('Cannot allocate package observation');
  const memory = context.memory();
  memory.set(bytes, address);
  memory[address + bytes.length] = 0;
  return address;
}

const checks = await openTower({imports:{
  ide_package_tests: {wasm:tower.exports.ide_package_tests},
  package_read(context, group, field, size) {
    const key = guestString(context, field), section = guestString(context, group);
    const value = section === 'file' ? readFixture(key) : sample[section][key];
    const bytes = typeof value === 'string' ? encoder.encode(value) : value;
    if (!(bytes instanceof Uint8Array)) throw new Error('Missing package text or bytes');
    const address = copyBytes(context, bytes);
    const memory = context.memory();
    const view = new DataView(memory.buffer, memory.byteOffset, memory.byteLength);
    if (context.pointerBytes === 8) view.setBigUint64(Number(size), BigInt(bytes.length), true);
    else view.setUint32(Number(size), bytes.length, true);
    return address;
  },
  package_compile: (context, text, width) => retain(tower.compile(guestString(context, text), {pointerBytes:width})),
  package_prepare(context, text, width) {
    const prepared = tower.prepareFoundationPackage(guestString(context, text), {pointerBytes:width});
    sample.prepared = {packet:prepared.bytecode};
    return retain(prepared.handle);
  },
  package_load: (context, data, length) => retain(tower.loadBytecode(guestBytes(context, data, length))),
  package_export(context, handle, group) {
    sample[guestString(context, group)] = {packet:tower.bytecode(handle)};
  },
  package_format(_context, handle) {
    sample.formatted = {source:tower.foundation(handle).source};
  },
  package_fast: (_context, handle) => { tower.useFast(handle); },
  package_release: (_context, handle) => { release(handle); },
  package_install(context, text, original) {
    restoreGrammar = guestString(context, original);
    tower.configure(guestString(context, text));
  },
  package_restore() {
    tower.configure(restoreGrammar);
    restoreGrammar = undefined;
  },
  package_save(context, width, data, length) {
    writeFileSync(new URL('../../build/bytecode-cross-' + width + '.towerbc', import.meta.url),
      guestBytes(context, data, length));
  },
  package_number(context, group, field) {
    const value = sample[guestString(context, group)][guestString(context, field)];
    if (typeof value !== 'number' && typeof value !== 'boolean') throw new Error('Missing package scalar');
    return Number(value);
  },
  package_step(context, handle, budget, group) {
    sample[guestString(context, group)] = tower.execute(handle, budget);
  },
  package_load_error(context, data, length) {
    const bytes = guestBytes(context, data, length);
    let handle;
    try { handle = tower.loadBytecode(bytes); }
    catch (error) { return copyBytes(context, encoder.encode(error.message)); }
    tower.destroyExecution(handle);
    return 0;
  },
  package_live_nodes: () => tower.exports.tw_live_nodes(),
  package_live_allocations: () => tower.exports.tw_live_allocations(),
}});

function check(name, width) {
  sample = {case:{width}};
  try { runStandaloneTest(checks, cases + name + '_checks_test.tower'); }
  finally {
    try { if (restoreGrammar !== undefined) tower.configure(restoreGrammar); }
    finally {
      for (const handle of handles) release(handle);
      restoreGrammar = sample = undefined;
    }
  }
}

test('Tower package preparation owns independent verified execution sessions', {
  skip: !tower.exports.ide_package_tests && 'Build with TOWER_IDE_PACKAGE_TESTS=ON to export ide_package_tests',
}, () => {
  runSelectedTest(checks, '.tower/tests/ide_package_check_result.tower', undefined,
    {suffix:'_ownership_test.tower'});
});

test('prepared and loaded package handles retain their own diagnostic source map', () => check('source_map'));

for (const width of [4, 8]) test('.towerbc v1 round trip, target layout and deterministic cache ' + width,
  () => check('round_trip', width));

test('untrusted packages validate bounds, versions, checksums and actual code before executing', () => check('rejection'));

test('canonical packages preserve checked handles across custom grammar installation', () => check('grammar'));
