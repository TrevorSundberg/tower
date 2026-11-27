// Sampling is separate from timing: profiler overhead must not enter benchmarks.
import {Session} from 'node:inspector';
import {readFile,writeFile} from 'node:fs/promises';
import {openInterpreter, openInterpreterLLVM} from './interpreter_reactors.mjs';
import {openCompilerChecks} from './compiler_observations.mjs';
const root=new URL('../../',import.meta.url);
const tower = await openInterpreter(process.env.TOWER_PROFILE_REACTOR);
const source=await readFile(new URL('scaffolding/benchmarks/interpreter_profile.tower',root),'utf8');
const session=new Session();session.connect();
const post=(method,params={})=>new Promise((resolve,reject)=>session.post(method,params,(error,result)=>error?reject(error):resolve(result)));
await post('Profiler.enable');await post('Profiler.setSamplingInterval',{interval:100});
const compiler = await openInterpreterLLVM();
const optimized=compiler.compile(source,{emit:'foundation'});
const checks = await openCompilerChecks();
checks.run('compiler_status', [optimized]);
for(const mode of ['graph','fast','llvm-fast']){
  const handles=Array.from({length:8},()=>{const h=tower.compile(mode==='llvm-fast'?optimized.foundation:source);if(mode.includes('fast'))tower.useFast(h);return h;});
  const executions = [];
  await post('Profiler.start');
  for (const handle of handles) {
    let result;
    do { result = tower.execute(handle,100000); } while (result.status === 'executing');
    executions.push(result);
  }
  const {profile}=await post('Profiler.stop');
  for(const handle of handles)tower.destroyExecution(handle);
  checks.run('profile_interpreters', executions);
  await writeFile(new URL(`build/${mode}-interpreter.cpuprofile`,root),JSON.stringify(profile));
}
session.disconnect();
checks.close();
