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

// The controls unlock with the engine's first run, which leaves no result text.
async function open(page) {
  await page.goto('/');
  await expect(page.locator('#engine-status')).toHaveClass(/ready/, {timeout:30000});
  await expect(button(page, 'More 🍎 Apples')).toBeEnabled();
  await expect(page.locator('#result')).toHaveText('');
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
  await expect(button(page, 'More 🍎 Apples')).toBeEnabled({timeout:30000});
  await expect(page.locator('#result')).toHaveText('');
  expect(await page.locator('#editor').evaluate(editor => editor.readOnly)).toBe(false);
  await button(page, 'More 🍎 Apples').click();
  await expect(page.locator('#output')).toHaveText(stand(4, 4));
  await expect(page.locator('#result')).toHaveText('5 lines ran again. 3 remembered.');
});

test('code edits recompile, register new inputs and report errors', async ({page}) => {
  test.setTimeout(90000);
  const requests = [], errors = [];
  page.on('request', request => requests.push(new URL(request.url()).pathname));
  page.on('pageerror', error => errors.push(error.message));
  await open(page);
  const output = page.locator('#output'), status = page.locator('#compile-status'), editor = page.locator('#editor');
  await expect(status).toHaveText('Edit the code. It runs again as you type.', {timeout:60000});
  const main = await editor.inputValue();

  await editor.fill(main.replace('apples * 2', 'apples * 5'));
  await expect(output).toHaveText(stand(3, 4, 5), {timeout:30000});
  await expect(status).toHaveText(/^Compiled in <?[\d.]+ ms\. Ran [\d,]+ interpreter steps in <?[\d.]+ ms\.$/);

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
  // An input edit reruns part of the recorded steps.
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ interpreter steps in <?[\d.]+ ms\.$/);

  // A compile error names its line and keeps the last program running.
  await editor.fill(bananas.replace('apple_cost + pear_cost + bananas;', 'apple_cost + ;'));
  await expect(status).toHaveClass(/failed/, {timeout:30000});
  await expect(status).toContainText('main.tower line 9');
  await expect(page.locator('#program .line.error')).toHaveText(['var total = apple_cost + ;']);
  await button(page, 'More 🍌 Bananas').click();
  await expect(output).toHaveText(stand(3, 4, 5, 2));

  // A trap is the run's result: the output before it, the trap's line and
  // every control stay. The next input repairs the stopped run.
  await editor.fill(bananas);
  await expect(status).toContainText('steps in', {timeout:30000});
  await page.getByRole('tab', {name:'io.tower'}).click();
  const io = await editor.inputValue();
  await editor.fill(io.replace('    return value;\n}', '    if value > 4 { trap("Too many", 0); }\n    return value;\n}'));
  await expect(status).toContainText('steps in', {timeout:30000});
  await button(page, 'More 🍎 Apples').click();
  await button(page, 'More 🍎 Apples').click();
  await expect(page.locator('#result')).toHaveText('The program stopped: Too many');
  await expect(page.locator('#result')).toHaveClass(/failed/);
  await expect(output).toHaveText('');
  await expect(page.locator('#program .line.error')).toHaveText(['    if value > 4 { trap("Too many", 0); }']);
  await expect(page.locator('#controls .counter-label')).toHaveText(['🍎 Apples', '🍐 Pears', '🍌 Bananas']);
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ interpreter steps in <?[\d.]+ ms\.$/);
  await button(page, 'Fewer 🍎 Apples').click();
  await expect(output).toHaveText(stand(4, 4, 5, 2));
  await expect(page.locator('#result')).toHaveText(/^\d+ lines? ran again\. \d+ remembered\.$/);
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ interpreter steps in <?[\d.]+ ms\.$/);
  await expect(page.locator('#program .line.error')).toHaveCount(0);
  await button(page, 'Fewer 🍐 Pears').click();
  await expect(output).toHaveText(stand(4, 3, 5, 2));
  await expect(page.locator('#result')).toHaveText(/^\d+ lines? ran again\. \d+ remembered\.$/);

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
  // Interpreter edits never load LLVM.
  expect(requests).not.toContain('/tower-llvm.wasm.gz');
  expect(errors).toEqual([]);
});

