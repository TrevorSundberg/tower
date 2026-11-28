import {presentCanvas} from './presentation.mjs';

const element = id => document.getElementById(id);
const canvas = document.querySelector('canvas');
const variants = ['original', 'edited'];
let active = variants[0];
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
for (const name of variants) {
  element(name).onclick = () => {
    active = name;
    for (const id of variants) element(id).setAttribute('aria-pressed', String(id === active));
    element('source').href = 'shaders/' + active + '.tower';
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
    const pipelines = new Map();
    for (const name of variants) {
      pipelines.set(name, await device.createRenderPipelineAsync({
        label:name, layout:'auto', vertex:{module:vertex, entryPoint:'main'},
        fragment:{module:await module(name), entryPoint:'main', targets:[{format}]},
        primitive:{topology:'triangle-list'},
      }));
    }
    presenter = presentCanvas(canvas, device, ({encoder, texture}) => {
      const pass = encoder.beginRenderPass({colorAttachments:[{
        view:texture.createView(), loadOp:'clear', storeOp:'store', clearValue:[0, 0, 0, 1],
      }]});
      pass.setPipeline(pipelines.get(active));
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
      if (!event.persisted) presenter.close().finally(() => device.destroy()).catch(report);
    });
  } catch (error) {
    device.destroy();
    throw error;
  }
}
open().catch(report);
