import {compilerSelection} from './compiler-selection.mjs';

const workerURL = new URL(import.meta.url.endsWith('.mjs')
  ? './temporal-project-worker.mjs' : './temporal-project-worker.js', import.meta.url);

function sameSources(snapshot, files, builtins, library, revision) {
  return snapshot && snapshot.library === library && snapshot.revision === revision
    && snapshot.files.length === files.length
    && files.every(({path, text}, i) => path === snapshot.files[i].path && text === snapshot.files[i].text)
    && Object.keys(builtins).length === Object.keys(snapshot.builtins).length
    && Object.entries(builtins).every(([name, text]) => text === snapshot.builtins[name]);
}

const aborted = () => new DOMException('Temporal project run cancelled', 'AbortError');

// A worker owns a single source snapshot and its Wasm heap. Keep the accepted
// owner live until an edited program compiles and accepts its first input.
export function createTemporalProjectHost({createWorker = url => new Worker(url, {type:'module'})} = {}) {
  let active, candidate, pending, disposed = false, nextId = 0;
  function retire(owner) {
    if (!owner) return;
    owner.worker.terminate();
    if (active === owner) active = undefined;
    if (candidate === owner) candidate = undefined;
  }
  function cancel() {
    if (!pending) return;
    const {owner, reject} = pending;
    pending = undefined;
    // An interrupted guest could already have mutated its private heap.
    retire(owner);
    reject(aborted());
  }
  function fail(owner, error, fatal) {
    if (fatal) retire(owner);
    if (pending?.owner !== owner) return;
    const {reject} = pending;
    pending = undefined;
    reject(error);
  }
  function latestInput() {
    const input = typeof pending.stdin === 'function' ? pending.stdin() : pending.stdin;
    if (typeof input !== 'string') throw new TypeError('Temporal project stdin must be a string');
    return input;
  }
  function apply(owner, stdin = latestInput()) {
    owner.phase = 'applying';
    owner.flight = {id:++nextId, stdin};
    owner.worker.postMessage({action:'apply', ...owner.flight});
  }
  function receive(owner, data) {
    if (pending?.owner !== owner) return;
    if (data.action === 'ready' && owner.phase === 'compiling') {
      apply(owner);
      return;
    }
    if (data.id !== undefined && owner.flight?.id !== data.id) return;
    if (data.fatal) {
      fail(owner, Object.assign(new Error(data.error), data.diagnostic), true);
      return;
    }
    if (owner.phase !== 'applying') return;
    const submitted = owner.flight.stdin;
    owner.flight = undefined;
    owner.phase = 'idle';
    const latest = latestInput();
    if (submitted !== latest) {
      // Finish the admitted edit, then let the same live history repair the
      // most recent input. Stale output and stale input rejections stay local.
      apply(owner, latest);
      return;
    }
    if (data.error) {
      fail(owner, Object.assign(new Error(data.error), data.diagnostic), false);
      return;
    }
    if (data.action !== 'result') throw new Error('Missing temporal project result');
    const {onOutput, resolve, reject} = pending;
    pending = undefined;
    if (owner === candidate) {
      retire(active);
      active = owner;
      candidate = undefined;
    }
    try {
      if (data.result.output) onOutput?.(data.result.output);
      resolve(data.result);
    } catch (error) { reject(error); }
  }

  return {
    async run({files, builtins, library = '.tower', stdin = '', onOutput}) {
      if (disposed) throw aborted();
      const compiler = compilerSelection();
      const matches = owner => sameSources(owner?.snapshot, files, builtins, library, compiler.revision);
      let owner;
      if (pending && matches(pending.owner)) {
        // A newer input can share compilation or queue behind an admitted edit.
        owner = pending.owner;
        pending.reject(aborted());
        pending = undefined;
      } else {
        cancel();
        if (matches(candidate)) owner = candidate;
        else {
          retire(candidate);
          if (matches(active)) owner = active;
        }
      }
      if (!owner) {
        const snapshot = {files:files.map(({path, text}) => ({path, text})), builtins:{...builtins},
          library, revision:compiler.revision};
        owner = {worker:createWorker(workerURL), snapshot, phase:'new'};
        candidate = owner;
        owner.worker.onmessage = ({data}) => {
          try { receive(owner, data); } catch (error) { fail(owner, error, true); }
        };
        owner.worker.onerror = event => fail(owner, new Error(event.message || 'Temporal project worker failed'), true);
        owner.worker.onmessageerror = () => fail(owner, new Error('Unreadable temporal project response'), true);
      }
      return new Promise((resolve, reject) => {
        pending = {owner, stdin, onOutput, resolve, reject};
        try {
          if (owner.phase === 'new') {
            owner.phase = 'compiling';
            owner.worker.postMessage({action:'compile', project:owner.snapshot, llvm:compiler.llvm});
          } else if (owner.phase === 'idle') {
            apply(owner);
          }
        } catch (error) { fail(owner, error, true); }
      });
    },
    cancel,
    dispose() { disposed = true; cancel(); retire(active); retire(candidate); },
  };
}
