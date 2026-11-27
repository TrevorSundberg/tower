import {test} from 'node:test';
import {readFileSync} from 'node:fs';
import {files} from './compiler-fixtures.mjs';
import {openTower} from './compiler_test_host.mjs';
import {engineSuite} from './engine_case_host.mjs';
import {requireCount, requireStatus} from './selected_test.mjs';

function countedCases(directory, imports, settle, support) {
  const probe = openTower({threads:{capacity:1}, imports});
  const inputs = [...files, ...support.map(name => ({
    path:'.tower/' + directory + '/' + name,
    text:readFileSync(new URL('./' + directory + '/' + name, import.meta.url), 'utf8'),
  }))];
  return async name => {
    const tower = await probe;
    const entry = '.tower/compiler/semantic_control_cases/' + name + '_test.tower';
    tower.configureModules({entry, files:inputs});
    const handle = tower.compileTests({suffix:'_browser_test.tower'});
    try {
      const ready = tower.execute(handle, 0);
      if (ready.status === 'error') requireStatus(ready, 'done');
      requireCount(tower.testCount(handle), name === 'interpreters' ? 4 : 1, entry);
      tower.useFast(handle);
      for (let chunk = 0; chunk < 25000; chunk++) {
        const result = tower.execute(handle, 8192);
        if (result.status !== 'executing') return requireStatus(result, 'done');
        await settle();
      }
      throw new Error(entry + ' exceeded its execution budget');
    } finally { tower.destroyExecution(handle); }
  };
}

const check = await engineSuite(countedCases);
test('counted-loop interpreter, diagnostic, grammar and format cases', () => check('interpreters'));
test('counted-loop LLVM/Wasm cases', {skip: !!process.env.TOWER_INTERPRETER_ONLY}, () => check('llvm'));
