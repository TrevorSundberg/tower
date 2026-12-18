import {test, expect} from './failure-diagnostics.mjs';

// The landing page runs the fruit stand on tower.wasm. Each read_number call
// registers a control through stderr, and the page answers on stdin. Outputs
// are checked against arithmetic done here, and the marked lines must follow
// the data: an apple edit never reruns the pear lines.
const stand = (apples, pears, applePrice = 2, extra = 0) =>
  `apples cost ${apples * applePrice}\npears cost  ${pears * 3}\ntotal       ${apples * applePrice + pears * 3 + extra}\n`;
const appleLines = ['var apples = read_number("🍎 Apples");', 'var apple_cost = apples * 2;', 'write_number("apples cost ", apple_cost);'];
const pearLines = ['var pears = read_number("🍐 Pears");', 'var pear_cost = pears * 3;', 'write_number("pears cost  ", pear_cost);'];
const totalLines = ['var total = apple_cost + pear_cost;', 'write_number("total       ", total);'];
const lines = (page, kind) => page.locator('#program .line.' + kind).allTextContents();
const button = (page, name) => page.getByRole('button', {name, exact:true});

async function open(page) {
  await page.goto('/');
  await expect(page.locator('#engine-status')).toHaveClass(/ready/, {timeout:30000});
  await expect(page.locator('#result')).toHaveText('Press + or −.');
}

test('registered inputs rerun only the lines an input edit reaches', async ({page}) => {
  const requests = [], errors = [];
  page.on('request', request => requests.push(new URL(request.url()).pathname));
  page.on('pageerror', error => errors.push(error.message));
  await open(page);
  const output = page.locator('#output'), result = page.locator('#result');
  await expect(page.locator('#controls .counter-label')).toHaveText(['🍎 Apples', '🍐 Pears']);
  await expect(output).toHaveText(stand(3, 4));

  await button(page, 'More 🍎 Apples').click();
  await expect(output).toHaveText(stand(4, 4));
  await expect(result).toHaveText('5 lines ran again. 3 remembered.');
  expect((await lines(page, 'redo')).sort()).toEqual([...appleLines, ...totalLines].sort());
  expect((await lines(page, 'kept')).sort()).toEqual([...pearLines].sort());
  await expect(output.locator('.changed')).toHaveText(['apples cost 8', 'total       20']);

  await button(page, 'Fewer 🍐 Pears').click();
  await expect(output).toHaveText(stand(4, 3));
  expect((await lines(page, 'redo')).sort()).toEqual([...pearLines, ...totalLines].sort());
  expect((await lines(page, 'kept')).sort()).toEqual([...appleLines].sort());

  // Queued edits each name the revision before them, across a tens digit.
  for (let i = 0; i < 7; i++) await button(page, 'More 🍎 Apples').click();
  for (let i = 0; i < 3; i++) await button(page, 'Fewer 🍐 Pears').click();
  await expect(output).toHaveText(stand(11, 0));
  await expect(button(page, 'Fewer 🍐 Pears')).toBeDisabled();

  // The demo starts from tower.wasm and its packaged Foundation. The editor's
  // compiler loads the builtin sources afterwards.
  expect(requests.slice(0, requests.indexOf('/landing-demos.json') + 1)).not.toContain('/builtin-sources.json');
  for (const heavy of ['/tower-llvm.wasm.gz', '/tower-threads.wasm', '/app.js'])
    expect(requests).not.toContain(heavy);
  expect(errors).toEqual([]);
});

test('the recorded first run shows before the engine starts and input waits for it', async ({page}) => {
  // Hold the engine back. The page must already show the demo from its build.
  let release;
  const held = new Promise(resolve => { release = resolve; });
  await page.context().route('**/tower.wasm', async route => { await held; await route.continue(); });
  try {
    await page.goto('/');
    await expect(page.locator('#output')).toHaveText(stand(3, 4));
    await expect(page.locator('#controls .counter-label')).toHaveText(['🍎 Apples', '🍐 Pears']);
    await expect(page.locator('#program .line').first()).toHaveText('import io;');
    await expect(page.locator('#result')).toHaveText('Starting Tower…');
    for (const name of ['Fewer 🍎 Apples', 'More 🍎 Apples', 'Fewer 🍐 Pears', 'More 🍐 Pears', '↺ Reset'])
      await expect(button(page, name)).toBeDisabled();
    expect(await page.locator('#editor').evaluate(editor => editor.readOnly)).toBe(true);
  } finally { release(); }
  await expect(page.locator('#result')).toHaveText('Press + or −.', {timeout:30000});
  expect(await page.locator('#editor').evaluate(editor => editor.readOnly)).toBe(false);
  await button(page, 'More 🍎 Apples').click();
  await expect(page.locator('#output')).toHaveText(stand(4, 4));
  await expect(page.locator('#result')).toHaveText('5 lines ran again. 3 remembered.');
});

