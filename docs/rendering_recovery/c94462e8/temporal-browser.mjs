import assert from 'node:assert/strict';
import {spawn} from 'node:child_process';
import {once} from 'node:events';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {chromium, devices, expect} from '../source/playground/node_modules/@playwright/test/index.mjs';
const source = await readFile(new URL('./controls/temporal.tower',import.meta.url),'utf8');
const manifest = JSON.parse(await readFile(new URL('./deployment-manifest.json',import.meta.url),'utf8'));
const server = spawn(process.execPath,['../source/playground/scripts/serve.mjs'],{cwd: new URL('.',import.meta.url),env:{...process.env,HOST:'127.0.0.1',PORT:'0'}});
const exit = once(server,'exit');
let browser;
try {
 const [started] = await once(server.stdout,'data');
 const url = String(started).match(/http:\/\/127\.0\.0\.1:\d+/)[0] + '/';
 browser = await chromium.launch();
 for (const device of ['Desktop Chrome','Pixel 7']) {
  const context = await browser.newContext(devices[device]);
  try {
   const page = await context.newPage();
   const errors = [];
   page.on('pageerror', e => errors.push(e.message));
   await context.addInitScript(source => {
    localStorage.setItem('tower-playground-source-v1',source);
    localStorage.setItem('tower-build-targets-v3',JSON.stringify({wasm:true}));
   },source);
   await page.goto(url);
   try {
    await expect(page.locator('#execution-status')).toHaveText('Finished · backends match',{timeout:90000});
    for (const id of ['execution-output','fast-output','llvm-output']) await expect(page.locator('#'+id)).toHaveText('42\n');
   } catch (e) {
    console.error(await page.locator('body').innerText());
    throw e;
   }
   for (const name of ['library/temporal_history.tower','library/temporal_ranges.tower']) {
    const response = await context.request.get(url+name);
    assert.equal(response.status(),200);
    assert.equal(createHash('sha256').update(await response.body()).digest('hex'),manifest.assets[name]);
   }
   assert.deepEqual(errors,[]);
   console.log(device, browser.version(), 'Graph, Fast, LLVM returned 42; both temporal resource digests matched');
  } finally { await context.close(); }
 }
} finally { try { await browser?.close(); } finally { server.kill(); await exit; } }
