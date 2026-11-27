import {after, test} from 'node:test';
import {readFile} from 'node:fs/promises';
import {writeFileSync} from 'node:fs';
import {join} from 'node:path';
import {builtins, files, loadTower, loadTowerBytes, generatedSource, loadLLVM, executeWasm} from './compiler-fixtures.mjs';
import {loadTower as createTower} from '../src/tower-host.mjs';
import {platformImports} from '../src/platform.mjs';
import {copyText, guestString} from './guest_text.mjs';
import {runSelectedTest} from './selected_test.mjs';
import {observationSuite} from './node_observations.mjs';
import {originalDiagnostic} from '../src/foundation-source.mjs';

const read = path => readFile(new URL('../../' + path, import.meta.url));
const grammar = (await read('scaffolding/foundation.tower')).toString();
const towerBytes = await readFile(process.env.TOWER_TEST_WASM || new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
const llvmBytes = process.env.TOWER_TEST_LLVM_WASM ? undefined : await read('build/browser-wasi-llvm/tower-llvm.wasm');
const fixtures = 'playground/tests/fixtures/llvm_execution/';
// Select the two assertion files as entries. Neither has a same-stem owner.
const assertionOptions = {suffix:'_browser_test.tower'};
const idioms = JSON.parse(await read('scaffolding/tests/llvm-scalar-idioms.json'));

// Forward the real ABI operation and retain its arguments and return separately
// from program stdout. Reconstructed packages can also call the platform.
let writes;
function traceWrites(sink) {
  const platform = platformImports(sink);
  return {platform_write(context, stream, pointer, length) {
    const result = platform.platform_write(context, stream, pointer, length);
    writes?.push({stream, length:Number(length), result:Number(result)});
    return result;
  }};
}
const tower = await loadTowerBytes(towerBytes, undefined, grammar, grammar, undefined, {
  imports:traceWrites((_stream, bytes, context) => context.output(bytes)),
});
after(() => tower.close());
const llvm = await loadLLVM(llvmBytes, undefined, grammar, grammar);

const cases = [];
const inventory = observationSuite(() => ({
  register_case(ctx, name, path, golden, generate) {
    cases.push({name:guestString(ctx, name), file:guestString(ctx, path), golden:guestString(ctx, golden), generate});
  },
  local_case(ctx, name, stem, golden) {
    cases.push({name:guestString(ctx, name), file:fixtures + 'inputs/' + guestString(ctx, stem) + '.tower',
      golden:guestString(ctx, golden)});
  },
  idiom_count:() => idioms.length,
  register_idiom(_ctx, index) {
    const [name, source, expected] = idioms[index];
    cases.push({name, source, expected, scalar:true});
  },
}));
await inventory('llvm_inventory');

function execute(handle, scalar) {
  let result, output = '';
  writes = scalar ? [] : undefined;
  try {
    for (let batch = 0; batch < 1000; ++batch) {
      result = tower.execute(handle, 10000);
      output += result.output;
      if (result.status !== 'executing') break;
    }
    return {result, output, writes};
  } finally { writes = undefined; }
}

function* pipeline(row, source, sample, phase, save) {
  phase('Graph compile');
  const handle = tower.compile(source);
  try {
    phase('Graph execute');
    const graph = execute(handle, row.scalar);
    sample.graph = {...graph.result, output:graph.output};
    yield ['Graph', {...sample.graph, writes:graph.writes}];
    phase('Graph result', graph);
    phase('Fast compile');
    const fast = tower.compile(source);
    try {
      phase('Fast select');
      tower.useFast(fast);
      phase('Fast execute');
      const run = execute(fast, row.scalar);
      yield ['Fast', {...run.result, output:run.output, writes:run.writes}];
      phase('Fast result', run);
    } finally { tower.destroyExecution(fast); }

    phase('Foundation format');
    const formatted = tower.foundation(handle);
    sample.formatted = formatted;
    save('foundation_input.tower', formatted.source);
    for (const optimize of [false,true]) {
      const label = 'LLVM Foundation ' + optimize;
      phase(label);
      const {foundation, before, after, ...response} = llvm.compile(formatted.source, {emit:'foundation', optimize});
      save(`profile_${optimize}_response.json`, JSON.stringify(response,null,2)+'\n');
      if (foundation !== undefined) save(`profile_${optimize}_emitted.tower`, foundation);
      phase(label + ' result', {result:response});
      yield ['LLVM Foundation', {...response, optimize}];
      phase(label + ' package prepare');
      const prepared = tower.prepareFoundationPackage(foundation, {optimizationProfile:response.optimizationProfile});
      try {
        phase(label + ' Fast select');
        tower.useFast(prepared.handle);
        phase(label + ' Fast execute');
        const run = execute(prepared.handle, row.scalar);
        run.result = originalDiagnostic(run.result, formatted.spans, formatted.sourceMap);
        yield ['prepared execution', {...run.result, output:run.output, writes:run.writes}];
        phase(label + ' Fast result', run);
        phase(label + ' package bytes');
        const {buffer, byteOffset, byteLength} = prepared.bytecode;
        yield ['package profile', {profile:new DataView(buffer, byteOffset, byteLength).getUint32(24, true)}];
      } finally { tower.destroyExecution(prepared.handle); }
      // Release the prepared guest before independently reconstructing the cache.
      phase(label + ' package load');
      const restored = tower.loadBytecode(prepared.bytecode);
      try {
        phase(label + ' loaded execute');
        const run = execute(restored, row.scalar);
        run.result = originalDiagnostic(run.result, formatted.spans, formatted.sourceMap);
        yield ['loaded execution', {...run.result, output:run.output, writes:run.writes}];
        phase(label + ' loaded result', run);
      } finally { tower.destroyExecution(restored); }
    }
    phase('canonical roundtrip');
    const roundtrip = tower.compileFoundation(formatted.source);
    try {
      yield ['canonical roundtrip', {canonical:formatted.source, reformatted:tower.foundation(roundtrip).source}];
    } finally { tower.destroyExecution(roundtrip); }
    phase('LLVM Wasm compile');
    sample.compiled = llvm.compile(formatted.source);
    yield ['LLVM Wasm', sample.compiled];
  } finally { tower.destroyExecution(handle); }
}

let sample, assertionHost;
async function openAssertions() {
  const inputs = files.filter(({path}) => ['.tower/library/testing.tower', '.tower/library/test_fixtures.tower',
    '.tower/backend/text.tower', '.tower/library/vector.tower'].includes(path));
  for (const path of ['observations.tower', 'pipeline_test.tower', 'wasm_result_test.tower'])
    inputs.push({path, text:(await read(fixtures + path)).toString()});

  function field(context, key) {
    const name = guestString(context, key);
    if (name === 'case') return sample.row.name;
    if (name === 'expected') return sample.expected;
    if (name === 'scalar') return !!sample.row.scalar;
    if (name === 'traced') return sample.current.writes !== undefined;
    if (name === 'write count') return sample.current.writes.length;
    if (name.startsWith('write ')) return sample.current.writes[0][name.slice(6)];
    if (name === 'compiler diagnostic') return sample.current.error ?? '';
    return name.startsWith('graph ') ? sample.graph[name.slice(6)] : sample.current[name];
  }
  return createTower(towerBytes, undefined, grammar, undefined, builtins.bedrock, {
    builtins, tower:builtins.tower, project:{files:inputs}, threads:{capacity:1}, imports:{
      llvm_advance(context) {
        const next = sample.steps.next();
        if (next.done) return 0;
        sample.current = next.value[1];
        return copyText(context, next.value[0]);
      },
      llvm_text: (context, key) => copyText(context, field(context, key)),
      llvm_number(context, key) {
        const value = field(context, key);
        if (typeof value !== 'boolean' && !Number.isInteger(value)) throw new Error('Expected numeric observation');
        return Number(value);
      },
      llvm_bytes(context, key, length) {
        const value = field(context, key);
        if (typeof value !== 'string' && !Buffer.isBuffer(value)) throw new Error('Missing byte observation');
        const bytes = Buffer.from(value);
        const address = context.allocate(bytes.length || 1);
        if (!address) throw new Error('Cannot copy observed bytes');
        const memory = context.memory();
        memory.set(bytes, address);
        const view = new DataView(memory.buffer, memory.byteOffset, memory.byteLength);
        if (context.pointerBytes === 8) view.setBigUint64(Number(length), BigInt(bytes.length), true);
        else view.setUint32(Number(length), bytes.length, true);
        return address;
      },
      llvm_matches(context, key, pattern) {
        const text = field(context, key);
        if (typeof text !== 'string') throw new Error('Missing backend text');
        return new RegExp(guestString(context, pattern)).test(text);
      },
    },
  });
}
after(() => assertionHost?.close());

for (const row of cases) test(`LLVM matches interpreter: ${row.name}`, async () => {
  const phase = (label, details = {}) => {
    if (process.env.TOWER_TEST_PHASES) console.log(JSON.stringify({case:row.name, phase:label,
      milliseconds:performance.now(), cpu:process.cpuUsage(), rss:process.memoryUsage().rss,
      maxRssKiB:process.resourceUsage().maxRSS, portableCapacityBytes:tower.exports.memory.buffer.byteLength,
      portableLiveNodes:tower.exports.tw_live_nodes(), portableLegacyAllocations:tower.exports.tw_live_allocations(),
      packageBytes:tower.exports.tw_exec_bytecode_size(), ...details}));
  };
  const save = (suffix, value) => {
    if (process.env.TOWER_TEST_ARTIFACTS) writeFileSync(join(process.env.TOWER_TEST_ARTIFACTS,
      row.name.replaceAll(' ', '_') + '_' + suffix), value);
  };
  const source = row.generate ? await generatedSource(tower, new URL('../../' + row.file, import.meta.url))
    : row.source ?? (await read(row.file)).toString();
  save('source.tower', source);
  assertionHost ??= await openAssertions();
  sample = {row, expected:row.expected ?? await read(fixtures + 'expected/' + row.golden + '.expected')};
  sample.steps = pipeline(row, source, sample, phase, save);
  try {
    runSelectedTest(assertionHost, 'pipeline_test.tower', 300, assertionOptions);
    phase('LLVM Wasm execute');
    const actual = await executeWasm(sample.compiled);
    if (sample.graph.status === 'error')
      phase(`LLVM Wasm diagnostic: reference ${sample.graph.errorOffset}, returned ${actual.errorOffset}`);
    sample.current = originalDiagnostic(actual, sample.formatted.spans, sample.formatted.sourceMap);
    phase('LLVM Wasm result', {result:sample.current});
    runSelectedTest(assertionHost, 'wasm_result_test.tower', 300, assertionOptions);
    if (row.scalar) {
      // Keep the default linked execution above. Observe an independent call
      // through the real platform implementation with a separate byte sink.
      writes = [];
      try {
        const probe = await executeWasm(sample.compiled, undefined, {imports:traceWrites(() => {})});
        sample.current = {...originalDiagnostic(probe, sample.formatted.spans, sample.formatted.sourceMap), writes};
        phase('LLVM Wasm platform calls', {result:sample.current});
        runSelectedTest(assertionHost, 'wasm_result_test.tower', 300, assertionOptions);
      } finally { writes = undefined; }
    }
    phase('complete');
  } finally {
    sample.steps.return();
    sample = undefined;
    phase('released');
  }
});

let replayImport, runSignature;
const check = observationSuite(observe => ({
  run_after_print(ctx, statement) {
    const handle = tower.compile(grammar + '\nprint(99);\n' + guestString(ctx, statement));
    try { observe(tower.execute(handle)); }
    finally { tower.destroyExecution(handle); }
  },
  compile_bytes(ctx, address, length) {
    const text = new TextDecoder().decode(ctx.memory().subarray(address, address + length));
    observe(llvm.compile(text));
  },
  idiom_count:() => idioms.length,
  emit_idiom(_ctx, index) {
    const [, source,, intrinsic] = idioms[index];
    observe({...llvm.compile(source, {emit:'foundation'}), intrinsic:intrinsic ?? undefined});
  },
  replay_import() { observe(replayImport()); },
  run_signature(_ctx, packaged) { observe(runSignature(packaged)); },
}));

test('increment helper calls inline with a runtime pointer argument', async () => {
  const handle = tower.compile((await read(fixtures + 'inputs/increment_pair.tower')).toString());
  try {
    const compiled = llvm.compile(tower.foundation(handle).source);
    await check('llvm_inline', compiled);
  } finally { tower.destroyExecution(handle); }
});

test('functions are fully checked before effects', () => check('function_rejections'));
test('LLVM checks canonical foundation source before running passes', () => check('llvm_rejections'));
test('scalar idioms exercise LLVM intrinsic legalization with runtime inputs', () => check('llvm_intrinsics'));

test('LLVM bytecode preserves imported effects and original module diagnostics', async () => {
  for (const failing of [false, true]) for (const width of [4, 8]) for (const optimize of [false, true]) {
    const source = 'import foundation; import helper; print(answer());';
    tower.configureModules({entry:'main.tower', files:[{path:'helper.tower', text:failing ?
      'import foundation;\nfn answer(): i32 {\nvar zero = 0;\nvar result = 42 / zero;\nreturn result;\n}' :
      'import foundation;\nfn answer(): i32 { return 42; }'}]});
    const original = tower.compile(source, {pointerBytes:width});
    try {
      const formatted = tower.foundation(original);
      const reference = tower.execute(original, 100000);
      const compiled = llvm.compile(formatted.source, {emit:'foundation', optimize,
        target:width === 8 ? 'wasm64-unknown-unknown' : 'wasm32-unknown-unknown'});
      replayImport = () => {
        const guest = tower.compile(compiled.foundation, {pointerBytes:width});
        try {
          tower.useFast(guest);
          let result, output = '';
          do { result = tower.execute(guest, 100000); output += result.output; } while (result.status === 'executing');
          return {reference, actual:originalDiagnostic({...result, output}, formatted.spans, formatted.sourceMap)};
        } finally { tower.destroyExecution(guest); }
      };
      await check('llvm_imported_effects', compiled);
    } finally { replayImport = undefined; tower.destroyExecution(original); }
  }
});

test('LLVM bytecode preserves host signatures, nominal pointer types and public names', async () => {
  const source = (await read(fixtures + 'inputs/host_signature.tower')).toString();
  const wrong = source.replace('var pair: Pair;', 'struct Other { value: i32; } var pair: Other;');
  await check('llvm_wrong_pointer', llvm.compile(wrong, {emit:'foundation'}));
  for (const width of [4, 8]) for (const optimize of [false, true]) {
    const calls = [];
    const host = await loadTower(towerBytes, undefined, grammar, undefined, undefined, {imports:{
      host_check(ctx, a, b, count, flag, pointer) {
        const memory = ctx.memory();
        const pointed = new DataView(memory.buffer, memory.byteOffset).getInt32(Number(pointer), true);
        calls.push({width:ctx.pointerBytes, a, b:String(b), bType:typeof b, count:String(count), countType:typeof count, flag, pointed});
        return -42;
      },
    }});
    try {
      const compiled = llvm.compile(source, {emit:'foundation', optimize,
        target:width === 8 ? 'wasm64-unknown-unknown' : 'wasm32-unknown-unknown'});
      runSignature = packaged => {
        let handle;
        if (packaged) {
          const prepared = host.prepareFoundationPackage(compiled.foundation, {pointerBytes:width,
            optimizationProfile:compiled.optimizationProfile});
          host.destroyExecution(prepared.handle);
          handle = host.loadBytecode(prepared.bytecode);
        } else handle = host.compile(compiled.foundation, {pointerBytes:width});
        try {
          calls.length = 0;
          host.useFast(handle);
          let state, output = '';
          do { state = host.execute(handle, 10000); output += state.output; } while (state.status === 'executing');
          return {...state, output, calls, width};
        } finally { host.destroyExecution(handle); }
      };
      await check('llvm_signature', compiled);
    } finally { runSignature = undefined; host.close(); }
  }
});
