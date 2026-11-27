import {test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {runToEnd, executeWasm} from './compiler-fixtures.mjs';
import {fixtureSource, openTower, openLLVM, runSelectedTest} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';

const tower = await openTower(), llvm = await openLLVM();
const check = await openObservations();
const root = 'tests/utf8_browser/';
const decoder = new TextDecoder('utf-8', {fatal:true, ignoreBOM:true});
const encoder = new TextEncoder();
let codec, pointer, state = 0;
const memory = () => new Uint8Array(codec.memory.buffer);
const probes = await openTower({threads:{capacity:1}, imports:{
  codec_state: () => state,
  save_codec_state(_, value) { state = value; },
  web_decode(context, bytes, size, scalar) {
    let decoded;
    try { decoded = decoder.decode(context.memory().slice(bytes, bytes + size)); }
    catch (error) { if (error instanceof TypeError) return false; throw error; }
    const guest = context.memory();
    new DataView(guest.buffer, guest.byteOffset).setUint32(scalar, decoded.codePointAt(0) ?? 0, true);
    return true;
  },
  web_encode(context, scalar, bytes) {
    const encoded = encoder.encode(String.fromCodePoint(scalar >>> 0));
    context.memory().set(encoded, bytes);
    return encoded.length;
  },
  codec_decode(context, bytes, size, scalar) {
    memory().set(context.memory().subarray(bytes, bytes + size), pointer);
    const view = new DataView(codec.memory.buffer);
    view.setUint32(pointer + 16, 0xdeadbeef, true);
    const count = codec.tower_utf8_decode(pointer, size, pointer + 16);
    const guest = context.memory();
    new DataView(guest.buffer, guest.byteOffset).setUint32(scalar, view.getUint32(pointer + 16, true), true);
    return count;
  },
  codec_validate(context, bytes, size, reject) {
    memory().set(context.memory().subarray(bytes, bytes + size), pointer);
    return codec.tower_utf8_validate(pointer, size, reject);
  },
  codec_encode(context, scalar, capacity, guards) {
    if (!guards) return codec.tower_utf8_encode(scalar, 0, 0);
    memory().fill(165, pointer + 31, pointer + 38);
    const count = codec.tower_utf8_encode(scalar, pointer + 32, capacity);
    context.memory().set(memory().subarray(pointer + 31, pointer + 38), guards);
    return count;
  },
}});

function checkCodec(exports, allocate, free) {
  codec = exports;
  pointer = allocate(64);
  try { runSelectedTest(probes, '.tower/' + root + 'codec_test.tower', 2000, {suffix:'_browser_test.tower'}); }
  finally { free(pointer); codec = pointer = undefined; }
}

test('the browser compiler links the Tower codec, with Unicode and malformed-input agreement', () => {
  const e = tower.exports;
  checkCodec(e, e.tw_alloc, e.tw_free);
  const buffer = e.tw_alloc(8), rows = [];
  try {
    for (const bytes of [[0], [192,128], [237,160,128], [244,144,128,128], [226,130]]) {
      new Uint8Array(e.memory.buffer).set(bytes, buffer);
      const handle = e.tw_create(buffer, bytes.length);
      const start = e.tw_last_error(), memory = new Uint8Array(e.memory.buffer), end = memory.indexOf(0, start);
      rows.push({handle, terminated:end >= 0, diagnostic:decoder.decode(memory.slice(start, end))});
      if (handle) e.tw_destroy(handle);
    }
  } finally { e.tw_free(buffer); }
  const handle = tower.create("token Letter = /[é🏰]/; parse Statement = Letter ';'; é; 🏰;");
  try { rows.push(runToEnd(tower, handle).end); }
  finally { tower.destroy(handle); }
  check(root + 'sources', rows);
});

test('the compiler can recompile its own codec into standalone Wasm without runtime imports', async () => {
  const source = 'import compiler.utf8;\n';
  const compiled = llvm.compile(source);
  if (compiled.status !== 'compiled') throw new Error(compiled.error);
  const module = await WebAssembly.compile(compiled.wasm);
  const e = (await WebAssembly.instantiate(module, {})).exports;
  checkCodec(e, size => e.tower_allocate(size, 1), e.tower_deallocate);
  const result = e.tower_allocate(4, 4), rows = [];
  try {
    const memory = new Uint8Array(e.memory.buffer);
    for (const bytes of [[194], [224,128], [240,128,128], []]) {
      const start = memory.length - bytes.length;
      memory.set(bytes, start);
      rows.push({width:e.tower_utf8_decode(start, bytes.length, result)});
    }
  } finally { e.tower_deallocate(result); }
  rows.push({imports:WebAssembly.Module.imports(module).length, first:compiled.wasm, second:llvm.compile(source).wasm});
  check(root + 'standalone', rows);
});

test('the same Tower utility executes in the interpreter and LLVM, including canonical round trips', async () => {
  const source = fixtureSource('.tower/tests/utf8_roundtrip.tower');
  const expected = await readFile(new URL('../../scaffolding/tests/utf8_roundtrip.expected', import.meta.url));
  const rows = [];
  let canonical;
  for (const width of [4, 8]) {
    const h = tower.compile(width === 4 ? source : canonical, {pointerBytes:width});
    try {
      rows.push({...tower.execute(h, 1000000), expected});
      if (width === 4) canonical = tower.foundation(h).source;
    } finally { tower.destroyExecution(h); }
  }
  for (const input of [source, canonical]) {
    const compiled = llvm.compile(input);
    if (compiled.status !== 'compiled') throw new Error(compiled.error);
    rows.push({...await executeWasm(compiled), expected, compiled:compiled.status});
  }
  check(root + 'roundtrip', rows);
});
