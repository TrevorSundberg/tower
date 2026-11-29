const canvas = document.querySelector('canvas');
const status = document.querySelector('#status');
const controls = [...document.querySelectorAll('button,select')];
const flat = new URLSearchParams(location.search).has('flat');
document.querySelector('#first-control').hidden = !flat;
const offset = 256;
const word = Uint32Array.BYTES_PER_ELEMENT;

async function asset(path) {
  const r = await fetch(path);
  if (!r.ok) throw Error(path + ' returned HTTP ' + r.status);
  return r;
}

async function open() {
  const adapter = await navigator.gpu?.requestAdapter({powerPreference:'high-performance'});
  if (!adapter) throw Error('No WebGPU adapter available');
  const device = await adapter.requestDevice();
  const queue = device.queue;
  const context = canvas.getContext('webgpu');
  const format = 'rgba8unorm';
  const buffers = [];
  let active, stopping = false, retire, deviceError;
  const report = error => { status.textContent = String(error); };
  device.addEventListener('uncapturederror', e => { deviceError = e.error; report(deviceError); });
  device.lost.then(info => {
    if (!stopping) { deviceError = Error('Device lost: ' + info.message); report(deviceError); }
  });

  async function buffer(label, usage, file) {
    const data = await (await asset('data/' + file + '.bin')).arrayBuffer();
    const result = device.createBuffer({label, size:data.byteLength, usage:usage | GPUBufferUsage.COPY_DST});
    buffers.push(result);
    queue.writeBuffer(result, 0, data);
    return result;
  }
  async function shader(name) {
    const label = 'shaders/' + name + '.wgsl';
    const module = device.createShaderModule({label, code:await (await asset(label)).text()});
    const errors = (await module.getCompilationInfo()).messages.filter(m => m.type === 'error');
    if (errors.length) throw Error(label + ': ' + errors.map(m => m.message).join('\n'));
    return module;
  }
  function close() {
    if (!retire) {
      stopping = true;
      for (const c of controls) c.disabled = true;
      retire = (async () => {
        try { await active; }
        finally {
          try { await queue.onSubmittedWorkDone(); }
          finally {
            context?.unconfigure();
            for (const b of buffers.reverse()) b.destroy();
            device.destroy();
          }
        }
      })();
    }
    return retire;
  }
  try {
    if (!context || offset % device.limits.minStorageBufferOffsetAlignment)
      throw Error('Canvas or 256-byte storage binding unavailable');
    context.configure({device, format, alphaMode:'opaque',
      usage:GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC});
    const compute = await device.createComputePipelineAsync({label:'vertex count', layout:'auto',
      compute:{module:await shader('count'), entryPoint:'main'}});
    const raster = await device.createRenderPipelineAsync({label:flat ? 'flat vertex color' : 'triangle', layout:'auto',
      vertex:{module:await shader(flat ? 'flat_vertex' : 'triangle'), entryPoint:'main'},
      fragment:{module:await shader(flat ? 'flat_fragment' : 'draw_color'), entryPoint:'main', targets:[{format}]}});

    const command = await buffer('draw command', GPUBufferUsage.STORAGE | GPUBufferUsage.INDIRECT |
      GPUBufferUsage.COPY_SRC, 'initial');
    const seeds = await buffer('count inputs', GPUBufferUsage.COPY_SRC, flat ? 'flat_inputs' : 'inputs');
    const color = !flat && await buffer('orange', GPUBufferUsage.UNIFORM, 'color');
    const storage = device.createBindGroup({layout:compute.getBindGroupLayout(0),
      entries:[{binding:0, resource:{buffer:command, offset, size:word}}]});
    const uniform = !flat && device.createBindGroup({layout:raster.getBindGroupLayout(0),
      entries:[{binding:0, resource:{buffer:color}}]});
    const expected = [];
    for (const name of flat ? ['zero','three','zero_four','three_four'] : ['zero','three'])
      expected.push(new Uint8Array(await (await asset('data/' + name + '.bin')).arrayBuffer()));

    function beginRender(encoder, texture) {
      const pass = encoder.beginRenderPass({colorAttachments:[{view:texture.createView(),
        loadOp:'clear', storeOp:'store', clearValue:[17/255,34/255,51/255,1]}]});
      pass.setPipeline(raster);
      if (uniform) pass.setBindGroup(0, uniform);
      return pass;
    }

    async function frame(enabled) {
      if (enabled !== 0 && enabled !== 1) throw Error('Input must be zero or one');
      const first = flat ? Number(document.querySelector('#first').value) : 0;
      const reference = expected[(first === 4 ? 2 : 0) + enabled];
      const [width,height] = document.querySelector('#size').value.split('x').map(Number);
      if (canvas.width !== width) canvas.width = width;
      if (canvas.height !== height) canvas.height = height;
      const stride = Math.ceil(width * word / 256) * 256;
      const pixelsOffset = Math.ceil(command.size / 256) * 256;
      const length = pixelsOffset + stride * height;
      const staging = device.createBuffer({label:'frame readback', size:length,
        usage:GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
      try {
        const encoder = device.createCommandEncoder();
        const texture = context.getCurrentTexture();
        encoder.copyBufferToBuffer(seeds, enabled * word, command, offset, word);
        if (flat) encoder.copyBufferToBuffer(seeds, first === 4 ? 2 * word : 0, command, offset + 2 * word, word);
        const pass = encoder.beginComputePass();
        pass.setPipeline(compute);
        pass.setBindGroup(0, storage);
        pass.dispatchWorkgroups(1);
        pass.end();
        const render = beginRender(encoder, texture);
        render.drawIndirect(command, offset);
        render.end();
        encoder.copyBufferToBuffer(command, 0, staging, 0, command.size);
        encoder.copyTextureToBuffer({texture}, {buffer:staging, offset:pixelsOffset, bytesPerRow:stride},
          {width, height});
        queue.submit([encoder.finish()]);
        await queue.onSubmittedWorkDone();
        await staging.mapAsync(GPUMapMode.READ, 0, length);
        const bytes = new Uint8Array(staging.getMappedRange(0, length)).slice();
        if (deviceError) throw deviceError;
        if (reference.length !== command.size ||
            !reference.every((v,i) => v === bytes[i])) throw Error('Guarded draw command mismatch');
        const count = new DataView(bytes.buffer).getUint32(offset,true);
        status.textContent = 'Completed · ' + count + ' vertices · ' + width + ' × ' + height;
        return {bytes, length, stride, pixelsOffset, commandBytes:command.size, width, height, count};
      } finally {
        if (staging.mapState === 'mapped') staging.unmap();
        staging.destroy();
      }
    }

    async function refuse() {
      const invalid = device.createBuffer({label:'storage only', size:command.size, usage:GPUBufferUsage.STORAGE});
      try {
        device.pushErrorScope('validation');
        try {
          const encoder = device.createCommandEncoder();
          const pass = beginRender(encoder, context.getCurrentTexture());
          pass.drawIndirect(invalid, offset);
          pass.end();
          encoder.finish();
        } finally {
          const error = await device.popErrorScope();
          if (!(error instanceof GPUValidationError) || !/indirect/i.test(error.message))
            throw Error('Expected missing INDIRECT usage error, got ' + error?.message);
          status.textContent = error.message;
        }
      } finally { invalid.destroy(); }
    }

    // One caller owns the canvas texture and staging map until its frame drains.
    function run(action) {
      if (active || stopping) throw Error('Canvas busy or closed');
      for (const c of controls) c.disabled = true;
      active = action().finally(() => {
        active = undefined;
        if (!stopping) for (const c of controls) c.disabled = false;
      });
      return active;
    }
    let selected = 1;
    const draw = input => run(() => { selected = input; return frame(input); });
    const negative = () => run(refuse);
    document.querySelector('#clear').onclick = () => draw(0).catch(report);
    document.querySelector('#triangle').onclick = () => draw(1).catch(report);
    document.querySelector('#first').onchange = () => draw(selected).catch(report);
    document.querySelector('#size').onchange = () => draw(selected).catch(report);
    document.querySelector('#refuse').onclick = () => negative().catch(report);
    window.addEventListener('pagehide', e => { if (!e.persisted) close().catch(report); });
    await draw(selected);
    return {draw, negative, close};
  } catch (error) { await close(); throw error; }
}
window.indirectReady = open();
window.indirectReady.catch(error => { status.textContent = String(error); });
