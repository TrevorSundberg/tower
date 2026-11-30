import {chromium,devices} from '../../../playground/node_modules/playwright/index.mjs';
import assert from 'node:assert/strict';
const browser=await chromium.launch();
try {
  const page=await browser.newPage({...devices['Pixel 7'],viewport:{width:393,height:851}});
  await page.goto(process.argv[2]);
  await page.locator('#project-kind').selectOption('tower:compiler');
  await page.waitForFunction(()=>document.querySelector('#status').textContent.includes('Complete'));
  const selector=['.project-panel','#file-tree','.shader-example:last-child'];
  const measure=()=>page.evaluate(sels=>sels.map(s=>{
    const el=document.querySelector(s);
    return [s,el.clientHeight,el.scrollHeight,el.getBoundingClientRect().bottom];
  }),selector);
  const before=await measure();
  const link=page.getByRole('link',{name:'WebGPU bound vertex colors'});
  await page.addStyleTag({content:'.project-panel{overflow:auto}#file-tree{min-height:3.5rem}'});
  const after=await measure();
  await link.scrollIntoViewIfNeeded();
  const scrolled=await measure();
  console.log(JSON.stringify({before,after,scrolled}));
  assert.ok(after[1][1]>40);
  await link.click();
  assert.equal(new URL(page.url()).pathname,'/tower/shader_vertex_color/');
} finally {await browser.close();}
