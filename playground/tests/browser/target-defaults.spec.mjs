import {readSource} from './read_source.mjs';
import {readFile} from 'node:fs/promises';
import { test } from './tower_checks.mjs';
test.use({ storageState: { cookies: [], origins: [] } });

test('fresh Mac hints select its platform plus Wasm and preserve subsequent native choices',async({observations, page})=>{
  const observe = observations("target_defaults_mac", page);
  await page.addInitScript(()=>{
    Object.defineProperty(navigator,'platform',{value:'MacIntel'});
    Object.defineProperty(navigator,'userAgentData',{value:{platform:'macOS',getHighEntropyValues:async()=>({architecture:'arm',bitness:'64'})}});
  });
  await page.goto('/'); await observe.locator("#status");
  await observe.locator("#target-options input:checked");
  await observe.locator("#target-mac-arm");
  await observe.locator("#target-wasm");
  await observe.locator("#wasm-column");
  await page.locator('#build-targets summary').click();
  await observe.locator("#target-label-mac-arm");
  await observe.locator("#target-default");
  await observe.locator("#target-options");
  await observe.locator("#target-options input");
  await observe.locator("#target-c");
  await observe.locator("#target-roku");
  await page.locator('#target-mac-arm').uncheck(); await page.locator('#target-linux').check();
  await page.locator('#target-wasm').uncheck();
  await page.reload(); await observe.locator("#status");
  await observe.locator("#target-wasm");
  await observe.locator("#target-linux");
  await observe.locator("#target-mac-arm");
});

test('unknown browser falls back to Windows x64 and unavailable mobile ABI uses WebAssembly',async({observations, page})=>{
  const observe = observations("target_defaults_fallback", page);
  await page.addInitScript(()=>{
    Object.defineProperty(navigator,'platform',{value:''});
    Object.defineProperty(navigator,'userAgent',{value:''});
    Object.defineProperty(navigator,'userAgentData',{value:location.search.includes('mobile') ?
      {platform:'Android',getHighEntropyValues:async()=>({architecture:'arm',bitness:'64'})} : undefined});
  });
  await page.goto('/'); await observe.locator("#status");
  await observe.locator("#target-windows");
  await observe.locator("#target-wasm");
  await observe.locator("#target-options input:checked");
  await observe.locator("#target-options");
  await page.goto('/?mobile'); await observe.locator("#status");
  await observe.locator("#target-options input:checked");
  await observe.locator("#target-wasm");
  await observe.locator("#target-options");
});

test('pre-update saved selections cannot override Windows plus Wasm defaults',async({observations, page})=>{
  const observe = observations("target_defaults_windows", page);
  await page.addInitScript(()=>{
    Object.defineProperty(navigator,'userAgentData',{value:{platform:'Windows',getHighEntropyValues:async()=>({architecture:'x86',bitness:'64'})}});
    localStorage.setItem('tower-build-targets-v1',JSON.stringify({wasm:true,x86:true,arm:false}));
    localStorage.setItem('tower-build-targets-v2',JSON.stringify({wasm:true,windows:true,linux:true,'linux-arm':true,mac:true,'mac-arm':true}));
  });
  await page.goto('/');await observe.locator("#status");
  await observe.locator("#target-options input:checked");
  await observe.locator("#target-wasm");
  await observe.locator("#target-windows");
  await observe.locator("#target-label-windows");
  await observe.locator("#target-default");
  await page.reload();await observe.locator("#status");
  await observe.locator("#target-options input:checked");
  await observe.locator("#target-wasm");
  await observe.locator("#target-windows");
});

test('a single selected native profile fetches no sibling platform runtimes',async({observations, page})=>{
  test.setTimeout(60000);
  const observe = observations("target_defaults_single_runtime", page);
  await page.addInitScript(source => {
    localStorage.setItem('tower-build-targets-v3',JSON.stringify({linux:true}));
    localStorage.setItem('tower-playground-source-v1',source);
  }, readSource('inputs/shared/foundation_inline_print_42.tower'));
  const requests=[];page.on('request',r=>requests.push(r.url()));
  await page.goto('/');
  await observe.locator("#linux-downloads a", {timeout:45000});
  await observe("visible native download columns", page.locator('.execution-column:visible:not(#wasm-disassembly-column):not(#fast-disassembly-column)').filter({has:page.locator('[id$="-downloads"]')}));
  await observe.locator("#linux-column h2");
  await observe("requests", requests.filter(url=>url.includes('/targets/')).map(url=>url.split('/').pop()));
  const download=page.waitForEvent('download');
  await page.locator('#linux-downloads a').click();
  const artifact=await download;
  await observe("suggestedFilename", artifact.suggestedFilename());
  const elf=await readFile(await artifact.path());
  await observe("elf", [...elf.subarray(0,6)]);
  await observe("readUInt16LE", elf.readUInt16LE(18)); // EM_X86_64
  await observe("workers", page.workers().filter(worker=>worker.url().includes('target-worker')));
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await observe.locator("#execution-status");
});
