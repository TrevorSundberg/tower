import {test} from 'node:test';
import {observationSuite} from './node_observations.mjs';
import {readFile} from 'node:fs/promises';
import {TowerWASI} from '../src/wasi-host.mjs';
import {configureBedrock, configureTower} from '../src/bootstrap.mjs';
import {moduleInputs} from '../src/module-inputs.mjs';
import {builtins, files} from './compiler-fixtures.mjs';

let runSources, runWorld;
const check = observationSuite(() => ({
  run_backend_sources:() => runSources(),
  run_backend_world:() => runWorld(),
}));
test('backend source requests retain their explicit ECS world', async context => {
  const bytes = await readFile(process.env.TOWER_TEST_LLVM_WASM || 'build/browser-wasi-llvm/tower-llvm.wasm');
  const bedrock = await readFile('scaffolding/bedrock.tower', 'utf8');
  const foundation = await readFile('scaffolding/foundation.tower', 'utf8');
  const wasi = new TowerWASI();
  const {instance} = await WebAssembly.instantiate(bytes, {wasi_snapshot_preview1:wasi.wasiImport});
  wasi.initialize(instance);
  wasi.mountFiles(files);
  const e = instance.exports;
  if (!e.backend_source_world_tests && process.env.TOWER_REQUIRE_BACKEND_TESTS !== '1') {
    context.skip('Build with TOWER_BACKEND_TESTS=ON to run Tower backend fixtures');
    return;
  }
  const modules = moduleInputs(e, builtins);
  configureBedrock(e, bedrock);
  configureTower(e, foundation, modules.environment);
  const pointers = [];
  try {
    for (const source of [bedrock, foundation]) {
      const input = new TextEncoder().encode(source + '\0');
      const pointer = e.malloc(input.length);
      if (!pointer) throw new Error('Cannot allocate backend grammar input');
      pointers.push(pointer);
      new Uint8Array(e.memory.buffer).set(input, pointer);
    }
    runSources = () => e.backend_source_tests(modules.environment);
    runWorld = () => e.backend_source_world_tests(...pointers);
    await check('backend_source');
  } finally {
    runSources = runWorld = undefined;
    for (const pointer of pointers) e.free(pointer);
  }
});
