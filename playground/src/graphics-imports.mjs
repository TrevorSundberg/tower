import {decodeBytes} from './host-bytes.mjs';

const decoder = new TextDecoder('utf-8', {fatal:true});
const streamBytes = 4 * Uint32Array.BYTES_PER_ELEMENT;

function bytes(context, pointer, size) {
  const memory = context.memory(), start = Number(pointer);
  if (!Number.isSafeInteger(start) || start <= 0 || !Number.isSafeInteger(size) ||
      size < 0 || size > memory.byteLength - start) throw Error('GPU input is outside guest memory');
  return memory.subarray(start, start + size);
}

function string(context, pointer) {
  const memory = context.memory(), start = Number(pointer);
  bytes(context, pointer, 1);
  const range = memory.subarray(start, start + 3073);
  const end = range.indexOf(0);
  if (end <= 0) throw Error('Expected a nonempty NUL-terminated GPU asset or entry point');
  return decodeBytes(decoder,range.subarray(0,end));
}

function integer(value) {
  const n = Number(value);
  if (!Number.isSafeInteger(n) || n < 0) throw Error('GPU argument exceeds browser integer precision');
  return n;
}

const formats = [null, 'rgba8unorm'];
const vertexFormats = [null, 'sint16x2', 'uint32', 'float32'];
const topologies = [null, 'triangle-list'];
function translate(table, index) {
  if (!table[index]) throw Error('Unsupported GPU descriptor value ' + index);
  return table[index];
}

export function graphicsEntry(files, entry) {
  // A separate root preserves the path and offsets of every editable module.
  let path = 'browser_entry.tower';
  while (files.some(file => file.path === path)) path = '_' + path;
  return {path, text:'import tower; import library.graphics.providers.webgpu_browser as provider; import ' +
    JSON.stringify(entry) + ' as application;'};
}

