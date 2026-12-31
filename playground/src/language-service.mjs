// One active request and the latest pending request per consumer. Cancellation
// rejects stale replies without repeatedly discarding a warm Wasm compiler.
import {compilerSelection, onCompilerSelection} from './compiler-selection.mjs';
import {patience} from './patience.mjs';
export class LanguageService {
  constructor() {
    this.id = 0; this.worker = null; this.active = null; this.queued = new Map();
    onCompilerSelection(() => this.stop('Compiler changed'));
  }
  request(key, payload) {
    this.queued.get(key)?.resolve(null);
    let task;
    const promise = new Promise((resolve, reject) => { task = {id:++this.id, key, payload, resolve, reject}; });
    this.queued.set(key, task);
    const active = this.active;
    if (key === 'complete' && active && (active.key === 'document' || active.canceled) && !active.preemption) {
      // Wasm calls are synchronous. Keep the warm worker for quick replies,
      // but a canceled prefix must not monopolize it until the query timeout.
      active.preemption = setTimeout(() => {
        active.preemption = null;
        if (this.active !== active || !this.queued.has('complete')) return;
        clearTimeout(active.timer); this.worker.terminate(); this.worker = null;
        this.active = null; active.resolve(null); this.pump();
      }, active.key === 'document' ? 16 : 150);
    }
    this.pump();
    return {promise, cancel: () => {
      task.resolve(null); task.canceled = true;
      if (this.queued.get(key) === task) this.queued.delete(key);
      if (key === 'document' && this.active === task) {
        clearTimeout(task.timer); clearTimeout(task.preemption);
        this.worker.terminate(); this.worker = null; this.active = null; this.pump();
      }
    }};
  }
  pump() {
    if (this.active || !this.queued.size) return;
    if (!this.worker) {
      const worker = this.worker = createCompilerWorker(new URL('./language-worker.js', import.meta.url), {type:'module'});
      worker.onerror = event => {
        event.preventDefault();
        if (this.worker === worker) this.stop(event.message || 'Language worker stopped');
      };
      worker.onmessage = ({data}) => {
        const task = this.active;
        if (this.worker !== worker || !task || task.id !== data.id) return;
        clearTimeout(task.timer); clearTimeout(task.preemption); this.active = null;
        if (data.error) { this.worker.terminate(); this.worker = null; }
        if (!task.canceled) {
          if (data.error) task.reject(new Error(data.error)); else task.resolve(data.result);
        }
        this.pump();
      };
    }
    // A keystroke takes precedence over queued background document inspection.
    // Long document calls yield by worker replacement when a keystroke arrives.
    const task = this.queued.get('complete') ?? this.queued.values().next().value;
    this.queued.delete(task.key); this.active = task;
    task.timer = setTimeout(() => this.stop('Language query exceeded 10 seconds'), patience(10000));
    this.worker.postMessage({id:task.id, ...task.payload, compiler:compilerSelection()});
  }
  releaseDocument() {
    // The next query replaces all module inputs. Only an idle worker can move to the next file.
    if (this.active || this.queued.size) this.stop();
  }
  stop(message = 'Language query canceled') {
    this.worker?.terminate(); this.worker = null;
    if (this.active) { clearTimeout(this.active.timer); clearTimeout(this.active.preemption); this.active.reject(new Error(message)); this.active = null; }
    for (const task of this.queued.values()) task.reject(new Error(message));
    this.queued.clear();
  }
}

let highlighting;
const cache = new Map();
onCompilerSelection(() => cache.clear());
export function highlightFoundation(source, consumer) {
  if (cache.has(source)) return cache.get(source);
  highlighting ??= new LanguageService();
  const result = highlighting.request(consumer, {method:'highlight', source}).promise;
  cache.set(source, result);
  if (cache.size > 4) cache.delete(cache.keys().next().value);
  result.catch(() => cache.delete(source));
  result.then(value => { if (!value && cache.get(source) === result) cache.delete(source); }, () => {});
  return result;
}
import {createCompilerWorker} from './compiler-worker-group.mjs';
