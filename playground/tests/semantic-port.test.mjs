import {after, test} from 'node:test';
import {readFileSync, writeFileSync} from 'node:fs';
import {readFile, mkdir} from 'node:fs/promises';
import {loadTower as createTower} from '../src/tower-host.mjs';
import {builtins, executeWasm, files} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openLLVM, openTower} from './compiler_test_host.mjs';
import {selectedTestSteps} from './selected_test.mjs';

const root = '.tower/tests/';
const cases = root + 'semantic_port_cases/';
const expectedFiles = new URL('../../scaffolding/tests/semantic_port_cases/', import.meta.url);
const tower = await openTower();
const llvm = await openLLVM();
const artifacts = process.env.TOWER_TEST_ARTIFACTS;
if (artifacts) await mkdir(artifacts, {recursive:true});

const subjects = [];
let records, stage, pending;
const imports = {
  semantic_register: (context, name) => { subjects.push(guestString(context, name)); },
  semantic_subject(context, file) {
    const entry = root + guestString(context, file) + '.tower';
    tower.configureModules({entry});
    llvm.configureModules({entry});
    records.source = fixtureSource(entry);
    records.save?.('source.tower', records.source);
  },
  semantic_invalid_directory(context, directory, path) {
    records.directory = guestString(context, directory);
    const entry = guestString(context, path);
    tower.configureModules({entry});
    llvm.configureModules({entry});
  },
  semantic_use_output(context, width, route) {
    records.source = sourceText(records[width][guestString(context, route)].output, 'generated source');
  },
  semantic_run(context, width, route, fast, format) {
    const mode = guestString(context, route), bits = width * 8;
    records.phase?.(`compile ${bits}-bit ${mode}`);
    const result = portable(records.source, width, fast, format,
      () => records.phase?.(`execute ${bits}-bit ${mode}`), () => records.phase?.(`format ${bits}-bit ${mode}`));
    widthRecords(width)[mode] = result;
    if (fast && typeof result.foundation === 'string') records.save?.(bits + '_canonical.tower', result.foundation);
  },
  semantic_reparse(context, width, original, replay, fast) {
    const row = records[width], bits = width * 8;
    const source = sourceText(row[guestString(context, original)].foundation, 'canonical Foundation');
    records.phase?.(`canonical reparse ${bits}-bit`);
    row[guestString(context, replay)] = portable(source, width, fast, true,
      () => records.phase?.(`canonical execute ${bits}-bit`));
  },
  semantic_emit(context, width, original, route, optimizeFlag) {
    const row = records[width], bits = width * 8, optimize = Boolean(optimizeFlag);
    const mode = guestString(context, route), profile = bits + '_' + mode;
    const canonical = sourceText(row[guestString(context, original)].foundation, 'canonical Foundation');
    records.phase?.(`LLVM Foundation ${bits}-bit optimize=${optimize}`);
    const rebuilt = llvm.compile(canonical, {emit:'foundation', optimize, target:`wasm${bits}-unknown-unknown`}) ?? {};
    row[mode] = {...compilation(rebuilt), foundation:rebuilt.foundation, ir:rebuilt.after, optimize};
    if (rebuilt.status !== 'compiled' || typeof rebuilt.foundation !== 'string') {
      records.save?.(profile + '_error.json', JSON.stringify(rebuilt, null, 2));
      return;
    }
    records.save?.(profile + '_before.ll', rebuilt.before);
    records.save?.(profile + '_after.ll', rebuilt.after);
    records.save?.(profile + '_rebuilt.tower', rebuilt.foundation);
  },
  semantic_run_emitted(context, width, route, fast) {
    const row = records[width][guestString(context, route)], profile = `${width * 8}-bit optimize=${row.optimize}`;
    records.phase?.('LLVM Foundation reparse ' + profile);
    Object.assign(row, portable(sourceText(row.foundation, 'LLVM Foundation'), width, fast, false,
      () => records.phase?.('LLVM Foundation execute ' + profile), undefined,
      () => records.phase?.('LLVM Foundation Fast select ' + profile)));
  },
  semantic_link(context, width, canonical, label, route) {
    if (pending) throw new Error('Linked Wasm execution is still pending');
    const original = guestString(context, canonical), row = widthRecords(width), key = guestString(context, route);
    const source = original ? sourceText(row[original].foundation, 'canonical Foundation') : records.source;
    pending = executable(source, records.save, guestString(context, label), records.phase).then(result => { row[key] = result; });
  },
  semantic_ready: () => pending === undefined,
  semantic_reject(context, file, width) {
    const name = guestString(context, file);
    if (!/^[a-z0-9_]+$/.test(name)) throw new Error('Invalid diagnostic fixture ' + name);
    const path = records.directory + '/' + name;
    stage = path + ' / ' + width + ' / diagnostic offset';
    const source = fixtureSource(root + path + '.tower');
    let result;
    if (width) {
      const handle = tower.compile(source, {pointerBytes:width});
      try { result = tower.execute(handle); }
      finally { tower.destroyExecution(handle); }
    } else {
      result = llvm.compile(source);
    }
    records[width] = {rejected:result};
    records.diagnostic = new URL('../' + path + '.expected', expectedFiles);
    return typeof result?.errorOffset === 'number' ? result.errorOffset : NaN;
  },
  semantic_bytes(context, width, route, field, size) {
    route = guestString(context, route);
    field = guestString(context, field);
    stage = [records.diagnostic?.pathname.split('/').pop(), width, route, field].filter(v => v != null).join(' / ');
    let bytes;
    if (route === 'diagnostic') {
      bytes = readFileSync(records.diagnostic);
    } else if (route === 'expected') {
      if (!/^[a-z0-9_]+$/.test(field)) throw new Error('Invalid expected file ' + field);
      bytes = readFileSync(new URL(field + '.expected', expectedFiles));
    } else {
      const row = records[width]?.[route];
      let value = row?.[field];
      if (field === 'outputTruncated' || field === 'compileTruncated') value = JSON.stringify(value);
      if (typeof value !== 'string') return 0;
      if (field === 'status' || field === 'compilation') stage += ' = ' + value + ' ' + (row.error || row.compileError || '');
      bytes = Buffer.from(value);
    }
    if (context.pointerBytes !== 4) throw new Error('Expected a wasm32 assertion program');
    const address = context.allocate(bytes.length + 1);
    if (!address) throw new Error('Cannot allocate ' + field);
    const memory = context.memory();
    memory.set(bytes, address);
    memory[address + bytes.length] = 0;
    new DataView(memory.buffer, memory.byteOffset).setUint32(size, bytes.length, true);
    return address;
  },
};

