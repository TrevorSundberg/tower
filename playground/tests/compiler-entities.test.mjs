import {test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {readFile,writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {executeSteps, foundationFields} from './language_engine_host.mjs';
import {compilationFields,openLLVM,openTower,runCompiledWasm,runStandaloneTest} from './compiler_test_host.mjs';

let finalizations = 0;
const imports = {
  tower_entity_finalize() { ++finalizations; },
  abort() { throw new Error('Compiler ownership allocation failed'); },
};
const tower = await openTower({imports});
const store = tower.exports;
const storeCalls = Object.fromEntries([
  'entity_store_create', 'entity_store_dispose', 'entity_store_count', 'entity_store_component_count',
  'entity_create', 'entity_release', 'entity_register', 'entity_query_at',
  'entity_component_add', 'entity_component_remove', 'entity_component_get',
  'entity_component_data', 'entity_component_from_data',
].map(name => [name, {wasm:store[name]}]));

// The probe's own pointers and the compiler store's payload pointers refer to
// different Wasm memories. Only the two payload operations access compiler memory.
const check = await openObservations({entity_finalizations:() => finalizations});
const exportedQueryCounts = [];
const probes = await openTower({threads:{capacity:1}, imports:{
  ...storeCalls,
  entity_query_count(_context, type) {
    const count = store.entity_query_count(type);
    exportedQueryCounts.push(count);
    return count;
  },
  entity_payload_write(_context, data, value) { new DataView(store.memory.buffer).setUint32(data, value, true); },
  entity_payload_read(_context, data) { return new DataView(store.memory.buffer).getUint32(data, true); },
}});
let compilation=0;
async function compileLLVM(llvm,input,options={}) {
 if (typeof input !== 'string') return;
 const name='llvm-'+(++compilation),directory=process.env.TOWER_TEST_ARTIFACTS;
 if(directory)await writeFile(join(directory,name+'.tower'),input);
 const start=performance.now(),cpu=process.cpuUsage();
 const result=llvm.compile(input,options);
 const receipt={name,options,...(result.status==='error'?result:{status:result.status}),
  wallMs:performance.now()-start,cpu:process.cpuUsage(cpu),
  rss:process.memoryUsage().rss,peakRssKiB:process.resourceUsage().maxRSS};
 if(process.env.TOWER_TEST_PHASES)console.error(JSON.stringify(receipt));
 if(directory){
  await writeFile(join(directory,name+'.json'),JSON.stringify(receipt,null,2));
  if(result.foundation)await writeFile(join(directory,name+'_result.tower'),result.foundation);
 }
 return result;
}

function interpret(source, pointerBytes, {fast = false, execute = true} = {}) {
  if (typeof source !== 'string') return;
  const handle = tower.compile(source, {pointerBytes});
  try {
    const result = execute ? executeSteps(tower, handle, 100000, Infinity, fast) : undefined;
    return {...result, ...foundationFields(tower.foundation(handle))};
  } finally { tower.destroyExecution(handle); }
}

for (const [title, fixture] of [
 ['the shared entity library runs under both interpreter layouts and LLVM', 'entities'],
 ['Tower world views pin query ranges and defer ownership reclamation', 'entity_views'],
 ['Tower generic registries belong to their programs and reclaim their types', 'generic_registry'],
]) test(title, async () => {
 const rebuild = fixture !== 'entities';
 const source = `import ${rebuild ? 'host.memory' : 'library.entities'}; import tests.${fixture};`;
 const expected = await readFile(new URL(`../../scaffolding/tests/${fixture}.expected`, import.meta.url));
 const llvm = await openLLVM();
 const rows = [];
 let wasm32;
 for (const pointerBytes of [4, 8]) {
   const original = interpret(source, pointerBytes);
   const replay = interpret(original.foundation, pointerBytes, {fast:rebuild, execute:rebuild});
   rows.push({...original, expected, reparsed:replay?.foundation, replayError:replay?.foundationError, pointerBytes});
   if (rebuild) rows.push({...replay, expected});
   if (pointerBytes === 4) wasm32 = original.foundation;
   if (rebuild) for (const optimize of [false, true]) {
     const result = await compileLLVM(llvm, original.foundation, {emit:'foundation', optimize,
       target:pointerBytes === 8 ? 'wasm64-unknown-unknown' : 'wasm32-unknown-unknown'});
     const emitted = result?.status === 'compiled' ? result.foundation : undefined;
     rows.push({...interpret(emitted, pointerBytes, {fast:true}), expected, ...compilationFields(result),
       hasEmitted:typeof emitted === 'string'});
   }
 }
 const requests = rebuild ? [[source, {optimize:false}], [source, {optimize:true}]] : [[source, {}], [wasm32, {}]];
 for (const [input, options] of requests) {
   const compiled = await compileLLVM(llvm, input, options);
   rows.push({...await runCompiledWasm(compiled, {imports}), expected});
 }
 check(rebuild ? 'tests/entity_engine_rebuild' : 'tests/entity_engine_outputs', rows);
});

test('the browser compiler exposes its real Tower entity store and component query index', () => {
 // Use the ABI declarations alone. Default companion discovery also loads
 // the native owner, whose definitions would shadow the compiler exports.
 exportedQueryCounts.length = 0;
 runStandaloneTest(probes, '.tower/tests/entity_store_test.tower', 5000);
 check('tests/entity_export_queries', exportedQueryCounts.map(count => ({count})));
});
