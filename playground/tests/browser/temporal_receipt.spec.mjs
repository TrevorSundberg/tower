import { expect, test } from '@playwright/test';

test('a whole trip edit runs only the Tower callbacks that read changed bytes', async ({ page }, info) => {
  await page.goto('/temporal_receipt/');
  const input = page.getByRole('textbox', { name: 'Trip input' });
  const entries = page.locator('tbody tr td:last-child');
  const values = page.locator('tbody tr td:first-of-type');
  const repeat = page.getByRole('button', { name: 'Replay same input' });
  const fresh = page.getByRole('button', { name: 'Run from scratch' });
  await expect(entries).toHaveText(['Ran · 1', 'Ran · 1', 'Ran · 1']);
  await input.fill('73');
  await expect(entries).toHaveText(['Ran · 1 · same value', 'Reused · 0', 'Reused · 0']);
  await expect(page.getByRole('status')).toContainText('1 callback entry.');
  await page.screenshot({path:info.outputPath('fare-cutoff.png'),fullPage:true});
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  await page.emulateMedia({reducedMotion:'reduce'});
  expect(await entries.first().evaluate(cell => getComputedStyle(cell.parentElement).animationName)).toBe('none');
  await repeat.click();
  await expect(entries).toHaveText(['Reused · 0', 'Reused · 0', 'Reused · 0']);

  await input.fill('74');
  await expect(entries).toHaveText(['Reused · 0', 'Ran · 1 · changed', 'Ran · 1 · changed']);
  await expect(values).toHaveText(['2', '$4', '$8']);
  await input.fill('4');
  await expect(repeat).toBeDisabled();
  await expect(fresh).toBeDisabled();
  await expect(values).toHaveText(['2', '$4', '$8']);
  await input.fill('48');
  await expect(entries).toHaveText(['Ran · 1 · changed', 'Ran · 1 · changed', 'Ran · 1 · same value']);
  await expect(values).toHaveText(['1', '$8', '$8']);

  await fresh.click();
  await expect(page.getByRole('status')).toContainText('Fresh run');
  await expect(entries).toHaveText(Array(3).fill('Ran · 1 · same value'));
  await repeat.click();
  await expect(entries).toHaveText(['Reused · 0', 'Reused · 0', 'Reused · 0']);
});
