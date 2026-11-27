import {after} from 'node:test';
import {readFile} from 'node:fs/promises';
import {byteEngineCase} from './byte_engine_case.mjs';
import {runToEnd} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower} from './compiler_test_host.mjs';
import {caseRoster, runSelectedTest} from './selected_test.mjs';

const roster = caseRoster('../../scaffolding/library/bytes_cases/browser_cases.tower');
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
  ...roster.imports,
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

async function checkLayout(entry, chunks, suffix) {
  try { await checkEngine('library/bytes_cases/' + entry, chunks, suffix); }
  finally { layout = undefined; }
}

function checkBuffer(entry, chunks, suffix) {
  buffer = e.tw_alloc(12);
  if (!buffer) throw new Error('Cannot allocate ByteBuffer header');
  e.bytes_init(buffer);
  try {
    runSelectedTest(runner, cases + entry + '_test.tower', chunks, {suffix});
  } finally {
    e.bytes_dispose(buffer);
    if (seed) e.tw_free(seed);
    seed = undefined;
    e.tw_free(buffer);
  }
}

function checkParser(entry, chunks, suffix) {
  parser = subject.create(grammar);
  try { runSelectedTest(runner, cases + entry + '_test.tower', chunks, {suffix}); }
  finally { subject.destroy(parser); }
}

const operations = {engine:checkLayout, buffer:checkBuffer, parser:checkParser};
roster.register(runner, 'cases', (entry, chunks, suffix, _context, operation) =>
  operations[operation](entry, chunks, suffix));
