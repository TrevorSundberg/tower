import {test, expect} from './failure-diagnostics.mjs';
import {outputText} from './output-text.mjs';

async function openProject(page, id) {
  const selection = await page.addInitScript(id => localStorage.setItem('tower-project-selected-v1', 'example:' + id), id);
  try { await page.goto('/playground/'); } finally { await selection.dispose(); }
}

async function checkProgram(page, id, title, file, expected, entry) {
  await expect(page.locator('#filename')).toHaveText('examples/' + id + '.tower');
  await expect(page.locator('#project-kind option:checked')).toHaveText(title);
  await expect(page.locator(`#file-tree button[data-path="${file}"]`)).toBeVisible();
  // A cold project parses the editable checker and then runs all three
  // backends. Allow the same cold execution window as the LLVM tests.
  const execution = page.locator('#execution-status');
  await expect(execution).toHaveText('Finished · backends match', {timeout:45000});
  await expect(page.locator('#status')).toContainText('Complete');
  for (const pane of ['execution-output','fast-output','llvm-output'])
    await expect(page.locator('#' + pane)).toHaveJSProperty('textContent', expected);
  // Inspect the user function and calls, excluding the imported checker.
  const foundation = await outputText(page, 'core-instructions');
  const start = foundation.indexOf('fn ' + entry + '(');
  expect(start).toBeGreaterThanOrEqual(0);
  const program = foundation.slice(start);
  expect(program).not.toMatch(/\b(ensures|keeps|prove|recorded_sum|pass_induction)\b/);
  return program;
}

test('Sum contract and Scoped row access run on three backends with editable proof inputs', {tag:'@desktop-only'}, async ({page}) => {
  test.setTimeout(90000);
  await openProject(page, 'sum_contract');
  const sum = await checkProgram(page, 'sum_contract', 'Sum contract', 'stronghold/witness.tower', '0\n1\n55\n', 'sum_to');
  expect(sum).toContain('sum_to(10)');

  // Use the actual picker for the second project and reuse the workers.
  await page.locator('#project-kind').selectOption('example:row_access');
  const rows = await checkProgram(page, 'row_access', 'Scoped row access', 'examples/row_operations.tower',
    '12\n24\n36\n3\n4\n1\n2\n', 'integrate');
  expect(rows).toContain('step_position(');
  expect(rows).not.toMatch(/\b(infer_row|row_successor|check_batch)\b/);
});

test('Sort contract runs on three backends with editable proof inputs', {tag:'@mobile-only'}, async ({page}) => {
  test.setTimeout(60000);
  await openProject(page, 'sort_contract');
  const sort = await checkProgram(page, 'sort_contract', 'Sort contract', 'stronghold/order.tower',
    '-5\n-1\n1\n1\n4\n', 'sort');
  expect(sort).toMatch(/\{\s*var (\w+): `list\(i32\)`\* = a;\s*sort\(\1\);\s*\}/);
});
