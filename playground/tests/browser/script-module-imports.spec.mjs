import {test, expect} from './worker-lifecycle.mjs';

for (const selection of ['bundled', 'standard']) {
  test(`one ${selection} analysis worker follows resolved script edges across project edits`, async ({page}) => {
    if (selection === 'standard' && process.env.TOWER_TEST_WASM) {
      await page.route('**/tower.wasm', route => route.fulfill({path:process.env.TOWER_TEST_WASM, contentType:'application/wasm'}));
    }
    await page.goto('/bedrock.tower');
    const rows = await page.evaluate(async selection => {
      const worker = new Worker('./worker.js', {type:'module'});
      const compiler = selection === 'standard'
        ? {revision:1, tower:await (await fetch('./tower.wasm')).arrayBuffer()}
        : undefined;
      const builtins = Object.fromEntries(await Promise.all((await (await fetch('./builtins.json')).json())
        .map(async name => [name, await (await fetch('./'+name+'.tower')).text()])));
      const entry = {path:'main.tower',text:'import tower; import layers.host; print(total());'};
      const host = {path:'layers/host.tower',text:'import tower; import script "./tasks/Order.FILE" as rules; fn total(): i32 { return rules.amount(); }'};
      const script = {path:'layers/tasks/Order.FILE',text:'import tower; import value; fn amount(): i32 { return number(); }'};
      const leaf = {path:'layers/tasks/value.tower',text:'import tower; fn number(): i32 { return 42; }'};
      const files = [entry, host, script, leaf,
        {path:'tasks/Order.FILE',text:'import tower; fn amount(): i32 { return 99; }'}];
      let id = 0;
      const results = [];
      async function request(active = entry) {
        const reply = await new Promise((resolve,reject) => {
          worker.onmessage = ({data}) => data.error ? reject(new Error(data.error)) : resolve(data.result);
          worker.onerror = event => reject(new Error(event.message));
          worker.postMessage({id:++id, projectId:'ordinary-import-check', compiler, files, entry:entry.path,
            activePath:active.path, source:active.text, builtins});
        });
        results.push({marked:reply.scriptFiles, used:reply.dependencies, end:reply.end.status, error:reply.end.error});
      }
      try {
        await request();
        await request(leaf);
        script.path = 'layers/tasks/order.tower';
        await request();
        host.text = 'import tower; import script tasks.order; fn total(): i32 { return order.amount(); }';
        await request();
        leaf.path = 'layers/tasks/renamed.tower';
        await request();
        script.text = script.text.replace('import value;', 'import renamed;');
        await request();
        host.text = host.text.replace('import script tasks.order;', 'import tasks.order as order;');
        await request();
        return results;
      } finally { worker.terminate(); }
    }, selection);
    expect(rows.map(row => row.marked)).toEqual([['layers/tasks/Order.FILE'], ['layers/tasks/Order.FILE'], [],
      ['layers/tasks/order.tower'], [], ['layers/tasks/order.tower'], []]);
    expect(rows.map(row => row.end)).toEqual(['done','done','error','done','error','done','done']);
    expect(rows[2].error).toContain('Order.FILE');
    expect(rows[4].error).toContain('value');
    expect(rows[5].used).toContain('layers/tasks/renamed.tower');
    expect(rows[5].used).not.toContain('layers/tasks/value.tower');
  });
}

test('the editable script example calls its imported function', async ({page}) => {
  await page.goto('/');
  await page.locator('#project-kind').selectOption('example:script_import');
  await expect(page.locator('#execution-output')).toHaveText('21\n');
  await expect(page.locator('#llvm-output')).toHaveText('21\n');
  await expect(page.locator('#script-path option')).toHaveText(['scripts/score.tower']);
});
