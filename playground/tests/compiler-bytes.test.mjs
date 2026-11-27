import {test} from 'node:test';
import {engineSuite} from './engine_case_host.mjs';
import {moduleText} from './module_case_host.mjs';
import {readFile} from 'node:fs/promises';
import {runToEnd} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openTower, runSelectedTest} from './compiler_test_host.mjs';

const cases = '.tower/library/bytes_cases/';
const grammar = fixtureSource(cases + 'source_reset.tower');
const expected = await readFile(new URL('../../scaffolding/library/bytes_cases/roundtrip.expected', import.meta.url));
const subject = await openTower();

const text = new TextEncoder();
const observations = new Map();
const layouts = new Map();
const resets = [];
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
  reflected_size: (_, width) => layouts.get(width).size,
  reflected_alignment: (_, width) => layouts.get(width).alignment,
  reflected_field_count: (_, width) => layouts.get(width).fields.length,
  reflected_offset: (_, width, field) => layouts.get(width).fields[field].offset,
  seed_address: () => seed,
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
    const formatted = subject.format(parser);
    resets.push({end, formatError:formatted.error});
    if (end.status === 'error' || formatted.error !== undefined) return false;
    const node = events.find(event => event.status === 'statement').nodes[0];
    const bytes = text.encode(input);
    observations.set('invocation', bytes.subarray(node.start, node.end));
    observations.set('replacement', bytes.subarray(node.origin.templateStart, node.origin.templateEnd));
    observations.set('formatted', text.encode(formatted.source));
    return node.origin.generated;
  },
}});

const check = await engineSuite({subject, bindings:current => ({
  bytes_observe(ctx, key) { observations.set(guestString(ctx, key), text.encode(current().output)); },
  bytes_reflect(_, handle, width) {
    layouts.set(width, subject.foundation(handle).types.find(type => type.name === 'ByteBuffer'));
  },
  reset_count:() => resets.length,
  reset_status:(ctx, index) => moduleText(ctx, resets[index].end.status),
  reset_format_error:(_, index) => resets[index].formatError !== undefined,
})});

test('compiler byte buffers share target layouts and interpreter/LLVM semantics', async () => {
  observations.set('expected', expected);
  await check('byte_executions');
  runSelectedTest(runner, cases + 'layout_and_execution.tower');
});

test('the browser compiler owns its source using the compiled Tower buffer exports', () => {
  buffer = e.tw_alloc(12);
  seed = e.tw_alloc(5);
  e.bytes_init(buffer);
  try {
    new Uint8Array(e.memory.buffer).set(text.encode('Tower'), seed);
    runSelectedTest(runner, cases + 'exported_buffer.tower');
  } finally {
    e.bytes_dispose(buffer);
    e.tw_free(seed);
    e.tw_free(buffer);
  }
});

test('source resets retain grammar provenance and formatting', async () => {
  resets.length = 0;
  parser = subject.create(grammar);
  try { runSelectedTest(runner, cases + 'reset_provenance.tower'); }
  finally { subject.destroy(parser); }
  await check('byte_resets');
});