// LLVM loads only when the reader picks it. Its optimized code keeps a row
// for each call, so an apple edit marks the same lines as the interpreter.
test('LLVM runs the demo after the reader picks it', async ({page}) => {
  test.setTimeout(300000);
  const requests = [], errors = [];
  page.on('request', request => requests.push(new URL(request.url()).pathname));
  page.on('pageerror', error => errors.push(error.message));
  await open(page);
  const output = page.locator('#output'), status = page.locator('#compile-status'), result = page.locator('#result');
  await expect(status).toHaveText('Edit the code. It runs again as you type.', {timeout:60000});
  expect(requests).not.toContain('/tower-llvm.wasm.gz');

  await button(page, 'LLVM').click();
  await expect(button(page, 'LLVM')).toHaveAttribute('aria-pressed', 'true');
  await expect(status).toHaveText(/^Compiled with LLVM in <?[\d.]+ ms\. Ran [\d,]+ LLVM steps in <?[\d.]+ ms\.$/, {timeout:240000});
  await expect(output).toHaveText(stand(3, 4));
  expect(requests.filter(path => path === '/tower-llvm.wasm.gz')).toHaveLength(1);

  await button(page, 'More 🍎 Apples').click();
  await expect(output).toHaveText(stand(4, 4));
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ LLVM steps in <?[\d.]+ ms\.$/);
  await expect(result).toHaveText('5 lines ran again. 3 remembered.');
  expect((await lines(page, 'redo')).sort()).toEqual([...appleLines, ...totalLines].sort());
  expect((await lines(page, 'kept')).sort()).toEqual([...pearLines].sort());
  await expect(output.locator('.changed')).toHaveText(['apples cost 8', 'total       20']);

  // The apple cost gains a digit, which takes a new path through write_number.
  await button(page, 'More 🍎 Apples').click();
  await expect(output).toHaveText(stand(5, 4));
  await expect(output.locator('.changed')).toHaveText(['apples cost 10', 'total       22']);
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ LLVM steps in <?[\d.]+ ms\.$/);
  await expect(result).toHaveText(/^\d+ lines? ran again\. \d+ remembered\.$/);

  // Switching keeps the inputs. The interpreter still holds its program.
  await button(page, 'Interpreter').click();
  await expect(status).toHaveText(/^Ran [\d,]+ interpreter steps in <?[\d.]+ ms\.$/);
  await expect(output).toHaveText(stand(5, 4));
  await button(page, 'Fewer 🍐 Pears').click();
  await expect(output).toHaveText(stand(5, 3));
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ interpreter steps in <?[\d.]+ ms\.$/);
  await expect(result).toHaveText('5 lines ran again. 3 remembered.');
  await button(page, 'LLVM').click();
  await expect(status).toHaveText(/^Reused the LLVM build\. Ran [\d,]+ LLVM steps in <?[\d.]+ ms\.$/);
  await expect(output).toHaveText(stand(5, 3));

  // Code edits compile with LLVM in LLVM mode.
  const editor = page.locator('#editor'), main = await editor.inputValue();
  await editor.fill(main.replace('apples * 2', 'apples * 5'));
  await expect(output).toHaveText(stand(5, 3, 5), {timeout:60000});
  await expect(status).toHaveText(/^Compiled with LLVM in <?[\d.]+ ms\. Ran [\d,]+ LLVM steps in <?[\d.]+ ms\.$/);
  await button(page, 'Fewer 🍎 Apples').click();
  await expect(output).toHaveText(stand(4, 3, 5));

  // A compiled trap is the run's result too, and the next input repairs it.
  await page.getByRole('tab', {name:'io.tower'}).click();
  const io = await editor.inputValue();
  await editor.fill(io.replace('    return value;\n}', '    if value > 4 { trap("Too many", 0); }\n    return value;\n}'));
  await expect(status).toHaveText(/^Compiled with LLVM in <?[\d.]+ ms\. Ran [\d,]+ LLVM steps in <?[\d.]+ ms\.$/, {timeout:60000});
  await expect(output).toHaveText(stand(4, 3, 5));
  await button(page, 'More 🍎 Apples').click();
  await expect(result).toHaveText('The program stopped: Too many');
  await expect(output).toHaveText('');
  await expect(page.locator('#controls .counter-label')).toHaveText(['🍎 Apples', '🍐 Pears']);
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ LLVM steps in <?[\d.]+ ms\.$/);
  await button(page, 'Fewer 🍎 Apples').click();
  await expect(output).toHaveText(stand(4, 3, 5));
  await expect(result).toHaveText(/^\d+ lines? ran again\. \d+ remembered\.$/);
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ LLVM steps in <?[\d.]+ ms\.$/);
  expect(requests.filter(path => path === '/tower-llvm.wasm.gz')).toHaveLength(1);
  expect(errors).toEqual([]);
});

