import {test, expect} from './worker-lifecycle.mjs';
import {outputText} from './output-text.mjs';

for (const profile of ['bundled', 'standard']) {
  test(profile + ' Graph highlights reached Base64 arms in the ordinary editor', async ({page}, info) => {
    test.setTimeout(150000);
    if (profile === 'standard') await page.addInitScript(() => sessionStorage.setItem('tower.compiler-isolation-attempt','1'));
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    await page.goto('/');
    await expect(page.locator('#status')).toContainText('Complete');
    expect(await page.evaluate(() => crossOriginIsolated)).toBe(profile === 'bundled');
    await page.locator('#auto-execute').uncheck();
    await page.selectOption('#project-kind','example:base64');
    await page.locator('#build-targets summary').click();
    await page.locator('#trace-source').check();
    await page.locator('#build-targets summary').click();
    const input = page.locator('#program-input'), editor = page.getByRole('textbox',{name:'Tower source'});
    const select = page.locator('#trace-call'), status = page.locator('#trace-status');
    let source = await outputText(page,'editor');
    async function run(text, multibyte = false) {
      await input.fill(text);
      await page.locator('#execute').click();
      await expect(page.locator('#execution-output')).toHaveText(Buffer.from(text).toString('base64'));
      await expect(page.locator('#execution-status')).toContainText('Finished');
      await expect(status).toContainText('replay 0');
      const calls = await select.locator('option').allTextContents();
      const groups = Math.ceil(Buffer.byteLength(text)/3);
      expect(calls.filter(label => label.includes(' encode_group '))).toHaveLength(groups);
      expect(calls.filter(label => label.includes(' write_group '))).toEqual(Array.from({length:groups},(_,i) =>
        expect.stringContaining('output [' + i*4 + ', ' + (i+1)*4 + ')')));
      await select.selectOption({label:calls.filter(label => label.includes(' encode_group ')).at(-1)});
      const count = Buffer.byteLength(text) - 3*(groups-1);
      for (const threshold of [1,2]) {
        const guard = 'count > '+threshold, taken = count > threshold;
        const position = source.indexOf(guard);
        const byte = Buffer.byteLength(source.slice(0,position));
        // The stock input and I/O helpers share one virtualized document.
        await page.locator('#editor .cm-content').evaluate((element,pos)=>{
          const view=element.cmView.rootView.view;
          view.dispatch({effects:view.constructor.scrollIntoView(pos,{y:'center'})});
        },position);
        const mark = editor.locator('[data-trace-start="'+byte+'"][title*="'+taken+' · full 1 · replay 0"]');
        await expect(mark.first()).toHaveText(guard);
      }
      if (multibyte) await page.screenshot({path:info.outputPath('source-trace.png')});
    }
    for (const text of ['catdogowl','catdigowl','catdogx','catdogxy','catdogxyz','catdogxyz','catXdogxyz'])
      await run(text);
    source = '// é 🌍\n' + source;
    await editor.click(); await editor.press('ControlOrMeta+a'); await page.keyboard.insertText(source);
    await expect(page.locator('#source-trace')).toBeHidden();
    await run('catdogx', true);
    await expect(page.locator('#file-tree [data-path="stdin_groups.tower"]')).toHaveCount(0);
    await page.locator('#execute').click();
    await expect(page.locator('#execution-status')).toContainText('Finished');
    await select.selectOption({label:(await select.locator('option').allTextContents()).find(call=>call.includes(' write_group '))});
    await expect(status).toContainText('replay 0');
    expect(errors).toEqual([]);
  });
}
