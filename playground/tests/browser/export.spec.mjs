import {readSource} from './read_source.mjs';
import { outputText } from './output-text.mjs';
import {selectDocument} from './project-helpers.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {readFile} from 'node:fs/promises';
test.beforeEach(async({page})=>{
 await page.goto('/');await waitForPlaygroundReady(page);
 await selectDocument(page, 'memory.tower');
});
async function choose(page,key,checked){
 await page.locator('#build-targets summary').click();await page.locator('#target-'+key).setChecked(checked);
 await page.locator('#build-targets summary').click();
}
test('target selection controls compilation and equal columns without stopping the interpreter',async({observations, page},info)=>{
  const observe = observations("export_selection", page);
  await observe.locator("#execution-status", {timeout:30000});
 await observe.locator("#wasm-disassembly-column #llvm-download");
 await observe.locator(".output-phase:visible");
 await observe.locator(".target-phase");
 await observe.locator(".execution-column:visible > .output-body");
 await observe.locator(".target-downloads:visible");
 await observe("wasm-disassembly", ()=>outputText(page,'wasm-disassembly'));
 await observe("wasm-disassembly", ()=>outputText(page,'wasm-disassembly'));
 await observe.locator("#interpreter-column h2");
 await observe.locator("#wasm-column h2");
 const event=page.waitForEvent('download');await page.locator('#llvm-download').click();
 await observe("validate", WebAssembly.validate(await readFile(await(await event).path())));
 const widths=await page.locator('.execution-column:visible').evaluateAll(items=>items.map(x=>x.getBoundingClientRect().width));
 await observe("widths", Math.max(...widths)-Math.min(...widths));
 await page.screenshot({path:`../build/targets-${info.project.name}.png`,fullPage:true});
 await observe("document.documentElement.scrollWidth", await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth&&document.documentElement.scrollHeight<=innerHeight));
 await choose(page,'wasm',false);
 await observe.locator("#execution-output");
 await observe.locator(".execution-column:visible");
 await observe.locator("#llvm-raw-column");await observe.locator("#wasm-column");
 await observe.locator("#wasm-disassembly-column");await observe.locator("#llvm-download");
 const requests=[];page.on('request',r=>requests.push(r.url()));
 await page.locator('#execute').click();await observe.locator("#execution-status");
 await observe("requests", requests.some(url=>url.includes('tower-llvm')||url.includes('tower-cross')));
});
test('native targets compile automatically, display disassembly and download platform files',async({observations, page},info)=>{
 test.setTimeout(180000);
  const observe = observations("export_downloads", page);
  await observe.locator("#execution-status", {timeout:30000});
 await choose(page,'wasm',false);
 await page.locator('#auto-execute').uncheck();
 for(const key of ['windows','linux','mac','linux-arm','mac-arm']) await choose(page,key,true);
 await page.locator('#auto-execute').check();
 await observe.locator("#mac-arm-downloads a", {timeout:120000});
 await observe.locator("#llvm-raw-column");await observe.locator("#wasm-column");
 for(const [key,label,extension] of [['windows','Windows x64','exe'],['linux','Linux x64','elf'],['mac','macOS x64','macho'],['linux-arm','Linux ARM64','elf'],['mac-arm','macOS ARM64','macho']]){
  await observe("#key-error", page.locator('#'+key+'-error'));
  await observe("#key-column > h2 > .output-phase", page.locator('#'+key+'-column > h2 > .output-phase'));
  await observe("#key-column > .target-downloads", page.locator('#'+key+'-column > .target-downloads'));
  await observe("#key-column h2", page.locator('#'+key+'-column h2'));
  await observe("key-disassembly", ()=>outputText(page,key+'-disassembly'));
  const event=page.waitForEvent('download');await page.locator('#'+key+'-downloads').getByRole('link',{name:label,exact:true}).click();
  const download=await event;await download.saveAs(`../build/browser-export-${info.project.name}.${extension}`);
  await observe("suggestedFilename", download.suggestedFilename());
  await observe("executable magic", (await readFile(await download.path())).subarray(0,4).toString("hex"));
  await page.locator('#'+key+'-disassembly').scrollIntoViewIfNeeded();
  await observe("#key-disassembly .tw-keyword", page.locator('#'+key+'-disassembly .tw-keyword').first());
 }
 async function reuse(file) {
  await observe.locator("#mac-arm-phase");
  const workers=page.workers().filter(w=>w.url().includes('target-worker'));
  await observe("workers", workers);
  const requests=[];const record=r=>requests.push(r.url());page.on('request',record);
  await selectDocument(page, file);
  await observe.locator("#mac-arm-downloads a", {reference:file.replace('.tower','-mac-arm.macho')});
  await observe.locator("#mac-arm-phase");
  await observe("workers", page.workers().filter(w=>w.url().includes('target-worker')), {reference:workers});
  await observe("requests", requests.some(url=>url.includes('tower-cross.wasm')));
  page.off('request',record);
 }
 await reuse('functions.tower');
 await reuse('memory.tower');
 await page.screenshot({path:`../build/targets-arm-${info.project.name}.png`,fullPage:true});
});
test('cancel stops pending native builds and edits discard stale downloads',async({observations, page})=>{
  const observe = observations("export_cancellation", page);
  await observe.locator("#execution-status", {timeout:30000});
 // Reuse the idle C emitter so the Windows build owns the first cross-compiler fetch.
 await choose(page,'c',true);
 await observe.locator("#c-download");
 await observe.locator("#execution-status");
 const workers=page.workers().filter(worker=>worker.url().endsWith('/target-worker.js'));
 await observe("workers", workers);
 const [worker]=workers;
 await worker.evaluate(()=>{
   const fetch=self.fetch.bind(self);
   self.fetch=async(...args)=>{
     const response=await fetch(...args);
     if(new URL(response.url).pathname.endsWith('/tower-cross.wasm.gz') && response.ok){
       self.__crossResponseStatus=response.status;
       await new Promise(()=>{}); // Cancel must retire this worker while the real response is held.
     }
     return response;
   };
 });
 await choose(page,'windows',true);
 await observe("__crossResponseStatus", ()=>worker.evaluate(()=>self.__crossResponseStatus));
 await observe.locator("#windows-phase");
 const closed=worker.waitForEvent('close');
 await page.locator('#cancel-execution').click();
 await closed;
 await observe.locator("#execution-status");
 await observe.locator("#windows-column > h2 > .output-phase");
 await observe.locator("#windows-downloads a");
 const editor=page.getByRole('textbox',{name:'Tower source'});
 await page.locator('#editor').click({position:{x:80,y:20}});
 await editor.press('ControlOrMeta+a');await page.keyboard.insertText(readSource('inputs/shared/foundation_inline_print_42.tower'));
 await observe.locator("#execution-output");
 const download=page.locator('#windows-downloads a');
 await observe("download", download);
 const oldURL=await download.getAttribute('href');
 await editor.press('ControlOrMeta+a');await page.keyboard.insertText(readSource('inputs/export/missing_value.tower'));
 await observe.locator("#windows-phase");
 await observe("download", download);
 await observe("browser state", await page.evaluate(async url=>{try {await fetch(url);return true;} catch {return false;}},oldURL));
 await choose(page,'windows',false);
 await editor.press('ControlOrMeta+a');await page.keyboard.insertText(readSource('inputs/shared/foundation_inline_print_42.tower'));
 await observe.locator("#execution-output");
 await observe.locator("#windows-downloads a");
});