// Unoptimized LLVM keeps a step for every source operation, so it marks the
// same lines as the interpreter. The level switch shows only in LLVM mode.
test('unoptimized LLVM marks every line the interpreter marks', async ({page}) => {
  test.setTimeout(300000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  await open(page);
  const output = page.locator('#output'), status = page.locator('#compile-status'), result = page.locator('#result');
  await expect(status).toHaveText('Edit the code. It runs again as you type.', {timeout:60000});
  await expect(page.locator('#optimize')).toBeHidden();

  await button(page, 'LLVM').click();
  await expect(button(page, '-O2')).toHaveAttribute('aria-pressed', 'true');
  await button(page, '-O0').click();
  await expect(button(page, '-O0')).toHaveAttribute('aria-pressed', 'true');
  await expect(status).toHaveText(/^Compiled with LLVM in <?[\d.]+ ms\. Ran [\d,]+ LLVM steps in <?[\d.]+ ms\.$/, {timeout:240000});
  await expect(output).toHaveText(stand(3, 4));

  await button(page, 'More 🍎 Apples').click();
  await expect(output).toHaveText(stand(4, 4));
  await expect(status).toHaveText(/^Reran [\d,]+ of [\d,]+ LLVM steps in <?[\d.]+ ms\.$/);
  await expect(result).toHaveText('5 lines ran again. 3 remembered.');
  expect((await lines(page, 'redo')).sort()).toEqual([...appleLines, ...totalLines].sort());
  expect((await lines(page, 'kept')).sort()).toEqual([...pearLines].sort());
  await expect(output.locator('.changed')).toHaveText(['apples cost 8', 'total       20']);

  // The other level records the same inputs again.
  await button(page, '-O2').click();
  await expect(status).toHaveText(/^(Compiled with LLVM in <?[\d.]+ ms|Reused the LLVM build)\. Ran [\d,]+ LLVM steps in <?[\d.]+ ms\.$/, {timeout:60000});
  await expect(output).toHaveText(stand(4, 4));
  await button(page, 'Interpreter').click();
  await expect(page.locator('#optimize')).toBeHidden();
  expect(errors).toEqual([]);
});

test('the syntax listing runs edits and shows their LLVM IR', async ({page}) => {
  test.setTimeout(300000);
  const requests = [], errors = [];
  page.on('request', request => requests.push(new URL(request.url()).pathname));
  page.on('pageerror', error => errors.push(error.message));
  await open(page);
  const editor = page.locator('#grow-editor'), status = page.locator('#grow-status'), output = page.locator('#grow-output');
  const ir = page.locator('#grow-ir'), note = page.locator('#grow-note');
  await expect(status).toHaveText('Edit the code. It runs as you type.', {timeout:60000});
  const listing = await editor.inputValue(), packagedIR = await ir.textContent();
  expect(listing).toContain('print(next(41));');
  await expect(output).toHaveText('42');
  expect(requests).not.toContain('/tower-llvm.wasm.gz');

  await editor.fill(listing.replace('next(41)', 'next(99)'));
  await expect(output).toHaveText('100', {timeout:30000});
  await expect(status).toHaveText(/^Compiled and ran in <?[\d.]+ ms\.$/);
  await expect(note).toHaveText(/^Compiled with LLVM in <?[\d.]+ ms\.$/, {timeout:240000});
  await expect(ir).toContainText('%1 = add i32 %0, 1');
  await expect(ir).toContainText('@tower_print(i32 0, i64 100, i32 4)');
  // Tower's highlighter knows the listing's own comment rule.
  expect(await page.locator('#grow-program .tw-comment').allTextContents()).toContain('# n = n + 1;');
  expect(requests.filter(path => path === '/tower-llvm.wasm.gz')).toHaveLength(1);

  // The packaged IR is what LLVM makes of the original listing.
  await editor.fill(listing);
  await expect(ir).toHaveText(packagedIR);
  await expect(output).toHaveText('42');

  // A compile error names its line in both compilers and keeps the last IR.
  await editor.fill(listing.replace('n++;', 'n++ +;'));
  await expect(status).toHaveClass(/failed/, {timeout:30000});
  await expect(status).toContainText('increment.tower line');
  await expect(page.locator('#grow-program .line.error')).toHaveCount(1);
  await expect(note).toHaveClass(/failed/);
  await expect(ir).toHaveClass(/stale/);
  await expect(ir).toHaveText(packagedIR);

  await page.getByRole('button', {name:'Reset the listing'}).click();
  expect(await editor.inputValue()).toBe(listing);
  await expect(output).toHaveText('42');
  await expect(ir).toHaveText(packagedIR);
  await expect(ir).not.toHaveClass(/stale/);
  await expect(status).toHaveText('Edit the code. It runs as you type.');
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
  // Wide listings below the demo scroll inside their cards, not the page.
  expect(await page.evaluate(() => document.documentElement.scrollWidth)).toBeLessThanOrEqual(page.viewportSize().width);
});
