import {readSource} from './read_source.mjs';
import {test} from './tower_checks.mjs';
import {readFile} from 'node:fs/promises';
import {outputText} from './output-text.mjs';

test('C is optional, ordered, highlighted, downloadable and obeys shared options',async({observations, page})=>{
  test.setTimeout(120000);
  const observe = observations("c_source_options", page);
  await page.addInitScript(source => {
    if(sessionStorage.getItem('c-test-initialized')) return;
    sessionStorage.setItem('c-test-initialized','1');
    localStorage.setItem('tower-build-targets-v3',JSON.stringify({wasm:true}));
    localStorage.setItem('tower-playground-source-v1',source);
  }, readSource('inputs/c_source/carried_comment.tower'));
  await page.goto('/');
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  await observe.locator("#c-column");
  await page.locator('#build-targets summary').click();
  await observe.locator("#target-c");
  await page.locator('#optimize').uncheck();
  await page.locator('#target-c').check();
  await observe.locator("#c-download", {timeout:60000});
  await observe("c-disassembly", ()=>outputText(page,'c-disassembly'));
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  const order=await page.locator('.execution-column').evaluateAll(nodes=>nodes.map(node=>node.id));
  await observe("output column order", order.join(' '));
  await observe("#c-disassembly .tw-keyword", page.locator('#c-disassembly .tw-keyword').first());
  const download=page.waitForEvent('download');
  await page.locator('#c-download').click();
  const artifact=await download;
  await observe("suggestedFilename", artifact.suggestedFilename());
  const raw=await readFile(await artifact.path(),'utf8');
  await observe("raw", raw, {reference:await outputText(page,'c-disassembly')});
  await observe("raw", raw);
  await observe("raw", raw);
  await page.locator('#build-targets summary').click();
  await page.locator('#optimize').check();
  await observe("changed C source", async () => {
    const source = await outputText(page, 'c-disassembly');
    return source === raw ? '' : source;
  }, {timeout:60000});
  await observe.locator("#execution-status");
  await observe("c-disassembly", ()=>outputText(page,'c-disassembly'));
  await page.locator('#preserve-comments').uncheck();
  await observe("C source without comments", () => outputText(page, 'c-disassembly'), {timeout:60000});
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("fast-disassembly", ()=>outputText(page,'fast-disassembly'));
  await observe.locator("#c-download");
  await page.reload();
  await page.locator('#build-targets summary').click();
  await observe.locator("#target-c");
  await observe.locator("#preserve-comments");
});

test('increment comments survive C downloads and remain visible when scrolled into view',async({observations, page})=>{
  test.setTimeout(120000);
  const observe = observations("c_source_comments", page);
  await page.addInitScript(()=>{
    localStorage.setItem('tower-build-targets-v3',JSON.stringify({wasm:true,c:true}));
    localStorage.setItem('tower-optimize-v1','false');
    localStorage.setItem('tower-comments-v1','true');
  });
  await page.goto('/');
  await page.locator('#project-kind').selectOption('example:increment');
  const note='5: the old value, then 6: the updated variable.';
  let previousC='';
  for(const optimize of [false,true]) {
    await page.locator('#build-targets summary').click();
    await page.locator('#optimize').setChecked(optimize);
    await page.locator('#build-targets summary').click();
    if(optimize) await observe("C before optimization", ()=>outputText(page,'c-disassembly'), {timeout:60000, reference:previousC});
    await observe("c-disassembly", ()=>outputText(page,'c-disassembly'), {timeout:60000});
    await observe.locator("#c-download");
    const download=page.waitForEvent('download');
    await page.locator('#c-download').click();
    const c=await readFile(await (await download).path(),'utf8');
    previousC=c;
    await observe("c", c, {reference:await outputText(page,'c-disassembly')});
    await observe("c", c);
    await observe("c", c);
    await page.locator('#c-disassembly .cm-content').evaluate((element,note)=>{
      const view=element.cmView.rootView.view;
      view.dispatch({selection:{anchor:view.state.doc.toString().indexOf(note)},scrollIntoView:true});
    },note);
    const line=page.locator('#c-disassembly .cm-line').filter({hasText:note});
    await line.scrollIntoViewIfNeeded();
    await observe("line", line);
    await observe("join", async()=>(await line.locator('.tw-comment').allTextContents()).join(''));
  }
});
