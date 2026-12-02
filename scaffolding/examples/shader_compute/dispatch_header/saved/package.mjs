// Package the editor fixture against the specified Pages reactor and grammar.
import {readFile, writeFile} from 'node:fs/promises';
import {resolve} from 'node:path';
import {gunzipSync} from 'node:zlib';
import {exportProject} from '../../../../../playground/src/project-archive.mjs';
import {projectShaderCompiler, resolveComputeDeclaration} from '../../../../../playground/src/shader-assets.mjs';

const [stage, output] = process.argv.slice(2);
if (!output) throw Error('Usage: package.mjs PAGES_DIRECTORY OUTPUT.zip');
const read = path => readFile(new URL(path,import.meta.url), 'utf8');
const names = JSON.parse(await readFile(resolve(stage,'builtins.json')));
const builtins = Object.fromEntries(await Promise.all(names.map(async name =>
  [name, await readFile(resolve(stage,name+'.tower'),'utf8')])));
for (const name of ['library/graphics/shader_code','library/graphics/webgpu/compiled_compute'])
  builtins[name] = await read('../../../../'+name+'.tower');
const files = await Promise.all(['selected_app','select','controls','packet','cases'].map(async name =>
  ({path:name+'.tower',text:await read('../'+name+'.tower')})));
const entry = files[0].path;
const request = {source:'select.tower', symbol:'selected_compute', target:'wasm32-unknown-unknown',
  hostAbi:'webidl', stage:'compute', indexedStorage:{group:3, binding:23}};
const project = {version:1, name:'Checked compute declaration', runtime:'graphics', active:entry,
  files, links:{}, builtins, shaderPackage:{request}};
const backend = await projectShaderCompiler({...project, entry,
  compiler:{llvm:gunzipSync(await readFile(resolve(stage,'tower-llvm.wasm.gz')))}});
project.shaderPackage.payload = await resolveComputeDeclaration({...project,entry},backend);
const archive = exportProject(project);
await writeFile(output,new Uint8Array(await archive.arrayBuffer()));
console.log(JSON.stringify(project.shaderPackage));