export async function openGraphics(compiledShaders) {
  const adapter = await navigator.gpu?.requestAdapter();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  const requiredFeatures = adapter.features.has('indirect-first-instance') ? ['indirect-first-instance'] : [];
  const device = await adapter.requestDevice({requiredFeatures});
  const shaders = new Map(), requests = new Map(), pipelines = new Map(), pending = new Set();
  let selectedCompute;
  let objects = new Map();
  const stageVaryings = new WeakMap(), moduleChecks = new WeakMap();
  const pendingReads = [], buffers = [];
  const newFrame = () => ({reads:new Map(), count:0});
  let current = newFrame(), presented;
  const queue = device.queue;
  let framePointer, frameHandle, asynchronousError;
  let next = 1, canvas, bitmap, submitted = false, lost;
  device.lost.then(info => { lost = Error('WebGPU device lost: ' + (info.message || info.reason)); });
  function handle(object, owner = objects) {
    const id = next++;
    owner.set(id, object);
    return id;
  }
  const deviceId = handle(device);
  function get(id, owner = objects) {
    const object = owner.get(Number(id));
    if (!object) throw Error('Invalid or expired WebGPU handle');
    return object;
  }
  const byteImports = new Map();
  try {
    for (const {path,wgsl,varyings,declaration,symbol,stage,copyBytes} of compiledShaders) {
      if (declaration) {
        selectedCompute = new TextEncoder().encode(wgsl);
        continue;
      }
      if (symbol && (stage === 'compute' || copyBytes)) {
        byteImports.set(symbol, new TextEncoder().encode(wgsl));
        continue;
      }
      device.pushErrorScope('validation');
      let module, error;
      try { module = device.createShaderModule({label:path, code:wgsl}); }
      finally { error = await device.popErrorScope(); }
      if (varyings) stageVaryings.set(module,new Map(varyings));
      const info = await module.getCompilationInfo();
      const messages = info.messages.filter(m => m.type === 'error');
      shaders.set(path, {module, error:messages.map(m => path + ':' + m.lineNum + ':' + m.linePos + ' ' + m.message).join('\n') || error?.message});
    }
  } catch (error) { device.destroy(); throw error; }
  function pushScopes() {
    device.pushErrorScope('out-of-memory');
    device.pushErrorScope('internal');
    device.pushErrorScope('validation');
  }
  const popScopes = () => Promise.all([device.popErrorScope(),device.popErrorScope(),device.popErrorScope()]);
  pushScopes();
  function renderDescriptor(ctx,layout,vs,ve,fs,fe,format,topology,ptr,count) {
    const vertex = {module:vs,entryPoint:string(ctx,ve),buffers:[]};
    const fragment = {module:fs,entryPoint:string(ctx,fe),targets:[{format:translate(formats,format)}]};
    const output = stageVaryings.get(vertex.module)?.get(vertex.entryPoint);
    const input = stageVaryings.get(fragment.module)?.get(fragment.entryPoint);
    if (input !== undefined && output !== undefined && input !== 'none' && input !== output)
      throw Error('Incompatible stage varying: '+vertex.entryPoint+' outputs '+output+', '+fragment.entryPoint+' requires '+input);
    if (Number(count)) {
      const source = bytes(ctx,ptr,integer(count)*streamBytes);
      const view = new DataView(source.buffer,source.byteOffset,source.byteLength);
      for (let i = 0; i < source.length; i += streamBytes) {
        vertex.buffers.push({arrayStride:view.getUint32(i+12,true), attributes:[{format:translate(vertexFormats,view.getUint32(i,true)),
          shaderLocation:view.getUint32(i+4,true),offset:view.getUint32(i+8,true)}]});
      }
    }
    return {layout:layout ? get(layout) : 'auto',vertex,fragment,
      primitive:{topology:translate(topologies,topology)}};
  }
  function inspect(id, action) {
    const buffer = get(id);
    const {reads} = current;
    if (!reads.has(buffer)) reads.set(buffer, []);
    reads.get(buffer).push(action);
  }
  // Handle/scalar calls can use the guest's native Wasm signature directly.
  // The interpreter calls the same thunk after decoding its typed arguments.
  const raw = wasm => ({wasm});
  const bind = raw((device, layout, binding, buffer, offset, size) => handle(get(device).createBindGroup({
    layout:get(layout), entries:[{binding, resource:{buffer:get(buffer), offset:integer(offset), size:integer(size)}}]})));
  const layout = raw((id,index) => handle((pipelines.get(Number(id)) ?? get(id)).getBindGroupLayout(index)));
  const group = raw((pass, index, group) => get(pass).setBindGroup(index, get(group)));
  const pipeline = raw((pass,id) => {
    const resident = pipelines.get(Number(id));
    get(pass).setPipeline(resident ?? get(id));
    if (resident) (current.pipelines ??= new Set()).add(resident);
  });
  const end = raw(pass => get(pass).end());
  function track(promise) {
    const done = promise.catch(error => { asynchronousError ??= error; });
    pending.add(done);
    done.then(() => pending.delete(done));
  }
  // Build the descriptor synchronously, while the guest arguments are live.
  function requestPipeline(create, modules) {
    const request = {};
    async function build() {
      let pipeline;
      try { pipeline = await create(); }
      finally {
        const errors = await Promise.all(modules.map(module => moduleChecks.get(module)));
        const error = errors.find(Boolean);
        if (error) throw Error(error.message);
      }
      request.pipeline = pipeline;
    }
    track(build().catch(error => { request.error = error.message || String(error); }));
    return handle(request,requests);
  }
  function copyCode(code, ctx, pointer, capacity, kind) {
    if (!code) throw Error('Missing compiled compute declaration');
    const size = integer(capacity);
    if (size) {
      if (size < code.length) throw Error(kind + ' code exceeds guest buffer');
      bytes(ctx,pointer,code.length).set(code);
    }
    return code.length;
  }
  const imports = {
    browser_attach_frame:raw((pointer,encoder) => {
      if (framePointer) throw Error('GPU frame is already open');
      framePointer = pointer; frameHandle = encoder;
      return frameHandle;
    }),
    browser_frame:raw(handle => {
      if (!framePointer || handle !== frameHandle) throw Error('Invalid or expired GPU frame');
      return framePointer;
    }),
    browser_frame_error(ctx,ptr) { throw Error(string(ctx,ptr)); },
    browser_device:raw(() => deviceId),
    browser_compute_code(ctx, pointer, capacity) {
      return copyCode(selectedCompute,ctx,pointer,capacity,'Compute');
    },
    browser_shader_asset(ctx, pointer) {
      const path = string(ctx,pointer) + '.wgsl', asset = shaders.get(path);
      if (!asset) throw Error('Missing project shader ' + path);
      if (asset.error) throw Error(asset.error);
      return handle(asset.module);
    },
    browser_surface:raw((id,width,height,format,usage) => {
      canvas = new OffscreenCanvas(width,height);
      const context = canvas.getContext('webgpu');
      context.configure({device:get(id), format:translate(formats,format), usage, alphaMode:'opaque'});
      return handle(context.getCurrentTexture());
    }),
    browser_capture:raw(() => {
      if (!canvas && !current.submitted) throw Error('Compute batch finished without queue submission');
      const image = canvas?.transferToImageBitmap();
      canvas = undefined;
      bitmap?.close();
      bitmap = image;
      presented = current;
      if (current.reads.size) pendingReads.push(current);
      if (current.pipelines) {
        // Expire guest handles now. Retain submitted generations and their
        // frame resources until this specific submission has finished.
        const frameObjects = objects, frame = current, owned = buffers.splice(0);
        objects = new Map();
        const retire = () => {
          for (const buffer of owned) if (!frame.reads.has(buffer)) buffer.destroy();
          frame.pipelines.clear();
          frameObjects.clear();
        };
        track(queue.onSubmittedWorkDone().finally(retire));
      } else {
        for (const buffer of buffers) if (!current.reads.has(buffer)) buffer.destroy();
        buffers.length = 0;
        objects.clear();
      }
      current = newFrame();
      framePointer = frameHandle = undefined;
      objects.set(deviceId,device);
    }),
    webgpu_device_texture:raw((id,width,height,format,usage) => handle(get(id).createTexture({
      size:{width,height},format:translate(formats,format),usage}))),
    webgpu_texture_view:raw(id => handle(get(id).createView())),
    webgpu_device_encoder:raw(id => handle(get(id).createCommandEncoder())),
    webgpu_device_buffer:raw((id,usage,size,mapped) => {
      const buffer = get(id).createBuffer({size:integer(size),usage,mappedAtCreation:!!mapped});
      buffers.push(buffer);
      return handle(buffer);
    }),
    webgpu_buffer_write_mapped(ctx,id,source,size) { new Uint8Array(get(id).getMappedRange()).set(bytes(ctx,source,integer(size))); },
    webgpu_buffer_unmap:raw(id => get(id).unmap()),
    webgpu_device_compute_pipeline(ctx,id,layout,shader,entry) {
      return handle(get(id).createComputePipeline({layout:layout ? get(layout) : 'auto',compute:{module:get(shader),entryPoint:string(ctx,entry)}}));
    },
    webgpu_device_render_pipeline(ctx,id,layout,vs,ve,fs,fe,...args) {
      return handle(get(id).createRenderPipeline(renderDescriptor(ctx,layout,get(vs),ve,get(fs),fe,...args)));
    },
    webgpu_device_shader_module(ctx,id,ptr,size) {
      const device = get(id), source = bytes(ctx,ptr,integer(size));
      let code;
      try { code = decodeBytes(decoder,source); }
      catch (error) { if (error instanceof TypeError) return 0; throw error; }
      device.pushErrorScope('validation');
      let module;
      try { module = device.createShaderModule({code}); }
      finally {
        const validation = device.popErrorScope();
        if (module) moduleChecks.set(module,validation);
      }
      return handle(module);
    },
    webgpu_request_pipeline(ctx,id,vs,ve,fs,fe,format,topology,ptr,count) {
      const vertex = get(vs), fragment = get(fs), device = get(id);
      return requestPipeline(() => device.createRenderPipelineAsync(
        renderDescriptor(ctx,0,vertex,ve,fragment,fe,format,topology,ptr,count)), [vertex,fragment]);
    },
    webgpu_request_compute:raw((device,shader) => {
      const module = get(shader);
      // This request consumes the temporary module handle, including on rejection.
      objects.delete(Number(shader));
      return requestPipeline(() => get(device).createComputePipelineAsync({
        layout:'auto',compute:{module,entryPoint:'main'}}), [module]);
    }),
    webgpu_request_status:raw(id => {
      const request = get(id,requests);
      return request.pipeline ? 1 : request.error ? 2 : 0;
    }),
    webgpu_take_pipeline:raw(id => handle(get(id,requests).pipeline,pipelines)),
    webgpu_request_message(ctx,id,ptr,capacity) {
      const out = bytes(ctx,ptr,integer(capacity));
      if (!out.length) return;
      const encoded = new TextEncoder().encode(get(id,requests).error);
      let length = Math.min(encoded.length,out.length-1);
      while (length && (encoded[length] & 0xc0) === 0x80) --length;
      out.set(encoded.subarray(0,length));
      out[length] = 0;
    },
    webgpu_release_request:raw(id => { requests.delete(Number(id)); }),
    webgpu_release_pipeline:raw(id => { pipelines.delete(Number(id)); }),
    webgpu_encoder_copy_buffer:raw((id,src,from,dst,to,size) => get(id).copyBufferToBuffer(get(src),integer(from),get(dst),integer(to),integer(size))),
    webgpu_encoder_copy_texture:raw((id,src,dst,width,height) => get(id).copyTextureToTexture({texture:get(src)},{texture:get(dst)},{width,height})),
    webgpu_encoder_render:raw((id,view,load,store,rgb) => handle(get(id).beginRenderPass({colorAttachments:[{view:get(view),
      loadOp:translate(['clear','load'],load),storeOp:translate(['store','discard'],store),clearValue:[(rgb&255)/255,(rgb>>>8&255)/255,(rgb>>>16&255)/255,1]}]}))),
    webgpu_encoder_compute:raw(id => handle(get(id).beginComputePass())),
    webgpu_render_pipeline:pipeline, webgpu_compute_pipeline:pipeline,
    webgpu_render_layout:layout,
    webgpu_compute_layout:layout,
    webgpu_device_group:bind, webgpu_render_group:group, webgpu_compute_group:group,
    webgpu_render_vertex_buffer:raw((pass,slot,buffer) => get(pass).setVertexBuffer(slot,get(buffer))),
    webgpu_render_viewport:raw((pass,x,y,width,height,minDepth,maxDepth) => get(pass).setViewport(x,y,width,height,minDepth,maxDepth)),
    webgpu_render_scissor_rect:raw((pass,x,y,width,height) => get(pass).setScissorRect(x,y,width,height)),
    webgpu_compute_dispatch:raw((pass,x,y,z) => get(pass).dispatchWorkgroups(x,y,z)),
    webgpu_render_draw:raw((pass,n,instances,first,base) => { get(pass).draw(n,instances,first,base); current.count = n >>> 0; }),
    webgpu_render_draw_indirect:raw((pass,buffer,offset) => get(pass).drawIndirect(get(buffer),integer(offset))),
    webgpu_compute_end:end, webgpu_render_end:end,
    webgpu_encoder_finish:raw(id => handle(get(id).finish())),
    webgpu_device_queue:raw(id => handle(get(id).queue)),
    webgpu_queue_submit:raw((id,commands) => {
      get(id).submit([get(commands)]);
      current.submitted = submitted = true;
    }),
    browser_readback:raw(id => inspect(id, (bytes,frame) => {
      (frame.packets ??= []).push(bytes.slice());
    })),
    browser_expect_bytes(ctx,buf,start,ptr,size) {
      const offset = integer(start), expected = bytes(ctx,ptr,integer(size)).slice();
      inspect(buf, bytes => {
        if (expected.length > bytes.length - offset) throw Error('GPU readback range exceeds the mapped buffer at offset ' + offset);
        const index = expected.findIndex((value,i) => bytes[offset+i] !== value);
        if (index >= 0) throw Error('GPU readback differs at byte ' + (offset + index) +
          ': expected ' + expected[index] + ', received ' + bytes[offset+index]);
      });
    },
    browser_report_vertex_count:raw((buf,start) => {
      const offset = integer(start);
      inspect(buf, (bytes,frame) => { frame.count = new DataView(bytes.buffer).getUint32(offset,true); });
    }),
  };
  for (const {symbol,path,copyBytes} of compiledShaders) {
    if (!symbol) continue;
    const code = byteImports.get(symbol);
    if (code) {
      imports['tower_shader_' + symbol] = (ctx, pointer, capacity) => copyCode(code, ctx, pointer, capacity, copyBytes ? 'Shader' : 'Compute');
      continue;
    }
    const asset = shaders.get(path);
    imports['tower_shader_' + symbol] = raw(frame => {
      if (!framePointer || Number(frame) !== Number(frameHandle)) throw Error('Invalid graphics import frame');
      if (asset.error) throw Error(asset.error);
      return handle(asset.module);
    });
  }
  imports.webgpu_take_compute_pipeline = imports.webgpu_take_pipeline;
  imports.webgpu_release_compute_pipeline = imports.webgpu_release_pipeline;
  async function readFrames() {
    const packets = [];
    const frames = pendingReads.splice(0);
    try {
      for (const frame of frames) {
        for (const [buffer,checks] of frame.reads) {
          await buffer.mapAsync(GPUMapMode.READ);
          try {
            const bytes = new Uint8Array(buffer.getMappedRange());
            for (const check of checks) check(bytes,frame);
          } finally { buffer.unmap(); }
        }
        if (frame.packets) packets.push(...frame.packets);
      }
    } finally {
      for (const frame of frames) {
        for (const buffer of frame.reads.keys()) buffer.destroy();
        frame.reads.clear();
      }
    }
    return packets;
  }
  return {imports, async readSubmission(submit) {
    pushScopes();
    let errors;
    try { submit(); }
    finally {
      try { errors = await popScopes(); }
      finally { await queue.onSubmittedWorkDone(); }
    }
    const error = lost || asynchronousError || errors.find(Boolean);
    if (error) throw Error(error.message);
    return readFrames();
  }, async finish(success) {
    try {
      if (pending.size) await Promise.all(pending);
      let errors;
      try { errors = await popScopes(); }
      finally { if (submitted) await queue.onSubmittedWorkDone(); }
      if (lost || asynchronousError) throw lost || asynchronousError;
      if (!success) return;
      const error = errors.find(Boolean);
      if (error) throw Error(error.message);
      if (!presented) return;
      await readFrames();
      const frame = bitmap ? {bitmap, summary:presented.count + ' vertices · ' + bitmap.width + ' × ' + bitmap.height}
        : {summary:'Compute submission complete'};
      if (compiledShaders.length && compiledShaders.every(s => s.artifact))
        frame.shaderModules = compiledShaders.map(s => s.artifact);
      bitmap = null;
      return frame;
    } finally {
      bitmap?.close();
      for (const frame of pendingReads) for (const buffer of frame.reads.keys()) buffer.destroy();
      for (const buffer of buffers) buffer.destroy();
      requests.clear();
      pipelines.clear();
      device.destroy();
    }
  }};
}
