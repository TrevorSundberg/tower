// Desktop browser/HTTP transport proof. Run from build/shader-route/evidence.
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import assert from 'node:assert/strict';
import {writeFile,readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
const [site, mode] = process.argv.slice(2);
const hardware = mode === 'hardware';
const browser = await chromium.launch({headless:false,executablePath:process.env.CHROMIUM,
  args:hardware ? ['--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist',
    '--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan'] : []});
try {
  const page = await browser.newPage({viewport:{width:1440,height:1000}});
  const fetched = [], errors = [];
  const assetRoot = new URL('shader_indirect/',site);
  const linked = new URL('?flat',assetRoot).href;
  page.on('pageerror',error=>errors.push(error.message));
  page.on('response',response=>{
    if (response.url().startsWith(assetRoot.href)) fetched.push(response);
  });
  await page.goto(site);
  await page.waitForFunction(()=>document.querySelector('#status').textContent.includes('Complete'));
  await page.screenshot({path:new URL('entry-'+mode+'.png',import.meta.url).pathname});
  await page.getByRole('link',{name:'WebGPU indirect draw'}).click();
  assert.equal(page.url(),linked);
  await page.waitForFunction(()=>!!window.indirectReady);
  if (hardware) {
    await page.evaluate(()=>window.indirectReady.then(()=>true));
    await page.locator('#first').selectOption('4');
    await page.waitForFunction(()=>!document.querySelector('#first').disabled);
    await page.locator('#size').selectOption('511x293');
    await page.locator('#clear').click();
    await page.waitForFunction(()=>document.querySelector('#status').textContent==='Completed · 0 vertices · 511 × 293');
    await page.locator('#triangle').click();
    await page.waitForFunction(()=>document.querySelector('#status').textContent==='Completed · 3 vertices · 511 × 293');
  } else {
    await page.waitForFunction(()=>document.querySelector('#status').textContent==='Error: No WebGPU adapter available');
    assert.equal(await page.locator('button:enabled,select:enabled').count(),0);
  }
  const status=await page.getByRole('status').textContent();
  await page.screenshot({path:new URL('navigation-'+mode+'.png',import.meta.url).pathname});
  const resources=[];
  for (const response of fetched) {
    assert.equal(response.status(),200,response.url());
    let name=new URL(response.url()).pathname.slice(assetRoot.pathname.length) || 'index.html';
    const bytes=await response.body();
    assert.deepEqual(bytes,await readFile(new URL('../../../scaffolding/examples/shader_indirect/'+name,import.meta.url)));
    resources.push({url:response.url(),name,sha256:createHash('sha256').update(bytes).digest('hex')});
  }
  assert.deepEqual(errors,[]);
  console.log(JSON.stringify({site,linked,mode,status,webgpu:await page.evaluate(()=>!!navigator.gpu),resources,errors},null,2));
} finally {await browser.close();}
