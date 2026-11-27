import {test} from './tower_checks.mjs';
import {readFile} from 'node:fs/promises';
import {outputText} from './output-text.mjs';

test('Roku downloads optimized BrightScript, preserves comments and clears stale results',async({observations, page})=>{
  test.setTimeout(120000);
  const observe = observations("roku_download", page);
  await page.addInitScript(()=>{
    localStorage.setItem('tower-build-targets-v3',JSON.stringify({wasm:true,c:true,roku:true}));
    localStorage.setItem('tower-playground-source-v1','import tower;\n// Roku download note\nvar value:u64=18446744073709551615; print(value); print(sizeof(usize));');
  });
  await page.goto('/');
  await observe.locator("#roku-download", {timeout:60000});
  await observe.locator("#c-download", {timeout:60000});
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  const download=page.waitForEvent('download');
  await page.locator('#roku-download').click();
  const artifact=await download;
  await observe("suggestedFilename", artifact.suggestedFilename());
  const brs=await readFile(await artifact.path(),'utf8');
  await observe("brs", brs);
  await observe("brs", brs);
  await observe("brs", brs);
  await observe("brs", brs, {reference:await outputText(page,'roku-disassembly')});
  await observe("#roku-disassembly .tw-comment", page.locator('#roku-disassembly .tw-comment').first());
  await page.locator('#build-targets summary').click();
  await page.locator('#optimize').uncheck();
  await observe("code", async()=>{
    const code=await outputText(page,'roku-disassembly');
    return code.includes('function TowerRun(') && code!==brs;
  }, {timeout:60000});
  await observe.locator("#roku-download", {timeout:60000});
  await page.locator('#preserve-comments').uncheck();
  await observe("code", async()=>{
    const code=await outputText(page,'roku-disassembly');
    return code.includes('function TowerRun(') && !code.includes('Roku download note');
  }, {timeout:60000});
  const staleURL=await page.locator('#roku-download').getAttribute('href');
  await page.locator('#target-roku').uncheck();
  await observe.locator("#roku-column");
  await observe.locator("#roku-download");
  await observe("browser state", await page.evaluate(async url=>{try {await fetch(url);return true;} catch {return false;}},staleURL));
});
