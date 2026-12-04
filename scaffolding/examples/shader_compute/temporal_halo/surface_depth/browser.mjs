// WebGPU transport. The Tower fixture generates inputs and checks mapped words.
const {chromium} = await import(process.env.PLAYWRIGHT_MODULE ||
  new URL('../../../../../playground/node_modules/playwright/index.mjs', import.meta.url).href);
import {readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';

const [root, shader, url] = process.argv.slice(2);
if (!root || !shader || !url) throw Error('expected fixture directory, WGSL file and loopback origin');
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--use-angle=vulkan',
  '--enable-features=Vulkan','--disable-vulkan-surface','--ignore-gpu-blocklist']});
try {
  const page = await browser.newPage();
  await page.goto(url);
  const code = await readFile(shader, 'utf8');
  const identity = await page.evaluate(async code => {
    const adapter = await navigator.gpu.requestAdapter();
    if (!adapter || adapter.info.isFallbackAdapter !== false) throw Error('Hardware WebGPU adapter required');
    const feature = 'float32-filterable';
    if (!adapter.features.has(feature)) throw Error('Adapter lacks float32-filterable');
    const device = await adapter.requestDevice({requiredFeatures:[feature]});
    device.pushErrorScope('validation');
    const module = device.createShaderModule({code});
    const info = await module.getCompilationInfo();
    if (info.messages.some(m => m.type === 'error')) throw Error(info.messages.map(m=>m.message).join('\n'));
    const pipeline = await device.createComputePipelineAsync({layout:'auto',compute:{module,entryPoint:'main'}});
    const error = await device.popErrorScope();
    if (error) throw Error(error.message);
    // Validate the same sampled binding with an array view and with the feature disabled.
    async function negative(dev, pipe, array) {
      const tex=dev.createTexture({size:[3,3,2], format:'rgba32float', usage:GPUTextureUsage.TEXTURE_BINDING});
      try {
        dev.pushErrorScope('validation');
        dev.createBindGroup({layout:pipe.getBindGroupLayout(3),entries:[
          {binding:612,resource:tex.createView({dimension:'2d',arrayLayerCount:1})},
          {binding:644,resource:tex.createView({dimension:array?'2d-array':'2d',arrayLayerCount:array?2:1})},
          {binding:817,resource:dev.createSampler({minFilter:'linear',magFilter:'linear'})}]});
        const rejected=await dev.popErrorScope();
        if (!rejected) throw Error('Invalid surface binding was accepted');
        return rejected.message;
      } finally { tex.destroy(); }
    }
    const wrongView=await negative(device,pipeline,true);
    const plainAdapter=await navigator.gpu.requestAdapter();
    if (!plainAdapter || plainAdapter.info.device!==adapter.info.device || plainAdapter.info.isFallbackAdapter!==false) throw Error("Default-device adapter changed");
    const plain=await plainAdapter.requestDevice();
    let missingFeature;
    try {
      if (plain.features.has(feature)) throw Error('Expected default device without float32-filterable');
      const unfiltered=await plain.createComputePipelineAsync({layout:'auto',
        compute:{module:plain.createShaderModule({code}),entryPoint:'main'}});
      missingFeature=await negative(plain,unfiltered,false);
    } finally { plain.destroy(); }
    globalThis.surface = {device,pipeline};
    const {vendor,architecture,description,device:id,driver,backend,isFallbackAdapter} = adapter.info;
    return {vendor,architecture,description,id,driver,backend,isFallbackAdapter,enabled:Array.from(device.features),wrongView,missingFeature};
  },code);
  const files = ['scene','depth','optics','front','initial','environment','activity','temporal','frame'];
  const cases = [];
  for (let id=0; id<5; id++) {
    const dir = path.join(root,String(id));
    const data = await Promise.all(files.map(async name=>Array.from(await readFile(path.join(dir,name+'.bin')))));
    const output = await page.evaluate(async data => {
      const {device,pipeline} = globalThis.surface;
      const owned = [];
      try {
        device.pushErrorScope('validation');
        const formats = ['rg11b10ufloat','r32float','rgba32float','rgba32float','rgba32float'];
        const raw = data.map(bytes=>new Uint8Array(bytes));
        const state = new Float32Array(raw[7].buffer);
        const width = state[24], height = state[25];
        const textures = formats.map((format,i)=>{
          const w=i===3?Math.ceil(width/4):width, h=i===3?Math.ceil(height/4):height;
          const layers=i===4?3:1, stride=i<2?4:16;
          if (raw[i].length!==w*h*layers*stride) throw Error('Invalid texture byte length');
          const tex=device.createTexture({format,size:[w,h,layers],usage:GPUTextureUsage.COPY_DST |
            (i===4?GPUTextureUsage.STORAGE_BINDING|GPUTextureUsage.COPY_SRC:GPUTextureUsage.TEXTURE_BINDING)});
          owned.push(tex); device.queue.writeTexture({texture:tex},raw[i],{bytesPerRow:w*stride,rowsPerImage:h},[w,h,layers]);
          return tex;
        });
        const views=textures.map((tex,i)=>tex.createView({dimension:'2d',baseArrayLayer:i===4?1:0,arrayLayerCount:1}));
        const blocks=raw.slice(5).map((bytes,i)=>{
          const buffer=device.createBuffer({size:bytes.length,usage:GPUBufferUsage.COPY_DST|(i===0?GPUBufferUsage.STORAGE:GPUBufferUsage.UNIFORM)});
          owned.push(buffer); device.queue.writeBuffer(buffer,0,bytes); return {buffer};
        });
        const sampler=device.createSampler({magFilter:'linear',minFilter:'linear',mipmapFilter:'linear',
          addressModeU:'clamp-to-edge',addressModeV:'clamp-to-edge',addressModeW:'clamp-to-edge',lodMinClamp:0,lodMaxClamp:0});
        const groups=[[[5,blocks[0]],[22,blocks[1]],[14,blocks[2]],[30,blocks[3]]],
          [[100,views[0]],[164,views[1]],[1,views[4]]],[],[[612,views[2]],[644,views[3]],[817,sampler]]];
        const encoder=device.createCommandEncoder();
        const pass=encoder.beginComputePass(); pass.setPipeline(pipeline);
        groups.forEach((group,i)=>pass.setBindGroup(i,device.createBindGroup({layout:pipeline.getBindGroupLayout(i),
          entries:group.map(([binding,resource])=>({binding,resource}))})));
        pass.dispatchWorkgroups(Math.ceil(width/8),Math.ceil(height/8)); pass.end();
        const pitch=Math.ceil(width*16/256)*256;
        const buffer=device.createBuffer({size:pitch*height*3,usage:GPUBufferUsage.COPY_DST|GPUBufferUsage.MAP_READ});
        owned.push(buffer);
        encoder.copyTextureToBuffer({texture:textures[4]},{buffer,bytesPerRow:pitch,rowsPerImage:height},[width,height,3]);
        device.queue.submit([encoder.finish()]);
        await device.queue.onSubmittedWorkDone();
        const error=await device.popErrorScope();
        if (error) throw Error(error.message);
        await buffer.mapAsync(GPUMapMode.READ);
        const mapped=new Uint8Array(buffer.getMappedRange()), result=new Uint8Array(width*16*height*3);
        for (let row=0; row<height*3; row++) result.set(mapped.subarray(row*pitch,row*pitch+width*16),row*width*16);
        buffer.unmap();
        return Array.from(result);
      } finally { for (const owner of owned.reverse()) owner.destroy(); }
    },data);
    await writeFile(path.join(dir,'webgpu.bin'),Buffer.from(output));
    cases.push({id,queueCompleted:true,mappedBytes:output.length});
  }
  await writeFile(path.join(root,'browser.json'),JSON.stringify({chromium:browser.version(),...identity,cases},null,2)+'\n');
} finally { await browser.close(); }
