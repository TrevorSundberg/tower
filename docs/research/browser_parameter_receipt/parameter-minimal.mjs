import assert from 'node:assert/strict';
import {readFile,writeFile,mkdir} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {loadLLVM} from '../../../../playground/src/llvm-host.mjs';
const sha=b=>createHash('sha256').update(b).digest('hex');
const {files}=JSON.parse(await readFile('site/compiler/project.json'));
const prelude=files.filter(f=>/^(?:[^/]+|types\/[^/]+)\.tower$/.test(f.path));
const grammar=Object.fromEntries(prelude.map(f=>[f.path.slice(0,-6),f.text]));
const entry='units/compiler_interpreter.tower';
const unit=await readFile('minimal/unit.tower','utf8');
const original=await readFile('minimal/ops.tower','utf8');
const shifted='// inserted before declarations\n';
const paired=original.replace('fn ix_queue(m: IMExecution*, node: void*,','fn ix_queue(m: IMExecution*, node: void*, peer: void*,')
    .replace('m.last = phase + offset;', 'm.last = phase / offset;');
const wrapper=unit.replace('n: void*','n: void*, p: void*, d: usize').replace('(m, n, 0, 1)','(m, n, p, 12, d)');
const comment='// label A\n'+paired;
const same=comment.replace('label A','label B');
const changed=same.replace('if node != null','if peer != null');
const revisions=[
 ['original',original,unit],['repeat',original,unit],['moved',shifted+original,unit],
 ['pair',comment,wrapper],['comment',same,wrapper],['shift',shifted+same,wrapper],
 ['rebind',shifted+changed,wrapper],['bad',shifted+changed.replace('phase / offset','absent / offset'),wrapper],
 ['recover',shifted+changed,wrapper],
 ['type',shifted+changed.replace('peer: void*','peer: u8  *'),wrapper.replace('p: void*','p: u8*')],
 ['ordinal','import tower; fn extra(): bool { return true; }\n'+shifted+changed.replace('import tower;', '').replace('peer: void*','peer: u8  *'),wrapper.replace('p: void*','p: u8*')],
 ['restore',same,wrapper],
];
const trace=[];
async function open(arm,log) {
    return loadLLVM(await readFile('gen/'+arm+'/llvm.wasm'),log,grammar.foundation,undefined,grammar.bedrock,{tower:grammar.tower,builtins:grammar});
}
const active=await open('checked',s=>{if(s.startsWith('trial.'))trace.push(s)});
await mkdir('products-minimal',{recursive:true});
for(const [step,subject,caller] of revisions){
    const inputs=[...prelude,{path:entry,text:caller},{path:'ops.tower',text:subject}];
    async function compile(c) {
        c.configureModules({entry,files:inputs,builtins:grammar,library:'.'});
        const result=c.compile(caller,{library:true,emit:'object'});
        if(result.error)return {error:[result.errorFile,result.errorOffset,result.error]};
        const ir=result.before;
        const guards=[];
        for(const match of ir.matchAll(/call void @tower_trap\(ptr [^,]+, i32 (\d+)\)/g)){
            const absolute=Number(match[1]),file=result.sourceMap.files.find(f=>absolute>=f.base&&absolute<f.base+f.length);
            assert.ok(file,'unmapped trap '+absolute);
            const local=absolute-file.base,bytes=Buffer.from(inputs.find(f=>f.path===file.path).text);
            const prefix=bytes.subarray(0,local).toString().split('\n');
            guards.push({absolute,file:file.path,local,line:prefix.length,column:Buffer.byteLength(prefix.at(-1))+1});
        }
        await writeFile('products-minimal/'+sha(ir)+'.ll',ir);
        await writeFile('products-minimal/'+sha(result.object)+'.o',result.object);
        return {object:sha(result.object),raw:sha(ir),guards};
    }
    trace.length=0;
    const candidate=await compile(active);
    const cold=await compile(await open('stock'));
    console.log(JSON.stringify({step,source:sha(subject),caller:sha(caller),candidate,cold,trace}));
    assert.deepEqual(candidate,cold,step);
    assert.equal(Boolean(candidate.error),step==='bad');
    const events=prefix=>trace.filter(line=>line.startsWith("trial."+prefix+" ix_queue ")).map(line=>line.split(" "));
    if(step==="bad"){assert.equal(events("address_parameter").length,0);continue;}
    if(step==="repeat"){assert.ok(trace.includes("trial.checked_hit"));continue;}
    const [lookup]=events("receipt_lookup"), [address]=events("address_parameter");
    assert.ok(lookup && address,step);
    assert.deepEqual(lookup.slice(2,6),address.slice(2,6),step);
    const [edge]=events("uncovered_address"),[slot]=events("uncovered_local_slot");
    assert.ok(edge && slot && edge[4]===slot[4] && edge[6]==="3",step);
    if(["moved","comment","shift","recover","ordinal"].includes(step)){
        assert.equal(events("receipt_replay")[0]?.[6],"0",step);
    }
    if(["rebind","type","restore"].includes(step)){
        assert.deepEqual(events("receipt_reject")[0]?.slice(5,7),["0","1"],step);
    }
}
