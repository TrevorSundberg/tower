import {after, test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {readFile} from 'node:fs/promises';
import {writeFileSync} from 'node:fs';
import {join} from 'node:path';
import {builtins, files, loadTower, loadTowerBytes, generatedSource, loadLLVM, executeWasm} from './compiler-fixtures.mjs';
import {loadTower as createTower} from '../src/tower-host.mjs';
import {platformImports} from '../src/platform.mjs';
import {copyText, guestString} from './guest_text.mjs';
import {runSelectedTest} from './selected_test.mjs';
import {compilationFields, wasmFields} from './compiler_test_host.mjs';
import {executeSteps, foundationFields} from './language_engine_host.mjs';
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
const observe = await openObservations({
  register_case(context, name, path, golden, generate) {
    cases.push({name:guestString(context, name), file:guestString(context, path),
      golden:guestString(context, golden), generate:Boolean(generate)});
  },
  local_case(context, name, stem, golden) {
    cases.push({name:guestString(context, name), file:fixtures + 'inputs/' + guestString(context, stem) + '.tower',
      golden:guestString(context, golden), generate:false});
  },
  idiom_count:() => idioms.length,
  register_idiom(_context, index) {
    const [name, source, expected] = idioms[index];
    cases.push({name, source, expected, scalar:true});
  },
});
const verify = (name, rows) => observe('tests/llvm_browser/' + name, rows);
verify('inventory', []);

function execute(handle, scalar) {
  writes = scalar ? [] : undefined;
  try {
    const result = executeSteps(tower, handle, 10000, 1000);
    return {result, output:result.output, writes};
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
    yield ['formatted source', {error:formatted.error, hasSource:typeof formatted.source === 'string'}];
    save('foundation_input.tower', formatted.source);
    for (const optimize of [false,true]) {
      const label = 'LLVM Foundation ' + optimize;
      phase(label);
      const {foundation, before, after, ...response} = llvm.compile(formatted.source, {emit:'foundation', optimize});
      save(`profile_${optimize}_response.json`, JSON.stringify(response,null,2)+'\n');
      if (foundation !== undefined) save(`profile_${optimize}_emitted.tower`, foundation);
      phase(label + ' result', {result:response});
      yield ['LLVM Foundation', {...response, optimize, hasSource:typeof foundation === 'string'}];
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
      const next = tower.foundation(roundtrip);
      yield ['canonical roundtrip', {error:next.error, hasSource:typeof next.source === 'string',
        canonical:formatted.source, reformatted:next.source}];
    } finally { tower.destroyExecution(roundtrip); }
    phase('LLVM Wasm compile');
    sample.compiled = llvm.compile(formatted.source);
    yield ['LLVM Wasm', {...sample.compiled, ...wasmFields(sample.compiled)}];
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
    if (name === 'has error') return sample.current.error !== undefined;
    if (name === 'compiler diagnostic') return sample.current.error ?? '';
    return name.startsWith('graph ') ? sample.graph[name.slice(6)] : sample.current[name];
  }
  return createTower(towerBytes, undefined, grammar, undefined, builtins.bedrock, {
    builtins, tower:builtins.tower, project:{files:inputs}, threads:{capacity:1}, imports:{
      llvm_next(context, stage) {
        const next = sample.steps.next();
        if (next.done || next.value[0] !== guestString(context, stage)) throw new Error('Unexpected host operation');
        sample.current = next.value[1];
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
    if (!sample.steps.next().done) throw new Error('Unconsumed host operation');
    phase('complete');
  } finally {
    sample.steps.return();
    sample = undefined;
    phase('released');
  }
});

test('increment helper calls inline with a runtime pointer argument', async () => {
  const source = await read(fixtures + 'inputs/increment_pair.tower');
  const handle = tower.compile(source.toString());
  try {
    const fields = foundationFields(tower.foundation(handle));
    const compiled = typeof fields.foundation === 'string' ? llvm.compile(fields.foundation) : undefined;
    verify('inline', [{...fields, ...compiled, ...compilationFields(compiled)}]);
  } finally { tower.destroyExecution(handle); }
});

test('functions are fully checked before effects', () => {
  const rows = [];
  for (const source of [
    'fn f(a: i32): void {} f(true);',
    'fn f(a: i32): void {} f();',
    'fn f(): i32 { return true; }',
    'fn f(b: bool): i32 { if b { return 1; } }',
    'fn f(): void {} var a: i32; a = f();',
    'fn f(): void {} fn f(): void {}',
    'fn f(a: i32, a: i32): void {}',
    '{ var a: i32; } fn f(): i32 { return a; }',
    'fn f(): void { fn nested(): void {} }',
    'return 1;', 'var x: void;',
  ]) {
    const handle = tower.compile(grammar + '\nprint(99);\n' + source);
    try { rows.push(tower.execute(handle)); } finally { tower.destroyExecution(handle); }
  }
  verify('pre_effect', rows);
});

test('LLVM checks canonical foundation source before running passes', () => {
  const rows = [];
  for (const quotes of ["''", '""']) {
    // Define a seed rule: extending an absent Statement fails before its literal.
    const source = 'parse Empty = ' + quotes + ';';
    const result = llvm.compile(source);
    rows.push({...result, quotes:source.indexOf(quotes)});
  }
  for (const source of ['import foundation; var a: i32 = ;', 'import foundation; var a: Unknown;', 'import foundation; print(missing);',
    'import foundation; fn f(): i32 {}', 'import foundation; var a: i32; a = true;', '\0',
    'import foundation; i32 a;', 'import foundation; fn f() -> void {}', 'import foundation; fn f(): void {} call f();'])
    rows.push(llvm.compile(source));
  rows.push(llvm.compile(''));
  verify('validation', rows);
});

test('scalar idioms exercise LLVM intrinsic legalization with runtime inputs', async()=>{
  const rows = idioms.map(([name, source, , intrinsic]) => ({
    ...llvm.compile(source, {emit:'foundation'}), name, intrinsic:intrinsic ?? '',
  }));
  verify('intrinsics', rows);
});

test('LLVM bytecode preserves imported effects and original module diagnostics', ()=>{
  const rows = [];
  for(const failing of [false,true])for(const width of [4,8])for(const optimize of [false,true]){
    const source='import foundation; import helper; print(answer());';
    tower.configureModules({entry:'main.tower',files:[{path:'helper.tower',text:failing?
      'import foundation;\nfn answer(): i32 {\nvar zero = 0;\nvar result = 42 / zero;\nreturn result;\n}':
      'import foundation;\nfn answer(): i32 { return 42; }'}]});
    const original=tower.compile(source,{pointerBytes:width});
    try{
      const formatted=tower.foundation(original);
      const reference=tower.execute(original,100000);
      const fields = foundationFields(formatted);
      const compiled = typeof fields.foundation === 'string' ? llvm.compile(fields.foundation, {emit:'foundation',
        optimize, target:width === 8 ? 'wasm64-unknown-unknown' : 'wasm32-unknown-unknown'}) : undefined;
      const row = {...fields, ...compilationFields(compiled), hasEmitted:typeof compiled?.foundation === 'string'};
      if (compiled?.status === 'compiled' && row.hasEmitted) {
        const guest = tower.compile(compiled.foundation, {pointerBytes:width});
        try {
          const result = originalDiagnostic(executeSteps(tower, guest, 100000, Infinity, true), formatted.spans, formatted.sourceMap);
          for (const key of ['status','output','error','errorOffset','errorFile','outputTruncated']) {
            row[key] = JSON.stringify(result[key]) ?? 'undefined';
            row['original ' + key] = JSON.stringify(reference[key]) ?? 'undefined';
          }
        } finally { tower.destroyExecution(guest); }
      }
      rows.push(row);
    }finally{tower.destroyExecution(original);}
  }
  verify('imported', rows);
});

test('LLVM bytecode preserves host signatures, nominal pointer types and public names', async()=>{
  const source = (await read(fixtures + 'inputs/host_signature.tower')).toString();
  const wrongPointer=source.replace('var pair: Pair;', 'struct Other { value: i32; } var pair: Other;');
  const rejected=llvm.compile(wrongPointer,{emit:'foundation'});
  const rows = [rejected];
  for(const width of [4,8])for(const optimize of [false,true]){
    const calls = [];
    const host=await loadTower(towerBytes,undefined,grammar,undefined,undefined,{imports:{
      host_check(context,a,b,count,flag,p){
        const guest = context.memory();
        calls.push({width:context.pointerBytes, a, b:String(b), bType:typeof b, count:String(count), countType:typeof count, flag,
          pointee:new DataView(guest.buffer, guest.byteOffset + Number(p)).getInt32(0,true)});
        return -42;
      }
    }});
    function checkCall(handle) {
      calls.length = 0;
      try {
        const state = executeSteps(host, handle, 10000, Infinity, true);
        rows.push({...calls[0], ...state, calls:calls.length});
      } finally { host.destroyExecution(handle); }
    }
    try {
      const result=llvm.compile(source,{emit:'foundation',optimize,target:width===8?'wasm64-unknown-unknown':'wasm32-unknown-unknown'});
      rows.push({...compilationFields(result), foundation:result.foundation, width});
      if (result.status !== 'compiled' || typeof result.foundation !== 'string') {
        rows.push(undefined, undefined);
        continue;
      }
      checkCall(host.compile(result.foundation,{pointerBytes:width}));
      const prepared=host.prepareFoundationPackage(result.foundation,{pointerBytes:width,optimizationProfile:result.optimizationProfile});
      host.destroyExecution(prepared.handle);
      checkCall(host.loadBytecode(prepared.bytecode));
    } finally { host.close(); }
  }
  verify('signatures', rows);
});
