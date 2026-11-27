import assert from 'node:assert/strict';

export function requireCount(actual, expected, description) {
  assert.equal(actual, expected, `${description}: expected ${expected}, received ${actual}`);
}

export function requireStatus(result, status) {
  assert.equal(result.status, status, result.error && `${result.errorFile ?? 'input'} at byte ${result.errorOffset}: ${result.error}`);
  assert.ok(!result.outputTruncated, 'Truncated guest output');
}

export function* selectedTestSteps(tower, entry, chunks = 10, {files, ...testOptions} = {}, budget = 100_000) {
  tower.configureModules(files ? {entry, files} : {entry});
  const handle = tower.compileTests(testOptions);
  try {
    const checked = tower.execute(handle, 0);
    if (checked.status === 'error') requireStatus(checked, 'done');
    requireCount(tower.testCount(handle), 1, entry + ' test count');
    tower.useFast(handle);
    for (let i = 0; i < chunks; i++) {
      const result = tower.execute(handle, budget);
      if (result.status !== 'executing') return requireStatus(result, 'done');
      yield;
    }
    assert.fail(entry + ' exceeded its execution budget');
  } finally { tower.destroyExecution(handle); }
}

export function runSelectedTest(...args) {
  for (const _ of selectedTestSteps(...args)) { /* Run synchronously to completion. */ }
}

// A standalone assertion file has no same-stem production owner. Use the
// browser test profile to execute its explicit test() with its real imports.
export function runStandaloneTest(tower, entry, chunks, options) {
  return runSelectedTest(tower, entry, chunks, {...options, suffix:'_browser_test.tower'});
}
