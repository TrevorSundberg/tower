import assert from 'node:assert/strict';
import {appendFileSync} from 'node:fs';
import {dirname, relative} from 'node:path';
import {fileURLToPath} from 'node:url';

export function requireStatus(result, status) {
  assert.equal(result.status, status, result.error && `${result.errorFile ?? 'input'} at byte ${result.errorOffset}: ${result.error}`);
  assert.ok(!result.outputTruncated, 'Truncated guest output');
}

// The complete check looks for test files that nobody runs. For that, each Node test leaves a list
// with a line "FILE: test passed", as seen from the list. scaffolding/check/tested.tower reads it.
const list = process.env.TOWER_TESTED;
if (list) appendFileSync(list, '');
export function listTest(name) {
  if (!list || !name.startsWith('.tower/')) return;
  const file = fileURLToPath(new URL('../../scaffolding/' + name.slice('.tower/'.length), import.meta.url));
  appendFileSync(list, relative(dirname(list), file) + ': test passed\n');
}

export function* selectedTestSteps(tower, entry, chunks = 10, {files, ...testOptions} = {}, budget = 100_000) {
  tower.configureModules(files ? {entry, files} : {entry});
  const handle = tower.compileTests(testOptions);
  try {
    const checked = tower.execute(handle, 0);
    if (checked.status === 'error') requireStatus(checked, 'done');
    assert.equal(tower.testCount(handle), 1, entry);
    tower.useFast(handle);
    for (let i = 0; i < chunks; i++) {
      const result = tower.execute(handle, budget);
      if (result.status !== 'executing') {
        requireStatus(result, 'done');
        const own = [entry, entry.replace(/\.tower$/, testOptions.suffix ?? '_test.tower')];
        if (list) own.filter(name => tower.dependencies().includes(name)).forEach(listTest);
        return;
      }
      yield;
    }
    assert.fail(entry + ' exceeded its execution budget');
  } finally { tower.destroyExecution(handle); }
}

export function runSelectedTest(...args) {
  for (const _ of selectedTestSteps(...args)) { /* Run synchronously to completion. */ }
}
