import {openCompilerChecks} from './compiler_observations.mjs';
import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {gunzipSync} from 'node:zlib';
import {Worker} from 'node:worker_threads';
import {loadLLVM} from '../src/llvm-host.mjs';
import {loadTower} from '../src/tower-host.mjs';
import {buildCompiler} from '../src/compiler-build.mjs';
const root = new URL('../../',import.meta.url);
const read = name => readFile(new URL(name,root));
// Select frozen input/output locations without changing the recipe's link policy.
const project = new URL(process.env.TOWER_TEST_COMPILER_PROJECT || 'build/compiler-project/',root);
const workbench = new URL(process.env.TOWER_TEST_COMPILER_WORKBENCH || 'build/compiler-workbench/',root);
const recipe = JSON.parse(await readFile(new URL('project.json',project)));
const grammar = Object.fromEntries(recipe.files.filter(file => /^(?:[^/]+|types\/[^/]+)\.tower$/.test(file.path)).map(file => [file.path.slice(0,-6),file.text]));
let compiler = await loadLLVM(await read(process.env.TOWER_TEST_LLVM_WASM || 'build/browser-wasi-llvm/tower-llvm.wasm'),undefined,grammar.foundation,undefined,grammar.bedrock,{tower:grammar.tower,builtins:grammar});
const files = structuredClone(recipe.files);
const values = files.find(file => file.path === 'compiler/semantic_values.tower');
const checks = await openCompilerChecks();
const probe = await readFile(new URL('./fixtures/compiler_project_null.tower', import.meta.url), 'utf8');
values.text = checks.run('compiler_project_edit', [{source:values.text}]);
await mkdir(workbench,{recursive:true});
await writeFile(new URL('edited-project.json',workbench),JSON.stringify({...recipe,files}));
let previous;
for (let generation = 1; generation <= 2; ++generation) {
  const started = performance.now();
  const objects = new URL('objects-'+generation+'/',workbench);
  await mkdir(objects,{recursive:true});
  const reactors = new URL('reactors-'+generation+'/',workbench);
  await mkdir(reactors,{recursive:true});
  const workers = generation === 1 ? 2 : 4;
  const active = new Set();
  let startedWorkers = 0, stoppedWorkers = 0;
  const result = await buildCompiler({compiler,recipe,files,
    workers,
    createWorker:() => {
      const worker = new Worker(new URL('./compiler-unit-node.mjs',import.meta.url));
      active.add(worker); ++startedWorkers;
      worker.once('exit',() => { active.delete(worker); ++stoppedWorkers; });
      return worker;
    },
    onObject:(unit,bytes) => writeFile(new URL(unit.object,objects),bytes),
    onReactor:(name,bytes) => writeFile(new URL(name+'.wasm',reactors),bytes),
    support:async name => gunzipSync(await readFile(new URL(name,project))),
    progress:phase => console.log(generation,Math.round(performance.now()-started)+'ms',phase)})
    .finally(() => writeFile(new URL('workers-'+generation+'.json',workbench),JSON.stringify({startedWorkers,stoppedWorkers,active:active.size})));
  const checksStarted = performance.now();
  checks.run('compiler_project_workers', [{requestedWorkers:workers, startedWorkers, stoppedWorkers, active:active.size}]);
  let checkMs = performance.now() - checksStarted;
  const candidate = await loadTower(result.modules.tower,undefined,grammar.foundation,undefined,grammar.bedrock,{tower:grammar.tower,builtins:grammar});
  const handle = candidate.compile(probe);
  try {
    const response = candidate.execute(handle,0);
    await writeFile(new URL('edited-response-'+generation+'.json',workbench),JSON.stringify(response));
    const at = performance.now();
    checks.run('compiler_project_diagnostic', [response]);
    checkMs += performance.now() - at;
  }
  finally { candidate.destroyExecution(handle); }
  compiler = await loadLLVM(result.modules.llvm,undefined,grammar.foundation,undefined,grammar.bedrock,{tower:grammar.tower,builtins:grammar});
  const ms = performance.now() - started - checkMs;
  if (previous) checks.run('compiler_project_hashes', [{previous, current:result.hashes}]);
  console.log('Generation',generation,'passed',result.sizes);
  previous = result.hashes;
  await writeFile(new URL('generation'+generation+'.json',workbench),JSON.stringify({sizes:result.sizes,hashes:result.hashes,stats:result.stats,ms}));
}
checks.close();
console.log('Two successive browser compiler generations passed, including edited semantic behavior.');
