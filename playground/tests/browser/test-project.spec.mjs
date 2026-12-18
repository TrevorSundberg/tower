import {test, expect} from './worker-lifecycle.mjs';

for (const serviceWorkers of ['block', 'allow']) {
  test('project stdin reaches every selected backend with service workers ' + serviceWorkers, async ({browser, baseURL}) => {
    test.setTimeout(180000);
    const context = await browser.newContext({serviceWorkers});
    try {
      const page = await context.newPage();
      await page.addInitScript(() => {
        localStorage.setItem('tower-auto-execute-v1', 'false');
        localStorage.setItem('tower-build-targets-v3', '{"wasm":true,"fast":true,"interpreter":true}');
      });
      await page.goto(new URL('playground/', baseURL).href);
      const projects = page.locator('#project-kind');
      await projects.selectOption('example:stdin');
      await expect(page.locator('#filename')).toHaveText('main.tower');
      expect(await page.evaluate(() => crossOriginIsolated)).toBe(serviceWorkers === 'allow');
      const input = page.locator('#program-input');
      const run = async output => {
        await page.locator('#execute').click();
        await expect(page.locator('#execution-status')).toHaveText('Finished · backends match', {timeout:45000});
        for (const id of ['execution-output', 'fast-output', 'llvm-output'])
          await expect(page.locator('#' + id)).toHaveJSProperty('textContent', output);
      };
      const seed = 'Hello, Tower!\n';
      await expect(input).toHaveValue(seed);
      await run(seed);
      // The shipped program reads eight bytes at a time. Its first read ends inside 世.
      const unicode = 'Hello, 世界 👋';
      await input.fill(unicode);
      await run(unicode);
      await input.fill('');
      await run('');
      await input.fill('雪');
      // Both public clicks precede delivery of the next worker message.
      await page.evaluate(() => {
        document.getElementById('execute').click();
        document.getElementById('cancel-execution').click();
      });
      await expect(page.locator('#execution-status')).toHaveText('Cancelled');
      await run('雪');
      await projects.selectOption('example:foreach');
      await expect(input).toHaveValue('');
      await projects.selectOption('example:stdin');
      await expect(input).toHaveValue('雪');
      await page.reload();
      await expect(projects).toHaveValue('example:stdin');
      await expect(input).toHaveValue('雪');
      await run('雪');
    } finally {
      await context.close();
    }
  });
}
