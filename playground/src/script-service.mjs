import {loadTower} from './tower-host.mjs';
import {openScriptWatch} from './script-files.mjs';

// The analysis worker holds one explicitly opened script. Each admitted VFS
// batch owns counted snapshots. A rejected candidate leaves the previous
// checked root, guest memory and input live in the separate script reactor.
export async function openScriptService() {
  const watch = await openScriptWatch();
  let runtime, owner, selected, attempted, receipt, installed, namespace = 0n;
  let seed = '', tracing = false;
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
    async update(roots, files, builtins, library, command, traceRevision = 0) {
      if (selected && !roots.has(selected)) retire();
      if (command && !roots.has(command.path)) throw new Error('The script descriptor is no longer active');
      // The worker can have committed a load whose reply the page never displayed.
      const load = command?.action === 'load' || (command?.action === 'input' &&
        (selected !== command.path || !receipt?.generation || receipt.generation === '0'));
      if (load && selected !== command.path) { retire(); selected = command.path; }
      if (load) seed = command.input;
      const all = selected ? [...files, ...Object.entries(builtins).map(([key,text])=>({path:'.tower/'+key+'.tower',text}))] : files;
      const next = new Set(all.map(file=>file.path));
      const keys = selected ? new Set([...roots,...next,...dependencies]) : roots;
      let batch;
      try { batch = watch.submit(keys, all); }
      catch (error) {
        return {edit:{error:error.message}, receipt:receipt && {...receipt,trace:undefined}};
      }
      const edit = {files:batch.files, ranges:batch.ranges};
      if (!selected) return {edit};
      const topology = next.size !== paths.size || [...next].some(path => !paths.has(path));
      paths = next;
      const relevant = topology || [...batch.changed].some(path => path === selected || dependencies.has(path) || rejected);
      const profileChanged = tracing !== !!traceRevision;
      const needsPublish = profileChanged || !attempted || relevant || (load && rejected);
      let publication;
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
          owner.beginTrace(traceRevision);
          tracing = !!traceRevision;
          attempted = true;
          const result = owner.publish(selected, source, seed, tracing);
          const found = runtime.dependencies();
          // Keep the accepted generation's paths across a refused replacement.
          dependencies = new Set(result.error ? [...dependencies,...found] : found);
          rejected = !!result.error;
          publication = report(receipt && receipt.generation === result.generation ? 'Reused' : 'Recorded',result);
        } else if (command) {
          owner.beginTrace(traceRevision);
          if (load) report('Reused',owner.reuse());
        }
      } catch (error) {
        rejected = true; attempted = true;
        publication = report('Refused',{...owner?.published(),error:error.message});
      }
      // Publication selects the image. Even a refused candidate can leave an
      // admitted image that must consume this request's input exactly once.
      if (command && !load && receipt?.generation && receipt.generation !== '0') {
        const fresh = command.action === 'fresh';
        const applied = owner.input(command.input,fresh);
        if (!applied.error) seed = command.input;
        const action = fresh ? 'Fresh' : 'Input repair';
        if (publication) {
          if (publication.entries === undefined || applied.entries === undefined) delete applied.entries;
          else applied.entries += publication.entries;
          if (publication.error) applied.error = [publication.error, applied.error].filter(Boolean).join('\n');
        }
        report(publication ? publication.action + ' · ' + action : action,applied);
      }
      if (traceRevision && (needsPublish || command) && !rejected && !receipt.error) {
        receipt.trace = owner.trace();
      }
      return {edit, receipt};
    },
  };
}