test('code edits recompile, register new inputs and report errors', async ({page}) => {
  test.setTimeout(90000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await open(page);
  const output = page.locator('#output'), status = page.locator('#compile-status'), editor = page.locator('#editor');
  await expect(status).toHaveText('Edit the code. It runs again as you type.', {timeout:60000});
  const main = await editor.inputValue();

  await editor.fill(main.replace('apples * 2', 'apples * 5'));
  await expect(output).toHaveText(stand(3, 4, 5), {timeout:30000});
  await expect(status).toContainText('Compiled in');

  // A new read_number call adds a control that reads zero until answered.
  const bananas = main.replace('apples * 2', 'apples * 5')
    .replace('var pears = read_number("🍐 Pears");', 'var pears = read_number("🍐 Pears");\nvar bananas = read_number("🍌 Bananas");')
    .replace('var total = apple_cost + pear_cost;', 'var total = apple_cost + pear_cost + bananas;');
  await editor.fill(bananas);
  await expect(page.locator('#controls .counter-label')).toHaveText(['🍎 Apples', '🍐 Pears', '🍌 Bananas'], {timeout:30000});
  await expect(output).toHaveText(stand(3, 4, 5, 0));
  await button(page, 'More 🍌 Bananas').click();
  await expect(output).toHaveText(stand(3, 4, 5, 1));
  await expect(page.locator('#result')).toHaveText('3 lines ran again. 6 remembered.');

  // A compile error names its line and keeps the last program running.
  await editor.fill(bananas.replace('apple_cost + pear_cost + bananas;', 'apple_cost + ;'));
  await expect(status).toHaveClass(/failed/, {timeout:30000});
  await expect(status).toContainText('main.tower line 9');
  await expect(page.locator('#program .line.error')).toHaveText(['var total = apple_cost + ;']);
  await button(page, 'More 🍌 Bananas').click();
  await expect(output).toHaveText(stand(3, 4, 5, 2));

  // A trap in the edited module stops one run; the next input recovers.
  await editor.fill(bananas);
  await expect(status).toContainText('ran in', {timeout:30000});
  await page.getByRole('tab', {name:'io.tower'}).click();
  const io = await editor.inputValue();
  await editor.fill(io.replace('    return value;\n}', '    if value > 4 { trap("Too many", 0); }\n    return value;\n}'));
  await expect(status).toContainText('ran in', {timeout:30000});
  await button(page, 'More 🍎 Apples').click();
  await button(page, 'More 🍎 Apples').click();
  await expect(page.locator('#result')).toContainText('The program stopped: Too many');
  // No recording survived the trap, so the next input records the program again.
  await button(page, 'Fewer 🍎 Apples').click();
  await expect(output).toHaveText(stand(4, 4, 5, 2));
  await expect(page.locator('#result')).toHaveText('Tower could not reuse its recording for this change, so every line ran again.');
  await expect(page.locator('#program .line.kept')).toHaveCount(0);
  await button(page, 'Fewer 🍐 Pears').click();
  await expect(output).toHaveText(stand(4, 3, 5, 2));
  await expect(page.locator('#result')).toContainText('remembered');

  // Reset restores both files, the inputs and the packaged program.
  await page.getByRole('button', {name:'↺ Reset'}).click();
  await expect(output).toHaveText(stand(3, 4));
  await expect(page.locator('#controls .counter-label')).toHaveText(['🍎 Apples', '🍐 Pears']);
  await expect(page.getByRole('tab', {name:'main.tower'})).toHaveAttribute('aria-selected', 'true');
  expect(await editor.inputValue()).toBe(main);
  await page.getByRole('tab', {name:'io.tower'}).click();
  expect(await editor.inputValue()).toBe(io);
  await button(page, 'More 🍎 Apples').click();
  await expect(page.locator('#result')).toHaveText('5 lines ran again. 3 remembered.');
  expect(errors).toEqual([]);
});

test('the landing page links to the playground at its own path', async ({page, isMobile}) => {
  test.setTimeout(90000);
  await page.goto('/');
  const link = page.locator('.site-header').getByRole('link', {name:'Playground'});
  await expect(link).toHaveAttribute('href', './playground/');
  if (isMobile) await link.tap();
  else await link.click();
  await expect(page).toHaveURL(/\/playground\/$/);
  await expect(page.locator('#status')).toContainText('Complete', {timeout:60000});
  // Assets keep their root paths through the playground's base URL.
  await expect(page.getByRole('link', {name:'Notices'})).toHaveAttribute('href', './THIRD-PARTY-NOTICES.txt');
  expect(await page.evaluate(() => document.baseURI)).toBe(new URL('/', page.url()).href);
});

test('the headline rotates without moving the page', async ({page}) => {
  await page.clock.install();
  await page.goto('/');
  const headline = page.locator('#headline');
  await expect(headline).toHaveAccessibleName('Only redo what changed.');
  const top = await page.locator('.demo').evaluate(element => element.getBoundingClientRect().top);
  // The first headline stays 9 seconds; later ones 4.5 seconds each.
  await page.clock.runFor(8000);
  await expect(headline).toHaveAccessibleName('Only redo what changed.');
  await page.clock.runFor(1500);
  await expect(headline).toHaveAccessibleName('Write new syntax in Tower.');
  await page.clock.runFor(4500);
  await expect(headline).toHaveAccessibleName('Raw pointers. Native speed.');
  expect(await page.locator('.demo').evaluate(element => element.getBoundingClientRect().top)).toBe(top);
});
