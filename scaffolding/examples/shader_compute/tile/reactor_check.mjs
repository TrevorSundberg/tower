// Exercise both packaged compilers through the editor's checked stage API.
import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
import {join} from 'node:path';
import {gunzipSync} from 'node:zlib';
import {createHash} from 'node:crypto';
import {compileShaderAssets, projectShaderCompiler} from '../../../../playground/src/shader-assets.mjs';

const [dist, out] = process.argv.slice(2);
const json = async path => JSON.parse(await readFile(join(dist,path),'utf8'));
const example = (await json('examples.json')).find(p => p.id === 'example:gpu_workgroup_tile');
const builtins = Object.fromEntries(await Promise.all((await json('builtins.json')).map(async name =>
  [name,await readFile(join(dist,name+'.tower'),'utf8')])));
const hash = data => createHash('sha256').update(data).digest('hex');
const stage = 'tile/exchange.tower';
const source = example.files.find(f => f.path === stage).text;
const edited = source.replace('lane ^ 32','lane ^ 1');
const divergent = source.replace('tower_workgroup_barrier_v1(tile);','if lane < 32 { tower_workgroup_barrier_v1(tile); }');
for (const name of ['llvm','cross']) {
  const raw = gunzipSync(await readFile(join(dist,'tower-'+name+'.wasm.gz')));
  const compiler = {llvm:await WebAssembly.compile(raw)};
  const project = {files:structuredClone(example.files),builtins,entry:example.files[0].path,library:'.tower',compiler};
  const backend = await projectShaderCompiler(project);
  try {
    for (const [action,text] of [['original',source],['edited',edited],['divergent',divergent],['recovered',edited],['restored',source]]) {
      project.files.find(f => f.path === stage).text = text;
      backend.configureModules(project);
      if (action === 'divergent') {
        assert.throws(() => compileShaderAssets(backend,project),error => {
          console.log(JSON.stringify({name,action,file:error.errorFile,message:error.message}));
          return error.errorFile === stage && error.message.includes('workgroup tile requires straight-line control flow');
        });
        continue;
      }
      const [{wgsl}] = compileShaderAssets(backend,project);
      const reference = await readFile(join(out,text === edited ? 'edited.wgsl' : 'original.wgsl'),'utf8');
      assert.equal(wgsl,reference);
      if (text === source) assert.equal(hash(wgsl),'b7f428924979280b1a7d430ade2b21b7fd3a4239e7253ec331b7ba89d987675c');
      console.log(JSON.stringify({name,reactor:hash(raw),action,sha256:hash(wgsl)}));
    }
  } finally { backend.close?.(); }
}
