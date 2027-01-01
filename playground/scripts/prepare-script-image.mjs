// Build boundary for the optional editor service. The compiler constructs both
// the checked image and its verified instruction package through its public ABI.
import {readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {loadLLVM} from '../src/llvm-host.mjs';
import {sha256} from '../src/fetch-bytes.mjs';
import {loadTower} from '../src/tower-host.mjs';
import {scriptImageKey} from '../src/script-image-inputs.mjs';

// Without a file at LLVM_WASM the image has no compiled code.
const resources = fileURLToPath(new URL('../../scaffolding/', import.meta.url));
const [output, towerWasm, runtimeWasm, recorderWasm, llvmWasm, projectDir, ...paths] = process.argv.slice(2);
if (!paths.length) throw new Error('Expected OUTPUT TOWER_WASM RUNTIME_WASM RECORDER_WASM LLVM_WASM PROJECT ENTRY [IMPORT ...]');
const names = (await readFile(join(resources,'builtin_modules.txt'),'utf8')).trimEnd().split(/\r?\n/);
const builtins = Object.fromEntries(await Promise.all(names.map(async name =>
  [name.slice(0,-6),await readFile(join(resources,name),'utf8')])));
const files = await Promise.all(paths.map(async path => ({path,text:await readFile(join(projectDir,path),'utf8')})));
const entry = paths[0], library = '.tower', pointerBytes = 4;
const project = {entry,files,builtins,library,replaceBuiltins:true};
const runtime = await readFile(runtimeWasm);
const tower = await loadTower(runtime,undefined,builtins.foundation,
  undefined,builtins.bedrock,{tower:builtins.tower,builtins,project});
try {
  const handle = tower.compile(files[0].text,{pointerBytes});
  try {
    const checked = tower.execute(handle,0);
    if (checked.status === 'error') throw new Error(checked.error);
    const formatted = tower.foundation(handle,true);
    const reads = new Set([entry,...tower.dependencies()]);
    // Edits use the same normalized input and ABI as this packaged image.
    tower.configureModules({entry:'input.tower',files:[],library,builtins});
    const canonical = tower.compile(formatted.source,{pointerBytes});
    for (const path of tower.dependencies()) if (path !== 'input.tower') reads.add(path);
    try {
      const result = tower.execute(canonical,0);
      if (result.status === 'error') throw new Error(result.error);
      formatted.scriptImage = tower.mappedScriptImage(canonical);
    } finally { tower.destroyExecution(canonical); }
    const key = await scriptImageKey({...project,pointerBytes,comments:true},reads);
    const bundle = {key,reads:[...reads],formatted,runtimeHash:await sha256(runtime),
      graphHash:await sha256(await readFile(towerWasm)),
      recorderHash:await sha256(await readFile(recorderWasm))};
    let llvmBytes;
    try { llvmBytes = await readFile(llvmWasm); }
    catch (error) { if (error.code !== 'ENOENT') throw error; }
    if (llvmBytes) {
      const compiler = await loadLLVM(llvmBytes,undefined,builtins.foundation,undefined,builtins.bedrock,
        {tower:builtins.tower,builtins});
      try {
        const wasm = compiler.compile(formatted.scriptImage.source,{optimize:true});
        if (wasm.status === 'error') throw new Error(wasm.error);
        const fast = compiler.compile(formatted.scriptImage.source,{emit:'foundation',optimize:true,target:'wasm32-unknown-unknown'});
        if (fast.status === 'error') throw new Error(fast.error);
        const prepared = tower.prepareFoundationPackage(fast.foundation,{pointerBytes,optimizationProfile:fast.optimizationProfile});
        try {
          bundle.compilerHash = await sha256(llvmBytes);
          // Host phase timings belong to the live compiler result.
          const {timings: _timings, ...compiledWasm} = wasm;
          bundle.wasm = {...compiledWasm,wasm:Array.from(wasm.wasm)};
          bundle.fast = {...fast,bytecode:Array.from(prepared.bytecode)};
        } finally { tower.destroyExecution(prepared.handle); }
      } finally { compiler.close?.(); }
    }
    await writeFile(output,JSON.stringify(bundle));
  } finally { tower.destroyExecution(handle); }
} finally { tower.close(); }
