// Wasm host transport. Compile, link and execute the imported Tower fixture.
import assert from 'node:assert/strict';
import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {loadLLVM} from '../../../../playground/src/llvm-host.mjs';

const sha = bytes => createHash('sha256').update(bytes).digest('hex');
const recipe = JSON.parse(await readFile('site/compiler/project.json'));
const prelude = recipe.files.filter(f => /^(?:[^/]+|types\/[^/]+)\.tower$/.test(f.path));
const grammar = Object.fromEntries(prelude.map(f => [f.path.slice(0,-6), f.text]));
const entry = 'units/compiler_interpreter.tower';
const original = await readFile('minimal/ops.tower','utf8');
const extra = ', peer: void*';
const signature = 'offset: usize): void';
const prime = '// label A\n'+original.replace(signature,'offset: usize'+' '.repeat(extra.length)+'): void');
const same = prime.replace('label A','label B');
const shift = '// inserted before declarations\n'+same;
const changed = shift.replace(' '.repeat(extra.length)+'): void',extra+'): void');
assert.equal(changed.length,shift.length);
const caller = (await readFile('minimal/caller.tower','utf8')).trimEnd();
const extended = caller.replace('n,7,4)', 'n,7,4,null)');
const revisions = [
    ['prime',prime,caller],['comment',same,caller],['shift',shift,caller],
    ['slot',changed,extended],['initializer',changed.replace('if node','if peer'),extended],
    ['bad',changed.replace('if node','if nope'),extended],['recover',changed,extended],
];
const arm = process.argv[2] ?? 'checked';
const rows = [];
async function open(name, log) {
    return loadLLVM(await readFile('gen/'+name+'/llvm.wasm'),log,grammar.foundation,undefined,grammar.bedrock,{tower:grammar.tower,builtins:grammar});
}
const active = await open(arm,line => {if(line.startsWith('trial.')) rows.push(line);});
await mkdir('local-products',{recursive:true});
for(const [step,subject,unit] of revisions) {
    const files = [...prelude,{path:'ops.tower',text:subject},{path:entry,text:unit}];
    async function capture(c) {
        c.configureModules({entry,files,builtins:grammar,library:'.'});
        const result = c.compile(unit,{library:true,emit:'object'});
        if(result.error) return {error:[result.errorFile,result.errorOffset,result.error]};
        const wasm = c.linkReactor({'reader.o':result.object},['tower-wasm-ld','--no-entry','--export=run','reader.o']);
        const {instance} = await WebAssembly.instantiate(wasm,{});
        for(const [suffix,bytes] of [['ll',result.before],['o',result.object],['wasm',wasm]]) {
            await writeFile('local-products/'+sha(bytes)+'.'+suffix,bytes);
        }
        return {object:sha(result.object),ir:sha(result.before),wasm:sha(wasm),guest:[instance.exports.run(0),instance.exports.run(1)]};
    }
    rows.length = 0;
    const candidate = await capture(active), cold = await capture(await open('stock'));
    console.log(JSON.stringify({step,arm,source:sha(subject),caller:sha(unit),candidate,cold,trace:rows}));
    assert.deepEqual(candidate,cold,step);
    if(step==='bad') { assert.match(cold.error[2],/nope/); continue; }
    assert.deepEqual(cold.guest,step==='initializer'?[0,0]:[0,11]);
}
