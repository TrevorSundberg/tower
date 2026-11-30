import {presentCanvas} from './presentation.mjs';

const canvas = document.querySelector('canvas');
const {width, height} = canvas;
const size = [width, height];
const pitch = width * 4; // Exactly one WebGPU-aligned row at the fixture extent.
const frameBytes = pitch * height;
const perspective = canvas.dataset.varying === 'perspective';
const vertices = perspective ? 3 : 6;
const vertexBytes = vertices * 4; // Both bindings have stride four.
const incomplete = new URLSearchParams(location.search).has('incomplete-swap');

async function asset(name) {
  const response = await fetch(name);
  if (!response.ok) throw Error(name + ' returned HTTP ' + response.status);
  return response;
}

async function open() {
  const adapter = await navigator.gpu?.requestAdapter({powerPreference:'high-performance'});
  if (!adapter) throw Error('No WebGPU adapter');
  const device = await adapter.requestDevice();
  const format = navigator.gpu.getPreferredCanvasFormat();
  const resources = [];
  let presenter;
  async function close() {
    try {
      if (presenter) await presenter.close();
      else await device.queue.onSubmittedWorkDone();
    } finally {
      for (const resource of resources) resource.destroy();
      device.destroy();
    }
  }
  function buffer(label, size, usage, data) {
    const result = device.createBuffer({label, size, usage, mappedAtCreation:!!data});
    resources.push(result);
    if (data) {
      new Uint8Array(result.getMappedRange()).set(data);
      result.unmap();
    }
    return result;
  }
  async function stream(name, editBytes = 0) {
    const data = new Uint8Array(await (await asset(name + '.bin')).arrayBuffer());
    if (data.length !== vertexBytes + editBytes) throw Error('Unexpected stream length in ' + name);
    return {
      source:buffer(name + ' upload', data.length, GPUBufferUsage.COPY_SRC, data),
      vertex:buffer(name, vertexBytes, GPUBufferUsage.VERTEX | GPUBufferUsage.COPY_DST),
    };
  }
  async function shader(name) {
    const code = await (await asset(name + '.wgsl')).text();
    const module = device.createShaderModule({label:name, code});
    const {messages} = await module.getCompilationInfo();
    for (const message of messages) if (message.type === 'error') throw Error(message.message);
    return module;
  }
  try {
    const positions = await stream('positions');
    const colors = await stream('colors', perspective ? 4 : 0);
    const pipeline = await device.createRenderPipelineAsync({
      layout:'auto',
      vertex:{module:await shader('vertex'), entryPoint:'main',
        buffers:['sint16x2', perspective ? 'float32' : 'uint32'].map((format, shaderLocation) => ({
          arrayStride:4, stepMode:'vertex', attributes:[{offset:0, shaderLocation, format}],
        }))},
      fragment:{module:await shader('fragment'), entryPoint:'main', targets:[{format}]},
      primitive:{topology:'triangle-list'},
    });
    const staging = buffer('both frames', 2 * frameBytes, GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ);
    const saved = ['original', perspective ? 'edited' : 'swapped'].map(label => {
      const texture = device.createTexture({label, size, format,
        usage:GPUTextureUsage.COPY_SRC | GPUTextureUsage.COPY_DST});
      resources.push(texture);
      return texture;
    });
    let recorded = false, selected = 0;
    function fitCanvas(dpr) {
      // Keep the intrinsic rectangle intact until compositing. Fractional CSS
      // layout sizes can snap to a smaller rectangle before the texture is sampled.
      canvas.style.transform = 'scale(' + 1 / dpr + ')';
      canvas.parentElement.style.height = height / dpr + 'px';
    }
    presenter = presentCanvas(canvas, device, ({encoder, texture, width:w, height:h}) => {
      if (w !== width || h !== height) throw Error('Unexpected canvas extent');
      if (!recorded) {
        encoder.copyBufferToBuffer(positions.source, 0, positions.vertex, 0, positions.vertex.size);
        encoder.copyBufferToBuffer(colors.source, 0, colors.vertex, 0, colors.vertex.size);
        for (let frame = 0; frame < saved.length; frame++) {
          if (frame === 1) {
            if (perspective) {
              encoder.copyBufferToBuffer(colors.source, vertexBytes, colors.vertex, 4, 4);
            } else {
              encoder.copyBufferToBuffer(colors.source, 12, colors.vertex, 0, 4);
              if (!incomplete) encoder.copyBufferToBuffer(colors.source, 0, colors.vertex, 12, 4);
            }
          }
          const pass = encoder.beginRenderPass({colorAttachments:[{
            view:texture.createView(), loadOp:'clear', storeOp:'store',
            clearValue:[17/255, 34/255, 51/255, 1],
          }]});
          pass.setPipeline(pipeline);
          pass.setVertexBuffer(0, positions.vertex);
          pass.setVertexBuffer(1, colors.vertex);
          pass.draw(vertices, 1, 0, 0);
          pass.end();
          encoder.copyTextureToBuffer({texture}, {buffer:staging, offset:frame * frameBytes, bytesPerRow:pitch}, size);
          encoder.copyTextureToTexture({texture}, {texture:saved[frame]}, size);
        }
        recorded = true;
      }
      encoder.copyTextureToTexture({texture:saved[selected]}, {texture}, size);
      return selected;
    }, status => {
      if (status.state === 'submitted') document.querySelector('#frame').textContent = saved[status.frame].label;
      if (status.detail) document.querySelector('#error').textContent = status.detail;
    }, {format, onDensityChange:fitCanvas,
      usage:GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC | GPUTextureUsage.COPY_DST});
    presenter.setPlaying(false);
    for (const [index, texture] of saved.entries()) {
      document.getElementById(texture.label).onclick = () => { selected = index; presenter.step(); };
    }
    // The host check requests the complete pair after the first RAF submitted it.
    window.readVertexFrames = async () => {
      if (!recorded) throw Error('No recorded frames');
      await device.queue.onSubmittedWorkDone();
      await staging.mapAsync(GPUMapMode.READ);
      try { return Array.from(new Uint8Array(staging.getMappedRange())); }
      finally { staging.unmap(); }
    };
    window.addEventListener('pagehide', () => { void close(); }, {once:true});
  } catch (error) {
    await close();
    throw error;
  }
}
open().catch(error => { document.querySelector('#error').textContent = String(error); });
