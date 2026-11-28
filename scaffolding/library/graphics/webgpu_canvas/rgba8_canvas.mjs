import {presentCanvas} from './presentation.mjs';

// Nearest-neighbor blit. Tower supplies every source pixel and advances its own clock.
const blit = `
@vertex fn vs(@builtin(vertex_index) index: u32) -> @builtin(position) vec4f {
  let v = array(vec2f(-1,-1), vec2f(3,-1), vec2f(-1,3));
  return vec4f(v[index],0,1);
}
@group(0) @binding(0) var image: texture_2d<f32>;
@group(0) @binding(1) var nearest: sampler;
@group(0) @binding(2) var<uniform> extent: vec2f;
@fragment fn fs(@builtin(position) pos: vec4f) -> @location(0) vec4f {
  return textureSampleLevel(image, nearest, pos.xy / extent, 0);
}`;

export async function openRgba8Canvas(canvas, wasmURL, onStatus = () => {}, adapterOptions = {}, imports = {}) {
  if (!navigator.gpu) throw Error('WebGPU unavailable in this browser or context');
  const adapter = await navigator.gpu.requestAdapter(adapterOptions);
  if (!adapter) throw Error('No WebGPU adapter');
  const info = adapter.info;
  const identity = Object.fromEntries(['vendor','architecture','device','description','backend',
    'driver','type','isFallbackAdapter'].map(key => [key, info[key] ?? null]));
  onStatus({state:'adapter', identity});
  const device = await adapter.requestDevice();
  const format = navigator.gpu.getPreferredCanvasFormat();
  try {
    const shader = device.createShaderModule({code:blit});
    const pipeline = await device.createRenderPipelineAsync({layout:'auto',
      vertex:{module:shader, entryPoint:'vs'}, fragment:{module:shader, entryPoint:'fs', targets:[{format}]}});
    const sampler = device.createSampler();
    const extent = device.createBuffer({size:8, usage:GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST});
    let image, group, instance, expectingImage = false;
    function upload(pointer, width, height) {
      if (!expectingImage) throw Error('Unexpected RGBA8 upload outside frame or duplicate upload');
      expectingImage = false;
      if (!width || !height || width > device.limits.maxTextureDimension2D || height > device.limits.maxTextureDimension2D)
        throw Error('Invalid RGBA8 source extent: ' + width + ' × ' + height);
      const pixels = new Uint8Array(instance.exports.memory.buffer, pointer >>> 0, width * height * 4);
      if (!image || image.width !== width || image.height !== height) {
        image?.destroy();
        image = device.createTexture({size:[width,height], format:'rgba8unorm',
          usage:GPUTextureUsage.TEXTURE_BINDING | GPUTextureUsage.COPY_DST});
        group = device.createBindGroup({layout:pipeline.getBindGroupLayout(0), entries:[
          {binding:0, resource:image.createView()}, {binding:1, resource:sampler}, {binding:2, resource:{buffer:extent}}]});
      }
      device.queue.writeTexture({texture:image}, pixels, {bytesPerRow:width * 4}, [width,height]);
    }
    const response = await fetch(wasmURL);
    if (!response.ok) throw Error('Unable to load Tower Wasm: HTTP ' + response.status);
    ({instance} = await WebAssembly.instantiateStreaming(response, {...imports, env:{...imports.env, canvas_upload_rgba8:upload}}));
    instance.exports.tower_main();
    const presenter = presentCanvas(canvas, device, ({encoder, texture, advance, width, height}) => {
      expectingImage = true;
      const frame = instance.exports.canvas_frame(advance) >>> 0;
      if (expectingImage) throw Error('Missing RGBA8 upload for this frame');
      device.queue.writeBuffer(extent, 0, new Float32Array([width, height]));
      const pass = encoder.beginRenderPass({colorAttachments:[{view:texture.createView(),
        loadOp:'clear', storeOp:'store', clearValue:[0,0,0,1]}]});
      pass.setPipeline(pipeline);
      pass.setBindGroup(0, group);
      pass.draw(3);
      pass.end();
      return frame;
    }, event => {
      if (['closed','device-lost','render-error','gpu-error'].includes(event.state)) device.destroy();
      onStatus(event);
    }, {format});
    return {...presenter, device, identity};
  } catch (error) {
    device.destroy();
    throw error;
  }
}
