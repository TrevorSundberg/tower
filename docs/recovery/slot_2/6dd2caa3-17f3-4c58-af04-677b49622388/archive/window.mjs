// Browser/UI harness. The retained Tower executable checks the pixel math.
import {execFileSync} from 'node:child_process';
import {readFile,writeFile} from 'node:fs/promises';
import assert from 'node:assert/strict';
import {setTimeout as sleep} from 'node:timers/promises';
const {chromium}=await import(process.env.PLAYWRIGHT);
const [mode,scaleText,out,port]=process.argv.slice(2);
const scale=Number(scaleText);
const log=(kind,value)=>console.log(JSON.stringify({kind,...value}));
const xdo=(...args)=>execFileSync('xdotool',args,{encoding:'utf8'}).trim();
const connect=()=>chromium.connectOverCDP('http://127.0.0.1:'+port);
let browser=await connect();
let page=browser.contexts()[0].pages()[0];
let cdp=await page.context().newCDPSession(page);
const system=await browser.newBrowserCDPSession();
log('version',await system.send('Browser.getVersion'));
await writeFile(out+'/gpu.json',JSON.stringify((await system.send('SystemInfo.getInfo')).gpu,null,2));
page.on('pageerror',e=>log('pageerror',{message:e.message}));
if (mode==='observed'||mode==='diagnostic') await page.addInitScript(diagnostic=>{
  const t=window.obs={pipelines:[],sizes:[],used:[],messages:[],retired:[],submits:0};
  const wrap=(proto,name,call)=>{
    const original=proto[name];
    proto[name]=function(...args){return call.call(this,original,args)};
  };
  wrap(GPUAdapter.prototype,'requestDevice',async function(original,args){
    const keys=['vendor','architecture','device','description','backend','driver','type','isFallbackAdapter'];
    t.adapter=Object.fromEntries(keys.map(k=>[k,this.info[k]]));
    const device=await original.apply(this,args);
    device.addEventListener('uncapturederror',e=>t.messages.push(e.error.message));
    return device;
  });
  wrap(GPUDevice.prototype,'createRenderPipelineAsync',async function(fn,args){
    const pipeline=await fn.apply(this,args); t.pipelines.push(pipeline); return pipeline;
  });
  wrap(GPURenderPassEncoder.prototype,'setPipeline',function(fn,args){t.used.push(t.pipelines.indexOf(args[0]));return fn.apply(this,args)});
  wrap(GPUDevice.prototype,'createBindGroup',function(fn,args){const group=fn.apply(this,args);t.buffer=args[0].entries[0].resource.buffer;return group});
  wrap(GPUCanvasContext.prototype,'configure',function(fn,[desc]){
    t.device=desc.device;
    if(diagnostic) desc={...desc,usage:desc.usage|GPUTextureUsage.COPY_SRC};
    return fn.call(this,desc);
  });
  wrap(GPUCanvasContext.prototype,'getCurrentTexture',function(fn,args){
    const tex=fn.apply(this,args);t.texture=tex;t.sizes.push([tex.width,tex.height,tex.format,tex.usage]);return tex;
  });
  wrap(GPUQueue.prototype,'submit',function(fn,args){
    fn.apply(this,args);t.submits++;
    if(!diagnostic || !t.capture) return;
    t.capture=false;
    const {width,height}=t.texture, pitch=Math.ceil(width*4/256)*256;
    const buffer=t.device.createBuffer({size:pitch*height,usage:GPUBufferUsage.COPY_DST|GPUBufferUsage.MAP_READ});
    const enc=t.device.createCommandEncoder();
    enc.copyTextureToBuffer({texture:t.texture},{buffer,bytesPerRow:pitch},[width,height]);
    fn.call(this,[enc.finish()]);
    t.read=async()=>{
      await buffer.mapAsync(GPUMapMode.READ);
      try{
        const data=new Uint8Array(buffer.getMappedRange());
        let packed='';
        for(let y=0;y<height;y++) packed+=String.fromCharCode(...data.subarray(y*pitch,y*pitch+width*4));
        return {pitch,data:btoa(packed)};
      }finally{buffer.unmap();buffer.destroy()}
    };
  });
  wrap(GPUQueue.prototype,'onSubmittedWorkDone',async function(fn,args){await fn.apply(this,args);t.retired.push('completed')});
  for(const [proto,name,event] of [[GPUCanvasContext.prototype,'unconfigure','unconfigure'],[GPUBuffer.prototype,'destroy','buffer'],[GPUDevice.prototype,'destroy','device']]){
    wrap(proto,name,function(fn,args){const value=fn.apply(this,args);t.retired.push(event);return value});
  }
  document.addEventListener('click',e=>{if(e.target.id==='full')t.gesture=[e.isTrusted,navigator.userActivation.isActive]},true);
},mode==='diagnostic');
await page.goto('http://127.0.0.1:18376/');
await page.waitForFunction(()=>document.querySelector('#error').textContent||document.querySelector('#frame').textContent.includes(' / '));
const err=await page.locator('#error').textContent();
if(err) throw Error(err);
if(mode==='defaults'){log('default-result',{status:await page.locator('#frame').textContent()});await browser.close();process.exit(0)}
if(mode!=='plain'){
 const adapter=await page.evaluate(()=>obs.adapter);log('adapter',adapter);
 assert.match(adapter.description,/RTX 3060/i);assert.match(adapter.backend,/Vulkan/i);assert.equal(adapter.isFallbackAdapter,false);
}
const win=xdo('search','--onlyvisible','--name','Three regions').split('\n').at(-1);
const geometry=()=>({native:xdo('getwindowgeometry','--shell',win),wm:execFileSync('xprop',['-id',win,'_NET_WM_STATE'],{encoding:'utf8'}).trim()});
const ready=async()=>page.waitForFunction(()=>{
 const c=document.querySelector('canvas'),r=c.getBoundingClientRect(),w=Math.round(r.width*devicePixelRatio),h=Math.round(r.height*devicePixelRatio);
 return c.width===w&&c.height===h&&document.querySelector('#frame').textContent.includes(w+' × '+h);
});
const settle=async()=>page.evaluate(async()=>{await new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r)));});
async function capture(tag,color,dpr){
 await ready();await settle();
 // In the plain page, sample the current drawable within the same RAF turn
 // as the scheduled app draw. Install no prototype hooks or init script.
 const sampled=await page.evaluate(({color,diag,plain})=>{
   if(diag)obs.capture=true;
   document.getElementById(color).click();
   if(plain)return new Promise(resolve=>requestAnimationFrame(()=>{
     const tex=document.querySelector('canvas').getContext('webgpu').getCurrentTexture();
     resolve([tex.width,tex.height,tex.format,tex.usage]);
   }));
 },{color,diag:mode==='diagnostic',plain:mode==='plain'});
 await settle();
 const state=await page.evaluate(async()=>{
   const c=document.querySelector('canvas'),ctx=c.getContext('webgpu'),cfg=ctx.getConfiguration();
   await cfg.device.queue.onSubmittedWorkDone();
   const r=c.getBoundingClientRect();
   return {css:[r.x,r.y,r.width,r.height],dpr:devicePixelRatio,viewport:[innerWidth,innerHeight],screen:[screen.width,screen.height],canvas:[c.width,c.height],format:cfg.format,usage:cfg.usage,
     fullscreen:document.fullscreenElement===c,texture:window.obs?.sizes.at(-1),submits:window.obs?.submits,gesture:window.obs?.gesture,queueCompleted:true,status:document.querySelector('#frame').textContent,error:document.querySelector('#error').textContent};
 });
 assert.equal(state.dpr,dpr);assert.equal(state.error,'');
 const prefix=out+'/'+tag+'-'+color;
 const screenshot=Buffer.from((await cdp.send('Page.captureScreenshot',{format:'png',fromSurface:true})).data,'base64');
 await writeFile(prefix+'.png',screenshot);
 if(mode==='plain')state.texture=sampled;
 assert.deepEqual(state.texture.slice(0,2),state.canvas);
 if((tag==='full'||tag==='restored')&&color==='green'){
   execFileSync('python3',['-c','from PIL import ImageGrab; import sys; ImageGrab.grab().save(sys.argv[1])',prefix+'-desktop.png']);
 }
 if(mode==='diagnostic'){
   const read=await page.evaluate(async()=>{const result=await obs.read();obs.read=null;return result});
   await writeFile(prefix+'.texels',Buffer.from(read.data,'base64'));state.rowPitch=read.pitch;
 }
 log('capture',{tag,color,...state,...geometry(),screenshot:[screenshot.readUInt32BE(16),screenshot.readUInt32BE(20)]});
}
async function pair(tag,dpr){for(const color of ['orange','green'])await capture(tag,color,dpr)}
await page.locator('#extent').selectOption('511x293');await ready();
await pair('odd',scale);
if(scale===1 && mode!=='defaults'){
 for(const dpr of [1.5,2,1]){
   if(dpr===1) await cdp.send('Emulation.clearDeviceMetricsOverride');
   else await cdp.send('Emulation.setDeviceMetricsOverride',{width:0,height:0,deviceScaleFactor:dpr,mobile:false});
   await ready();await settle();log('automatic-resize',await page.evaluate(async()=>{
     const c=document.querySelector('canvas'),cfg=c.getContext('webgpu').getConfiguration();
     await cfg.device.queue.onSubmittedWorkDone();
     return {dpr:devicePixelRatio,canvas:[c.width,c.height],lastDrawTexture:window.obs?.sizes.at(-1),submits:window.obs?.submits,status:document.querySelector('#frame').textContent};
   }));await pair('live'+dpr,dpr);
 }
}
await page.locator('#extent').selectOption('720x450');await ready();await pair('large',scale);
await page.locator('#extent').selectOption('511x293');await ready();await settle();
const before=geometry();log('pre-fullscreen',before);
await page.locator('#full').focus();
const point=await page.locator('#full').evaluate(b=>{
 const r=b.getBoundingClientRect();
 return [(screenX+(outerWidth-innerWidth)/2+r.x+r.width/2)*devicePixelRatio,
         (screenY+outerHeight-innerHeight+r.y+r.height/2)*devicePixelRatio].map(Math.round)
});
async function nativeKey(key,full){
 await browser.close();
 xdo('windowactivate','--sync',win);
 if(full){xdo('mousemove',...point.map(String));xdo('click','1')}else{xdo('key',key)}
 for(let i=0;i<100&&geometry().wm.includes('_NET_WM_STATE_FULLSCREEN')!==full;i++)await sleep(50);
 log('key',{key,point,...geometry()});
 browser=await connect();page=browser.contexts()[0].pages()[0];cdp=await page.context().newCDPSession(page);
 log('key-page',await page.evaluate(()=>({active:document.activeElement.id,entered:!!document.fullscreenElement,err:document.getElementById('error').textContent,gesture:window.obs?.gesture})));
 assert.equal(geometry().wm.includes('_NET_WM_STATE_FULLSCREEN'),full);
}
await nativeKey('click',true);
await page.waitForFunction(()=>!!document.fullscreenElement);
await sleep(500);await pair('full',scale);
assert.match(geometry().wm,/_NET_WM_STATE_FULLSCREEN/);
if(mode!=='plain')assert.deepEqual(await page.evaluate(()=>obs.gesture),[true,true]);
await nativeKey('Escape',false);await page.waitForFunction(()=>!document.fullscreenElement);
await sleep(350);await pair('restored',scale);assert.equal(geometry().native,before.native);
if(mode!=='plain'){
 const history=await page.evaluate(()=>({pipelines:obs.pipelines.length,used:obs.used,submits:obs.submits,messages:obs.messages}));
 log('pipelines',history);assert.equal(history.pipelines,1);assert.deepEqual([...new Set(history.used)],[0]);assert.equal(history.used.length,history.submits);assert.deepEqual(history.messages,[]);
 const validation=await page.evaluate(async()=>{
   const dev=obs.device;dev.pushErrorScope('validation');
   dev.createBindGroup({layout:obs.pipelines[0].getBindGroupLayout(0),entries:[{binding:1,resource:{buffer:obs.buffer}}]});
   const error=await dev.popErrorScope();return {name:error?.constructor.name,message:error?.message};
 });
 log('validation',validation);assert.equal(validation.name,'GPUValidationError');
}else{
 const validation=await page.evaluate(async()=>{
   const dev=document.querySelector('canvas').getContext('webgpu').getConfiguration().device;
   dev.pushErrorScope('validation');dev.createBuffer({size:4,usage:0});const err=await dev.popErrorScope();return {name:err?.constructor.name,message:err?.message};
 });
 log('validation',validation);assert.equal(validation.name,'GPUValidationError');
}
await page.evaluate(()=>{if(window.obs)obs.retired=[];dispatchEvent(new PageTransitionEvent('pagehide'))});
await page.waitForFunction(()=>document.querySelector('canvas').getContext('webgpu').getConfiguration()===null);
if(mode!=='plain'){const events=await page.evaluate(()=>obs.retired);log('retired',{events});assert.deepEqual(events,['completed','unconfigure','buffer','device'])}
// Re-open the sealed page module against the existing DOM and presenter module.
await page.evaluate(async()=>{
 window.originalCanvas=document.querySelector('canvas');
 await import('./page.mjs?reattach');
});
await page.waitForFunction(()=>document.querySelector('canvas').getContext('webgpu').getConfiguration()!==null);
await pair('reattached',scale);
const attached=await page.evaluate(()=>({sameCanvas:window.originalCanvas===document.querySelector('canvas'),
 configured:!!originalCanvas.getContext('webgpu').getConfiguration(),used:window.obs?.used.at(-1),pipelines:window.obs?.pipelines.length,messages:window.obs?.messages}));
log('reattached',attached);assert.ok(attached.sameCanvas&&attached.configured);
if(mode!=='plain'){assert.equal(attached.pipelines,2);assert.equal(attached.used,1);assert.deepEqual(attached.messages,[])}
await page.evaluate(()=>dispatchEvent(new PageTransitionEvent('pagehide')));
await page.waitForFunction(()=>document.querySelector('canvas').getContext('webgpu').getConfiguration()===null);
log('result',{passed:true});
await browser.close();
