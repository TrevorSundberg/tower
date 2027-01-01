import {decodeBytes, guestBytes} from './host-bytes.mjs';

const decoder = new TextDecoder('utf-8', {fatal:true});
const streamBytes = 4 * Uint32Array.BYTES_PER_ELEMENT;

function bytes(context, pointer, size, prefix = false) {
  const range = pointer && guestBytes(context, pointer, size, prefix);
  if (!range || (prefix && !range.length)) throw Error('GPU input is outside guest memory');
  return range;
}

// Decode exactly the immutable span passed across the guest WebIDL boundary.
export function guestShaderSource(context, pointer, size) {
  const source = bytes(context, pointer, integer(size));
  try { return decodeBytes(decoder, source); }
  catch (error) { if (error instanceof TypeError) return null; throw error; }
}

function string(context, pointer) {
  const range = bytes(context, pointer, 3073, true);
  const end = range.indexOf(0);
  if (end <= 0) throw Error('Expected a nonempty NUL-terminated GPU asset or entry point');
  return decodeBytes(decoder,range.subarray(0,end));
}

function integer(value) {
  const n = Number(value);
  if (!Number.isSafeInteger(n) || n < 0) throw Error('GPU argument exceeds browser integer precision');
  return n;
}

// The frame owns its render texture across async pipeline creation. At
// presentation copy its stored bytes to a canvas with the same channel order.
const formats = [null,
  {target:'rgba8unorm', canvas:'rgba8unorm'},
  {target:'rgba8unorm-srgb', canvas:'rgba8unorm'},
  {target:'bgra8unorm-srgb', canvas:'bgra8unorm'},
];
const vertexFormats = [null, 'sint16x2', 'uint32', 'float32'];
const topologies = [null, 'triangle-list'];
function translate(table, index) {
  if (!table[index]) throw Error('Unsupported GPU descriptor value ' + index);
  return table[index];
}

// What a program with these modules needs beside its own, or nothing if it doesn't draw.
export function graphicsModules(modules) {
  const uses = name => modules.some(path => path.endsWith('/library/graphics/' + name));
  return modules && uses('gpu.tower') ? {stageArtifacts:uses('stage_artifact.tower')} : undefined;
}

export function graphicsEntry(files, entry, stageArtifacts = false) {
  // A separate root preserves the path and offsets of every editable module.
  let path = 'browser_entry.tower';
  while (files.some(file => file.path === path)) path = '_' + path;
  return {path, text:'import tower; import library.graphics.providers.webgpu_browser as provider; ' +
    (stageArtifacts ? 'import library.graphics.webgpu.memory_shader as modules; ' : '') + 'import ' + JSON.stringify(entry) + ' as application;'};
}

export async function openGraphics(compiledShaders) {
  const adapter = await navigator.gpu?.requestAdapter();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  const requiredFeatures = [];
  if (adapter.features.has('indirect-first-instance')) requiredFeatures.push('indirect-first-instance');
  if (adapter.features.has('timestamp-query')) requiredFeatures.push('timestamp-query');
  return graphicsSession(await adapter.requestDevice({requiredFeatures}), compiledShaders, true);
}

// Same-realm WebGPU interop. The caller owns the device, its error scopes and
// the lifetime of every resource registered with session.borrow().
export function openBorrowedGraphics(device, compiledShaders = []) {
  if (!(device instanceof GPUDevice)) throw TypeError('Expected a caller-owned GPUDevice');
  return graphicsSession(device, compiledShaders, false);
}

// The borrowed provider owns the pending request and takes the module handle.
// Yield to the browser while Dawn builds the pipeline and checks the module.
async function preparePipeline(imports, device, shader) {
  const request = imports.webgpu_request_compute.wasm(device, shader);
  try {
    let status;
    while ((status = imports.webgpu_request_status.wasm(request)) === 0)
      await new Promise(resolve => setTimeout(resolve, 0));
    if (status !== 1) {
      const message = new Uint8Array(4096);
      imports.webgpu_request_message({memory:() => message}, request, 1, message.length - 1);
      throw Error(new TextDecoder().decode(message.subarray(1, message.indexOf(0, 1))));
    }
    return imports.webgpu_take_compute_pipeline.wasm(request);
  } finally { imports.webgpu_release_request.wasm(request); }
}

