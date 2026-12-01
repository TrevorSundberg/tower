import {scriptFiles} from './script-files.mjs';
import {openScriptService} from './script-service.mjs';
import { runToEnd } from './tower-host.mjs';
import {getCanonicalSources, getCanonicalTower, useCompiler} from './compiler-runtime.mjs';
let tower, handle = 0, moduleHandle = 0, bedrockHandle = 0, installed, installedBedrock;
let scriptService, watchProject;
self.onmessage = async ({ data: { id, source, foundation, bedrock, editingModule, files=[], builtins={}, activePath='input.tower', entry, compiler, library='.tower', projectId, scriptCommand } }) => {
  try {
    const switched = useCompiler(compiler);
    if (switched) tower = undefined;
    if (switched || watchProject !== projectId) {
      scriptService?.close(); scriptService = undefined; watchProject = projectId;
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
    let dependencies = tower.dependencies();
    const projectEntry = files.find(file => file.path === entry) ?? files.find(file => file.path.endsWith('.tower'));
    const marked = new Set();
    const descriptorModule = (library === '.' ? '' : library + '/') + 'library/script_import.tower';
    let entryParse = {events, end};
    function parseFile(file) {
      tower.configureModules({entry:file.path});
      const graph = tower.create(file.text);
      try { return runToEnd(tower, graph); }
      finally { tower.destroy(graph); }
    }
    try {
      if (projectEntry && projectEntry.path !== activePath) {
        try { entryParse = parseFile(projectEntry); }
        catch { entryParse = undefined; }
        dependencies = tower.dependencies();
      }
      if (entryParse?.end.status === 'done') {
        for (const path of tower.scriptRoots()) marked.add(path);
      }
      if (entryParse?.end.status === 'done' && dependencies.includes(descriptorModule)) {
        for (const file of files) {
          if (file.path === descriptorModule || (file !== projectEntry && !dependencies.includes(file.path))) continue;
          tower.configureModules({entry:file.path});
          const parsed = file === projectEntry ? entryParse : file.path === activePath ? {events,end} : parseFile(file);
          for (const path of scriptFiles(tower, file, parsed, descriptorModule)) marked.add(path);
        }
      }
    } finally { if (projectEntry?.path !== activePath || dependencies.includes(descriptorModule)) tower.configureModules({entry:activePath}); }
    let script;
    if (marked.size) {
      scriptService ??= await openScriptService();
      script = await scriptService.update(marked, files, builtins, library, scriptCommand);
    } else {
      scriptService?.close(); scriptService = undefined;
    }
    self.postMessage({ id, result: { events, end, snapshot, dependencies, scriptFiles:[...marked], script, ms: performance.now() - start } });
  } catch (error) { self.postMessage({ id, error: error.message || String(error) }); }
};
