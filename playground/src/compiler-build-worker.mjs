import {compilerObjectTransfers} from './compiler-selection.mjs';
import {getCompiler, useCompiler} from './compiler-runtime.mjs';
import {fetchBytes} from './fetch-bytes.mjs';
import {buildCompiler, compileUnits, linkCompiler} from './compiler-build.mjs';
import {compilerUnitMessages, objectHost} from './compiler-unit.mjs';
// A single transferred object set. The page owns it only between Builds.
const maxObjectBytes = 4 * 1024 * 1024;
const maxObjectCount = 64;
const maxReceiptBytes = 32 * 1024 * 1024;
const unitMessages = compilerUnitMessages((data,transfer) => postMessage(data,transfer ?? []));
self.onmessage = async ({data}) => {
  if (data.type === 'prepare' || data.type === 'compile') { await unitMessages(data); return; }
  const {id,compiler,files,stockLLVM,buildWorkers} = data;
  try {
    useCompiler(compiler);
    const recipe = await fetch('./compiler/project.json').then(response => {
      if (!response.ok) throw new Error('Compiler build recipe is unavailable');
      return response.json();
    });
    if (!recipe.units.length) throw new Error('Compiler build recipe has no units');
    const requested = ['1','2','4'].includes(buildWorkers) ? Number(buildWorkers) : 2;
    const available = navigator.hardwareConcurrency;
    const workers = Math.min(requested, recipe.units.length, Number.isSafeInteger(available) && available > 0 ? available : 1);
    const loaded = await getCompiler('./tower-llvm.wasm.gz');
    const samePaths = files.length === recipe.files.length && files.every((file,i) => file.path === recipe.files[i].path);
    const edits = samePaths ? files.filter((file,i) => file.text !== recipe.files[i].text) : [];
    const packaged = samePaths && !edits.length;
    // Only a replacement inside the existing canonical source namespace can
    // use positive resolver reads. New shadowing paths and grammar initialization
    // inputs require a full build. Never accept a receipt from an edited generator.
    const changed = samePaths && edits.length === 1 && /^compiler\/(?:[a-zA-Z0-9_]+\/)*[a-zA-Z0-9_]+\.tower$/.test(edits[0].path)
      ? edits[0].path : undefined;
    const reusable = objectHost && (packaged || changed) && compiler?.llvm && stockLLVM &&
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
          reactors:data.previousLinks.reactors};
      } else if (response.status !== 404) {
        throw new Error('Unable to load compiler support manifest: HTTP ' + response.status);
      }
    }
    const options = {compiler:loaded.compiler, recipe, files, workers, linkInputs,
      createWorker:() => new Worker(new URL('./compiler-build-worker.js',import.meta.url),{type:'module'}),
      support:(name,hash) => fetchBytes('./compiler/'+name,hash), progress:phase => postMessage({id,phase})};
    let objects = [], receipts = [], totalBytes = 0, receiptBytes = 0, result;
    if (key && data.retained?.key === key) {
      ({objects,receipts = []} = data.retained);
      const unitStart = performance.now();
      const inputs = Object.fromEntries(recipe.units.map(({object},i) => [object,objects[i]]));
      let stats = {workers:0,peak:0,timings:[]};
      let hits = objects.length;
      if (changed) {
        // Validate the complete VFS upload, even if no unit reads the edit.
        loaded.compiler.configureModules({entry:recipe.entry,files,library:'.'});
        const priorObjects = new Map();
        const units = recipe.units.filter(({object},i) => {
          if (loaded.compiler.sparesObject(receipts[i],changed)) return false;
          if (receipts[i]?.raw) priorObjects.set(object,{raw:receipts[i].raw,object:objects[i],host:objectHost});
          return true;
        });
        hits -= units.length;
        if (units.length) {
          const compiled = await compileUnits({...options,recipe:{units},workers:Math.min(workers,units.length),priorObjects});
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
      result = await buildCompiler({...options,collect:!!key,onObject(_unit,bytes,host,receipt) {
        if (!key) return;
        totalBytes += bytes.buffer.byteLength;
        if (host !== objectHost || totalBytes > maxObjectBytes) {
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
        receipts.push(receipt);
      }});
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