export async function instantiateComputeGuest(session, url) {
  const binary = await WebAssembly.compileStreaming(fetch(url));
  let app, captured;
  const env = {};
  const ctx = {memory: () => new Uint8Array(app.memory.buffer)};
  for (const {module, name} of WebAssembly.Module.imports(binary)) {
    const fn = session.imports[name];
    if (module !== 'env' || !fn) throw Error('Unexpected guest import ' + module + '.' + name);
    env[name] = fn.wasm ?? ((...args) => fn(ctx, ...args));
  }
  const consume = env.webgpu_device_shader_module;
  env.webgpu_device_shader_module = (id, ptr, size) => {
    captured = {code:new Uint8Array(app.memory.buffer, ptr, size).slice(), offset:ptr};
    return consume(id, ptr, size);
  };
  app = (await WebAssembly.instantiate(binary, {env})).exports;
  const device = env.browser_device();
  return async function prepare(createExport, digestExport) {
    captured = undefined;
    const shader = app[createExport](device);
    if (!shader || !captured) throw Error('Missing guest module');
    const {code, offset} = captured;
    captured = undefined;
    const hash = new Uint8Array(await crypto.subtle.digest('SHA-256', code));
    const sha256 = Array.from(hash, b => b.toString(16).padStart(2, '0')).join('');
    const pin = new Uint8Array(app.memory.buffer, app[digestExport](), sha256.length);
    if (new TextDecoder().decode(pin) !== sha256) throw Error('Installed compute digest differs from guest shader');
    const pipeline = await preparePipeline(session.imports, device, shader);
    return {app, device, pipeline, sha256, span:{offset, size:code.length}};
  };
}

export async function openComputeGuest(session, url, digestExport) {
  const prepare = await instantiateComputeGuest(session, url);
  return prepare('create_module', digestExport);
}

// A handle from an earlier session must never resolve to an unrelated object.
let nextHandle = 1;
function allocateHandle() {
  if (nextHandle > 0x7fffffff) throw Error('WebGPU handle space exhausted');
  return nextHandle++;
}
const deviceStates = new WeakMap();
function deviceState(device) {
  let state = deviceStates.get(device);
  if (!state) {
    state = {};
    deviceStates.set(device,state);
    device.lost.then(info => { state.lost = Error('WebGPU device lost: ' + (info.message || info.reason)); });
  }
  return state;
}

