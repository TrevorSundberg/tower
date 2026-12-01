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
    async function expectMarkAt(needle, reached) {
      const position = source.indexOf(needle);
      expect(position).toBeGreaterThanOrEqual(0);
      const byte = Buffer.byteLength(source.slice(0,position));
      const content = editor.locator('.cm-content');
      await content.evaluate((element,pos) => {
        const view = element.cmView.rootView.view;
        view.dispatch({effects:view.constructor.scrollIntoView(pos,{y:'center'})});
      },position);
      await expect.poll(() => content.locator('.tw-executed').evaluateAll((marks,at) =>
        marks.some(mark => Number(mark.dataset.traceStart) <= at && at < Number(mark.dataset.traceEnd)),byte),
        {message:needle}).toBe(reached);
    }
    async function run(text, changedGroups, multibyte = false) {
      await input.fill(text);
      await page.locator('#execute').click();
      await expect(page.locator('#execution-output')).toHaveText(Buffer.from(text).toString('base64'));
      await expect(page.locator('#execution-status')).toContainText('Finished');
      await expect(status).toContainText('recorded calls');
      const receipt = JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
      expect(receipt.entered).toBe(changedGroups.length);
      const calls = await select.locator('option').allTextContents();
      const groups = Math.ceil(Buffer.byteLength(text)/3);
      expect(receipt.reused).toBe(groups - changedGroups.length);
      expect(calls.filter(label => label.includes(' encode_group '))).toHaveLength(groups);
      expect(calls.filter(label => label.includes(' write_group '))).toEqual(Array.from({length:groups},(_,i) =>
        expect.stringContaining('output [' + i*4 + ', ' + (i+1)*4 + ')')));
      const invocations = calls.filter(label => label.includes(' encode_group '));
      for (let i = 0; i < groups; ++i) {
        if (changedGroups.includes(i)) continue;
        await select.selectOption({label:invocations[i]});
        await expectMarkAt('var bits =',false);
      }
      if (!changedGroups.length) return;
      const index = changedGroups.at(-1);
      await select.selectOption({label:invocations[index]});
      const count = Math.min(3,Buffer.byteLength(text) - 3*index);
      const guards = [...source.matchAll(/count > ([12])/g)];
      expect(guards).toHaveLength(4); // Two if conditions and two padding choices.
      for (const match of guards) {
        const guard = match[0], taken = count > Number(match[1]), position = match.index;
        const byte = Buffer.byteLength(source.slice(0,position));
        // The stock input and I/O helpers share one virtualized document.
        await page.locator('#editor .cm-content').evaluate((element,pos)=>{
          const view=element.cmView.rootView.view;
          view.dispatch({effects:view.constructor.scrollIntoView(pos,{y:'center'})});
        },position);
        const end = byte + Buffer.byteLength(guard);
        const mark = editor.locator('[data-trace-start="'+byte+'"][data-trace-end="'+end+'"][title*="'+taken+' · executed 1"]');
        await expect(mark.first()).toHaveText(guard);
      }
      if (multibyte) await page.screenshot({path:info.outputPath('source-trace.png')});
    }
    await run('catdogx',[0,1,2]);
    await run('catdogxy',[2]);
    const writtenOutput = page.locator('#execution-output .stdout-change');
    await expect(writtenOutput).toHaveText(['Y2F0','ZG9n','eHk=']);
    await run('catdogxy',[]);
    await expect(writtenOutput).toHaveText(['Y2F0','ZG9n','eHk=']);
    for (const [text,changed] of [
      ['catdogowl',[2]], ['catdigowl',[1]], ['catdogx',[1,2]], ['catdogxy',[2]],
      ['catdogxyz',[2]], ['catdogxyz',[]], ['catXdogxyz',[1,2,3]],
    ]) await run(text,changed);
    await run('catdoge',[1,2]);
    await run('cat',[]);
    await expect(writtenOutput).toHaveText(['Y2F0']);
    await select.selectOption('0');
    await expectMarkAt('read_group(&input',true);
    await expectMarkAt('write_group(&output',true);
    await expectMarkAt('platform_read(0',true);
    await expectMarkAt('platform_write(1',true);
    await expectMarkAt('var bits =',false);
    const afterDelete = await select.locator('option').allTextContents();
    expect(afterDelete.filter(label => label.includes(' read_group '))).toHaveLength(2);
    expect(afterDelete.filter(label => label.includes(' write_group '))).toEqual([
      expect.stringContaining('output [0, 4)'),
    ]);
    source = '// é 🌍\n' + source;
    await editor.click(); await editor.press('ControlOrMeta+a'); await page.keyboard.insertText(source);
    await expect(page.locator('#source-trace')).toBeHidden();
    await run('catdogx',[0,1,2],true);
    await expect(page.locator('#file-tree [data-path="stdin_groups.tower"]')).toHaveCount(0);
    await page.locator('#execute').click();
    await expect(page.locator('#execution-status')).toContainText('Finished');
    await select.selectOption({label:(await select.locator('option').allTextContents()).find(call=>call.includes(' write_group '))});
    await expectMarkAt('platform_write(1',true);
    await expectMarkAt('platform_read(0',false);
    expect(errors).toEqual([]);
  });
}
