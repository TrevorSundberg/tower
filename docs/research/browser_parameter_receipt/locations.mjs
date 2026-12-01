// Capture source positions from the same Wasm instance that produced the IR.
import {readFile} from 'node:fs/promises';
import {mkdirSync,writeFileSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {loadLLVM} from '../../overlay-subject/locations-host.mjs';
const sha=b=>createHash('sha256').update(b).digest('hex');
mkdirSync('products-readers',{recursive:true});
const recipe=JSON.parse(await readFile('site/compiler/project.json'));
const grammar=Object.fromEntries(recipe.files.filter(f=>/^(?:[^/]+|types\/[^/]+)\.tower$/.test(f.path)).map(f=>[f.path.slice(0,-6),f.text]));
const args=[undefined,grammar.foundation,undefined,grammar.bedrock,{tower:grammar.tower,builtins:grammar}];
const base=await readFile('producer/sources/fixtures/comment.tower','utf8');
const comment=base.replace('behavior!','equations');
const shifted=base.replace('fn ix_binary_scalar(', '\n// Shift checked arithmetic source locations.\nfn ix_binary_scalar(');
const binding=base.replace("if node != null {\n        ix_schedule(m, node, false, phase, offset);","if m != null && node != null {\n        ix_schedule(m, node, false, phase, offset);");
const stock=await WebAssembly.compile(await readFile('gen/stock/llvm.wasm'));
const instrumented=await WebAssembly.compile(await readFile('gen/checked/llvm.wasm'));
for(const {entry,object} of recipe.units.filter(u=>['compiler-interpreter.o','compiler-evaluation.o'].includes(u.object))){
  const owner=await loadLLVM(instrumented,...args);
  for(const [step,source] of Object.entries({prime:base,commentB:comment,shifted,binding})){
    const files=recipe.files.map(f=>f.path==='compiler/interpreter.tower'?{...f,text:source}:f);
    function capture(c) {
      c.configureModules({entry,files,builtins:grammar,library:'.'});
      const result=c.compile(files.find(f=>f.path===entry).text,{library:true,emit:'object'});
      assert.ok(result.object,result.error);
      const sites=[];
      let fn;
      for(const line of result.before.split('\n')){
        if(line.startsWith('define ')) fn=line.match(/@([^ (]+)\(/)[1];
        if(!line.includes('call void @tower_trap('))continue;
        const absolute=Number(line.match(/, i32 (\d+)\)/)[1]);
        sites.push({fn,absolute,position:c.location(absolute)});
      }
      writeFileSync("products-readers/"+sha(result.object)+".o",result.object);
      writeFileSync("products-readers/"+sha(result.before)+".ll.gz",gzipSync(result.before));
      return {object:sha(result.object),ir:sha(result.before),sites};
    }
    const candidate=capture(owner),cold=capture(await loadLLVM(stock,...args));
    console.log(JSON.stringify({step,source:sha(source),name:object,entry,candidate,cold}));
    assert.deepEqual(candidate,cold,entry+' '+step);
  }
}