async function graphicsSession(device, compiledShaders, ownsDevice) {
  const state = deviceState(device);
  const borrowed = new Map();
  let closed = false, recording, callerCompute, viewSelection, planePair, pendingTimestamp;
  const shaders = new Map(), requests = new Map(), pipelines = new Map(), pending = new Set();
  let selectedCompute;
  let objects = new Map();
  const bufferSizes = new WeakMap();
  const stageVaryings = new WeakMap(), moduleChecks = new WeakMap();
  const pendingReads = [], resources = [];
  const newFrame = () => ({reads:new Map(), count:0});
  let current = newFrame(), presented;
  const queue = device.queue;
  let framePointer, frameHandle, asynchronousError;
  let canvas, bitmap, submitted = false;
  function handle(object, owner = objects) {
    const id = allocateHandle();
    owner.set(id, object);
    if (callerCompute && owner === objects) callerCompute.handles.push(id);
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
  } catch (error) { if (ownsDevice) device.destroy(); throw error; }
  function pushScopes() {
    device.pushErrorScope('out-of-memory');
    device.pushErrorScope('internal');
    device.pushErrorScope('validation');
  }
  const popScopes = () => Promise.all([device.popErrorScope(),device.popErrorScope(),device.popErrorScope()]);
  if (ownsDevice) pushScopes();
  function renderDescriptor(ctx,layout,vs,ve,fs,fe,format,topology,ptr,count) {
    const vertex = {module:vs,entryPoint:string(ctx,ve),buffers:[]};
    const fragment = {module:fs,entryPoint:string(ctx,fe),targets:[{format:translate(formats,format).target}]};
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
    requireProviderFrame();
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
  function computePass(id) {
    return callerCompute?.id === Number(id) ? callerCompute.pass : get(id);
  }
  const group = raw((pass, index, group) => computePass(pass).setBindGroup(index, get(group)));
  const pipeline = raw((pass,id) => {
    const resident = pipelines.get(Number(id));
    computePass(pass).setPipeline(resident ?? get(id));
    if (resident && callerCompute?.id !== Number(pass)) (current.pipelines ??= new Set()).add(resident);
  });
  function requireProviderFrame() {
    if (recording || callerCompute) throw Error('Caller recording owns this command batch');
  }
  function beginPass(encoder,view,load,store,rgb) {
    const descriptor = {colorAttachments:[{view,loadOp:translate(['clear','load'],load),
      storeOp:translate(['store','discard'],store),clearValue:[(rgb&255)/255,(rgb>>>8&255)/255,(rgb>>>16&255)/255,1]}]};
    const timestamps = consumeTimestamp(encoder);
    if (timestamps) descriptor.timestampWrites = timestamps;
    return encoder.beginRenderPass(descriptor);
  }
  function timestampWrites(set, begin, end) {
    const first = begin === 0xffffffff ? undefined : begin;
    const last = end === 0xffffffff ? undefined : end;
    if ((first === undefined && last === undefined) ||
        (first !== undefined && last !== undefined && first === last))
      throw Error('A WebGPU timestamp pass needs distinct boundaries');
    for (const index of [first,last]) {
      if (index !== undefined && (!Number.isSafeInteger(index) || index < 0 || index >= set.count))
        throw Error('WebGPU timestamp boundary is outside its query set');
      if (index !== undefined && set.written[index])
        throw Error('WebGPU timestamp boundary was already written');
    }
    for (const index of [first,last]) if (index !== undefined) set.written[index] = 1;
    return {querySet:set.querySet,
      ...(first === undefined ? {} : {beginningOfPassWriteIndex:first}),
      ...(last === undefined ? {} : {endOfPassWriteIndex:last})};
  }
  function consumeTimestamp(encoder) {
    if (!pendingTimestamp) return undefined;
    if (pendingTimestamp.encoder !== encoder) throw Error('WebGPU timestamp pass belongs to another encoder');
    const result = pendingTimestamp.writes;
    pendingTimestamp = undefined;
    return result;
  }
  function renderPass(id) {
    return recording?.pass && recording.passId === Number(id) ? recording.pass : get(id);
  }
  function commandBuffer(id) {
    const buffer = borrowed.get(Number(id)) ?? get(id);
    if (!(buffer instanceof GPUBuffer)) throw TypeError('Expected a GPUBuffer');
    return buffer;
  }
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
      requireProviderFrame();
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
      requireProviderFrame();
      canvas = new OffscreenCanvas(width,height);
      const context = canvas.getContext('webgpu');
      context.configure({device:get(id), format:translate(formats,format).canvas, usage, alphaMode:'opaque'});
      return handle(context.getCurrentTexture());
    }),
    browser_capture:raw(() => {
      requireProviderFrame();
      if (!canvas && !current.submitted) throw Error('Compute batch finished without queue submission');
      const image = canvas?.transferToImageBitmap();
      canvas = undefined;
      bitmap?.close();
      bitmap = image;
      presented = current;
      if (current.reads.size) pendingReads.push(current);
      if (current.pipelines || current.completion || current.timestamp) {
        // Expire guest handles now. Retain submitted generations and their
        // frame resources until this specific submission has finished.
        const frameObjects = objects, frame = current;
        const owned = resources.splice(0).filter(resource => !frame.reads.has(resource));
        objects = new Map();
        const retire = () => {
          for (const resource of owned) resource.destroy();
          frame.pipelines?.clear();
          frameObjects.clear();
        };
        track((frame.completion ?? queue.onSubmittedWorkDone()).finally(retire));
      } else {
        for (const resource of resources) if (!current.reads.has(resource)) resource.destroy();
        resources.length = 0;
        objects.clear();
      }
      current = newFrame();
      framePointer = frameHandle = undefined;
      objects.set(deviceId,device);
    }),
    webgpu_device_texture:raw((id,width,height,format,usage) => {
      const texture = get(id).createTexture({size:{width,height},format:translate(formats,format).target,usage});
      if (!ownsDevice) resources.push(texture);
      return handle(texture);
    }),
    webgpu_device_texture_3d:raw((id,width,height,depth,format,usage) => {
      const texture = get(id).createTexture({dimension:'3d',size:{width,height,depthOrArrayLayers:depth},
        format:translate(formats,format).target,usage});
      resources.push(texture);
      return handle(texture);
    }),
    webgpu_queue_write_texture_3d(ctx,id,texture,ptr,size,bytesPerRow,rowsPerImage,width,height,depth) {
      get(id).writeTexture({texture:get(texture)},bytes(ctx,ptr,integer(size)),{bytesPerRow,rowsPerImage},
        {width,height,depthOrArrayLayers:depth});
    },
    webgpu_device_nearest_sampler:raw((id,addressU) => handle(get(id).createSampler({
      addressModeU:translate(['clamp-to-edge','repeat','mirror-repeat'],addressU)
    }))),
    webgpu_texture_view:raw(id => handle(get(id).createView())),
    webgpu_device_encoder:raw(id => handle(get(id).createCommandEncoder())),
    webgpu_device_timestamps:raw((id,count) => {
      const device = get(id), total = integer(count);
      if (!device.features?.has('timestamp-query'))
        throw Error('WebGPU device lacks the timestamp-query feature');
      if (!total) throw Error('A WebGPU timestamp query set needs at least one entry');
      if (!frameHandle) throw Error('WebGPU timestamps require an open frame');
      const querySet = device.createQuerySet({type:'timestamp',count:total});
      resources.push(querySet);
      current.timestamp = true;
      return handle({querySet,count:total,written:new Uint8Array(total),device,encoder:frameHandle});
    }),
    webgpu_time_next_pass:raw((id,begin,end) => {
      if (!frameHandle) throw Error('WebGPU timestamps require an open frame');
      if (pendingTimestamp) throw Error('A WebGPU timestamp pass is already armed');
      const set = get(id);
      if (!set.querySet || set.encoder !== frameHandle) throw Error('WebGPU timestamp set belongs to another frame');
      pendingTimestamp = {encoder:get(frameHandle),writes:timestampWrites(set,integer(begin),integer(end))};
    }),
    webgpu_encoder_resolve_timestamps:raw((id,set,first,count,destination,offset) => {
      const encoderId = Number(id), encoder = get(encoderId), query = get(set),
        start = integer(first), total = integer(count), at = integer(offset);
      if (query.encoder !== encoderId) throw Error('WebGPU timestamp set belongs to another encoder');
      if (!total || start >= query.count || total > query.count - start)
        throw Error('WebGPU timestamp resolve range exceeds its query set');
      const target = get(destination), targetSize = bufferSizes.get(target);
      if (targetSize === undefined || at % 256 || at + total * 8 > targetSize)
        throw Error('WebGPU timestamp resolve range is not aligned or does not fit');
      for (let i = 0; i < total; ++i) if (!query.written[start + i])
        throw Error('WebGPU timestamp resolve includes an unwritten query');
      encoder.resolveQuerySet(query.querySet,start,total,target,at);
    }),
    webgpu_timestamp_period:raw(id => {
      const device = get(id);
      if (!device.features?.has('timestamp-query')) throw Error('WebGPU device lacks the timestamp-query feature');
      return 1;
    }),
    webgpu_device_buffer:raw((id,usage,size,mapped) => {
      const total = integer(size), buffer = get(id).createBuffer({size:total,usage,mappedAtCreation:!!mapped});
      bufferSizes.set(buffer,total);
      resources.push(buffer);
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
      const device = get(id), code = guestShaderSource(ctx,ptr,size);
      if (code === null) return 0;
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
    webgpu_release_pipeline:raw(id => {
      if (planePair && planePair.pipeline === pipelines.get(Number(id))) planePair = undefined;
      pipelines.delete(Number(id));
    }),
    webgpu_device_texture_2d(ctx,id,width,height,format,usage) {
      const texture = get(id).createTexture({size:{width,height},format:string(ctx,format),usage});
      resources.push(texture);
      return handle(texture);
    },
    webgpu_device_view_group:raw((id,layout,binding,view) => handle(get(id).createBindGroup({
      layout:get(layout),entries:[{binding,resource:get(view)}]}))),
    webgpu_copy_buffer_to_texture:raw((encoder,buffer,bytesPerRow,texture,x,y,width,height) =>
      get(encoder).copyBufferToTexture({buffer:get(buffer),bytesPerRow},{texture:get(texture),origin:{x,y}},{width,height})),
    webgpu_copy_texture_to_buffer:raw((encoder,texture,x,y,buffer,bytesPerRow,width,height) =>
      get(encoder).copyTextureToBuffer({texture:get(texture),origin:{x,y}},{buffer:get(buffer),bytesPerRow},{width,height})),
    webgpu_copy_buffer_to_texture_offset:raw((encoder,buffer,bufferOffset,bytesPerRow,texture,x,y,width,height) =>
      get(encoder).copyBufferToTexture({buffer:get(buffer),offset:integer(bufferOffset),bytesPerRow},
        {texture:get(texture),origin:{x,y}},{width,height})),
    webgpu_copy_texture_to_buffer_offset:raw((encoder,texture,x,y,buffer,bufferOffset,bytesPerRow,width,height) =>
      get(encoder).copyTextureToBuffer({texture:get(texture),origin:{x,y}},
        {buffer:get(buffer),offset:integer(bufferOffset),bytesPerRow},{width,height})),
    webgpu_encoder_copy_buffer:raw((id,src,from,dst,to,size) => get(id).copyBufferToBuffer(get(src),integer(from),get(dst),integer(to),integer(size))),
    webgpu_encoder_copy_texture:raw((id,src,dst,width,height) => get(id).copyTextureToTexture({texture:get(src)},{texture:get(dst)},{width,height})),
    webgpu_encoder_render:raw((id,view,load,store,rgb) => handle(beginPass(get(id),get(view),load,store,rgb))),
    webgpu_recording_render:raw((id,load,store,rgb) => {
      if (!recording || recording.id !== Number(id) || !recording.encoder)
        throw Error('Invalid or expired caller recording');
      recording.passId = allocateHandle();
      recording.pass = beginPass(recording.encoder,recording.view,load,store,rgb);
      recording.encoder = recording.view = undefined;
      return recording.passId;
    }),
    webgpu_borrow_layer_view:raw((id,level,first,count,arrayView) => {
      if (!viewSelection || viewSelection.id !== Number(id)) throw Error('Invalid or expired caller texture');
      const view = viewSelection.texture.createView({dimension:arrayView ? '2d-array' : '2d',
        baseMipLevel:level,mipLevelCount:1,baseArrayLayer:first,arrayLayerCount:count});
      const viewId = handle(view,borrowed);
      viewSelection.handles.push(viewId);
      return viewId;
    }),
    webgpu_encoder_compute:raw(id => {
      if (!callerCompute?.encoder || callerCompute.encoderId !== Number(id))
        {
          const descriptor = {}, timestamps = consumeTimestamp(get(id));
          if (timestamps) descriptor.timestampWrites = timestamps;
          return handle(get(id).beginComputePass(descriptor));
        }
      if (callerCompute.pass) throw Error('A caller compute pass is already open');
      const passId = allocateHandle();
      callerCompute.pass = callerCompute.encoder.beginComputePass();
      callerCompute.id = passId;
      return passId;
    }),
    webgpu_render_pipeline:raw((pass,id) => {
      const resident = pipelines.get(Number(id));
      if (resident) {
        renderPass(pass).setPipeline(resident);
        (current.pipelines ??= new Set()).add(resident);
      } else renderPass(pass).setPipeline(get(id));
    }), webgpu_compute_pipeline:pipeline,
    webgpu_render_layout:layout,
    webgpu_compute_layout:layout,
    // The scene guest supplies the checked group and slots from its installed shader.
    // Keep at most one native layout/group. Only the returned lookup handle belongs
    // to the current callback. The encoder retains its recorded commands on eviction.
    webgpu_plane_pair_group:raw((dev,pipe,index,colorSlot,first,depthSlot,second,outputSlot,output) => {
      const owner = get(dev), resident = pipelines.get(Number(pipe));
      const pipeline = resident ?? get(pipe);
      const color = borrowed.get(Number(first)), depth = borrowed.get(Number(second)), target = borrowed.get(Number(output));
      const retain = callerCompute && resident && color && depth && target && owner === device;
      const previous = retain && planePair;
      const sameLayout = previous && previous.pipeline === pipeline && previous.index === index;
      if (sameLayout && previous.colorSlot === colorSlot &&
          previous.depthSlot === depthSlot && previous.outputSlot === outputSlot &&
          previous.color === color && previous.depth === depth && previous.target === target)
        return handle(previous.group);
      const layout = sameLayout ? previous.layout : pipeline.getBindGroupLayout(index);
      const group = owner.createBindGroup({layout, entries:[
        {binding:colorSlot,resource:color ?? get(first)}, {binding:depthSlot,resource:depth ?? get(second)},
        {binding:outputSlot,resource:target ?? get(output)},
      ]});
      if (retain) planePair = {pipeline,index,layout,colorSlot,depthSlot,outputSlot,color,depth,target,group};
      return handle(group);
    }),
    webgpu_device_group_entries(ctx,id,layout,ptr,count) {
      // BrowserGroupEntry has two u64s, three guest pointers and a u32 binding.
      // Both guest ABIs align the complete row to eight bytes.
      const width = ctx.pointerBytes ?? 4;
      const stride = width === 8 ? 48 : 32;
      const entries = [];
      if (integer(count)) {
        const source = bytes(ctx,ptr,integer(count)*stride);
        const data = new DataView(source.buffer,source.byteOffset,source.byteLength);
        const pointer = offset => width === 8 ? data.getBigUint64(offset,true) : data.getUint32(offset,true);
        for (let i = 0; i < source.length; i += stride) {
          const buffer = pointer(i+16), view = pointer(i+16+width), sampler = pointer(i+16+2*width);
          if (Number(!!buffer)+Number(!!view)+Number(!!sampler) !== 1)
            throw Error('A WebGPU bind group entry requires exactly one resource');
          const binding = data.getUint32(i+16+3*width,true);
          const object = borrowed.get(Number(buffer || view || sampler)) ?? get(buffer || view || sampler);
          const resource = buffer ? {buffer:object,offset:integer(data.getBigUint64(i,true)),
            size:integer(data.getBigUint64(i+8,true))} : object;
          entries.push({binding,resource});
        }
      }
      return handle(get(id).createBindGroup({layout:get(layout),entries}));
    },
    webgpu_device_group:bind, webgpu_compute_group:group,
    webgpu_render_group:raw((pass,index,id) => renderPass(pass).setBindGroup(index,get(id))),
    webgpu_render_vertex_buffer:raw((pass,slot,buffer) => renderPass(pass).setVertexBuffer(slot,get(buffer))),
    webgpu_render_viewport:raw((pass,x,y,width,height,minDepth,maxDepth) => renderPass(pass).setViewport(x,y,width,height,minDepth,maxDepth)),
    webgpu_render_scissor_rect:raw((pass,x,y,width,height) => renderPass(pass).setScissorRect(x,y,width,height)),
    webgpu_render_index_buffer:raw((pass,id,format,offset,size) => renderPass(pass).setIndexBuffer(
      commandBuffer(id),translate(['uint16','uint32'],format),integer(offset),integer(size))),
    webgpu_render_draw_indexed_indirect:raw((pass,id,offset) => renderPass(pass).drawIndexedIndirect(commandBuffer(id),integer(offset))),
    webgpu_render_index_from:raw((pass,id,format,offset) => renderPass(pass).setIndexBuffer(
      commandBuffer(id),translate(['uint16','uint32'],format),integer(offset))),
    // Wasm passes u32 arguments as signed i32; base_vertex is a genuine i32.
    webgpu_render_draw_indexed:raw((pass,n,instances,first,base,firstInstance) => {
      renderPass(pass).drawIndexed(n >>> 0,instances >>> 0,first >>> 0,base,firstInstance >>> 0);
      current.count = n >>> 0;
    }),
    webgpu_compute_dispatch:raw((pass,x,y,z) => computePass(pass).dispatchWorkgroups(x,y,z)),
    webgpu_compute_dispatch_indirect:raw((pass,buffer,offset) => computePass(pass).dispatchWorkgroupsIndirect(get(buffer),integer(offset))),
    webgpu_render_draw:raw((pass,n,instances,first,base) => { renderPass(pass).draw(n,instances,first,base); current.count = n >>> 0; }),
    webgpu_render_draw_indirect:raw((pass,buffer,offset) => renderPass(pass).drawIndirect(get(buffer),integer(offset))),
    webgpu_compute_end:raw(id => {
      if (callerCompute?.encoder && callerCompute.id === Number(id)) {
        const pass = callerCompute.pass;
        callerCompute.pass = callerCompute.id = undefined;
        pass.end();
      } else get(id).end();
    }),
    webgpu_render_end:raw(id => {
      renderPass(id).end();
      if (recording?.passId === Number(id)) recording.pass = undefined;
    }),
    webgpu_encoder_finish:raw(id => handle(get(id).finish())),
    webgpu_device_queue:raw(id => handle(get(id).queue)),
    webgpu_queue_submit:raw((id,commands) => {
      requireProviderFrame();
      if (pendingTimestamp) throw Error('An armed WebGPU timestamp pass was never begun');
      get(id).submit([get(commands)]);
      current.submitted = submitted = true;
      if (!ownsDevice) {
        // Snapshot this submit before the caller can enqueue unrelated work.
        // Even cancellation between submit and capture must drain it.
        current.completion = queue.onSubmittedWorkDone();
        track(current.completion);
      }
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
    browser_report_timestamps:raw((buf,start,count) => {
      const offset = integer(start), total = integer(count);
      inspect(buf, (bytes,frame) => {
        if (offset % 8 || !total || offset + total * 8 > bytes.byteLength)
          throw Error('WebGPU timestamp readback range is invalid');
        const view = new DataView(bytes.buffer,bytes.byteOffset,bytes.byteLength), ticks = [];
        for (let i = 0; i < total; ++i) {
          const tick = view.getBigUint64(offset + i * 8,true);
          if (i && tick < ticks[i - 1]) throw Error('WebGPU timestamps are out of order');
          ticks.push(tick);
        }
        frame.timestamps = ticks.map(String);
        frame.timestampPeriod = 1;
      });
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
  function releaseReadbacks(frames) {
    for (const frame of frames) {
      for (const buffer of frame.reads.keys()) buffer.destroy();
      frame.reads.clear();
    }
  }
  async function readFrames(frames) {
    const packets = [];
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
    return packets;
  }
  async function readSubmission(submit) {
    requireOpen();
    pushScopes();
    let frames;
    try {
      let errors;
      try { submit(); }
      finally {
        frames = pendingReads.splice(0);
        try { errors = await popScopes(); }
        finally { await queue.onSubmittedWorkDone(); }
      }
      const error = state.lost || asynchronousError || errors.find(Boolean);
      if (error) throw Error(error.message);
      return await readFrames(frames);
    } finally { releaseReadbacks(frames); }
  }
  function requireOpen() {
    if (closed) throw Error('WebGPU session is closed');
  }
  // Captured import functions must expire too, including during async drain.
  const session = {imports, finish};
  if (ownsDevice) session.readSubmission = readSubmission;
  else {
    function recordCompute(scope, callback, id) {
      callerCompute = scope;
      try {
        const result = callback(id);
        if (scope.encoder && scope.pass) throw Error('Guest returned with an open compute pass');
        return result;
      } catch (error) {
        // A throwing import unwinds the guest before it can end the pass.
        if (scope.encoder && scope.pass) {
          try { scope.pass.end(); }
          catch (cleanup) { throw new AggregateError([error,cleanup],error.message,{cause:error}); }
        }
        throw error;
      } finally {
        for (const handle of scope.handles) objects.delete(handle);
        callerCompute = undefined;
      }
    }
    function requireIdleBatch() {
      requireOpen();
      if (callerCompute || recording || framePointer || current.submitted || current.reads.size || canvas)
        throw Error('WebGPU command batch is already in use');
    }
    // A pass lent directly by the caller can only be bound and dispatched.
    session.recordComputePass = (pass, callback) => {
      requireIdleBatch();
      if (!(pass instanceof GPUComputePassEncoder)) throw TypeError('Expected a caller GPUComputePassEncoder');
      const id = allocateHandle();
      return recordCompute({id,pass,handles:[]}, callback, id);
    };
    session.recordComputeEncoder = (encoder, callback) => {
      requireIdleBatch();
      if (!(encoder instanceof GPUCommandEncoder)) throw TypeError('Expected a caller GPUCommandEncoder');
      const encoderId = allocateHandle();
      return recordCompute({encoderId,encoder,handles:[]}, callback, encoderId);
    };
    session.openRecording = (encoder,view) => {
      requireIdleBatch();
      if (!(encoder instanceof GPUCommandEncoder && view instanceof GPUTextureView))
        throw TypeError('Expected a caller GPUCommandEncoder and GPUTextureView');
      const scope = {id:allocateHandle(),encoder,view};
      recording = scope;
      // finish(false) revokes imports immediately but cannot destroy resources
      // in an encoder the caller may still submit. Only the caller releases it.
      const disposition = Promise.withResolvers();
      track(disposition.promise);
      function release(submitted) {
        if (recording !== scope) throw Error('Caller recording is closed');
        if (submitted && (scope.pass || scope.encoder)) throw Error('Caller render pass must be ended before submission');
        if (scope.pass) scope.pass.end();
        const completion = submitted ? queue.onSubmittedWorkDone() : Promise.resolve();
        const batch = objects, owned = resources.splice(0);
        objects = new Map([[deviceId,device]]);
        current = newFrame();
        recording = scope.encoder = scope.view = scope.pass = undefined;
        const retired = completion.finally(() => {
          for (const resource of owned) resource.destroy();
          batch.clear();
        });
        disposition.resolve(retired);
        return retired;
      }
      return {handle:scope.id, submitted:() => release(true), abandon:() => release(false)};
    };
    function releaseTextureViews(handles) {
      for (const id of handles) {
        const view = borrowed.get(id);
        if (planePair && (planePair.color === view || planePair.depth === view || planePair.target === view))
          planePair = undefined;
        borrowed.delete(id);
      }
    }
    function borrowTextureViews(texture, select) {
      requireOpen();
      if (viewSelection) throw Error('WebGPU view selection is already in use');
      if (!(texture instanceof GPUTexture)) throw TypeError('Expected a caller GPUTexture');
      const handles = [], id = allocateHandle();
      viewSelection = {id,texture,handles};
      try {
        select(id);
        return handles;
      } catch (error) {
        releaseTextureViews(handles);
        throw error;
      } finally { viewSelection = undefined; }
    }
    session.borrowTextureViews = borrowTextureViews;
    session.prepareTextureViews = (texture, select) => {
      const views = Object.freeze(borrowTextureViews(texture,select));
      return {views, release:() => releaseTextureViews(views)};
    };
    session.borrow = resource => {
      requireOpen();
      if (!(resource instanceof GPUBuffer || resource instanceof GPUTextureView || resource instanceof GPUSampler))
        throw TypeError('Expected a GPUBuffer, GPUTextureView or GPUSampler');
      return handle(resource,borrowed);
    };
    for (const [name, method] of Object.entries(imports)) {
      const invoke = method.wasm ?? method;
      const checked = (...args) => { requireOpen(); return invoke(...args); };
      imports[name] = method.wasm ? raw(checked) : checked;
    }
  }
  return session;

  async function finish(success) {
    requireOpen();
    closed = true;
    planePair = undefined;
    borrowed.clear();
    try {
      if (pending.size) await Promise.all(pending);
      let errors = [];
      if (ownsDevice) {
        try { errors = await popScopes(); }
        finally { if (submitted) await queue.onSubmittedWorkDone(); }
      }
      if (state.lost || asynchronousError) throw state.lost || asynchronousError;
      if (!success) return;
      const error = errors.find(Boolean);
      if (error) throw Error(error.message);
      if (!presented) return;
      await readFrames(pendingReads);
      const frame = bitmap ? {bitmap, summary:presented.count + ' vertices · ' + bitmap.width + ' × ' + bitmap.height}
        : {summary:'Compute submission complete'};
      if (presented.timestamps) { frame.timestamps = presented.timestamps; frame.timestampPeriod = presented.timestampPeriod; }
      if (compiledShaders.length && compiledShaders.every(s => s.artifact))
        frame.shaderModules = compiledShaders.map(s => s.artifact);
      bitmap = null;
      return frame;
    } finally {
      bitmap?.close();
      releaseReadbacks(pendingReads);
      for (const resource of resources) resource.destroy();
      requests.clear();
      pipelines.clear();
      objects.clear();
      shaders.clear();
      resources.length = pendingReads.length = 0;
      current = presented = canvas = undefined;
      pendingTimestamp = undefined;
      if (ownsDevice) device.destroy();
    }
  }
}

// Instantiate the guest once. Each synchronous record() call grants fresh
// capabilities for exactly one caller-opened pass and its registered inputs.
export function createCallerPassRecorder(device) {
  if (!(device instanceof GPUDevice)) throw TypeError('Expected a caller-owned GPUDevice');
  let active;
  function scope(id) {
    if (!active || active.id !== Number(id)) throw Error('Invalid or expired caller pass');
    return active;
  }
  function resource(batch, id, type) {
    const object = batch.resources.get(Number(id));
    if (!object) throw Error('Unregistered or expired caller pass resource');
    if (!(object instanceof type)) throw TypeError('Expected a caller ' + type.name);
    return object;
  }
  const multiDraw = 'chromium-experimental-multi-draw-indirect';
  const available = pass => device.features.has(multiDraw) && typeof pass.multiDrawIndexedIndirect === 'function';
  const imports = {
    webgpu_active_has_multi_draw:{wasm:id => Number(available(scope(id).pass))},
    webgpu_active_pipeline:{wasm:(id, pipeline) => {
      const batch = scope(id);
      batch.pass.setPipeline(resource(batch,pipeline,GPURenderPipeline));
    }},
    webgpu_active_group:{wasm:(id, index, group) => {
      const batch = scope(id);
      batch.pass.setBindGroup(index,resource(batch,group,GPUBindGroup));
    }},
    webgpu_active_index_buffer:{wasm:(id, buffer, format, offset, size) => {
      const batch = scope(id);
      batch.pass.setIndexBuffer(resource(batch,buffer,GPUBuffer),translate(['uint16','uint32'],format),integer(offset),integer(size));
    }},
    webgpu_active_multi_draw_indexed_indirect:{wasm:(id, args, offset, max, counts, countOffset) => {
      const batch = scope(id);
      if (!available(batch.pass)) throw Error('Caller device requires ' + multiDraw);
      batch.pass.multiDrawIndexedIndirect(resource(batch,args,GPUBuffer),integer(offset),max,
        resource(batch,counts,GPUBuffer),integer(countOffset));
    }},
    webgpu_active_execute_bundle:{wasm:(id, bundle) => {
      const batch = scope(id);
      batch.pass.executeBundles([resource(batch,bundle,GPURenderBundle)]);
    }},
  };
  return {imports, record(pass, callback) {
    if (active) throw Error('Caller pass recorder is already active');
    if (!(pass instanceof GPURenderPassEncoder)) throw TypeError('Expected an active GPURenderPassEncoder');
    const id = allocateHandle();
    active = {id,pass,resources:new Map()};
    try {
      return callback(id, object => {
        const batch = scope(id);
        if (!(object instanceof GPUBuffer || object instanceof GPURenderPipeline ||
              object instanceof GPUBindGroup || object instanceof GPURenderBundle))
          throw TypeError('Expected a caller buffer, render pipeline, bind group or render bundle');
        const handle = allocateHandle();
        batch.resources.set(handle,object);
        return handle;
      });
    } finally { active = undefined; }
  }};
}
