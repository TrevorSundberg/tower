import {test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {readFileSync} from 'node:fs';
import {writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {executeSteps, foundationFields} from './language_engine_host.mjs';
import {compilationFields,guestString,openLLVM,openTower,runCompiledWasm,runStandaloneTest} from './compiler_test_host.mjs';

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
let llvm, expected;
const check = await openObservations({
  entity_finalizations:() => finalizations,
  entity_golden(context, path) {
    const name = guestString(context, path);
    if (!/^[a-z_]+\.expected$/.test(name)) throw new Error('Invalid entity golden ' + name);
    expected = readFileSync(new URL('../../scaffolding/tests/' + name, import.meta.url));
  },
}, {
  entity_interpret(context, input, pointerBytes, fast, execute) {
    const result = interpret(guestString(context, input), pointerBytes, {fast, execute});
    return [{...result, pointerBytes, expected}];
  },
  async entity_emit(context, input, target, optimize) {
    const result = await compileLLVM(llvm, guestString(context, input), {emit:'foundation',
      optimize:Boolean(optimize), target:guestString(context, target)});
    return [{...compilationFields(result), foundation:result.foundation, hasEmitted:typeof result.foundation === 'string'}];
  },
  async entity_link(context, input, explicit, optimize) {
    const options = explicit ? {optimize:Boolean(optimize)} : {};
    const result = await compileLLVM(llvm, guestString(context, input), options);
    return [{...await runCompiledWasm(result, {imports}), expected}];
  },
}, 100_000);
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
  const handle = tower.compile(source, {pointerBytes});
  try {
    const result = execute ? executeSteps(tower, handle, 100000, Infinity, fast) : undefined;
    return {...result, ...foundationFields(tower.foundation(handle))};
  } finally { tower.destroyExecution(handle); }
}

for (const [title, entry] of [
 ['the shared entity library runs under both interpreter layouts and LLVM', 'entity_engine_outputs'],
 ['Tower world views pin query ranges and defer ownership reclamation', 'entity_engine_rebuild'],
 ['Tower generic registries belong to their programs and reclaim their types', 'entity_engine_registry'],
]) test(title, async () => {
  llvm = await openLLVM();
  try { await check('tests/' + entry); }
  finally { llvm = expected = undefined; }
});

test('the browser compiler exposes its real Tower entity store and component query index', () => {
 // Use the ABI declarations alone. Default companion discovery also loads
 // the native owner, whose definitions would shadow the compiler exports.
 exportedQueryCounts.length = 0;
 runStandaloneTest(probes, '.tower/tests/entity_store_test.tower', 5000);
 check('tests/entity_export_queries', exportedQueryCounts.map(count => ({count})));
});
