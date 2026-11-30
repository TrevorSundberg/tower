const {chromium}=await import(process.env.PWC);
import {execFileSync} from 'node:child_process';
import {writeFile,stat} from 'node:fs/promises';
import {setTimeout as sleep} from 'node:timers/promises';
import assert from 'node:assert/strict';
const [mode,out,port,pid,platform]=process.argv.slice(2);
const log=(kind,value)=>console.log(JSON.stringify({kind,...value}));
let browser=await chromium.connectOverCDP('http://127.0.0.1:'+port);
let page=browser.contexts()[0].pages()[0];
page.setDefaultTimeout(10000);
let cdp=await page.context().newCDPSession(page);
const system=await browser.newBrowserCDPSession();
log('version',await system.send('Browser.getVersion'));
await writeFile(out+'/gpu.json',JSON.stringify((await system.send('SystemInfo.getInfo')).gpu,null,2));
page.on('console',msg=>log('console',{type:msg.type(),message:msg.text()}));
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
const ctl=(command)=>{
 const reply=JSON.parse(execFileSync('swaymsg',['-r',command]));
 log('ipc',{command,reply});
 assert.ok(reply.length&&reply.every(x=>x.success));
};
const ipc=(type)=>JSON.parse(execFileSync('swaymsg',['-r','-t',type]));
const windows=(node)=>[node,...[...(node.nodes||[]),...(node.floating_nodes||[])].flatMap(windows)];
const tree=()=>ipc('get_tree');
function find(){
 if(platform==='x11')return {pid:Number(pid),output:'HEADLESS-1',id:null,fullscreen:0,shell:'x11',root:process.env.DISPLAY};
 for(const o of tree().nodes.filter(x=>x.type==='output')){
   const n=windows(o).find(x=>x.pid===Number(pid)&&x.shell==='xdg_shell');
   if(n)return {output:o.name,id:n.id,pid:n.pid,shell:n.shell,app_id:n.app_id,rect:n.rect,window_rect:n.window_rect,fullscreen:n.fullscreen_mode,focused:n.focused};
 }
 throw Error('missing native browser window pid '+pid);
}
await sleep(1500);
await page.goto('http://127.0.0.1:18376/');
await page.waitForFunction(()=>document.querySelector('#error').textContent||document.querySelector('#frame').textContent.includes(' / '),null,{timeout:25000});
const err=await page.locator('#error').textContent();
const identity=await page.evaluate(()=>{
 const c=document.querySelector('canvas'),cfg=c.getContext('webgpu')?.getConfiguration();
 const info=cfg?.device.adapterInfo;
 return {status:document.querySelector('#frame').textContent,error:document.querySelector('#error').textContent,
 adapter:window.obs?.adapter||Object.fromEntries(['description','vendor','architecture','isFallbackAdapter','backend','driver','type','device'].map(k=>[k,info?.[k]]))};
});
log('adapter',{...identity,...find()});
if(err)throw Error(err);
if(mode==='probe'){await browser.close();process.exit(0)}
const first=find();
const command=s=>ctl('[con_id='+first.id+'] '+s);
if(platform==='wayland'){command('floating enable');command('border none');command('resize set width 1060 px height 820 px');
command('move container to output HEADLESS-1');command('focus');
command('move position 160 px 80 px');}else execFileSync('xdotool',['mousemove','1520','950']);
if(process.env.CLOSE_BANNER==='1'){
 ctl('seat seat0 hide_cursor 0');
 await sleep(2000);
 const height=await page.evaluate(()=>innerHeight);
 execFileSync('grim',['-s','1','-o','HEADLESS-1',out+'/before-close.output.png']);
 ctl('seat seat0 cursor set 1190 195');await sleep(200);execFileSync('bash',['wlrctl.sh','pointer','click']);await sleep(500);ctl('seat seat0 cursor set 1450 900');
 execFileSync('grim',['-s','1','-o','HEADLESS-1',out+'/after-close.output.png']);
 ctl('seat seat0 hide_cursor 100');
 log('close-infobar',{before:height,after:await page.evaluate(()=>innerHeight)});
 assert.ok(await page.evaluate(()=>innerHeight)>height,'browser warning close');
}
const settle=async()=>page.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(r))));
await page.locator('#extent').selectOption('511x293');
const ready=async(dpr,full)=>{
 try{
 await page.waitForFunction(([dpr,full])=>{
 const c=document.querySelector('canvas'),r=c.getBoundingClientRect();
 return devicePixelRatio===dpr&&!!document.fullscreenElement===full&&(full||(r.width===511&&r.height===293))&&
 c.width===Math.round(r.width*dpr)&&c.height===Math.round(r.height*dpr)&&
 document.querySelector('#frame').textContent.includes(c.width+' × '+c.height);
 },[dpr,full],{timeout:10000});
 }catch(e){
 log('refused',{wanted:[dpr,full],...find(),actual:await page.evaluate(()=>({dpr:devicePixelRatio,full:!!document.fullscreenElement,status:document.querySelector('#frame').textContent,error:document.querySelector('#error').textContent,rect:document.querySelector('canvas').getBoundingClientRect().toJSON()}))});
 throw e;
 }
};
async function pair(tag,output,dpr,full=false){
 if(process.env.PARK_POINTER==='1')ctl('seat seat0 cursor set 1450 900');
 await ready(dpr,full);await sleep(Number(process.env.SETTLE_MS||500));
 for(const color of ['orange','green']){
   const sampled=await page.evaluate(({color,diag})=>{
     if(diag)obs.capture=true;
     document.getElementById(color).click();
   },{color,diag:mode==='diagnostic'});
   await settle();
   const state=await page.evaluate(async()=>{
     const c=document.querySelector('canvas'),cfg=c.getContext('webgpu').getConfiguration();
     await cfg.device.queue.onSubmittedWorkDone();
     const r=c.getBoundingClientRect();
     return {css:[r.x,r.y,r.width,r.height],dpr:devicePixelRatio,viewport:[innerWidth,innerHeight],outer:[outerWidth,outerHeight],screenXY:[screenX,screenY],screen:[screen.width,screen.height],canvas:[c.width,c.height],format:cfg.format,usage:cfg.usage,fullscreen:document.fullscreenElement===c,texture:window.obs?.sizes.at(-1),submits:window.obs?.submits,queueCompleted:true,status:document.querySelector('#frame').textContent,error:document.querySelector('#error').textContent};
   });
   state.texture=sampled||state.texture;
   if(state.texture)assert.deepEqual(state.texture.slice(0,2),state.canvas);assert.equal(state.error,'');
   assert.equal(state.fullscreen,full);assert.equal(state.dpr,dpr);
   const geo=find();assert.equal(geo.id,first.id);assert.equal(geo.output,output);
   assert.equal(Boolean(geo.fullscreen),full);
   const prefix=out+'/'+tag+'-'+color;
   const ss=Buffer.from((await cdp.send('Page.captureScreenshot',{format:'png',fromSurface:true})).data,'base64');
   await writeFile(prefix+'.png',ss);
   if(platform==='x11')execFileSync('python3',['-c','from PIL import ImageGrab; import sys; ImageGrab.grab(xdisplay=":123").save(sys.argv[1])',prefix+'.output.png']);else execFileSync('grim',['-s',String(dpr),'-o',output,prefix+'.output.png']);
   if(mode==='diagnostic'){
     const read=await page.evaluate(async()=>{const r=await obs.read();obs.read=null;return r});
     await writeFile(prefix+'.texels',Buffer.from(read.data,'base64'));state.rowPitch=read.pitch;
     const snapshot=await page.evaluate(()=>document.querySelector('canvas').toDataURL());
     await writeFile(prefix+'.canvas.png',Buffer.from(snapshot.split(',')[1],'base64'));
   }
   log('capture',{tag,color,...state,geo,wlBytes:(await stat(out+'/browser.log')).size,screenshot:[ss.readUInt32BE(16),ss.readUInt32BE(20)]});
 }
}
if(platform==='wayland')await writeFile(out+'/outputs.json',JSON.stringify(ipc('get_outputs'),null,2));
if(mode==='diagnostic'){
 await page.evaluate(async()=>{
   const color='#1464b4';
   const dev=document.querySelector('canvas').getContext('webgpu').getConfiguration().device;
   let index=0;
   for(const kind of ['css','2d','webgpu']){
     const e=document.createElement(kind==='css'?'div':'canvas'); e.id='probe-'+kind;
     e.style.cssText='position:fixed;left:'+(32+96*index++)+'px;top:550px;width:64px;height:64px;background:'+color;
     document.body.appendChild(e);
     if(kind==='css')continue;
     e.style.background='transparent';
     e.width=e.height=64;
     if(kind==='2d'){const ctx=e.getContext('2d');ctx.fillStyle=color;ctx.fillRect(0,0,64,64);}
     else{
       const ctx=e.getContext('webgpu'),format=navigator.gpu.getPreferredCanvasFormat();
       ctx.configure({device:dev,format,usage:GPUTextureUsage.RENDER_ATTACHMENT,alphaMode:'opaque'});
       const draw=()=>{
         const enc=dev.createCommandEncoder();
         const pass=enc.beginRenderPass({colorAttachments:[{view:ctx.getCurrentTexture().createView(),loadOp:'clear',storeOp:'store',clearValue:[20/255,100/255,180/255,1]}]});
         pass.end();dev.queue.submit([enc.finish()]);
       };
       draw(); window.solidDraw=draw;
     }
   }
 });
}

