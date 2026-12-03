// Device transport. The Tower CPU fixture supplies the upload and expected bytes.
async function file(path) {
  const response = await fetch(path);
  if (!response.ok) throw Error(`${path}: ${response.status}`);
  return new Uint8Array(await response.arrayBuffer());
}

async function digest(bytes) {
  return Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256', bytes)),
    b => b.toString(16).padStart(2, '0')).join('');
}

async function replay(device, app, variant, width, height, levels, saveReadback, discard) {
  const layers = 5, pixelBytes = 16;
  const [initial, expected] = await Promise.all(['initial', 'expected'].map(
    name => file(`${variant}/${name}.bin`)));
  const texture = device.createTexture({size: [width,height,layers], format: 'rgba32float', mipLevelCount: levels,
    usage: GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.STORAGE_BINDING | GPUTextureUsage.COPY_DST | GPUTextureUsage.COPY_SRC});
  const outputs = [], views = [];
  try {
    let offset = 0;
    for (let level = 0; level < levels; ++level) {
      const w = width >> level, h = height >> level, pitch = w * pixelBytes;
      device.queue.writeTexture({texture, mipLevel: level}, initial,
        {offset, bytesPerRow: pitch, rowsPerImage: h}, [w,h,layers]);
      views.push(texture.createView({dimension: '2d-array', baseMipLevel: level, mipLevelCount: 1}));
      offset += pitch * h * layers;
    }
    if (offset !== expected.length || offset !== initial.length) throw Error('fixture size');
    let encoder = device.createCommandEncoder();
    const handles = views.map(view => app.borrow(view));
    for (let level = 1; level < levels; ++level) {
      const pass = encoder.beginComputePass();
      try {
        app.record(pass, handles[level-1], handles[level], width >> level, height >> level, layers);
      } finally { pass.end(); }
    }
    // Read the original texture with a fresh copy-only encoder on discard.
    if (discard) encoder = device.createCommandEncoder();
    for (let level = 0; level < levels; ++level) {
      const w = width >> level, h = height >> level, pitch = Math.ceil(w * pixelBytes / 256) * 256;
      const buffer = device.createBuffer({size: pitch*h*layers, usage: GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST, mappedAtCreation: true});
      new Uint8Array(buffer.getMappedRange()).fill(0xa5);
      buffer.unmap();
      outputs.push({buffer,w,h,pitch});
      encoder.copyTextureToBuffer({texture, mipLevel: level}, {buffer, bytesPerRow: pitch, rowsPerImage: h}, [w,h,layers]);
    }
    device.queue.submit([encoder.finish()]);
    await device.queue.onSubmittedWorkDone();
    const receipts = [];
    const chain = saveReadback && new Uint8Array(expected.length);
    offset = 0;
    for (const [level,{buffer,w,h,pitch}] of outputs.entries()) {
      await buffer.mapAsync(GPUMapMode.READ);
      const mapped = new Uint8Array(buffer.getMappedRange());
      const packed = new Uint8Array(w*h*layers*pixelBytes);
      for (let row = 0; row < h*layers; ++row) {
        packed.set(mapped.subarray(row*pitch, row*pitch+w*pixelBytes), row*w*pixelBytes);
        if (mapped.subarray(row*pitch+w*pixelBytes, (row+1)*pitch).some(b => b !== 0xa5)) {
          throw Error(`case ${variant} level ${level} copy padding changed on row ${row}`);
        }
      }
      buffer.unmap();
      const reference = discard ? initial : expected;
      const different = packed.findIndex((b,i) => b !== reference[offset+i]);
      if (different >= 0) throw Error(`case ${variant} level ${level} byte ${different}: ${packed[different]} expected ${reference[offset+different]}`);
      if (chain) chain.set(packed, offset);
      offset += packed.length;
      receipts.push({level, w, h, layers, bytes: packed.length, sha256: await digest(packed),
        guardSha256: await digest(packed.subarray((layers-1)*w*h*pixelBytes)),
        paddingBytes: (pitch-w*pixelBytes)*h*layers,
        firstRed: new DataView(packed.buffer).getUint32(0,true).toString(16)});
    }
    if (chain) await saveReadback(variant, chain);
    return receipts;
  } finally { for (const {buffer} of outputs) buffer.destroy(); texture.destroy(); }
}

