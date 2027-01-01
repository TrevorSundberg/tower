import {compilerObjectTransfers} from './compiler-selection.mjs';
import {getCompiler, loadCompilerWithBuiltins, useCompiler} from './compiler-runtime.mjs';
import {fetchBytes, sha256} from './fetch-bytes.mjs';
import {compilerResources, compileUnits, linkCompiler} from './compiler-build.mjs';
import {compilerUnitMessages, loadUnitCompiler, maxReceiptBytes, objectHost} from './compiler-unit.mjs';
import {receiptIndex, shippedObjectKey, downloadSparedObjects, objectsFitTransferBudget} from './compiler-object-download.mjs';
// A single transferred object set. The page owns it only between Builds.
const maxObjectCount = 64;
const unitMessages = compilerUnitMessages((data,transfer) => postMessage(data,transfer ?? []));
function reportOptionalFailure(id, error) {
  const phase = 'Optional compiler objects unavailable: ' + error.message + '. Running full build.';
  console.warn(phase);
  postMessage({id,phase});
}

self.onmessage = async ({data}) => {
  if (data.type === 'prepare' || data.type === 'compile') { await unitMessages(data); return; }
  const {id,compiler,files,buildWorkers} = data;
  try {
    if (data.wholeProgramTemporal)
      throw new Error('Temporal compiler Build unsupported: missing checked opcode dependencies from source reads through object emission');
    useCompiler(compiler);
    const recipeBytes = await fetch('./compiler/project.json').then(response => {
      if (!response.ok) throw new Error('Compiler build recipe is unavailable');
      return response.arrayBuffer();
    });
    const recipe = JSON.parse(new TextDecoder().decode(recipeBytes));
    if (!recipe.units.length) throw new Error('Compiler build recipe has no units');
    const producing = data.collectShipped === true;
    const widths = producing ? ['1','2','4','8'] : ['1','2','4'];
    const requested = widths.includes(buildWorkers) ? Number(buildWorkers) : 2;
    const available = navigator.hardwareConcurrency;
    const workers = Math.min(requested, recipe.units.length, Number.isSafeInteger(available) && available > 0 ? available : 1);
    const samePaths = files.length === recipe.files.length && files.every((file,i) => file.path === recipe.files[i].path);
    const originals = new Map(recipe.files.map(file => [file.path,file.text]));
    const current = new Map(files.map(file => [file.path,file.text]));
    const changedPaths = files.filter(file => file.text !== originals.get(file.path)).map(file => file.path);
    for (const file of recipe.files) if (!current.has(file.path)) changedPaths.push(file.path);
    const packaged = samePaths && !changedPaths.length;
    // Reordering or aliasing the VFS, changing the grammar inputs or
    // losing a unit root takes the full path.
    const canonical = path => /^(?:[a-zA-Z0-9_]+\/)*[a-zA-Z0-9_]+\.[a-zA-Z0-9_]+$/.test(path);
    const common = samePaths ? undefined : files.filter(f => originals.has(f.path));
    const ordered = samePaths || recipe.files.filter(f => current.has(f.path)).every(
      (f,i) => f.path === common[i]?.path);
    // Only extend a transferred set by one ordinary root module. The direct
    // loadLLVM inputs must already be present, with their original bytes.
    const addedRoot = compiler?.llvm && data.retained && files.length === recipe.files.length + 1 &&
      common?.length === originals.size &&
      ['bedrock.tower','foundation.tower','tower.tower'].every(path => originals.has(path)) &&
      changedPaths.find(path => !path.includes('/') && !originals.has(path));
    const eligible = samePaths
      ? changedPaths.every(path => /^compiler\/(?:[a-zA-Z0-9_]+\/)*[a-zA-Z0-9_]+\.tower$/.test(path))
      : ordered && originals.size === recipe.files.length && current.size === files.length &&
        recipe.files.every(f => canonical(f.path)) && files.every(f => canonical(f.path)) &&
        recipe.units.every(u => current.has(u.entry)) &&
        changedPaths.every(path => path.endsWith('.tower') && !path.startsWith('types/') &&
          (path.includes('/') || path === addedRoot));
    const generator = compiler?.llvm && compiler.revision === data.previousLinks?.revision
      ? data.previousLinks?.generator : undefined;
    const key = generator && objectHost && eligible && recipe.units.length <= maxObjectCount
      ? await shippedObjectKey(objectHost,generator,recipeBytes) : undefined;
    // A retained set covers the ordered recipe namespace. Only edited file
    // digests need to travel with the rows; the key identifies the originals.
    let prior = key && data.retained?.key === key ? data.retained : undefined;
    const edits = new Map();
    if (key) for (const path of changedPaths) {
      if (current.has(path)) edits.set(path,await sha256(new TextEncoder().encode(current.get(path))));
    }
    const differences = prior ? [...new Set([...changedPaths,...prior.edits.keys()])].filter(path =>
      !current.has(path) || edits.get(path) !== prior.edits.get(path)) : changedPaths;
    const addedRootIndex = addedRoot ? files.findIndex(file => file.path === addedRoot) : -1;
    const verification = data.previousLinks?.verification;
    const selectedGenerator = compiler?.llvm && verification?.modules?.llvm === compiler.llvm;
    if (prior?.addedRootIndex !== undefined &&
        (!addedRoot || prior.addedRootIndex !== addedRootIndex || differences.length ||
         !selectedGenerator || prior.verificationKey !== verification.key)) prior = undefined;
    // The selected modules and their receipts arrive together from the live page.
    // Only the admitted LLVM module supplies this generation's linker.
    let linkInputs;
    if (generator && objectHost) {
      const response = await fetch('./deployment-manifest.json', {cache:'no-cache'});
      if (response.ok) {
        const {assets} = await response.json();
        if (!assets) throw new Error('Compiler support manifest is missing its asset index');
        linkInputs = {assets, host:objectHost, selected:compiler, generator,
          reactors:data.previousLinks.reactors, verification:data.previousLinks.verification,
          recipeHash:await sha256(recipeBytes)};
      } else if (response.status !== 404) {
        throw new Error('Unable to load compiler support manifest: HTTP ' + response.status);
      }
    }
    const shipped = !compiler?.llvm && objectHost && eligible && recipe.units.length <= maxObjectCount;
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
    // Foundation installation precedes the per-object trace. Replay the actual
    // unit setup on the extended resource VFS. For a pure addition, the first
    // changed bootstrap resolution must now select the newly registered file.
    const checkRoot = prior && addedRoot && prior.addedRootIndex === undefined;
    const builder = checkRoot ? await loadUnitCompiler(compiler.llvm,compilerResources(files))
      : shippedCompiler ?? (await getCompiler('./tower-llvm.wasm.gz')).compiler;
    let setupUnchanged = true;
    if (checkRoot) {
      const installed = builder.dependencies?.();
      const mirror = '.tower/' + addedRoot;
      setupUnchanged = installed?.length > 0 && !installed.includes(mirror);
      differences.push(mirror);
    }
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
    const unitStart = performance.now();
    if (prior && differences.length) builder.configureModules({entry:recipe.entry,files,library:'.'});
    const inputs = {}, priorObjects = new Map();
    const receipts = prior ? prior.receipts.slice() : new Array(recipe.units.length);
    const slots = new Map(recipe.units.map(({object},i) => [object,i]));
    const units = recipe.units.filter(({object},i) => {
      if (sparedInputs?.has(object)) inputs[object] = sparedInputs.get(object);
      else if (prior && setupUnchanged && (!differences.length || builder.sparesObject(receipts[i],differences,!samePaths)))
        inputs[object] = prior.objects[i];
      else {
        if (prior && receipts[i]?.raw)
          priorObjects.set(object,{raw:receipts[i].raw,object:prior.objects[i],host:objectHost});
        return true;
      }
      return false;
    });
    let stats = {workers:0,peak:0,timings:[]};
    // Extended sets travel only with the live generator admitted by the page.
    const retainRoot = prior && addedRoot && setupUnchanged && selectedGenerator;
    let retain = !!key && (samePaths || retainRoot);
    if (units.length) {
      const compiled = await compileUnits({...options,recipe:{units},workers:Math.min(workers,units.length),
        priorObjects,collect:producing ? 'reads' : retain && samePaths,onObject({object},bytes,host,receipt) {
          if (host !== objectHost) {
            if (producing || prior || sparedInputs) throw new Error('Compiler object host changed during build');
            retain = false;
          }
          receipts[slots.get(object)] = receipt;
        }});
      Object.assign(inputs,compiled.inputs);
      stats = compiled.stats;
    }
    stats.unitMs = performance.now()-unitStart;
    stats.objectHits = recipe.units.length-units.length;
    const result = await linkCompiler({...options,inputs});
    let retained;
    if (producing || (retain && generator === result.hashes.llvm && (!retainRoot || result.verification))) {
      const objects = recipe.units.map(({object}) => inputs[object]);
      let receiptBytes = 0;
      for (const [i,receipt] of receipts.entries()) {
        if (producing && receipt?.lookupVersion !== 1) throw new Error('Missing observed reads for ' + recipe.units[i].object);
        if (!receipt) continue;
        if (receiptBytes + receipt.reads.byteLength > maxReceiptBytes) receipts[i] = undefined;
        else receiptBytes += receipt.reads.byteLength;
      }
      // Give every unit its read list before transferring optional LLVM text.
      for (const [i,receipt] of receipts.entries()) {
        if (!receipt?.raw) continue;
        if (receiptBytes + receipt.raw.byteLength > maxReceiptBytes) receipts[i] = {...receipt,raw:undefined};
        else receiptBytes += receipt.raw.byteLength;
      }
      if (objectsFitTransferBudget(objects, producing)) {
        if (producing) {
          const published = {key:shippedKey,objects,receipts};
          postMessage({id,published,hashes:result.hashes,stats}, compilerObjectTransfers(published));
          return;
        }
        retained = {key,edits,objects,receipts};
        if (retainRoot) {
          retained.addedRootIndex = addedRootIndex;
          retained.verificationKey = result.verification.key;
        }
      }
    }
    postMessage({id,...result,stats,retained},compilerObjectTransfers(retained));
  } catch (error) {
    // Only the buffers borrowed from the admitted generation can go back.
    // Edited unit results and partially collected receipts are build-local.
    const returnedInputs = data.retained;
    postMessage({id,error:error.message || String(error),returnedInputs},compilerObjectTransfers(returnedInputs));
  }
};
