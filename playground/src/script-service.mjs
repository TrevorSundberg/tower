import {loadTower} from './tower-host.mjs';
import {openScriptWatch} from './script-files.mjs';

// The analysis worker holds one explicitly opened script. Each admitted VFS
// batch owns counted snapshots. A rejected candidate leaves the previous
// checked root, guest memory and input live in the separate script reactor.
export async function openScriptService() {
  const watch = await openScriptWatch();
  let runtime, owner, selected, attempted, receipt, installed, namespace = 0n;
  let seed = '';
  let dependencies = new Set(), paths = new Set(), rejected = false;
  function retire() {
    owner?.close(); runtime?.close();
    runtime = owner = selected = attempted = receipt = installed = undefined;
    dependencies = new Set(); paths = new Set(); rejected = false;
  }
  function report(action, result) {
    receipt = {...result, path:selected, action:result.error ? 'Refused' : action};
    return receipt;
  }
  return {
    close() { retire(); watch.close(); },
    async update(marked, files, builtins, library, command) {
      if (selected && !marked.has(selected)) retire();
      if (command && !marked.has(command.path)) throw new Error('The script descriptor is no longer active');
      if (command?.action === 'load' && selected !== command.path) { retire(); selected = command.path; }
      if (command?.action === 'load') seed = command.input;
      const all = selected ? [...files, ...Object.entries(builtins).map(([key,text])=>({path:'.tower/'+key+'.tower',text}))] : files;
      const next = new Set(all.map(file=>file.path));
      const keys = selected ? new Set([...marked,...next,...dependencies]) : marked;
      let batch;
      try { batch = watch.submit(keys, all); }
      catch (error) {
        return {edit:{error:error.message}, receipt, dependencies:[...dependencies]};
      }
      const edit = {files:batch.files, ranges:batch.ranges};
      if (!selected) return {edit, dependencies:[]};
      const topology = next.size !== paths.size || [...next].some(path => !paths.has(path));
      paths = next;
      const relevant = topology || [...batch.changed].some(path => path === selected || dependencies.has(path) || rejected);
      const needsPublish = !attempted || relevant || (command?.action === 'load' && rejected);
      try {
        if (needsPublish) {
          const sources = batch.sources;
          const source = sources.get(selected);
          if (source === undefined) throw new Error('Missing script source: ' + selected);
          const inputs = files.map(({path}) => ({path,text:sources.get(path)}));
          const grammar = Object.fromEntries(Object.keys(builtins).map(key=>[key,sources.get('.tower/'+key+'.tower')]));
          const project = {entry:selected,files:inputs,library,builtins:grammar,replaceBuiltins:true};
          if (!runtime) {
            const response = await fetch('./script_runtime.wasm');
            if (!response.ok) throw new Error('Cannot load script runtime (HTTP ' + response.status + ')');
            runtime = await loadTower(await response.arrayBuffer(), undefined, grammar.foundation, undefined, grammar.bedrock,
              {tower:grammar.tower, builtins:grammar, project});
            installed = {foundation:grammar.foundation,bedrock:grammar.bedrock};
          } else {
            runtime.configureModules(project);
            if (installed.bedrock !== grammar.bedrock) {
              runtime.configureBedrock(grammar.bedrock); installed.bedrock = grammar.bedrock; installed.foundation = undefined;
            }
            if (installed.foundation !== grammar.foundation) {
              runtime.configure(grammar.foundation); installed.foundation = grammar.foundation;
            }
          }
          owner ??= runtime.openScript(++namespace);
          attempted = true;
          const result = owner.publish(selected, source, seed);
          const found = runtime.dependencies();
          // Keep the accepted generation's paths across a refused replacement.
          dependencies = new Set(result.error ? [...dependencies,...found] : found);
          rejected = !!result.error;
          report(receipt && receipt.generation === result.generation ? 'Reused' : 'Recorded',result);
        } else if (command?.action === 'load') {
          report('Reused',owner.reuse());
        }
        if (command && command.action !== 'load' && owner && !(needsPublish && rejected)) {
          const fresh = command.action === 'fresh';
          const applied = owner.input(command.input,fresh);
          if (!applied.error) seed = command.input;
          report(fresh ? 'Fresh' : 'Input repair',applied);
        }
      } catch (error) {
        rejected = true; attempted = true;
        report('Refused',{...owner?.published(),error:error.message});
      }
      return {edit, receipt, dependencies:[...dependencies]};
    },
  };
}
