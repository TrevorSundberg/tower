import {test} from 'node:test';
import {formatGuest} from './formatter_host.mjs';
import {copyText} from './guest_text.mjs';
import {readFileSync} from 'node:fs';
import {selectedTestSteps} from './selected_test.mjs';
import {executeGuest} from './language_engine_host.mjs';
import {files} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower, runLLVM} from './compiler_test_host.mjs';

const tower = await openTower();
const llvm = process.env.TOWER_INTERPRETER_ONLY ? null : await openLLVM();
const cases = '.tower/compiler/generics_cases/';
const source = path => fixtureSource('.tower/' + path + '.tower');
const expected = path => readFileSync(new URL('../../scaffolding/' + path + '.expected', import.meta.url));

// Only the current registration owns these observations. The selected Tower
// declaration runs in a separate interpreter and reads counted copies.
let program, direct, engine, pending;
const encoder = new TextEncoder();
const checks = await openTower({threads:{capacity:1}, imports:{
  template_select(context, name) {
    const path = guestString(context, name);
    program = {source:source(path), expected:expected(path)};
    direct = engine = undefined;
  },
  template_engine(_context, width, fast, replay) {
    engine = executeGuest(tower, replay ? direct.foundation : program.source, Number(width), Boolean(fast));
    if (!replay) direct = engine;
  },
  template_last_direct() { engine = direct; },
  template_llvm(_context, replay, optimize) {
    if (pending) throw new Error('Previous template link is still running');
    const input = replay ? direct.foundation : program.source;
    pending = runLLVM(llvm, input, {optimize:Boolean(optimize)}).then(result => { engine = result; });
  },
  case_ready:() => pending === undefined,
  template_truncated: () => (engine ?? program).outputTruncated,
  template_has_llvm: () => Boolean(llvm),
  template_read(context, key, dest, capacity) {
    const field = guestString(context, key);
    const row = engine ?? program;
    const value = field === 'diagnostic' ? (row.error ?? row.compilerError ?? '') : row[field];
    const bytes = typeof value === 'string' ? encoder.encode(value) : value;
    if (!(bytes instanceof Uint8Array)) throw new Error('Missing template observation ' + field);
    if (dest && bytes.length <= Number(capacity)) context.memory().set(bytes, Number(dest));
    return bytes.length;
  },
  template_format(context) {
    engine = undefined;
    const {formatted, ...parse} = formatGuest(tower, program.source);
    Object.assign(program, parse, {formatted:formatted.source});
    return formatted.error === undefined ? 0 : copyText(context, formatted.error);
  },
  template_reject(context, name, width, fast, offset) {
    const path = guestString(context, name);
    const result = executeGuest(tower, source(path), Number(width), Boolean(fast));
    program = {...result, error:result.error ?? '', errorFile:result.errorFile ?? '', expected:expected(path)};
    engine = undefined;
    if (!Number.isSafeInteger(result.errorOffset) || result.errorOffset < 0 || result.errorOffset > 0xffffffff) return false;
    const memory = context.memory();
    new DataView(memory.buffer, memory.byteOffset).setUint32(offset, result.errorOffset, true);
    return true;
  },
  template_steps: () => program.steps,
}});
checks.configureModules({files:files.filter(({path}) => path.startsWith(cases) ||
  path.startsWith('.tower/library/') || path === '.tower/backend/text.tower')});

function register(title, entry) {
  test(title, async () => {
    try {
      for (const _ of selectedTestSteps(checks, cases + entry + '_test.tower', 300, {suffix:'_browser_test.tower'})) {
        if (pending) { await pending; pending = undefined; }
      }
    } finally {
      try { await pending; }
      finally { pending = program = direct = engine = undefined; }
    }
  });
}

register('compiler scans preserve token ownership and interleaved specialization identities', 'scans');
register('the short fixed-size stack example specializes type and integer arguments', 'inline_stack');
register('integer type arguments preserve identity, forward through constructors and resolve array lengths', 'integer_forwarding');
register('invalid integer type argument: zero length', 'zero_length');
register('invalid integer type argument: excessive length', 'excessive_length');
register('invalid integer type argument: negative unsigned argument', 'unsigned_negative');
register('invalid integer type argument: type instead of integer', 'type_for_size');
register('invalid integer type argument: boolean argument type', 'boolean_parameter');
register('invalid integer type argument: mutable storage', 'mutable');
register('immutable known storage supplies an integer type argument', 'known');
register('nested integer negation supplies a valid array extent', 'negation');
register('generic calls bind types without replacing value identifiers or duplicating effects', 'call_effects');
register('template names bind forward and recursion reuses concrete nodes', 'forward_recursion');
register('nominal identities, type-argument shapes and generated name collisions stay distinct', 'nominal_collision');
register('the typed vector grows scalar and pointer storage with target layouts', 'vector_growth');
register('invalid templates fail before effects and retain instantiation context', 'invalid_templates');
