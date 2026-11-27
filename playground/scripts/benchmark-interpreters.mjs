import {readFile, writeFile} from 'node:fs/promises';
import {executeWasm} from '../src/llvm-host.mjs';
import {openInterpreter, openInterpreterLLVM} from './interpreter_reactors.mjs';
import {openCompilerChecks} from './compiler_observations.mjs';
import os from 'node:os';

const root = new URL('../../', import.meta.url);

const median = xs => xs.toSorted((a,b)=>a-b)[Math.floor(xs.length/2)];
const wasmPath = process.env.TOWER_BENCH_REACTOR ?? process.env.TOWER_TEST_WASM ?? 'build/browser-wasi/tower.wasm';
const tower = await openInterpreter(process.env.TOWER_BENCH_REACTOR);
const modes = tower.exports.tw_exec_fast ? ['graph','fast'] : ['graph'];
const baseline = process.env.TOWER_BENCH_BASELINE ? await openInterpreter(process.env.TOWER_BENCH_BASELINE) : null;
if(baseline)modes.unshift('baseline');
let compiler;
if (process.env.TOWER_BENCH_WASM !== '0') compiler = await openInterpreterLLVM();
if(compiler)modes.push('llvm-fast','llvm-debug-fast');
const checks = await openCompilerChecks();
const report = {environment:{node:process.version,platform:process.platform,arch:process.arch,cpu:os.cpus()[0].model},reactor:wasmPath,warmups:3,samples:15,workloads:{}};
const workloads = ['arithmetic','calls','memory','branch'];
const workload = process.argv[3];
if (workload && !workloads.includes(workload)) throw new Error('Unknown interpreter workload: '+workload);
for (const name of workload ? [workload] : workloads) {
  const source = await readFile(new URL('scaffolding/benchmarks/interpreter_'+name+'.tower',root),'utf8');
  const rows = Object.fromEntries(modes.map(mode=>[mode,{setup:[],execute:[]} ]));
  const imported={};
  if(compiler)for(const mode of ['llvm-fast','llvm-debug-fast']){
    const at=performance.now();
    const result=compiler.compile(source,{emit:'foundation',optimize:mode==='llvm-fast'});
    rows[mode].optimizationMs=performance.now()-at;
    checks.run('compiler_status', [result]);
    imported[mode]=result.foundation;
    rows[mode].foundationBytes=new TextEncoder().encode(result.foundation).length;
  }
  const observations = [];
  for (let sample=-3;sample<15;sample++) for (const mode of sample%2 ? modes.toReversed() : modes) {
    const machine = mode === 'baseline' ? baseline : tower;
    const start=performance.now(), handle=machine.compile(imported[mode]??source);
    if(mode.includes('fast')) machine.useFast(handle);
    const prepared=performance.now(); let output='',result;
    do {result=machine.execute(handle,100000);output+=result.output;} while(result.status==='executing');
    const end=performance.now();
    observations.push({label:mode+' sample '+sample, status:result.status, error:result.error, output});
    if(sample>=0){rows[mode].setup.push(prepared-start);rows[mode].execute.push(end-prepared);}
    if(mode.includes('fast')) rows[mode].cache = tower.fastStats(handle);
    machine.destroyExecution(handle);
  }
  if(compiler){
    const start=performance.now(), compiled=compiler.compile(source), setup=performance.now()-start;
    checks.run('compiler_status', [compiled]);
    const samples=[];
    for (let i=-3; i<15; i++) {
      const start = performance.now();
      const result = await executeWasm(compiled);
      const ms = performance.now() - start;
      observations.push({...result, label:'wasm sample '+i});
      if (i>=0) samples.push(ms);
    }
    rows.wasm={setup:[setup],execute:samples};
  }
  checks.run('interpreter_outputs', observations);
  for(const row of Object.values(rows)){row.setupMedianMs=median(row.setup);row.executeMedianMs=median(row.execute);}
  report.workloads[name]=rows;
  console.error(name, Object.fromEntries(Object.entries(rows).map(([k,v])=>[k,v.executeMedianMs])));
}
checks.close();
const json=JSON.stringify(report,null,2)+'\n';
if(process.argv[2])await writeFile(process.argv[2],json);else console.log(json);
