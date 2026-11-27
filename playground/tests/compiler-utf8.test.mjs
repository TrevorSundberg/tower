import {test} from 'node:test';
import {fixtureSource, guestString, openLLVM, openTower} from './compiler_test_host.mjs';
import {engineSuite} from './engine_case_host.mjs';
import {moduleText, selectedCases} from './module_case_host.mjs';
import {runToEnd} from './compiler-fixtures.mjs';

const tower = await openTower();
const llvm = await openLLVM();
const checkEngine = await engineSuite({subject:tower, llvmHost:llvm});
const decoder = new TextDecoder('utf-8', {fatal:true, ignoreBOM:true});
const encoder = new TextEncoder();
let state = 0, corpus, generator, codec, scratch, input, compiled, module, diagnosticEnd;
const inputs = [], scalars = [];
const memory = () => new Uint8Array(codec.memory.buffer);

const check = selectedCases('utf8_cases', {
  corpus_status(ctx) {
    corpus ??= llvm.compile(fixtureSource('.tower/tests/utf8_wasm_cases.tower'));
    return moduleText(ctx, corpus.status);
  },
  visit_corpus() {
    generator ??= new WebAssembly.Module(corpus.wasm);
    const e = new WebAssembly.Instance(generator, {env:{
      record_utf8_input(ptr, length) { inputs.push(new Uint8Array(e.memory.buffer, ptr, length).slice()); },
      record_utf8_scalar(value) { scalars.push(value >>> 0); },
    }}).exports;
    state = e.all_utf8_inputs(state);
    return state;
  },
  input_count:() => inputs.length,
  scalar_count:() => scalars.length,
  scalar_at:(_, index) => scalars[index],
  select_input(_, index, sentinel) {
    input = inputs[index];
    memory().set(input, scratch);
    new DataView(codec.memory.buffer).setUint32(scratch + 16, sentinel, true);
    return input.length;
  },
  input_byte:(_, index) => input[index],
  reference_scalar(_, count) {
    try { return decoder.decode(input.subarray(0, count)).codePointAt(0); }
    catch (error) { if (error instanceof TypeError) return -1; throw error; }
  },
  reference_valid() {
    try { decoder.decode(input); return true; }
    catch (error) { if (error instanceof TypeError) return false; throw error; }
  },
  reference_encode(ctx, scalar, ptr) {
    const bytes = encoder.encode(String.fromCodePoint(scalar));
    ctx.memory().set(bytes, ptr);
    return bytes.length;
  },
  decode_input:() => codec.tower_utf8_decode(scratch, input.length, scratch + 16),
  decoded_scalar:() => new DataView(codec.memory.buffer).getUint32(scratch + 16, true),
  validate_input:(_, reject) => codec.tower_utf8_validate(scratch, input.length, reject),
  encode_size:(_, scalar) => codec.tower_utf8_encode(scalar, 0, 0),
  encode_guarded(ctx, scalar, capacity, guard, ptr, length) {
    memory().fill(guard, scratch + 31, scratch + 31 + length);
    const written = codec.tower_utf8_encode(scalar, scratch + 32, capacity);
    ctx.memory().set(memory().subarray(scratch + 31, scratch + 31 + length), ptr);
    return written;
  },
  invalid_source(ctx, ptr, length) {
    memory().set(ctx.memory().subarray(ptr, ptr + length), scratch);
    const handle = codec.tw_create(scratch, length);
    if (handle) tower.destroy(handle);
    return handle;
  },
  last_diagnostic(ctx) {
    const start = codec.tw_last_error();
    const bytes = memory();
    diagnosticEnd = bytes.indexOf(0, start);
    return diagnosticEnd < 0 ? 0 : moduleText(ctx, decoder.decode(bytes.subarray(start, diagnosticEnd)));
  },
  parse_unicode(ctx, source) {
    const handle = tower.create(guestString(ctx, source));
    try { return moduleText(ctx, runToEnd(tower, handle).end.status); }
    finally { tower.destroy(handle); }
  },
  compile_codec(ctx, source) {
    compiled = llvm.compile(guestString(ctx, source));
    return moduleText(ctx, compiled.status);
  },
  instantiate_codec() {
    module = new WebAssembly.Module(compiled.wasm);
    codec = new WebAssembly.Instance(module, {}).exports;
    scratch = codec.tower_allocate(64, 1);
    return WebAssembly.Module.imports(module).length;
  },
  compiled_size:() => compiled.wasm.length,
  compiled_copy:(ctx, ptr) => ctx.memory().set(compiled.wasm, ptr),
  decode_at_end(ctx, ptr, length) {
    const bytes = memory(), start = bytes.length - length;
    bytes.set(ctx.memory().subarray(ptr, ptr + length), start);
    return codec.tower_utf8_decode(start, length, scratch + 16);
  },
}, undefined, 'codec_test.tower');

async function checkCodec(name) {
  try { await check(name, 12000); }
  finally {
    if (scratch) {
      if (codec === tower.exports) codec.tw_free(scratch);
      else codec.tower_deallocate(scratch);
    }
    scratch = 0;
    inputs.length = scalars.length = 0;
    input = codec = compiled = module = undefined;
  }
}

test('the browser compiler links the Tower codec, with Unicode and malformed-input agreement', () => {
  codec = tower.exports;
  scratch = codec.tw_alloc(64);
  return checkCodec('compiler');
});
test('the compiler can recompile its own codec into standalone Wasm without runtime imports',
  () => checkCodec('standalone'));
test('the same Tower utility executes in the interpreter and LLVM, including canonical round trips',
  () => checkEngine('utf8_roundtrip'));
