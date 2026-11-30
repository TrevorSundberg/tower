import {presentCanvas} from './presentation.mjs';

const element = id => document.getElementById(id);
const canvas = document.querySelector('canvas');
const colors = {orange:0x002854e1, green:0x005aaa18};
let active = 'orange';
let presenter;
function report(error) {
  element('error').textContent = String(error);
}

element('extent').onchange = event => {
  const [w, h] = event.target.value.split('x');
  canvas.style.setProperty('--width', w + 'px');
  canvas.style.setProperty('--ratio', w + ' / ' + h);
};
element('full').onclick = () => canvas.requestFullscreen().catch(report);
for (const name of Object.keys(colors)) {
  element(name).onclick = () => {
    active = name;
    for (const id of Object.keys(colors)) element(id).setAttribute('aria-pressed', String(id === active));
    presenter?.step();
  };
}

async function open() {
  if (!navigator.gpu) throw Error('WebGPU is unavailable in this browser context.');
  const adapter = await navigator.gpu.requestAdapter({powerPreference:'high-performance'});
  if (!adapter) throw Error('The browser could not provide a WebGPU adapter.');
  const device = await adapter.requestDevice();
  const format = navigator.gpu.getPreferredCanvasFormat();
  async function module(name) {
    const path = 'shaders/' + name + '.wgsl';
    const response = await fetch(path);
    if (!response.ok) throw Error(path + ' returned HTTP ' + response.status);
    const shader = device.createShaderModule({label:path, code:await response.text()});
    const diagnostics = await shader.getCompilationInfo();
    const errors = diagnostics.messages.filter(entry => entry.type === 'error');
    if (errors.length) throw Error(path + ': ' + errors.map(entry => entry.message).join('\n'));
    return shader;
  }
  try {
    const vertex = await module('triangle');
    const pipeline = await device.createRenderPipelineAsync({
      label:'three regions', layout:'auto', vertex:{module:vertex, entryPoint:'main'},
      fragment:{module:await module('draw_color'), entryPoint:'main', targets:[{format}]},
      primitive:{topology:'triangle-list'},
    });
    const word = new DataView(new ArrayBuffer(4));
    const buffer = device.createBuffer({label:'draw color', size:word.byteLength,
      usage:GPUBufferUsage.UNIFORM | GPUBufferUsage.COPY_DST});
    const group = device.createBindGroup({label:'draw color', layout:pipeline.getBindGroupLayout(0),
      entries:[{binding:0, resource:{buffer, offset:0, size:word.byteLength}}]});
    presenter = presentCanvas(canvas, device, ({encoder, texture}) => {
      word.setUint32(0, colors[active], true);
      device.queue.writeBuffer(buffer, 0, word);
      const pass = encoder.beginRenderPass({colorAttachments:[{
        view:texture.createView(), loadOp:'clear', storeOp:'store', clearValue:[0, 0, 0, 1],
      }]});
      pass.setPipeline(pipeline);
      pass.setBindGroup(0, group);
      pass.draw(3);
      pass.end();
      return active;
    }, status => {
      if (status.state === 'submitted') {
        element('frame').textContent = [adapter.info.description || adapter.info.vendor || 'WebGPU',
          status.width + ' × ' + status.height, format].join('  /  ');
      } else if (status.detail) {
        report(status.state + ': ' + status.detail);
      }
    }, {format});
    presenter.setPlaying(false);
    window.addEventListener('pagehide', event => {
      if (!event.persisted) presenter.close().finally(() => { buffer.destroy(); device.destroy(); }).catch(report);
    });
  } catch (error) {
    device.destroy();
    throw error;
  }
}
open().catch(report);
