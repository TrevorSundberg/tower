import {after, test} from 'node:test';
import {caseText, openObservations} from './browser_observations.mjs';
import {readFile} from 'node:fs/promises';
import {writeFileSync} from 'node:fs';
import {join} from 'node:path';
import {builtins, files, loadTower, loadTowerBytes, generatedSource, loadLLVM, executeWasm} from './compiler-fixtures.mjs';
import {loadTower as createTower} from '../src/tower-host.mjs';
import {platformImports} from '../src/platform.mjs';
import {copyText, guestString} from './guest_text.mjs';
import {selectedTestSteps} from './selected_test.mjs';
import {compilationFields, wasmFields} from './compiler_test_host.mjs';
import {executeSteps, foundationFields} from './language_engine_host.mjs';
import {originalDiagnostic} from '../src/foundation-source.mjs';

const read = path => readFile(new URL('../../' + path, import.meta.url));
const grammar = (await read('scaffolding/foundation.tower')).toString();
const towerBytes = await readFile(process.env.TOWER_TEST_WASM || new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
const llvmBytes = process.env.TOWER_TEST_LLVM_WASM ? undefined : await read('build/browser-wasi-llvm/tower-llvm.wasm');
const fixtures = 'playground/tests/fixtures/llvm_execution/';
// Select the standalone pipeline assertion with its ordinary imports.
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
  case_text:caseText(new URL('./fixtures/llvm_execution/inputs/', import.meta.url)),
  register_case(context, name, path, golden, generate) {
    cases.push({name:guestString(context, name), file:guestString(context, path),
      golden:guestString(context, golden), generate:Boolean(generate)});
  },
  local_case(context, name, stem, golden) {
    cases.push({name:guestString(context, name), file:fixtures + 'inputs/' + guestString(context, stem) + '.tower',
      golden:guestString(context, golden), generate:false});
  },
  idiom_count:() => idioms.length,
  idiom_source:(context, index) => copyText(context, idioms[index][1]),
  idiom_intrinsic:(context, index) => copyText(context, idioms[index][3] ?? ''),
  register_idiom(_context, index) {
    const [name, source, expected] = idioms[index];
    cases.push({name, source, expected, scalar:true});
  },
}, {
  compile_formatted(context, source) {
    const handle = tower.compile(guestString(context, source));
    try {
      const fields = foundationFields(tower.foundation(handle));
      const compiled = typeof fields.foundation === 'string' ? llvm.compile(fields.foundation) : undefined;
      return [{...fields, ...compiled, ...compilationFields(compiled)}];
    } finally { tower.destroyExecution(handle); }
  },
  emit_foundation:(context, source) => [llvm.compile(guestString(context, source), {emit:'foundation'})],
  execute_after_grammar(context, prefix, body) {
    const handle = tower.compile(grammar + guestString(context, prefix) + guestString(context, body));
    try { return [tower.execute(handle)]; } finally { tower.destroyExecution(handle); }
  },
  validate_foundation(context, source, length) {
    const bytes = context.memory().subarray(source, source + length);
    if (bytes.length !== length) throw new Error('Incomplete canonical input');
    return [llvm.compile(Buffer.from(bytes).toString('utf8'))];
  },
  imported_execution:(context, entry, helper, width, optimize) =>
    [importedExecution(guestString(context, entry), guestString(context, helper), width, Boolean(optimize))],
  reject_signature:(context, source) => [llvm.compile(guestString(context, source), {emit:'foundation'})],
  execute_signature:(context, source, width, optimize) => signatureCalls(guestString(context, source), width, Boolean(optimize)),
});
const verify = (name, rows) => observe('tests/llvm_browser/' + name, rows);
verify('inventory', []);

let sample, assertionHost;

// The assertion guest calls one operation at a time. The graph handle spans
// requests so the formatter sees the original graph. All other handles are
// private to one callback, including the one that produces the stored bytes.
function execute(handle, label, fast = false, formatted) {
  if (fast) {
    sample.phase(label + ' select');
    tower.useFast(handle);
  }
  sample.phase(label + ' execute');
  writes = sample.row.scalar ? [] : undefined;
  try {
    const raw = executeSteps(tower, handle, 10000, 1000);
    const result = formatted ? originalDiagnostic(raw, formatted.spans, formatted.sourceMap) : raw;
    sample.phase(label + ' result', {result, output:result.output, writes});
    return {...result, writes};
  } finally { writes = undefined; }
}

async function runLinked(traced) {
  const {compiled, formatted, graph, phase} = sample;
  phase(traced ? 'LLVM Wasm platform execute' : 'LLVM Wasm execute');
  writes = traced ? [] : undefined;
  try {
    const options = traced ? {imports:traceWrites(() => {})} : undefined;
    const actual = await executeWasm(compiled, undefined, options);
    if (graph.status === 'error')
      phase(`LLVM Wasm diagnostic: reference ${graph.errorOffset}, returned ${actual.errorOffset}`);
    sample.current = {...originalDiagnostic(actual, formatted.spans, formatted.sourceMap), writes};
    phase(traced ? 'LLVM Wasm platform calls' : 'LLVM Wasm result', {result:sample.current});
  } finally { writes = undefined; }
}

