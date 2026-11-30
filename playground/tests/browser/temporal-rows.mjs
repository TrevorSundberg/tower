import {expect} from '@playwright/test';

export async function expectRows(page, mode, rows) {
  const output = page.locator('#project-output');
  const total = rows.reduce((sum, [, , entries]) => sum + entries, 0);
  await expect(output.locator('strong')).toHaveText(mode + ' input · ' + total + (total === 1 ? ' callback entry' : ' callback entries'),
    {timeout:60000});
  await expect(output.locator('[data-temporal-row]')).toHaveText(rows.map(([label, value, entries]) =>
    label + ' = ' + value + ' · ' + entries + (entries === 1 ? ' entry' : ' entries')));
  const stdout = output.locator('.guest-stdout');
  if (total) {
    const writes = rows.filter(([, , entries]) => entries).map(([label, value, , printed = value]) =>
      label + ' = ' + printed + '\n');
    await expect(stdout).toHaveJSProperty('textContent', writes.join(''));
  } else {
    await expect(stdout).toHaveCount(0);
  }
}
