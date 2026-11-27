import {registerBrowserCases} from './module_case_host.mjs';
import {readFile} from 'node:fs/promises';
import {TowerWASI} from '../src/wasi-host.mjs';
import {configureBedrock, configureTower} from '../src/bootstrap.mjs';
import {moduleInputs} from '../src/module-inputs.mjs';
import {builtins, files} from './compiler-fixtures.mjs';

// Byte transport only; ownership, reconstruction and cleanup assertions are Tower.
await registerBrowserCases('../../scaffolding/tests/backend_world_browser_cases.tower', async (entry, chunks, suffix, context) => {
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
      if (!pointer) throw new Error('Unable to allocate backend fixture source');
      pointers.push(pointer);
      new Uint8Array(e.memory.buffer).set(input, pointer);
    }
    const {openObservations} = await import('./browser_observations.mjs');
    const check = await openObservations();
    check(entry, [{source:e.backend_source_tests(modules.environment),
      worlds:e.backend_source_world_tests(...pointers)}], chunks, suffix);
  } finally { for (const pointer of pointers) e.free(pointer); }
});
