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
let lastReset, resetCount;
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
  subject_seed(ctx, source, size) {
    seed = e.tw_alloc(size);
    if (!seed) throw new Error('Cannot allocate byte-buffer fixture input');
    new Uint8Array(e.memory.buffer).set(ctx.memory().subarray(source, source + size), seed);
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
    const formatted = subject.format(parser);
    lastReset = {input, end, formatted, events};
    resetCount++;
  },
  reset_status:ctx => moduleText(ctx, lastReset.end.status),
  reset_has_format_error:() => lastReset.formatted.error !== undefined,
  reset_count:() => resetCount,
  reset_generated() {
    const node = lastReset.events.find(event => event.status === 'statement').nodes[0];
    const bytes = text.encode(lastReset.input);
    observations.set('invocation', bytes.subarray(node.start, node.end));
    observations.set('replacement', bytes.subarray(node.origin.templateStart, node.origin.templateEnd));
    observations.set('formatted', text.encode(lastReset.formatted.source));
    return node.origin.generated;
  },
}});

const check = await engineSuite({subject, bindings:current => ({
  bytes_observe(ctx, key) { observations.set(guestString(ctx, key), text.encode(current().output)); },
  bytes_reflect(ctx, handle, width, name) {
    const key = guestString(ctx, name);
    layouts.set(width, subject.foundation(handle).types.find(type => type.name === key));
  },
})});

test('compiler byte buffers share target layouts and interpreter/LLVM semantics', async () => {
  observations.set('expected', expected);
  await check('byte_executions');
  runSelectedTest(runner, cases + 'layout_and_execution.tower');
});

test('the browser compiler owns its source using the compiled Tower buffer exports', () => {
  buffer = e.tw_alloc(12);
  e.bytes_init(buffer);
  try {
    runSelectedTest(runner, cases + 'exported_buffer.tower');
  } finally {
    e.bytes_dispose(buffer);
    if (seed) e.tw_free(seed);
    seed = undefined;
    e.tw_free(buffer);
  }
});

test('source resets retain grammar provenance and formatting', () => {
  resetCount = 0;
  parser = subject.create(grammar);
  try { runSelectedTest(runner, cases + 'reset_provenance.tower'); }
  finally { subject.destroy(parser); lastReset = undefined; }
});
