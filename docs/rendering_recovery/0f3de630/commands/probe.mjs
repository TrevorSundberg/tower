import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import {writeFile} from 'node:fs/promises';
const browser=await chromium.launch({headless:false,executablePath:process.env.CHROMIUM});
try {
  const page=await browser.newPage();
  await page.addInitScript(()=>{
    if(!globalThis.GPUAdapter) return;
    const open=GPUAdapter.prototype.requestDevice;
    GPUAdapter.prototype.requestDevice=function(...args) {
      const {vendor,architecture,description,isFallbackAdapter}=this.info;
      window.selected={vendor,architecture,description,isFallbackAdapter};
      return open.apply(this,args);
    };
  });
  await page.goto(process.argv[2]);
  await page.waitForFunction(()=>document.querySelector('#error')?.textContent || document.querySelector('#frame')?.textContent);
  const observed=await page.evaluate(()=>({secure:isSecureContext,webgpu:!!navigator.gpu,
    adapter:window.selected,frame:document.querySelector('#frame').textContent,error:document.querySelector('#error').textContent}));
  await writeFile(process.argv[3],JSON.stringify(observed,null,2));
} finally { await browser.close(); }
