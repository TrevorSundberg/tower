// Browser transport for the qualified smooth_vertex/smooth_fragment pipeline.
// Read the products of Tower + naga and webgpu/fixture.tower from the checkout.
// Pin their qualified bytes independently of the site's editable project catalog.
import {readFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';

const root = new URL('../../../scaffolding/examples/shader_vertex_color/webgpu/perspective/', import.meta.url);
const hashes = {
  'vertex.wgsl':'bb1498c8ee8c8c8830f8db700a30a456328074b53ab57a1f1b4fb1287d93706e',
  'fragment.wgsl':'8d0b8d8464be94e4197a6179ae73330c6d5900fd808b3b52effa9805b271363c',
  'positions.bin':'8844b781327e7e8e50af8b4ced2ff4b11e398e55a4fad14189e251d0b7d7c7c5',
  'colors.bin':'c215755794210e90d92868eb5012e9d07820ff8605477a9de6e9744d7ba3cbe9',
};

export async function loadPerspectiveReference() {
  const inputs = {};
  for (const [name, expected] of Object.entries(hashes)) {
    const data = await readFile(new URL(name, root));
    const digest = createHash('sha256').update(data).digest('hex');
    if (digest !== expected) throw Error(name + ' reference SHA-256 mismatch: ' + digest);
    inputs[name] = name.endsWith('.wgsl') ? data.toString('utf8') : Array.from(data);
  }
  // Only the two independent reference images belong to this test. Each
  // comparison still captures the editor's current presentation.
  const frames = new Map();
  return async (canvas, edited) => {
    if (!frames.has(edited)) {
      const rgba = await canvas.evaluate(renderPerspectiveReference, {inputs, edited});
      frames.set(edited, Buffer.from(rgba));
    }
    return frames.get(edited);
  };
}

// The canvas supplies only its device and format. All pipeline inputs, bindings,
// target pixels and transfer buffers belong to the reference draw.
async function renderPerspectiveReference(canvas, {inputs, edited}) {
  const adapter = await navigator.gpu.requestAdapter();
  const device = await adapter.requestDevice(), format = 'rgba8unorm';
  const width = 64, height = 32, bytesPerRow = width * 4;
  const size = {width, height};
  const resources = [];
  function vertices(data) {
    const buffer = device.createBuffer({size:data.length, usage:GPUBufferUsage.VERTEX, mappedAtCreation:true});
    resources.push(buffer);
    new Uint8Array(buffer.getMappedRange()).set(data);
    buffer.unmap();
    return buffer;
  }
  device.pushErrorScope('validation');
  try {
    const module = name => device.createShaderModule({code:inputs[name + '.wgsl']});
    const pipeline = await device.createRenderPipelineAsync({
      layout:'auto',
      vertex:{module:module('vertex'), entryPoint:'main',
        buffers:['sint16x2', 'float32'].map((format, shaderLocation) => ({
          arrayStride:4, attributes:[{shaderLocation, offset:0, format}],
        }))},
      fragment:{module:module('fragment'), entryPoint:'main', targets:[{format}]},
      primitive:{topology:'triangle-list'},
    });
    const positions = vertices(inputs['positions.bin']);
    // The fourth f32 word is the qualified replacement for vertex one.
    const values = Uint8Array.from(inputs['colors.bin']);
    if (edited) values.copyWithin(4, 12, 16);
    const colors = vertices(values.subarray(0, 12));
    const texture = device.createTexture({size, format, usage:GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC});
    resources.push(texture);
    const readback = device.createBuffer({size:bytesPerRow * height, usage:GPUBufferUsage.MAP_READ | GPUBufferUsage.COPY_DST});
    resources.push(readback);
    const encoder = device.createCommandEncoder();
    const pass = encoder.beginRenderPass({colorAttachments:[{view:texture.createView(),
      clearValue:[17/255, 34/255, 51/255, 1], loadOp:'clear', storeOp:'store'}]});
    pass.setPipeline(pipeline);
    pass.setVertexBuffer(0, positions);
    pass.setVertexBuffer(1, colors);
    pass.draw(3);
    pass.end();
    encoder.copyTextureToBuffer({texture}, {buffer:readback, bytesPerRow}, size);
    device.queue.submit([encoder.finish()]);
    await readback.mapAsync(GPUMapMode.READ);
    const rgba = new Uint8Array(readback.getMappedRange()).slice();
    readback.unmap();
    if (format === 'bgra8unorm') {
      for (let i = 0; i < rgba.length; i += 4) [rgba[i], rgba[i+2]] = [rgba[i+2], rgba[i]];
    } else if (format !== 'rgba8unorm') throw Error('Unsupported reference format: ' + format);
    return Array.from(rgba);
  } finally {
    for (const resource of resources) resource.destroy();
    const error = await device.popErrorScope();
    device.destroy();
    if (error) throw Error('Perspective reference: ' + error.message);
  }
}
