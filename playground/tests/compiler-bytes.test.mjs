import {after, test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {observationImports} from './browser_observations.mjs';
import {foundationFields} from './language_engine_host.mjs';
import {runToEnd} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, runLLVM, openLLVM, openTower, runStandaloneTest} from './compiler_test_host.mjs';

const cases = '.tower/library/bytes_cases/';
const source = fixtureSource(cases + 'roundtrip.tower');
const grammar = fixtureSource(cases + 'source_reset.tower');
const expected = await readFile(new URL('../../scaffolding/library/bytes_cases/roundtrip.expected', import.meta.url));
const subject = await openTower();
const llvm = await openLLVM();
after(() => llvm.close?.());

const text = new TextEncoder();
const observations = new Map();
const layouts = new Map();
const e = subject.exports;
let buffer, seed, parser, rows;
const header = offset => new DataView(e.memory.buffer).getUint32(buffer + offset, true);

// The assertions execute in a separate reactor. Only these callbacks touch the subject's memory and parser.
const runner = await openTower({imports: {
  ...observationImports(() => rows),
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

test('compiler byte buffers share target layouts and interpreter/LLVM semantics', async () => {
  rows = [{...await runLLVM(llvm, source), expected}];
  try {
    for (const pointerBytes of [4, 8]) {
      const handle = subject.compile(source, {pointerBytes});
      let canonical;
      try {
        const direct = subject.execute(handle, 100000);
        const foundation = direct.status === 'done' ? subject.foundation(handle) : undefined;
        const fields = foundationFields(foundation);
        canonical = fields.foundation;
        const layout = foundation?.types?.find(type => type.name === 'ByteBuffer');
        layouts.set(pointerBytes, layout);
        rows.push({...direct, ...fields, hasLayout:!!layout});
      } finally { subject.destroyExecution(handle); }
      let replay;
      if (typeof canonical === 'string') {
        const handle = subject.compile(canonical, {pointerBytes});
        try { replay = subject.execute(handle, 100000); }
        finally { subject.destroyExecution(handle); }
      }
      rows.push(replay, await runLLVM(llvm, canonical));
    }
    runStandaloneTest(runner, cases + 'layout_and_execution_test.tower');
  } finally { rows = undefined; layouts.clear(); }
});

test('the browser compiler owns its source using the compiled Tower buffer exports', () => {
  buffer = e.tw_alloc(12);
  seed = e.tw_alloc(5);
  e.bytes_init(buffer);
  try {
    new Uint8Array(e.memory.buffer).set(text.encode('Tower'), seed);
    runStandaloneTest(runner, cases + 'exported_buffer_test.tower');
  } finally {
    e.bytes_dispose(buffer);
    e.tw_free(seed);
    e.tw_free(buffer);
  }
});

test('source resets retain grammar provenance and formatting', () => {
  parser = subject.create(grammar);
  try { runStandaloneTest(runner, cases + 'reset_provenance_test.tower'); }
  finally { subject.destroy(parser); }
});