const pipelineImports = {
  llvm_graph() {
    sample.phase('Graph compile');
    sample.handle = tower.compile(sample.source);
    sample.graph = sample.current = execute(sample.handle, 'Graph');
  },
  llvm_fast() {
    sample.phase('Fast compile');
    const handle = tower.compile(sample.source);
    try { sample.current = execute(handle, 'Fast', true); }
    finally { tower.destroyExecution(handle); }
  },
  llvm_format() {
    sample.phase('Foundation format');
    const formatted = tower.foundation(sample.handle);
    sample.formatted = formatted;
    const hasSource = typeof formatted.source === 'string';
    if (hasSource) sample.save('foundation_input.tower', formatted.source);
    sample.current = {error:formatted.error, hasSource};
  },
  llvm_foundation(_context, selection) {
    const optimize = Boolean(selection);
    sample.label = 'LLVM Foundation ' + optimize;
    sample.phase(sample.label);
    const {foundation, before, after, ...response} = llvm.compile(sample.formatted.source, {emit:'foundation', optimize});
    sample.save(`profile_${optimize}_response.json`, JSON.stringify(response,null,2)+'\n');
    if (foundation !== undefined) sample.save(`profile_${optimize}_emitted.tower`, foundation);
    sample.phase(sample.label + ' result', {result:response});
    sample.emitted = foundation;
    sample.optimizationProfile = response.optimizationProfile;
    sample.current = {...response, hasSource:typeof foundation === 'string'};
  },
  llvm_prepared() {
    sample.phase(sample.label + ' package prepare');
    const prepared = tower.prepareFoundationPackage(sample.emitted, {optimizationProfile:sample.optimizationProfile});
    try {
      sample.bytecode = prepared.bytecode;
      sample.current = execute(prepared.handle, sample.label + ' Fast', true, sample.formatted);
    } finally { tower.destroyExecution(prepared.handle); }
  },
  llvm_package_profile() {
    sample.phase(sample.label + ' package bytes');
    const {buffer, byteOffset, byteLength} = sample.bytecode;
    sample.current = {profile:new DataView(buffer, byteOffset, byteLength).getUint32(24, true)};
  },
  llvm_loaded() {
    sample.phase(sample.label + ' package load');
    const restored = tower.loadBytecode(sample.bytecode);
    try { sample.current = execute(restored, sample.label + ' loaded', false, sample.formatted); }
    finally { tower.destroyExecution(restored); }
  },
  llvm_roundtrip() {
    sample.phase('canonical roundtrip');
    const canonical = sample.formatted.source;
    const handle = tower.compileFoundation(canonical);
    try {
      const next = tower.foundation(handle);
      sample.current = {error:next.error, hasSource:typeof next.source === 'string', canonical, reformatted:next.source};
    } finally { tower.destroyExecution(handle); }
  },
  llvm_wasm() {
    sample.phase('LLVM Wasm compile');
    sample.compiled = llvm.compile(sample.formatted.source);
    sample.current = {...sample.compiled, ...wasmFields(sample.compiled)};
  },
  llvm_linked(_context, traced) {
    if (sample.pending) throw new Error('Linked Wasm execution is still pending');
    sample.pending = runLinked(Boolean(traced));
  },
  llvm_ready:() => sample.pending === undefined,
};

async function openAssertions() {
  const inputs = files.filter(({path}) => ['.tower/library/testing.tower', '.tower/library/test_fixtures.tower',
    '.tower/backend/text.tower', '.tower/library/vector.tower'].includes(path));
  for (const path of ['observations.tower', 'pipeline_test.tower'])
    inputs.push({path, text:(await read(fixtures + path)).toString()});

  function field(context, key) {
    const name = guestString(context, key);
    if (name === 'case') return sample.row.name;
    if (name === 'expected') return sample.expected;
    if (name === 'scalar') return !!sample.row.scalar;
    if (name === 'write count') return sample.current.writes.length;
    if (name.startsWith('write ')) return sample.current.writes[0][name.slice(6)];
    if (name === 'has error') return sample.current.error !== undefined;
    if (name === 'compiler diagnostic') return sample.current.error ?? '';
    return name.startsWith('graph ') ? sample.graph[name.slice(6)] : sample.current[name];
  }
  return createTower(towerBytes, undefined, grammar, undefined, builtins.bedrock, {
    builtins, tower:builtins.tower, project:{files:inputs}, threads:{capacity:1}, imports:{
      ...pipelineImports,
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
  sample = {row, source, phase, save, expected:row.expected ?? await read(fixtures + 'expected/' + row.golden + '.expected')};
  try {
    for (const _ of selectedTestSteps(assertionHost, 'pipeline_test.tower', 900, assertionOptions)) {
      if (sample.pending) {
        await sample.pending;
        sample.pending = undefined;
      }
    }
    phase('complete');
  } finally {
    try { await sample.pending; }
    finally {
      if (sample.handle !== undefined) tower.destroyExecution(sample.handle);
      sample = undefined;
      phase('released');
    }
  }
});

test('increment helper calls inline with a runtime pointer argument', () => verify('inline'));

test('functions are fully checked before effects', () => verify('pre_effect'));

test('LLVM checks canonical foundation source before running passes', () => verify('validation'));

test('scalar idioms exercise LLVM intrinsic legalization with runtime inputs', () => verify('intrinsics'));

function importedExecution(source, helper, width, optimize) {
  tower.configureModules({entry:'main.tower', files:[{path:'helper.tower', text:helper}]});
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
    return row;
  }finally{tower.destroyExecution(original);}
}

async function signatureCalls(source, width, optimize) {
  const rows = [];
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
      return rows;
    }
    checkCall(host.compile(result.foundation,{pointerBytes:width}));
    const prepared=host.prepareFoundationPackage(result.foundation,{pointerBytes:width,optimizationProfile:result.optimizationProfile});
    host.destroyExecution(prepared.handle);
    checkCall(host.loadBytecode(prepared.bytecode));
  } finally { host.close(); }
  return rows;
}

test('LLVM bytecode preserves imported effects and original module diagnostics', () => verify('imported'));

test('LLVM bytecode preserves host signatures, nominal pointer types and public names', () => verify('signatures'));
