import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {test} from 'node:test';
import {guestString} from './guest_text.mjs';

// Copy the roster while its guest strings are live. Node selects each title
// independently after the complete roster has executed.
export function caseRoster() {
  const cases = [];
  return {
    imports: {
      register_node_case(context, entry, title, chunks, suffix) {
        cases.push({entry:guestString(context, entry), title:guestString(context, title), chunks,
          suffix:suffix ? guestString(context, suffix) : undefined});
      },
    },
    register(tower, suite, run) {
      const source = readFileSync(new URL('parser_case_roster.tower', import.meta.url), 'utf8');
      const handle = tower.compile(source + `\nregister_${suite}();`);
      try { requireStatus(tower.execute(handle), 'done'); }
      finally { tower.destroyExecution(handle); }
      assert.ok(cases.length, `Empty ${suite} roster`);
      for (const {entry, title, chunks, suffix} of cases) test(title, () => run(entry, chunks, suffix));
    },
  };
}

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
