import {compilerObjectTransfers} from './compiler-selection.mjs';
import {getCompiler, loadCompilerWithBuiltins, useCompiler} from './compiler-runtime.mjs';
import {fetchBytes, sha256} from './fetch-bytes.mjs';
import {buildCompiler, compileUnits, linkCompiler} from './compiler-build.mjs';
import {compilerUnitMessages, objectHost} from './compiler-unit.mjs';
import {receiptIndex, shippedObjectKey, downloadSparedObjects, maxObjectBytes} from './compiler-object-download.mjs';
// A single transferred object set. The page owns it only between Builds.
const maxObjectCount = 64;
const maxReceiptBytes = 32 * 1024 * 1024;
const unitMessages = compilerUnitMessages((data,transfer) => postMessage(data,transfer ?? []));
function reportOptionalFailure(id, error) {
  const phase = 'Optional compiler objects unavailable: ' + error.message + '. Running full build.';
  console.warn(phase);
  postMessage({id,phase});
}

self.onmessage = async ({data}) => {
  if (data.type === 'prepare' || data.type === 'compile') { await unitMessages(data); return; }
  const {id,compiler,files,stockLLVM,buildWorkers} = data;
  try {
    useCompiler(compiler);
    const recipeBytes = await fetch('./compiler/project.json').then(response => {
      if (!response.ok) throw new Error('Compiler build recipe is unavailable');
      return response.arrayBuffer();
    });
    const recipe = JSON.parse(new TextDecoder().decode(recipeBytes));
    if (!recipe.units.length) throw new Error('Compiler build recipe has no units');
    const requested = ['1','2','4'].includes(buildWorkers) ? Number(buildWorkers) : 2;
    const available = navigator.hardwareConcurrency;
    const workers = Math.min(requested, recipe.units.length, Number.isSafeInteger(available) && available > 0 ? available : 1);
    const samePaths = files.length === recipe.files.length && files.every((file,i) => file.path === recipe.files[i].path);
    const originals = new Map(recipe.files.map(file => [file.path,file.text]));
    const current = new Map(files.map(file => [file.path,file.text]));
    const changedPaths = files.filter(file => file.text !== originals.get(file.path)).map(file => file.path);
    for (const file of recipe.files) if (!current.has(file.path)) changedPaths.push(file.path);
    const packaged = samePaths && !changedPaths.length;
    // Retained inputs are the packaged set. Reordering or aliasing the VFS,
    // changing the grammar inputs or losing a unit root takes the full path.
    const canonical = path => /^(?:[a-zA-Z0-9_]+\/)*[a-zA-Z0-9_]+\.[a-zA-Z0-9_]+$/.test(path);
    const common = samePaths ? undefined : files.filter(f => originals.has(f.path));
    const ordered = samePaths || recipe.files.filter(f => current.has(f.path)).every(
      (f,i) => f.path === common[i]?.path);
    const eligible = samePaths
      ? changedPaths.every(path => /^compiler\/(?:[a-zA-Z0-9_]+\/)*[a-zA-Z0-9_]+\.tower$/.test(path))
      : ordered && originals.size === recipe.files.length && current.size === files.length &&
        recipe.files.every(f => canonical(f.path)) && files.every(f => canonical(f.path)) &&
        recipe.units.every(u => current.has(u.entry)) &&
        changedPaths.every(path => path.includes('/') && path.endsWith('.tower') && !path.startsWith('types/'));
    const reusable = objectHost && eligible && compiler?.llvm && stockLLVM &&
      recipe.units.length <= maxObjectCount;
    let key;
    if (reusable) {
      const bytes = new TextEncoder().encode(JSON.stringify([objectHost,stockLLVM,recipe.version,recipe.files,recipe.entry,recipe.units]));
      const digest = await crypto.subtle.digest('SHA-256',bytes);
      key = Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2,'0')).join('');
    }
    // The selected modules and their receipts arrive together from the live page.
    // Only the admitted LLVM module supplies this generation's linker.
    let linkInputs;
    if (compiler?.llvm && data.previousLinks?.generator && compiler.revision === data.previousLinks.revision && objectHost) {
      const response = await fetch('./deployment-manifest.json', {cache:'no-cache'});
      if (response.ok) {
        const {assets} = await response.json();
        if (!assets) throw new Error('Compiler support manifest is missing its asset index');
        linkInputs = {assets, host:objectHost, selected:compiler, generator:data.previousLinks.generator,
          reactors:data.previousLinks.reactors, verification:data.previousLinks.verification,
          recipeHash:await sha256(recipeBytes)};
      } else if (response.status !== 404) {
        throw new Error('Unable to load compiler support manifest: HTTP ' + response.status);
      }
    }
    const shipped = !compiler?.llvm && objectHost && eligible && recipe.units.length <= maxObjectCount;
    const producing = data.collectShipped === true;
    if (producing && !(shipped && packaged)) throw new Error('Publishing objects requires the shipped LLVM and exact packaged files');
    let assets, shippedCompiler, shippedKey, sparedInputs;
    if (shipped && (producing || changedPaths.length)) {
      let response;
      try {
        response = await fetch('./deployment-manifest.json', {cache:'no-cache'});
      } catch (error) {
        if (producing) throw error;
        reportOptionalFailure(id, error);
      }
      if (response?.ok) {
        assets = (await response.json()).assets;
        if (!assets) throw new Error('Missing compiler support manifest assets');
      } else if (response && (response.status !== 404 || producing)) {
        const error = new Error('Compiler manifest HTTP ' + response.status);
        if (producing || response.status < 500) throw error;
        reportOptionalFailure(id, error);
      }
      if (producing || assets?.[receiptIndex]) {
        const hash = assets['tower-llvm.wasm.gz'];
        if (!/^[0-9a-f]{64}$/.test(hash)) throw new Error('Missing shipped LLVM digest');
        const shippedBytes = await fetchBytes('./tower-llvm.wasm.gz',hash);
        const generator = await sha256(shippedBytes);
        shippedKey = await shippedObjectKey(objectHost,generator,recipeBytes);
        shippedCompiler = await loadCompilerWithBuiltins(shippedBytes);
        linkInputs = {assets,host:objectHost,generator,selected:{}};
      }
    }
    const builder = shippedCompiler ?? (await getCompiler('./tower-llvm.wasm.gz')).compiler;
    if (shippedKey && !producing) {
      builder.configureModules({entry:recipe.entry,files,library:'.'});
      try {
        sparedInputs = await downloadSparedObjects({assets,key:shippedKey,units:recipe.units,
          compiler:builder,paths:changedPaths});
      } catch (error) {
        reportOptionalFailure(id, error);
      }
    }
    const options = {compiler:builder, recipe, files, workers, linkInputs,
      createWorker:() => new Worker(new URL('./compiler-build-worker.js',import.meta.url),{type:'module'}),
      support:(name,hash) => fetchBytes('./compiler/'+name,hash ?? assets?.['compiler/'+name]), progress:phase => postMessage({id,phase})};
    let objects = [], receipts = [], totalBytes = 0, receiptBytes = 0, result;
    if (sparedInputs || (key && data.retained?.key === key)) {
      if (!sparedInputs) ({objects,receipts = []} = data.retained);
      const unitStart = performance.now();
      const inputs = Object.fromEntries(recipe.units.map(({object},i) => [object,sparedInputs?.get(object) ?? objects[i]]));
      let stats = {workers:0,peak:0,timings:[]};
      let hits = recipe.units.length;
      if (changedPaths.length) {
        // Validate the complete VFS upload, even if no unit reads the edit.
        if (!sparedInputs) builder.configureModules({entry:recipe.entry,files,library:'.'});
        const priorObjects = new Map();
        const units = recipe.units.filter(({object},i) => {
          if (sparedInputs) return !sparedInputs.has(object);
          if (builder.sparesObject(receipts[i],changedPaths,!samePaths)) return false;
          if (receipts[i]?.raw) priorObjects.set(object,{raw:receipts[i].raw,object:objects[i],host:objectHost});
          return true;
        });
        hits -= units.length;
        if (units.length) {
          const compiled = await compileUnits({...options,recipe:{units},workers:Math.min(workers,units.length),priorObjects,
            onObject(_unit,_bytes,host) {
              if (sparedInputs && host !== objectHost) throw new Error('Compiler object host changed during partial build');
            }});
          Object.assign(inputs,compiled.inputs);
          stats = compiled.stats;
        }
      }
      stats.unitMs = performance.now()-unitStart;
      result = await linkCompiler({...options,inputs});
      result.stats = {...stats,objectHits:hits};
    } else {
      if (!packaged) key = undefined;
      // Drop an incompatible set before collecting its bounded replacement.
      if (key) data.retained = undefined;
      result = await buildCompiler({...options,collect:producing ? 'reads' : !!key,onObject(_unit,bytes,host,receipt) {
        if (!producing && !key) return;
        totalBytes += bytes.buffer.byteLength;
        if (host !== objectHost || totalBytes > maxObjectBytes) {
          if (producing) throw new Error('Shipped object host or size exceeds package contract');
          key = undefined;
          objects = []; receipts = [];
          return;
        }
        objects.push(bytes);
        if (receipt && receiptBytes + receipt.reads.byteLength > maxReceiptBytes) receipt = undefined;
        if (receipt) {
          receiptBytes += receipt.reads.byteLength;
          if (receiptBytes + (receipt.raw?.byteLength ?? 0) > maxReceiptBytes) receipt.raw = undefined;
          receiptBytes += receipt.raw?.byteLength ?? 0;
        }
        if (producing && receipt?.lookupVersion !== 1) throw new Error('Missing observed reads for ' + _unit.object);
        receipts.push(receipt);
      }});
    }
    if (producing) {
      const published = {key:shippedKey,objects,receipts};
      postMessage({id,published,hashes:result.hashes}, compilerObjectTransfers(published));
      return;
    }
    const packagedGeneratorHash = packaged && !compiler?.llvm ? result.hashes.llvm : undefined;
    // These are always the original packaged products. Edited objects go only
    // to this generation's linker. A changed generator retires the entire set.
    const retained = key && stockLLVM === result.hashes.llvm ? {key,objects,receipts} : undefined;
    postMessage({id,...result,packagedGeneratorHash,retained},compilerObjectTransfers(retained));
  } catch (error) {
    // Only the buffers borrowed from the admitted generation can go back.
    // Edited unit results and partially collected receipts are build-local.
    const returnedInputs = data.retained;
    postMessage({id,error:error.message || String(error),returnedInputs},compilerObjectTransfers(returnedInputs));
  }
};
