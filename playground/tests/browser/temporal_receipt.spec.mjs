import {expect, test} from './failure-diagnostics.mjs';
import {expectRows, openTemporalFixture} from './temporal-rows.mjs';
import {outputText} from './output-text.mjs';
import {revealDiagnostics} from './project-helpers.mjs';

test('whole trip edits run only the Tower callbacks that read changed bytes', async ({page}, info) => {
  test.setTimeout(180000);
  await page.goto('/playground/');
  await openTemporalFixture(page, 'temporal_receipt', ['fare_project.tower','meter.tower'], '63');
  const input = page.locator('#program-input');
  const output = page.locator('#project-output');
  const fare = (mode, cars, price, total, [a,b,c]) => expectRows(page, mode, [
    ['Cars needed', cars, a], ['Price per car', price, b], ['Total fare', total, c],
  ]);
  await expect(input).toHaveValue('63');
  await fare('Initial', 2, 3, 6, [1,1,1]);
  await input.fill('73');
  await fare('Retained', 2, 3, 6, [1,0,0]);
  await page.screenshot({path:info.outputPath('fare-cutoff.png'), fullPage:true});
  expect(await page.evaluate(() => document.documentElement.scrollWidth <= innerWidth)).toBe(true);
  await page.emulateMedia({reducedMotion:'reduce'});
  await page.locator('#execute').click();
  await fare('Retained', 2, 3, 6, [0,0,0]);
  await input.fill('74');
  await fare('Retained', 2, 4, 8, [0,1,1]);
  await input.fill('4');
  await expect(output).toContainText('Enter two digits');
  await input.fill('74');
  await fare('Retained', 2, 4, 8, [0,0,0]);
  await input.fill('48');
  await fare('Retained', 1, 8, 8, [1,1,1]);
  expect(await output.locator('[data-temporal-row]').first().evaluate(row => getComputedStyle(row).animationName)).toBe('none');

  // Reopening the document keeps the input and creates a new Tower history.
  await page.reload();
  await expect(input).toHaveValue('48');
  await fare('Initial', 1, 8, 8, [1,1,1]);
  await page.locator('#execute').click();
  await fare('Retained', 1, 8, 8, [0,0,0]);

  await page.locator('#file-tree button[data-path="meter.tower"]').click();
  const text = await outputText(page, 'editor');
  expect(text).toContain('seats_per_car: u64 = 4');
  await page.locator('#editor').click({position:{x:50,y:15}});
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.insertText(text.replace('seats_per_car: u64 = 4', 'seats_per_car: u64 = 2'));
  await revealDiagnostics(page);
  await fare('Initial', 2, 8, 16, [1,1,1]);
});
