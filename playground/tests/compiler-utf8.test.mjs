import {after, test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {runToEnd} from './compiler-fixtures.mjs';
import {byteEngineCase} from './byte_engine_case.mjs';
import {guestString, openTower, openLLVM, runStandaloneTest, wasmFields} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';

const tower = await openTower(), llvm = await openLLVM();
after(() => llvm.close?.());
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
  if (!pointer) { codec = undefined; throw new Error('Cannot allocate codec scratch'); }
  try { runStandaloneTest(probes, '.tower/' + root + 'codec_test.tower', 2000); }
  finally { free(pointer); codec = pointer = undefined; }
}

let compiled, standalone, result;
const check = await openObservations({
  decode_at_end(context, bytes, size) {
    const memory = new Uint8Array(standalone.memory.buffer);
    const start = memory.length - size;
    memory.set(context.memory().subarray(bytes, bytes + size), start);
    return standalone.tower_utf8_decode(start, size, result);
  },
}, {
  async instantiate_codec() {
    const module = await WebAssembly.compile(compiled.wasm);
    standalone = (await WebAssembly.instantiate(module, {})).exports;
    checkCodec(standalone, size => standalone.tower_allocate(size, 1), standalone.tower_deallocate);
    result = standalone.tower_allocate(4, 4);
    if (!result) throw new Error('Cannot allocate UTF-8 result');
    return [{imports:WebAssembly.Module.imports(module).length}];
  },
  compile_codec(context, source) {
    compiled = llvm.compile(guestString(context, source));
    return [{...wasmFields(compiled), wasm:compiled.wasm}];
  },
  invalid_source(context, bytes, size) {
    const e = tower.exports;
    const buffer = e.tw_alloc(size);
    if (!buffer) throw new Error('Cannot allocate UTF-8 source');
    let handle;
    try {
      new Uint8Array(e.memory.buffer).set(context.memory().subarray(bytes, bytes + size), buffer);
      handle = e.tw_create(buffer, size);
      const start = e.tw_last_error();
      const memory = new Uint8Array(e.memory.buffer);
      const end = memory.indexOf(0, start);
      return [{handle, terminated:end >= 0, diagnostic:end >= 0 ? decoder.decode(memory.slice(start, end)) : ''}];
    } finally {
      if (handle) e.tw_destroy(handle);
      e.tw_free(buffer);
    }
  },
  parse_unicode(context, source) {
    const handle = tower.create(guestString(context, source));
    try { return [runToEnd(tower, handle).end]; }
    finally { tower.destroy(handle); }
  },
});

const expected = await readFile(new URL('../../scaffolding/tests/utf8_roundtrip.expected', import.meta.url));
const checkEngine = await byteEngineCase(tower, llvm, expected);

test('the browser compiler links the Tower codec, with Unicode and malformed-input agreement', () => {
  const e = tower.exports;
  checkCodec(e, e.tw_alloc, e.tw_free);
  return check(root + 'sources');
});

test('the compiler can recompile its own codec into standalone Wasm without runtime imports', async () => {
  try { await check(root + 'standalone'); }
  finally {
    if (result) standalone.tower_deallocate(result);
    compiled = standalone = result = undefined;
  }
});

test('the same Tower utility executes in the interpreter and LLVM, including canonical round trips',
  () => checkEngine(root + 'roundtrip'));
