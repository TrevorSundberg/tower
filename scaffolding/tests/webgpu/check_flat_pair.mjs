// WebIDL boundary for an application-owned device. Each run reads the same
// indirect command and attachment back after the submitted work completes.
import {openBorrowedGraphics} from '../../../playground/src/graphics-imports.mjs';

function equal(actual, expected, what) {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) throw Error(what + ': ' + JSON.stringify(actual));
}

export async function checkFlatPair(root, mismatchVertex, edited) {
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter || adapter.info.isFallbackAdapter) throw Error('hardware adapter required');
  const device = await adapter.requestDevice();
  const text = async url => {
    const response = await fetch(url);
    if (!response.ok) throw Error(url + ' ' + response.status);
    return response.text();
  };
  const module = async code => {
    const m = device.createShaderModule({code});
    const info = await m.getCompilationInfo();
    equal(info.messages.filter(msg => msg.type === 'error').map(msg => msg.message), [], 'shader diagnostics');
    return m;
  };
  const vertex = await text(root + '/vertex.wgsl'), fragment = await text(root + '/fragment.wgsl');
  const vs = await module(vertex), fs = await module(fragment);
  const descriptor = (v, f, ve, fe) => ({layout:'auto', vertex:{module:v,entryPoint:ve},
    fragment:{module:f,entryPoint:fe,targets:[{format:'rgba8unorm'}]}, primitive:{topology:'triangle-list'}});
  await device.createRenderPipelineAsync(descriptor(vs,fs,'vs','fs'));
  let mismatch;
  try { await device.createRenderPipelineAsync(descriptor(await module(await text(mismatchVertex)),fs,'vs','fs')); }
  catch (e) { mismatch = e.message; }
  if (!mismatch || !/location|inter.stage/i.test(mismatch)) throw Error('missing location rejection: ' + mismatch);

  const refVertex = await module(await text(new URL('caller_indexed.wgsl', import.meta.url)));
  const refFragment = await module(await text(new URL('flat_reference.wgsl', import.meta.url)));
  const reference = await device.createRenderPipelineAsync(descriptor(refVertex,refFragment,'vertex_main',edited ? 'edited' : 'stock'));
  const program = await WebAssembly.compileStreaming(fetch(root + '/pair.wasm'));
  const capture = [];
  const sources = new WeakMap();
  const createModule = GPUDevice.prototype.createShaderModule;
  const createPipeline = GPUDevice.prototype.createRenderPipeline;
  GPUDevice.prototype.createShaderModule = function(d) {
    const m = createModule.call(this,d);
    sources.set(m,d.code);
    return m;
  };
  GPUDevice.prototype.createRenderPipeline = function(d) {
    equal([sources.get(d.vertex.module),sources.get(d.fragment.module)], [vertex,fragment], 'pipeline module bytes');
    equal([d.vertex.entryPoint,d.fragment.entryPoint],['vs','fs'],'device entries');
    capture.push({vertexEntry:d.vertex.entryPoint,fragmentEntry:d.fragment.entryPoint});
    return createPipeline.call(this,d);
  };
  const runs = [];
  try {
    for (const [name, indices, base, green] of [
      ['negative',[3,7,8,0],-3,false], ['rotate',[7,8,3,0],-3,true], ['high',[3,7,8,0],65533,true]
    ]) {
      for (const guest of [false,true]) {
        device.pushErrorScope('validation');
        const words = [3,1,0,base,0];
        const buffer = (size, usage) => device.createBuffer({size,usage});
        const idx = buffer(8,GPUBufferUsage.INDEX|GPUBufferUsage.COPY_DST);
        const indirect = buffer(20,GPUBufferUsage.INDIRECT|GPUBufferUsage.COPY_DST|GPUBufferUsage.COPY_SRC);
        const dst = buffer(532,GPUBufferUsage.COPY_DST|GPUBufferUsage.MAP_READ);
        device.queue.writeBuffer(idx,0,new Uint16Array(indices));
        device.queue.writeBuffer(indirect,0,new Int32Array(words));
        const texture = device.createTexture({size:[2,2],format:'rgba8unorm',usage:GPUTextureUsage.RENDER_ATTACHMENT|GPUTextureUsage.COPY_SRC});
        const view = texture.createView(), encoder = device.createCommandEncoder();
        let lease, drain;
        if (guest) {
          const session = await openBorrowedGraphics(device);
          let exports;
          const memory = () => new Uint8Array(exports.memory.buffer);
          const env = Object.fromEntries(Object.entries(session.imports).map(([key,method]) => [key,method.wasm ?? ((...a) => method({memory},...a))]));
          exports = (await WebAssembly.instantiate(program,{env,tower:{trap:() => { throw Error('Tower trap'); }}})).exports;
          exports.tower_main();
          lease = session.openRecording(encoder,view);
          exports.append_pair(lease.handle,session.borrow(idx),session.borrow(indirect));
          drain = session.finish(false);
        } else {
          const pass = encoder.beginRenderPass({colorAttachments:[{view,loadOp:'clear',clearValue:[0,0,0,0],storeOp:'store'}]});
          pass.setPipeline(reference);
          pass.setIndexBuffer(idx,'uint16');
          pass.drawIndexedIndirect(indirect,0);
          pass.end();
        }
        encoder.copyTextureToBuffer({texture},{buffer:dst,bytesPerRow:256},[2,2]);
        encoder.copyBufferToBuffer(indirect,0,dst,512,20);
        device.queue.submit([encoder.finish()]);
        await (lease ? lease.submitted() : device.queue.onSubmittedWorkDone());
        await drain;
        await dst.mapAsync(GPUMapMode.READ);
        const mapped = dst.getMappedRange();
        const pixels = [...new Uint8Array(mapped,0,8),...new Uint8Array(mapped,256,8)];
        const args = [...new Int32Array(mapped,512,5)];
        dst.unmap();
        const error = await device.popErrorScope();
        if (error) throw Error(error.message);
        const expected = [green ? 0 : 255,green ? 255 : 0,edited && !green ? 255 : 0,64];
        equal(pixels,Array(4).fill(expected).flat(),'flat pixel ' + name);
        equal(args,words,'indirect buffer');
        runs.push({name,guest,indices,completed:true,args,pixels});
        dst.destroy(); indirect.destroy(); idx.destroy(); texture.destroy();
      }
    }
    equal(capture.length,3,'guest pipeline count');
    const hash = async source => Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',new TextEncoder().encode(source))), b => b.toString(16).padStart(2,'0')).join('');
    return {runs,mismatch,capture,vertex:await hash(vertex),fragment:await hash(fragment),
      adapter:Object.fromEntries(['vendor','architecture','device','description','isFallbackAdapter'].map(k => [k,adapter.info[k]])),
      maxInterStageShaderVariables:device.limits.maxInterStageShaderVariables};
  } finally {
    GPUDevice.prototype.createShaderModule = createModule;
    GPUDevice.prototype.createRenderPipeline = createPipeline;
    device.destroy();
  }
}
