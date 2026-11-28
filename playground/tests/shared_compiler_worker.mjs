// Browser transport for existing Tower assertions; no compiler policy lives here.
import {compilerThreads} from '../src/compiler-threads.mjs';
import {TowerWASI} from '../src/wasi-host.mjs';
import {loadTower} from '../src/tower-host.mjs';
import {compilerWorkerFactory} from '../src/compiler-worker-group.mjs';

self.onmessage = async ({data}) => {
  if (data.probe) { self.postMessage({probe:data.probe}); return; }
  const {capacity, mode, files, builtins, fixtures} = data;
  const children = new Set(), phases = [], logs = [];
  let opened = 0, closed = 0, spawns = 0, owner, reply;
  const createThread = await compilerWorkerFactory(capacity);
  const workerFactory = url => {
    const worker = createThread(url);
    children.add(worker); opened++;
    const terminate = worker.terminate.bind(worker), post = worker.postMessage.bind(worker);
    worker.terminate = () => {
      if (children.delete(worker)) closed++;
      terminate();
    };
    worker.postMessage = message => { if (message.id !== undefined) spawns++; post(message); };
    return worker;
  };
  const id = crypto.randomUUID();
  const advance = async message => {
    const response = await fetch('/worker-phase', {method:'POST', headers:{'Content-Type':'application/json'},
      body:JSON.stringify({id, ...message})});
    if (!response.ok) throw new Error(await response.text());
    return response.json();
  };
  try {
    if (!crossOriginIsolated) throw new Error('Shared compiler checks require cross-origin isolation');
    const module = await WebAssembly.compile(await (await fetch(mode === 'pool' ? '/work.wasm' : '/compiler.wasm')).arrayBuffer());
    if (!WebAssembly.Module.imports(module).some(item => item.kind === 'memory')) throw new Error('Expected shared-memory compiler profile');
    const results = [];
    let exports, memory;
    if (mode === 'pool') {
      owner = await compilerThreads(module, {capacity, workerFactory});
      const wasi = new TowerWASI({log:text => logs.push(text)});
      const instance = await WebAssembly.instantiate(module, {env:owner.env, wasi:owner.wasi, wasi_snapshot_preview1:wasi.wasiImport});
      owner.attach(instance); wasi.initialize(instance);
      exports = instance.exports;
      memory = owner.memory;
    } else {
      owner = await loadTower(module, text => logs.push(text), builtins.foundation, undefined, builtins.bedrock,
        {tower:builtins.tower, builtins, threads:{capacity, workerFactory}});
      owner.configureModules({files});
      exports = owner.exports;
      memory = exports.memory;
    }

    let command = await advance({start:{mode, capacity, fixtureCount:fixtures?.length}});
    while (command) {
      const {label, index, fast} = command;
      const fixture = fixtures?.[index];
      const name = label ?? fixture.name+(fast ? ':fast' : ':graph');
      self.postMessage({progress:name});
      const memoryBefore = memory.buffer.byteLength, start = performance.now();
      if (command.name !== undefined) {
        const code = exports[command.name](...command.args);
        phases.push({name, milliseconds:performance.now()-start, memoryBefore, memoryAfter:memory.buffer.byteLength});
        command = await advance({result:{code}});
      } else {
        const handle = owner.compile(fixture.source, {pointerBytes:4});
        let checkMilliseconds, result;
        try {
          if (fast) owner.useFast(handle);
          let step, output = '';
          do { step = owner.execute(handle, 100000); output += step.output; }
          while (step.status === 'executing');
          // Keep the checker round trip outside the reported Wasm phase time.
          const checkStart = performance.now();
          command = await advance({result:{status:step.status, outputTruncated:Boolean(step.outputTruncated), error:step.error || ''}});
          checkMilliseconds = performance.now()-checkStart;
          result = {name:fixture.name, fast, output, canonical:owner.foundation(handle).source};
        } finally { owner.destroyExecution(handle); }
        phases.push({name, milliseconds:performance.now()-start-checkMilliseconds, memoryBefore, memoryAfter:memory.buffer.byteLength});
        results.push(result);
      }
    }
    owner.close();
    reply = {result:{mode, capacity, isolated:crossOriginIsolated, opened, closed, remainingChildren:children.size, spawns, phases, results, logs}};
  } catch (error) {
    reply = {error:error.stack || error.message, phases, logs};
  } finally {
    owner?.close();
    for (const worker of children) worker.terminate();
    // The page owns coordinator termination after observing nested shutdown.
    // Keep this event loop available for child retirement and the final probe.
  }
  self.postMessage(reply);
};
