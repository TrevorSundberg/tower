// A worker whose clock can fail. Tower asks for the time only when it has to wait, and a lane of
// scaffolding/tests/work_heap.tower asks for the size of a pool when it comes to the lock of the heap.
import '../src/compiler-thread-worker.mjs';
const instantiate = WebAssembly.instantiate;
let waitsForHeap = false;
WebAssembly.instantiate = (module, imports) => {
  const time = imports.env.work_host_time;
  return instantiate(module, {...imports, env:{...imports.env,
    work_host_pool_capacity() { waitsForHeap = true; return 1; },
    work_host_time() {
      if (waitsForHeap) throw new Error('The clock of this worker fails');
      return time();
    }}});
};
