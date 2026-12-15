import {test, expect} from './failure-diagnostics.mjs';
import {outputText} from './output-text.mjs';

for (const [id, title, expected, file, platform] of [
  ['sum_contract', 'Sum contract', '0\n1\n55\n', 'stronghold/witness.tower', '@desktop-only'],
  ['sort_contract', 'Sort contract', '-5\n-1\n1\n1\n4\n', 'stronghold/order.tower', '@mobile-only'],
]) {
  test(`${title} runs on three backends with editable proof inputs`, {tag:platform}, async ({page}) => {
    await page.addInitScript(id => localStorage.setItem('tower-project-selected-v1', 'example:' + id), id);
    await page.goto('/');
    await expect(page.locator('#filename')).toHaveText('examples/' + id + '.tower');
    await expect(page.locator('#project-kind option:checked')).toHaveText(title);
    await expect(page.locator(`#file-tree button[data-path="${file}"]`)).toBeVisible();
    await expect(page.locator('#status')).toContainText('Complete');
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', {timeout:25000});
    for (const pane of ['execution-output','fast-output','llvm-output'])
      await expect(page.locator('#' + pane)).toHaveJSProperty('textContent', expected);
    // The listing also includes the imported checking library. Examine
    // the user's declaration and its call sites, excluding that library.
    const foundation = await outputText(page, 'core-instructions');
    const start = foundation.indexOf(id === 'sum_contract' ? 'fn sum_to(' : 'fn sort(');
    expect(start).toBeGreaterThanOrEqual(0);
    const program = foundation.slice(start);
    expect(program).not.toMatch(/\b(ensures|keeps|prove|recorded_sum|pass_induction)\b/);
    if (id === 'sort_contract')
      expect(program).toMatch(/\{\s*var (\w+): `list\(i32\)`\* = a;\s*sort\(\1\);\s*\}/);
    else expect(program).toContain('sum_to(10)');
  });
}