await pair('A','HEADLESS-1',1);
if(mode==='continuous'){
 await page.evaluate(()=>{
   function draw(){document.querySelector('button[aria-pressed="true"]').click();requestAnimationFrame(draw)}
   requestAnimationFrame(draw);
 });
 await pair('live','HEADLESS-1',1);
}
if(mode==='matrix'){
 const res=execFileSync('bash',['analyze.sh',out.split('/').at(-1)],{cwd:out+'/..',encoding:'utf8'});
 await writeFile(out+'/initial.tsv',res);
 const rows=res.trim().split('\n').slice(1).map(r=>r.split('\t'));
 assert.equal(rows.length,4);assert.ok(rows.every(r=>r[9]==='255'&&r[10]==='255'&&r[12]==='0'),'1x visible gate');
}
async function finalInfo(){
 const session=await browser.newBrowserCDPSession();
 await writeFile(out+'/system-final.json',JSON.stringify(await session.send('SystemInfo.getInfo'),null,2));
 const gpuPage=await browser.contexts()[0].newPage();
 await gpuPage.goto('chrome://gpu/');
 await gpuPage.waitForFunction(()=>document.querySelector('info-view')?.shadowRoot);
 await sleep(500);
 await writeFile(out+'/chrome-gpu.txt',await gpuPage.evaluate(()=>Array.from(document.querySelector('info-view').shadowRoot.children,e=>e.innerText||'').join('\n')));
}
if(mode!=='matrix'){await finalInfo();await browser.close();process.exit(0)}
command('move container to output HEADLESS-2');command('focus');command('move absolute position 1760 px 208 px');
await pair('B','HEADLESS-2',1.5);
await page.locator('#full').focus();
async function key(name,full){
 const click=full && process.env.CLOSE_BANNER==='1';
 let location;
 if(click){
   const geo=find().rect;
   location=await page.evaluate(({x,y,height})=>{
     const r=document.querySelector('#full').getBoundingClientRect();
     return [Math.round(x+r.x+r.width/2),Math.round(y+height-innerHeight+r.y+r.height/2)];
   },geo);
 }
 await browser.close();
 if(click){
   ctl('seat seat0 cursor set '+location.join(' '));await sleep(120);
   execFileSync('bash',['wlrctl.sh','pointer','click']);await sleep(200);
   ctl('seat seat0 cursor set 1450 900');
 }else execFileSync('wtype',['-s','200','-M','shift','-s','200','-m','shift','-s','200','-P',name,'-s','70','-p',name,'-s','150']);
 for(let i=0;i<40&&Boolean(find().fullscreen)!==full;i++)await sleep(50);
 log('key',{name,delivered:click?'native pointer on Fullscreen button':name,wanted:full,geo:find()});
 browser=await chromium.connectOverCDP('http://127.0.0.1:'+port);
 page=browser.contexts()[0].pages()[0];cdp=await page.context().newCDPSession(page);
}
await key('Return',true);
await pair('full','HEADLESS-2',1.5,true);
await key('Escape',false);
await pair('restored','HEADLESS-2',1.5);
const old=await page.evaluate(()=>document.querySelector('canvas').getBoundingClientRect().y*devicePixelRatio);
if(Math.abs(Math.round(old)-old)>0.01){
 const handle=await page.addStyleTag({content:'main {margin-top:25px}'});
 await pair('aligned','HEADLESS-2',1.5);
 await handle.evaluate(n=>n.remove());
}
command('move container to output HEADLESS-1');command('focus');command('move absolute position 160 px 80 px');
await pair('returned','HEADLESS-1',1);
if(mode==='diagnostic')log('history',await page.evaluate(()=>({pipelines:obs.pipelines.length,submits:obs.submits,messages:obs.messages})));
await finalInfo();log('completed',{mode});
await browser.close();
