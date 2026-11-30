// Loopback browser boundary. Run against a disposable export of the candidate.
import assert from 'node:assert/strict';
import {readFile, writeFile, rename, mkdir} from 'node:fs/promises';
import {resolve, join} from 'node:path';
import {pathToFileURL} from 'node:url';
import {execFileSync} from 'node:child_process';
const {chromium} = await import(pathToFileURL(resolve('playground/node_modules/playwright/index.mjs')));
const [dir, out, reference, ...urls] = process.argv.slice(2);
await mkdir(out, {recursive:true});
const log = [], pageErrors = [];
const browser = await chromium.launch({headless:false, executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist',
  '--enable-features=Vulkan','--disable-vulkan-surface','--use-angle=vulkan',
]});
try {
  for (const base of urls) {
    const context = await browser.newContext({viewport:{width:1120,height:800},deviceScaleFactor:1});
    try {
      const page = await context.newPage();
      page.on('console', msg => log.push({console:msg.type(),text:msg.text(),url:page.url()}));
      page.on('requestfailed', req => log.push({failed:req.url(),reason:req.failure()}));
      page.on('pageerror', err => pageErrors.push(String(err)));
      page.on('response', res => log.push({status:res.status(),url:res.url()}));
      await page.goto(base);
      await page.waitForFunction(() => !document.querySelector('#execute')?.disabled);
      const indirect = page.getByRole('link',{name:'WebGPU indirect draw',exact:true});
      assert.equal(await indirect.getAttribute('href'),'./shader_indirect/?flat');
      await indirect.click();
      await page.waitForFunction(() => document.querySelector('#triangle')?.disabled === false);
      assert.equal(page.url(),new URL('./shader_indirect/?flat',base).href);
      assert.equal(await page.getByRole('link',{name:'Uniform color'}).getAttribute('href'),'./');
      await page.goBack();
      const entry = page.getByRole('link',{name:'WebGPU bound vertex colors',exact:true});
      assert.equal(await entry.getAttribute('href'),'./shader_vertex_color/');
      await entry.click();
      assert.equal(page.url(),new URL('shader_vertex_color/',base).href);
      const prefix = new URL(base).pathname === '/' ? 'root' : 'prefix';
      const waitFrame = name => page.waitForFunction(name => {
        if (document.querySelector('#error')?.textContent) throw Error(document.querySelector('#error').textContent);
        return document.querySelector('#frame')?.textContent===name;
      },name);
      await waitFrame('original');
      for (const name of ['swapped','original']) {
        await page.getByRole('button',{name:name==='swapped'?'Swapped':'Original',exact:true}).click();
        await waitFrame(name);
        await page.evaluate(async () => {
          await window.readVertexFrames();
          await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)));
        });
        const path = join(out,prefix+'-'+name+'.png');
        await page.locator('canvas').screenshot({path});
        const pixels = execFileSync('python3',['-c','from PIL import Image; import sys; im=Image.open(sys.argv[1]); assert im.size==(64,32); sys.stdout.buffer.write(im.convert("RGBA").tobytes())',path]);
        assert.deepEqual(pixels,await readFile(join(reference,name+'.rgba')));
      }
      if (prefix==='prefix') {
        const asset=join(dir,'shader_vertex_color/colors.bin');
        await rename(asset,asset+'.held');
        try {
          const cold = await browser.newPage();
          cold.on('pageerror', err => pageErrors.push(String(err)));
          const failed=cold.waitForResponse(r=>r.url()===new URL('shader_vertex_color/colors.bin',base).href && r.status()===404);
          await cold.goto(page.url());
          log.push({missingStatus:(await failed).status()});
          await cold.waitForFunction(()=>document.querySelector('#error')?.textContent.includes('colors.bin returned HTTP 404'));
          assert.equal(await cold.locator('#frame').textContent(),'');
          await cold.screenshot({path:join(out,'missing.png')});
          log.push({missingAsset:await cold.getByRole('alert').textContent()});
          await cold.close();
        } finally { await rename(asset+'.held',asset); }
        await page.reload();
        await waitFrame('original');
      }
    } finally { await context.close(); }
  }
  assert.deepEqual(pageErrors,[]);
} finally {
  await writeFile(join(out,'browser.json'),JSON.stringify({version:browser.version(),pageErrors,log},null,2));
  await browser.close();
}