// The compiler emits these two role-specific records from the imported
// declaration attributes. The digest ties them to the live Wasm byte span.
function mipBindings(manifest) {
  function resource(role) {
    const rows = manifest.split('\n').filter(line => line.startsWith('resource=' + role + ','));
    const match = rows.length === 1 && /,group(\d+),binding(\d+)$/.exec(rows[0]);
    if (!match) throw Error('Missing or ambiguous mip resource ' + role);
    const group = Number(match[1]), binding = Number(match[2]);
    if (group > 0xffffffff || binding > 0xffffffff) throw Error('Mip resource exceeds u32');
    return {group, binding};
  }
  const sampled = resource('sampled-2d-array-float');
  const storage = resource('storage-write-2d-array-rgba32float');
  if (sampled.group !== storage.group || sampled.binding === storage.binding)
    throw Error('Mip recorder requires distinct bindings in one group');
  return [sampled.group, sampled.binding, storage.binding];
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

async function openMip(session) {
  const [binary, manifestBytes] = await Promise.all([
    WebAssembly.compileStreaming(fetch('mip.wasm')), file('reduce.wgsl.manifest')]);
  const manifest = new TextDecoder().decode(manifestBytes);
  const bindings = mipBindings(manifest);
  let app, code, offset;
  const env = {};
  const ctx = {memory: () => new Uint8Array(app.memory.buffer)};
  for (const {module, name} of WebAssembly.Module.imports(binary)) {
    const fn = session.imports[name];
    if (module !== 'env' || !fn) throw Error('Unexpected guest import ' + module + '.' + name);
    env[name] = fn.wasm ?? ((...args) => fn(ctx, ...args));
  }
  const consume = env.webgpu_device_shader_module;
  env.webgpu_device_shader_module = (id, ptr, size) => {
    code = new Uint8Array(app.memory.buffer, ptr, size).slice();
    offset = ptr;
    return consume(id, ptr, size);
  };
  app = (await WebAssembly.instantiate(binary, {env})).exports;
  const device = env.browser_device();
  const shader = app.create_module(device);
  if (!shader || !code) throw Error('Missing guest module');
  const sha256 = await digest(code);
  if (!manifest.split('\n').includes('sha256=' + sha256)) throw Error('Mip shader digest differs from manifest');
  const pipeline = await preparePipeline(session.imports, device, shader);
  return {borrow:session.borrow, sha256, span:{offset, size:code.length},
    record(pass, previous, next, width, height, layers) {
      session.recordComputePass(pass, id =>
        app.record_level(device, id, pipeline, previous, next, ...bindings, width, height, layers));
    }};
}

export async function capture({saveReadback, moduleOnly = false, discard = false, physicalOnly = false, observeDevice} = {}) {
  const {openBorrowedGraphics} = await import('./graphics-imports.mjs');
  const adapter = await navigator.gpu.requestAdapter();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  if (physicalOnly && adapter.info.isFallbackAdapter !== false) throw Error('Physical WebGPU adapter required');
  const device = await adapter.requestDevice();
  const errors = [];
  device.addEventListener('uncapturederror', event => errors.push(event.error.message));
  try {
    const session = await openBorrowedGraphics(device);
    try {
      observeDevice?.(device);
      device.pushErrorScope('validation');
      const app = await openMip(session);
      const cases = [];
      if (!moduleOnly) {
        for (const [id,w,h,n] of [[0,128,128,8],[1,128,128,8],[2,19,15,2]])
          cases.push(await replay(device, app, id, w, h, n, saveReadback, discard));
      }
      const validation = await device.popErrorScope();
      if (validation || errors.length) throw Error(validation?.message ?? errors.join('\n'));
      const {vendor, architecture, description, device: id, driver, backend, isFallbackAdapter} = adapter.info;
      return {vendor, architecture, description, id, driver, backend, isFallbackAdapter, shader:app.sha256,
        span:app.span, completed:!moduleOnly, discarded:discard, validationErrors:errors.length, cases};
    } finally { await session.finish(false); }
  } finally { device.destroy(); }
}
