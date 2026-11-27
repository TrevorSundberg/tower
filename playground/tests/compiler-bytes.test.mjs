import {after, test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {byteEngineCase} from './byte_engine_case.mjs';
import {runToEnd} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runStandaloneTest} from './compiler_test_host.mjs';

const cases = '.tower/library/bytes_cases/';
const grammar = fixtureSource(cases + 'source_reset.tower');
const expected = await readFile(new URL('../../scaffolding/library/bytes_cases/roundtrip.expected', import.meta.url));
const subject = await openTower();
const llvm = await openLLVM();
after(() => llvm.close?.());

const text = new TextEncoder();
const observations = new Map();
const e = subject.exports;
let buffer, seed, parser;
const header = offset => new DataView(e.memory.buffer).getUint32(buffer + offset, true);

// The assertions execute in a separate reactor. Only these callbacks touch the subject's memory and parser.
const runner = await openTower({imports: {
  read_observation(context, name, destination, capacity) {
    const bytes = observations.get(guestString(context, name));
    if (destination && bytes.length <= capacity) context.memory().set(bytes, destination);
    return bytes.length;
  },
  subject_seed(context, bytes, length) {
    seed = e.tw_alloc(length);
    if (!seed) throw new Error('Cannot allocate byte-buffer seed');
    new Uint8Array(e.memory.buffer).set(context.memory().subarray(bytes, bytes + length), seed);
    return seed;
  },
  buffer_data: () => header(0),
  buffer_length: () => header(4),
  buffer_capacity: () => header(8),
  subject_byte: (_, address) => new Uint8Array(e.memory.buffer)[address],
  subject_assign: (_, address, length) => e.bytes_assign_text(buffer, address, length),
  subject_append: (_, address, length) => e.bytes_append(buffer, address, length),
  subject_reserve: (_, capacity) => e.bytes_reserve(buffer, capacity),
  reset_source(_, leadingBlank) {
    const input = leadingBlank ? '\n' + grammar : grammar;
    subject.reset(parser, input);
    const {events, end} = runToEnd(subject, parser);
    observations.set('parser status', text.encode(end.status));
    const formatted = subject.format(parser);
    observations.set('format error present', Uint8Array.of(Number(formatted.error !== undefined)));
    const node = events.find(event => event.status === 'statement')?.nodes[0];
    if (!node?.origin) return false;
    const bytes = text.encode(input);
    observations.set('invocation', bytes.subarray(node.start, node.end));
    observations.set('replacement', bytes.subarray(node.origin.templateStart, node.origin.templateEnd));
    observations.set('formatted', text.encode(formatted.source));
    return node.origin.generated;
  },
}});

let layout;
const checkEngine = await byteEngineCase(subject, llvm, expected, {
  reflected_size: () => layout.size,
  reflected_alignment: () => layout.alignment,
  reflected_field_count: () => layout.fields.length,
  reflected_offset: (_, index) => layout.fields[index].offset,
}, (foundation, name) => {
  layout = foundation?.types?.find(type => type.name === name);
  return {hasLayout:!!layout};
});

test('compiler byte buffers share target layouts and interpreter/LLVM semantics', async () => {
  try { await checkEngine('library/bytes_cases/layout_and_execution'); }
  finally { layout = undefined; }
});

test('the browser compiler owns its source using the compiled Tower buffer exports', () => {
  buffer = e.tw_alloc(12);
  if (!buffer) throw new Error('Cannot allocate ByteBuffer header');
  e.bytes_init(buffer);
  try {
    runStandaloneTest(runner, cases + 'exported_buffer_test.tower');
  } finally {
    e.bytes_dispose(buffer);
    if (seed) e.tw_free(seed);
    seed = undefined;
    e.tw_free(buffer);
  }
});

test('source resets retain grammar provenance and formatting', () => {
  parser = subject.create(grammar);
  try { runStandaloneTest(runner, cases + 'reset_provenance_test.tower'); }
  finally { subject.destroy(parser); }
});
