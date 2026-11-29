import {filePath} from './projects.mjs';

// Match the splice to its checked nominal type and canonical string value.
// A project path can contain a quoted apostrophe, but no backslash or controls.
export function scriptFiles(tower, module, parsed, descriptorModule) {
  if (parsed.end.status !== 'done') return [];
  const captures = [];
  for (const {nodes = []} of parsed.events) {
    for (const node of nodes) {
      if (node.production !== null || node.origin?.generated !== false) continue;
      let field, declaration;
      for (let ancestor = nodes[node.parent]; ancestor?.origin?.expansion === node.origin.expansion;
        ancestor = nodes[ancestor.parent]) {
        if (ancestor.label === 'TowerInitializerField') field = ancestor;
        if (ancestor.label === 'CoreDeclare') { declaration = ancestor; break; }
      }
      if (field && declaration && nodes.some(n => nodes[n.parent] === field && n.role === 'name' &&
        n.origin?.generated && n.label === 'path')) captures.push({node, declaration});
    }
  }
  if (!captures.length) return [];
  const {entries} = tower.inspectDocument(module.text);
  const result = [];
  for (const {node, declaration} of captures) {
    if (!entries.some(item => item.from === declaration.start && item.to === declaration.end &&
        item.kind === 'type' && item.syntax === 'CoreType' && item.type === 'ScriptModule' &&
        item.binding && item.declarationFile === descriptorModule)) continue;
    const literal = entries.find(item => item.from === node.start && item.to === node.end &&
      item.kind === 'foundation operation' && item.type === 'u8*' && item.signature.startsWith("'") && item.signature.endsWith("'"));
    if (literal) {
      const path = literal.signature.slice(1, -1).replaceAll("\\'", "'");
      try { result.push(filePath(path)); } catch { /* Outside the project's lexical path space. */ }
    }
  }
  return result;
}

// One owner in the worker's Wasm instance. Path IDs stay stable while a
// subscription survives. The Tower VFS copies bytes and publishes the batch.
export async function openScriptWatch() {
  const response = await fetch('./script_watch.wasm');
  if (!response.ok) throw new Error('Cannot load script watcher (HTTP ' + response.status + ')');
  const {instance} = await WebAssembly.instantiate(await response.arrayBuffer());
  const wasm = instance.exports, owner = wasm.ide_watch_open();
  if (!owner) throw new Error('Cannot open script watcher');
  let bindings = new Map(), epoch = 0n, revision = 0n, nextKey = 0n;
  const decoder = new TextDecoder('utf-8', {fatal:true, ignoreBOM:true});
  function upload(size, action) {
    const pointer = size ? wasm.ide_watch_buffer(size) : 0;
    if (size && !pointer) throw new Error('Cannot allocate script source upload');
    try { return action(pointer); } finally { if (pointer) wasm.ide_watch_free(pointer); }
  }
  return {
    close() { wasm.ide_watch_close(owner); },
    submit(paths, files) {
      const next = new Map([...paths].map(path => [path, bindings.get(path) ?? {key:++nextKey}]));
      if (!epoch || next.size !== bindings.size || [...next.keys()].some(path => !bindings.has(path))) {
        const keys = BigUint64Array.from([...next.values()], binding => binding.key);
        const ok = upload(keys.byteLength, pointer => {
          new BigUint64Array(wasm.memory.buffer, pointer, keys.length).set(keys);
          return wasm.ide_watch_keys(owner, epoch + 1n, pointer, keys.length);
        });
        if (!ok) throw new Error('Tower rejected the script subscription');
        epoch++; bindings = next;
      }
      const sources = new Map(files.map(file => [file.path, file.text]));
      revision++;
      const pending = [];
      const changed = new Set();
      for (const [path, binding] of bindings) {
        const source = sources.get(path);
        if (Object.hasOwn(binding, 'source') && binding.source === source) continue;
        // A failed batch may leave a pending Tower snapshot. Always resubmit
        // this path on retry, including when the editor reverted its bytes.
        delete binding.source;
        const bytes = new TextEncoder().encode(source ?? '');
        const ok = upload(bytes.length, pointer => {
          new Uint8Array(wasm.memory.buffer, pointer, bytes.length).set(bytes);
          return wasm.ide_watch_push(owner, epoch, binding.key, revision, source !== undefined, pointer, bytes.length);
        });
        if (!ok) throw new Error('Tower rejected the script snapshot for ' + path);
        pending.push([path, binding, source]);
      }
      if (!wasm.ide_watch_flush(owner, revision)) throw new Error('Tower could not publish the script edit batch');
      for (const [path, binding, source] of pending) {
        const image = wasm.ide_watch_image(owner, binding.key);
        const accepted = image ? decoder.decode(new Uint8Array(wasm.memory.buffer,
          wasm.ide_watch_image_data(image), wasm.ide_watch_image_size(image))) : undefined;
        if (binding.accepted !== accepted) changed.add(path);
        binding.accepted = accepted; binding.source = source;
      }
      return {files:wasm.ide_watch_files(owner), ranges:wasm.ide_watch_ranges(owner), changed,
        sources:new Map([...bindings].map(([path, binding]) => [path,binding.accepted]))};
    },
  };
}
