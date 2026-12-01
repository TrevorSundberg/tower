import { getTower, getCanonicalTower, getCompiler, warmCompiler, useCompiler } from './compiler-runtime.mjs';
import { originalDiagnostic } from './foundation-source.mjs';
import { targets, sourceTargets, targetInputs, nativeTargetKeys, linkInputsForTarget } from './targets.mjs';
import { fetchBytes as bytes } from './fetch-bytes.mjs';
import {projectDiagnostic} from './projects.mjs';

const runtimes = new Map();
async function receive({data:{command,id,source,foundation,bedrock,targetKeys=[],inputs={},files,drive=[], builtins={}, entry='input.tower', optimize=true, comments=true, compiler, library='.tower'}}) {
  useCompiler(compiler);
  const keys = nativeTargetKeys.filter(key => targetKeys.includes(key));
  if (command === 'warm') {
    try {
      // Start the large reactor fetch alongside the small target runtimes.
      const ready = getCompiler('./tower-cross.wasm.gz');
      await Promise.all([ready,...keys.map(async key => runtimes.set(key,await targetInputs(targets[key],bytes)))]);
      for (const key of keys) await warmCompiler('./tower-cross.wasm.gz',{
        target:targets[key].triple,emit:'executable',inputs:runtimes.get(key),
      });
      postMessage({warm:true});
    } catch(error) { postMessage({warm:true,error:error.message}); }
    return;
  }
  let tower, handle;
  const send = data => postMessage({id,...data});
  try {
    send({phase:'Loading…'});
    const project = {entry, files:drive, builtins, library};
    tower = (await getTower(foundation, bedrock, project)).tower;
    tower.mountFiles(drive);
    handle = tower.compile(files?.[0]?.text ?? source,{pointerBytes:keys.length || targetKeys.includes('c') ? 8 : 4});
    const usesGraphics = tower.dependencies().some(path => path.endsWith('/library/graphics/gpu.tower'));
    const checked = tower.execute(handle,0);
    if (checked.status === 'error') { const diagnostic = projectDiagnostic(checked,files); send({error:(diagnostic.errorFile ? diagnostic.errorFile + ': ' : '') + checked.error,diagnostic,done:true}); return; }
    if (!comments) tower.stripComments(handle);
    const formatted = tower.foundation(handle);
    send({foundation:formatted.source});
    for (const key of Object.keys(sourceTargets).filter(key=>targetKeys.includes(key))) {
      let generated;
      try {
        const start=performance.now();
        const target=sourceTargets[key];
        send({target:key,phase:optimize?'Optimizing…':'Emitting…'});
        // Compile each profile before layout queries or LLVM lowering. The Roku
        // graph is 32-bit even when C/native output is selected alongside it.
        await getTower(foundation, bedrock, project);
        generated=tower.compile(files?.[0]?.text ?? source,{pointerBytes:target.pointerBytes});
        const initial=tower.execute(generated,0);
        if(initial.status==='error') throw new Error(initial.error);
        if(!comments) tower.stripComments(generated);
        const canonical=tower.foundation(generated).source;
        let result={};
        if (optimize || key==='roku') {
          const {compiler}=await getCompiler('./tower-llvm.wasm.gz');
          result=compiler.compile(canonical,{emit:'foundation',target:target.pointerBytes===4?'wasm32-unknown-unknown':'wasm64-unknown-unknown',optimize});
          if (result.status==='error') throw new Error(result.error);
          await getCanonicalTower();
          tower.destroyExecution(generated); generated=undefined;
          generated=tower.compile(result.foundation,{pointerBytes:target.pointerBytes});
          const checked=tower.execute(generated,0);
          if (checked.status==='error') throw new Error(checked.error);
        }
        const emitted=key==='roku'?tower.rokuSource(generated,{comments}):tower.cSource(generated,{comments});
        const output=new TextEncoder().encode(emitted);
        postMessage({id,target:key,bytes:output,disassembly:emitted,before:result.before,after:result.after,ms:performance.now()-start},[output.buffer]);
      } catch(error) { send({target:key,error:error.message}); }
      finally { if(generated) tower.destroyExecution(generated); }
    }
    if (!keys.length) { send({done:true}); return; }
    const {compiler} = await getCompiler('./tower-cross.wasm.gz');
    for (const key of keys) {
      const target = targets[key]; send({target:key,phase:'Compiling…'});
      if (!runtimes.has(key)) runtimes.set(key,await targetInputs(target,bytes));
      const runtime = runtimes.get(key);
      const start = performance.now();
      // Platform-specific object files must match this target. A target-prefixed
      // filename scopes an uploaded object to that target; plain files go to all.
      const selected = linkInputsForTarget(inputs,key);
      for (const name of Object.keys(selected)) if (Object.hasOwn(runtime,name)) throw new Error('Link input conflicts with runtime: '+name);
      const result = compiler.compile(formatted.source,{target:target.triple,emit:'executable',optimize,inputs:{...runtime,...selected}});
      if (result.status === 'error') {
        const failure = {target:key,error:result.error,diagnostic:originalDiagnostic(result,formatted.spans,formatted.sourceMap)};
        // Native GPU imports may require a platform library at link time. The
        // relocatable object still contains the application's target instructions.
        if (usesGraphics) {
          const object = compiler.compile(formatted.source,{target:target.triple,emit:'object',optimize});
          if (object.status !== 'error')
            Object.assign(failure,{objectAssembly:object.disassembly,before:object.before,after:object.after});
          else failure.error += '\nObject emission: ' + object.error;
        }
        send(failure);
        continue;
      }
      const output = result.binary;
      postMessage({id,target:key,bytes:output,before:result.before,after:result.after,disassembly:result.disassembly,ms:performance.now()-start,timings:result.timings},[output.buffer]);
    }
    send({done:true});
  } catch(error) { send({error:error.message,done:true}); }
  finally { if(handle) tower.destroyExecution(handle); }
}
let desired, warmRequest, draining = false;
async function drain() {
  if (draining) return;
  draining = true;
  try {
    while (desired || warmRequest) {
      await new Promise(resolve => setTimeout(resolve,0));
      const event = desired ?? warmRequest;
      if (!event) continue;
      if (event === warmRequest) warmRequest = null;
      await receive(event);
      if (desired === event) desired = null;
    }
  } finally { draining = false; }
}
self.onmessage = event => {
  if (event.data.command === 'cancel') {
    if (desired?.data.id === event.data.id) desired = null;
    return;
  }
  const warm = event.data.command === 'warm';
  if (!warm) desired = event; else warmRequest = event;
  void drain();
};