const assertionFiles = files.filter(({path}) => (path.startsWith(cases) && path.endsWith('_test.tower')) ||
  [cases + 'runs.tower', cases + 'results.tower', '.tower/library/testing.tower', '.tower/library/test_fixtures.tower',
   '.tower/backend/text.tower', '.tower/library/vector.tower'].includes(path));
const checks = await createTower(await readFile(process.env.TOWER_TEST_WASM ||
  new URL('../../build/browser-wasi/tower.wasm', import.meta.url)), undefined, builtins.foundation,
  undefined, builtins.bedrock, {tower:builtins.tower, builtins, imports, threads:{capacity:1}, project:{files:assertionFiles}});
after(() => checks.close());

function portable(source, pointerBytes, fast, format, executePhase, formatPhase, selectPhase) {
  const handle = tower.compile(source, {pointerBytes});
  try {
    if (fast) {
      selectPhase?.();
      try { tower.useFast(handle); }
      catch (error) {
        const compiled = tower.execute(handle, 0);
        if (compiled?.status === 'error') return compiled;
        throw error;
      }
    }
    executePhase?.();
    let result, output = '', outputTruncated = false;
    do {
      result = tower.execute(handle, 100000) ?? {};
      // Keep the first non-false flag across chunks, including a missing field.
      if (outputTruncated === false) outputTruncated = result.outputTruncated;
      if (typeof result.output !== 'string') output = undefined;
      else if (output !== undefined) output += result.output;
    } while (result.status === 'executing');
    const row = {...result, output, outputTruncated};
    if (format && result.status === 'done') {
      formatPhase?.();
      const formatted = tower.foundation(handle) ?? {};
      row.formatError = formatted.error ?? '';
      if (!formatted.error) row.foundation = formatted.source;
    }
    return row;
  } finally { tower.destroyExecution(handle); }
}

function compilation(result) {
  return {compilation:result.status, compileError:result.error, compileTruncated:result.outputTruncated ?? false};
}

async function executable(source, save, label, phase) {
  phase?.('LLVM executable ' + label);
  const compiled = llvm.compile(source) ?? {};
  const row = compilation(compiled);
  if (compiled.status !== 'compiled' || !compiled.wasm) {
    save?.('executable_' + label + '_error.json', JSON.stringify(compiled, null, 2));
    return row;
  }
  save?.('executable_' + label + '.wasm', compiled.wasm);
  phase?.('LLVM executable run ' + label);
  try { return {...row, ...await executeWasm(compiled)}; }
  catch (error) { throw new Error(`LLVM ${label} Wasm execution: ${error.message}`, {cause:error}); }
}

function widthRecords(width) {
  return records[width] ??= {};
}

function sourceText(text, description) {
  if (typeof text !== 'string') throw new Error('Missing ' + description);
  return text;
}

async function check(program, runs = {}) {
  records = runs;
  stage = program;
  try {
    for (const _ of selectedTestSteps(checks, cases + program + '_test.tower', 4096, {suffix:'_browser_test.tower'})) {
      if (pending) { await pending; pending = undefined; }
    }
  } catch (error) {
    throw new Error(`${program} (${stage}): ${error.message}`, {cause:error});
  } finally {
    try { await pending; } finally { pending = records = undefined; }
  }
}

await check('inventory');

test('Tower semantic compiler preserves layouts, bindings, templates, and Foundation round trips', () => check('layouts'));

for (const name of subjects) {
  test(`Tower ${name} agrees across graph, fast, LLVM and Foundation text`, async context => {
    const phase = label => console.error(process.env.TOWER_TEST_PHASES
      ? JSON.stringify({case:name, phase:label, pid:process.pid, milliseconds:performance.now(),
        cpu:process.cpuUsage(), rss:process.memoryUsage().rss, maxRssKiB:process.resourceUsage().maxRSS,
        portableCapacityBytes:tower.exports.memory.buffer.byteLength, llvmCapacityBytes:llvm.memoryCapacityBytes()})
      : `${name}: ${label}`);
    if (process.env.TOWER_TEST_PHASES) context.after(() => phase('released'));
    const save = (suffix, data) => { if (artifacts) writeFileSync(`${artifacts}/${name}_${suffix}`, data); };
    await check('matrix', {0:{case:{subject:name}}, phase, save});
    phase('complete');
  });
}

test('Tower semantic diagnostics agree between interpreter and LLVM entry points', () => check('diagnostics'));
test('Tower-generated deep layout dependencies compile without recursive traversal', () => check('deep'));
test('Tower control-flow parser rejects incomplete and unbraced bodies', () => check('syntax'));
