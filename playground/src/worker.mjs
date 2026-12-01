import {scriptFiles} from './script-files.mjs';
import {openScriptService} from './script-service.mjs';
import { runToEnd } from './tower-host.mjs';
import {getCanonicalSources, getCanonicalTower, useCompiler} from './compiler-runtime.mjs';
let tower, handle = 0, moduleHandle = 0, bedrockHandle = 0, installed, installedBedrock;
let scriptService, watchProject, descriptorUploads, descriptorLibrary;
const descriptorImports = new Map();
self.onmessage = async ({ data: { id, source, foundation, bedrock, editingModule, files=[], builtins={}, activePath='input.tower', entry, compiler, library='.tower', projectId, scriptCommand, traceScript } }) => {
  try {
    const switched = useCompiler(compiler);
    if (switched) tower = undefined;
    if (switched || watchProject !== projectId) {
      scriptService?.close(); scriptService = undefined; watchProject = projectId;
      descriptorImports.clear();
    }
    if (!tower) {
      // A broken project library must still open for editing.
      tower = (await getCanonicalTower()).tower;
      handle = moduleHandle = bedrockHandle = 0;
      ({foundation:installed, bedrock:installedBedrock} = await getCanonicalSources());
    }
    foundation ??= installed; bedrock ??= installedBedrock;
    tower.configureModules({entry:activePath, files, builtins:{...builtins, bedrock, foundation}, library, replaceBuiltins:true});
    const start = performance.now();
    let current;
    if (editingModule === 'bedrock') {
      // Restart from the native baseline; each declaration then updates this
      // session's reader, even when a downstream module is currently invalid.
      if (bedrockHandle) tower.reset(bedrockHandle, source);
      else bedrockHandle = tower.createBedrock(source);
      current = bedrockHandle;
    } else {
      if (installedBedrock !== bedrock) {
        try { tower.configureBedrock(bedrock); }
        catch (error) { throw new Error('bedrock.tower: ' + error.message); }
        installedBedrock = bedrock; installed = null;
        if (handle) tower.destroy(handle); handle = 0;
        if (moduleHandle) tower.destroy(moduleHandle); moduleHandle = 0;
      }
      if (editingModule === 'foundation') {
        if (moduleHandle) tower.reset(moduleHandle, source);
        else moduleHandle = tower.createFoundation(source);
        current = moduleHandle;
      } else {
        if (installed !== foundation) {
          try { tower.configure(foundation); }
          catch (error) { throw new Error('foundation.tower: ' + error.message); }
          installed = foundation;
          if (handle) tower.destroy(handle); handle = 0;
        }
        if (handle) tower.reset(handle, source);
        else handle = tower.create(source);
        current = handle;
      }
    }
    const { events, end } = runToEnd(tower, current);
    const snapshot = tower.inspect(current);
    if (['bedrock', 'foundation'].includes(editingModule) && end.status === 'done') {
      const bytes = new TextEncoder().encode(source).length;
      const name = editingModule === 'bedrock' ? 'Bedrock' : 'Foundation';
      if (!snapshot.tokens.length || bytes > 65536) Object.assign(end, { status: 'error', errorOffset: 0,
        error: bytes > 65536 ? name + ' limit is 64 KiB' : name + ' must define at least one token or skip rule' });
    }
    const activeDependencies = tower.dependencies();
    let dependencies = activeDependencies;
    const projectEntry = files.find(file => file.path === entry) ?? files.find(file => file.path.endsWith('.tower'));
    const ordinary = new Set(), descriptors = new Set(), marked = new Set();
    function collectImports(parsed) {
      if (parsed.end.status !== 'done') return;
      const imports = tower.finishScriptImports();
      for (const path of imports.roots) ordinary.add(path);
      for (const path of imports.files) marked.add(path);
    }
    const descriptorModule = (library === '.' ? '' : library + '/') + 'library/script_import.tower';
    let entryParse = {events, end};
    function parseFile(file, collect = false) {
      tower.configureModules({entry:file.path});
      const graph = tower.create(file.text);
      try {
        const parsed = runToEnd(tower, graph);
        if (collect) {
          dependencies = tower.dependencies();
          collectImports(parsed);
        }
        return parsed;
      }
      finally { tower.destroy(graph); }
    }
    try {
      if (projectEntry && projectEntry.path !== activePath) {
        // A broken host must leave the active library document inspectable.
        try { entryParse = parseFile(projectEntry, true); }
        catch (error) { entryParse = {end:{status:'error', error:error.message}}; }
      } else if (projectEntry) collectImports(entryParse);
      if (entryParse?.end.status === 'done' && dependencies.includes(descriptorModule)) {
        for (const file of files) {
          if (file.path === descriptorModule || (file !== projectEntry && !dependencies.includes(file.path))) continue;
          tower.configureModules({entry:file.path});
          const parsed = file === projectEntry ? entryParse : file.path === activePath ? {events,end} : parseFile(file);
          for (const path of scriptFiles(tower, file, parsed, descriptorModule)) descriptors.add(path);
        }
        // Legacy descriptors name a separate entry. Ask the same resolver for
        // its imports without publishing or entering a guest generation.
        // The upload receipt advances on edits and full capability replacements.
        // A changed library also changes resolution with identical source bytes.
        const {uploads} = tower.inputReceipt();
        if (uploads !== descriptorUploads || library !== descriptorLibrary) {
          descriptorImports.clear();
          descriptorUploads = uploads; descriptorLibrary = library;
        }
        for (const path of descriptors) {
          if (ordinary.has(path)) continue;
          marked.add(path);
          const file = files.find(file => file.path === path);
          if (!file) continue;
          if (!descriptorImports.has(path)) {
            tower.configureModules({entry:path});
            const imported = path === activePath && source === file.text ? activeDependencies : tower.readScriptDependencies(file.text);
            descriptorImports.set(path, imported);
          }
          for (const child of descriptorImports.get(path)) marked.add(child);
        }
      }
    } finally { if (projectEntry?.path !== activePath || dependencies.includes(descriptorModule)) tower.configureModules({entry:activePath}); }
    let script;
    if (descriptors.size) {
      scriptService ??= await openScriptService();
      script = await scriptService.update(descriptors, files, builtins, library, scriptCommand, traceScript ? id : 0);
    } else {
      scriptService?.close(); scriptService = undefined;
    }
    const scriptPaths = marked.size ? files.filter(file => marked.has(file.path)).map(file => file.path) : [];
    self.postMessage({ id, result: { events, end, snapshot, dependencies, scriptRoots:[...new Set([...ordinary,...descriptors])], scriptFiles:scriptPaths,
      ordinaryScriptRoots:entryParse?.end.status === 'done' ? [...ordinary] : undefined, descriptors:[...descriptors],
      script, ms: performance.now() - start } });
  } catch (error) { self.postMessage({ id, error: error.message || String(error) }); }
};
