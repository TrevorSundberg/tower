import {readFile} from 'node:fs/promises';
import { test, expect } from './failure-diagnostics.mjs';
test.use({ storageState: { cookies: [], origins: [] } });

test('fresh Mac hints select its platform plus Wasm and preserve subsequent native choices', {tag:'@desktop-only'}, async({page})=>{
  await page.addInitScript(()=>{
    Object.defineProperty(navigator,'platform',{value:'MacIntel'});
    Object.defineProperty(navigator,'userAgentData',{value:{platform:'macOS',getHighEntropyValues:async()=>({architecture:'arm',bitness:'64'})}});
  });
  await page.goto('/playground/'); await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#target-options input:checked')).toHaveCount(4);
  await expect(page.locator('#target-mac-arm')).toBeChecked();
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#wasm-column')).toBeVisible();
  await page.locator('#build-targets summary').click();
  await expect(page.locator('#target-label-mac-arm')).toContainText('macOS ARM64 (detected)');
  await expect(page.locator('#target-default')).toHaveCount(0);
  await expect(page.locator('#target-options')).toContainText('arm64-apple-macos11');
  await expect(page.locator('#target-options input')).toHaveCount(10);
  await expect(page.locator('#target-c')).not.toBeChecked();
  await expect(page.locator('#target-roku')).not.toBeChecked();
  await page.locator('#target-mac-arm').uncheck(); await page.locator('#target-linux').check();
  await page.locator('#target-wasm').uncheck();
  await page.reload(); await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#target-linux')).toBeChecked();
  await expect(page.locator('#target-mac-arm')).not.toBeChecked();
});

test('unknown browser falls back to Windows x64 and unavailable mobile ABI uses WebAssembly', {tag:'@mobile-only'}, async({page})=>{
  await page.addInitScript(()=>{
    Object.defineProperty(navigator,'platform',{value:''});
    Object.defineProperty(navigator,'userAgent',{value:''});
    Object.defineProperty(navigator,'userAgentData',{value:location.search.includes('mobile') ?
      {platform:'Android',getHighEntropyValues:async()=>({architecture:'arm',bitness:'64'})} : undefined});
  });
  await page.goto('/playground/'); await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#target-windows')).toBeChecked();
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#target-options input:checked')).toHaveCount(4);
  await expect(page.locator('#target-options')).not.toContainText('(detected)');
  await page.goto('/playground/?mobile'); await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#target-options input:checked')).toHaveCount(3);
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#target-options')).not.toContainText('(detected)');
});

test('pre-update saved selections cannot override Windows plus Wasm defaults', {tag:'@mobile-only'}, async({page})=>{
  await page.addInitScript(()=>{
    Object.defineProperty(navigator,'userAgentData',{value:{platform:'Windows',getHighEntropyValues:async()=>({architecture:'x86',bitness:'64'})}});
    localStorage.setItem('tower-build-targets-v1',JSON.stringify({wasm:true,x86:true,arm:false}));
    localStorage.setItem('tower-build-targets-v2',JSON.stringify({wasm:true,windows:true,linux:true,'linux-arm':true,mac:true,'mac-arm':true}));
  });
  await page.goto('/playground/');await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#target-options input:checked')).toHaveCount(4);
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#target-windows')).toBeChecked();
  await expect(page.locator('#target-label-windows')).toContainText('Windows x64 (detected)');
  await expect(page.locator('#target-default')).toHaveCount(0);
  await page.reload();await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#target-options input:checked')).toHaveCount(4);
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#target-windows')).toBeChecked();
});

test('a single selected native profile fetches no sibling platform runtimes', {tag:'@desktop-only'}, async({page})=>{
  test.setTimeout(60000);
  await page.addInitScript(()=>{
    localStorage.setItem('tower-build-targets-v3',JSON.stringify({linux:true}));
    localStorage.setItem('tower-playground-source-v1','import foundation; print(42);');
  });
  const requests=[];page.on('request',r=>requests.push(r.url()));
  await page.goto('/playground/');
  await expect(page.locator('#linux-downloads a')).toHaveCount(1,{timeout:45000});
  await expect(page.locator('.execution-column:visible:not(#wasm-disassembly-column):not(#fast-disassembly-column)').filter({has:page.locator('[id$="-downloads"]')})).toHaveCount(1);
  await expect(page.locator('#linux-column h2')).toHaveText('Linux x64 disassembly');
  expect(requests.filter(url=>url.includes('/targets/')).map(url=>url.split('/').pop())).toEqual(['x86_64-unknown-linux-gnu-runtime.o']);
  const download=page.waitForEvent('download');
  await page.locator('#linux-downloads a').click();
  const artifact=await download;
  expect(artifact.suggestedFilename()).toMatch(/-linux\.elf$/);
  const elf=await readFile(await artifact.path());
  expect([...elf.subarray(0,6)]).toEqual([0x7f,0x45,0x4c,0x46,2,1]);
  expect(elf.readUInt16LE(18)).toBe(62); // EM_X86_64
  expect(page.workers().filter(worker=>worker.url().includes('target-worker'))).toHaveLength(1);
  await expect(page.locator('#execution-output')).toHaveText('42\n');
  await expect(page.locator('#llvm-output')).toHaveText('42\n');
  await expect(page.locator('#execution-status')).toContainText('backends match');
});
