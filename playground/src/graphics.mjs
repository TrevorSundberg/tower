import {compilerSelection} from './compiler-selection.mjs';
import {projectSources} from './projects.mjs';
import {linkInputsForTarget} from './targets.mjs';

const owners = new WeakMap();
const word = Uint32Array.BYTES_PER_ELEMENT;
const format = 'rgba8unorm';
// The Vulkan DrawPacket reserves a 256-byte guard before the four draw words.
const commandOffset = 256;

function ownCanvas(canvas, signal) {
  if (signal?.aborted) throw new DOMException('Graphics run cancelled', 'AbortError');
  owners.get(canvas)?.cancel();
  const controller = new AbortController();
  const cancel = () => controller.abort();
  const owner = {signal:controller.signal, cancel};
  owners.set(canvas, owner);
  signal?.addEventListener('abort', cancel, {once:true});
  owner.signal.addEventListener('abort', () => {
    signal?.removeEventListener('abort', cancel);
    if (owners.get(canvas) === owner) {
      owners.delete(canvas);
      owner.context?.unconfigure();
    }
    // A completed frame keeps its device while the canvas presents it.
    // In-flight work retains its device through the queue drain in draw().
    owner.presentedDevice?.destroy();
  }, {once:true});
  return owner;
}

function compileFrame(project, signal) {
  return new Promise((resolve, reject) => {
    signal.throwIfAborted();
    const worker = new Worker(new URL(import.meta.url.endsWith('.mjs') ?
      './graphics-worker.mjs' : './graphics-worker.js', import.meta.url), {type:'module'});
    const stop = () => {
      signal.removeEventListener('abort', abort);
      worker.terminate();
    };
    const abort = () => { stop(); reject(signal.reason); };
    signal.addEventListener('abort', abort, {once:true});
    worker.onmessage = ({data}) => {
      stop();
      if (data.error !== undefined) reject(Object.assign(Error(data.error), {
        errorFile:data.errorFile, errorOffset:data.errorOffset,
      }));
      else resolve(data);
    };
    worker.onerror = event => { stop(); reject(Error(event.message || 'Graphics worker failed')); };
    worker.onmessageerror = () => { stop(); reject(Error('Invalid graphics worker message')); };
    try {
      worker.postMessage({files:project.files, builtins:project.builtins, library:project.library ?? '.tower',
        entry:projectSources(project)[0]?.path, compiler:compilerSelection(), stdin:project.stdin,
        inputs:linkInputsForTarget(project.links ?? {}, 'wasm')});
    } catch (error) { stop(); reject(error); }
  });
}

async function checked(device, action) {
  device.pushErrorScope('out-of-memory');
  device.pushErrorScope('internal');
  device.pushErrorScope('validation');
  try {
    return await action();
  } finally {
    const errors = await Promise.all([device.popErrorScope(), device.popErrorScope(), device.popErrorScope()]);
    const failure = errors.find(Boolean);
    if (failure) throw Error(failure.message);
  }
}

async function shaderModule(device, path, code) {
  const module = device.createShaderModule({label:path, code});
  const messages = (await module.getCompilationInfo()).messages.filter(message => message.type === 'error');
  if (messages.length) throw Error(messages.map(m => path + ':' + m.lineNum + ':' + m.linePos + ' ' + m.message).join('\n'));
  return module;
}

async function draw(owner, canvas, frame, files) {
  const code = shaderSource(frame.shader, files);
  const perspective = frame.kind === 'perspective';
  const fragmentCode = perspective && shaderSource(frame.fragment, files);
  const {signal} = owner;
  signal.throwIfAborted();
  const adapter = await navigator.gpu?.requestAdapter().catch(error => {
    throw Error('WebGPU adapter request failed: ' + error.message, {cause:error});
  });
  signal.throwIfAborted();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  const device = await adapter.requestDevice().catch(error => {
    throw Error('WebGPU device request failed: ' + error.message, {cause:error});
  });
  const resources = [];
  const {width, height, clearRGB} = frame;
  const size = {width, height};
  const clearValue = [clearRGB & 255, (clearRGB >>> 8) & 255, (clearRGB >>> 16) & 255, 255].map(v => v / 255);
  const queue = device.queue;
  let lost;
  device.lost.then(info => { lost = Error('WebGPU device lost: ' + (info.message || info.reason)); });
  function current() {
    signal.throwIfAborted();
    if (lost) throw lost;
  }
  function buffer(label, usage, size, data) {
    const result = device.createBuffer({label, usage, size, mappedAtCreation:data !== undefined});
    resources.push(result);
    if (data) {
      new Uint8Array(result.getMappedRange()).set(data);
      result.unmap();
    }
    return result;
  }
  try {
    current();
    if (width > device.limits.maxTextureDimension2D || height > device.limits.maxTextureDimension2D)
      throw Error('Canvas extent exceeds the WebGPU device limit');
    const indirect = frame.kind === 'indirect';
    if (!indirect && !perspective && frame.kind !== 'vertex-color') throw Error('Unknown graphics submission');
    let readback, packet;
    const {target, commands} = await checked(device, async () => {
      const module = await shaderModule(device, frame.shader, code);
      const vertex = {module, entryPoint:'main'};
      const fragment = {module, entryPoint:'main', targets:[{format}]};
      if (indirect) {
        vertex.entryPoint = frame.flat ? 'flat_vertex' : 'uniform_vertex';
        fragment.entryPoint = frame.flat ? 'flat_fragment' : 'uniform_fragment';
      } else {
        vertex.buffers = ['sint16x2', perspective ? 'float32' : 'uint32'].map((format, shaderLocation) => ({
          arrayStride:word, stepMode:'vertex', attributes:[{format, shaderLocation, offset:0}],
        }));
        if (perspective) fragment.module = await shaderModule(device, frame.fragment, fragmentCode);
        else {
          vertex.entryPoint = 'bound_vertex';
          fragment.entryPoint = 'flat_fragment';
        }
      }
      current();
      const raster = await device.createRenderPipelineAsync({layout:'auto', vertex, fragment,
        primitive:{topology:'triangle-list'}});
      current();
      const target = device.createTexture({label:'Tower frame', size, format,
        usage:GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC});
      resources.push(target);
      const encoder = device.createCommandEncoder();
      const beginPass = () => {
        const pass = encoder.beginRenderPass({colorAttachments:[{
          view:target.createView(), loadOp:'clear', storeOp:'store', clearValue,
        }]});
        pass.setPipeline(raster);
        return pass;
      };
      if (indirect) {
        const compute = await device.createComputePipelineAsync({layout:'auto', compute:{module, entryPoint:'vertex_count'}});
        current();
        if (commandOffset % device.limits.minStorageBufferOffsetAlignment !== 0)
          throw Error('Device cannot bind the guarded command at byte ' + commandOffset);
        packet = new Uint8Array(commandOffset + frame.command.byteLength + 3 * word);
        packet.fill(0xa5, 0, commandOffset);
        packet.set(frame.command, commandOffset);
        packet.fill(0x5a, commandOffset + frame.command.byteLength);
        const usage = GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC |
          (frame.missingIndirect ? 0 : GPUBufferUsage.INDIRECT);
        const command = buffer('Guarded drawIndirect command', usage, packet.length, packet);
        const storage = device.createBindGroup({layout:compute.getBindGroupLayout(0), entries:[
          {binding:0, resource:{buffer:command, offset:commandOffset, size:word}},
        ]});
        const dispatch = encoder.beginComputePass();
        dispatch.setPipeline(compute);
        dispatch.setBindGroup(0, storage);
        dispatch.dispatchWorkgroups(1);
        dispatch.end();
        const pass = beginPass();
        if (!frame.flat) {
          const rgb = new Uint8Array(word);
          new DataView(rgb.buffer).setUint32(0,frame.uniformRGB,true);
          const uniform = buffer('Fragment color', GPUBufferUsage.UNIFORM, word, rgb);
          pass.setBindGroup(0, device.createBindGroup({layout:raster.getBindGroupLayout(0), entries:[
            {binding:1, resource:{buffer:uniform}},
          ]}));
        }
        pass.drawIndirect(command, commandOffset);
        pass.end();
        readback = buffer('Draw command readback', GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ, packet.length);
        encoder.copyBufferToBuffer(command, 0, readback, 0, packet.length);
      } else {
        const positions = buffer('Signed XY positions', GPUBufferUsage.VERTEX, frame.positions.byteLength, frame.positions);
        let colors;
        if (perspective) {
          colors = buffer('Vertex red values', GPUBufferUsage.VERTEX, frame.colors.byteLength, frame.colors);
        } else {
          const source = buffer('Original color words', GPUBufferUsage.COPY_SRC, frame.colors.byteLength, frame.colors);
          colors = buffer('Bound colors', GPUBufferUsage.COPY_DST | GPUBufferUsage.VERTEX, frame.colors.byteLength);
          encoder.copyBufferToBuffer(source, 0, colors, 0, frame.colors.byteLength);
          if (frame.swapA !== frame.swapB) {
            encoder.copyBufferToBuffer(source, frame.swapA * word, colors, frame.swapB * word, word);
            encoder.copyBufferToBuffer(source, frame.swapB * word, colors, frame.swapA * word, word);
          }
        }
        const pass = beginPass();
        pass.setVertexBuffer(0, positions);
        pass.setVertexBuffer(1, colors);
        pass.draw(frame.count);
        pass.end();
      }
      return {target, commands:encoder.finish()};
    });
    current();
    // Validate before submitting, particularly the missing-INDIRECT control.
    await checked(device, () => queue.submit([commands]));
    let count = frame.count;
    if (indirect) {
      await readback.mapAsync(GPUMapMode.READ);
      try {
        const bytes = new Uint8Array(readback.getMappedRange());
        if (!packet.every((v,i) => (i >= commandOffset && i < commandOffset + word) || v === bytes[i]))
          throw Error('Compute modified a guard or a draw argument outside vertexCount');
        count = new DataView(bytes.buffer).getUint32(commandOffset,true);
      } finally { readback.unmap(); }
    }
    current();
    // Only the current request can configure or acquire the visible texture.
    // No await separates its ownership check from recording and submitting the copy.
    try {
      await checked(device, () => {
        const context = canvas.getContext('webgpu');
        if (!context) throw Error('Canvas does not support WebGPU');
        owner.context = context;
        canvas.width = width;
        canvas.height = height;
        context.configure({device, format, alphaMode:'opaque',
          usage:GPUTextureUsage.COPY_DST | GPUTextureUsage.RENDER_ATTACHMENT});
        const encoder = device.createCommandEncoder();
        encoder.copyTextureToTexture({texture:target}, {texture:context.getCurrentTexture()}, size);
        queue.submit([encoder.finish()]);
      });
      await queue.onSubmittedWorkDone();
    } catch (error) {
      throw Error('WebGPU canvas presentation failed: ' + error.message, {cause:error});
    }
    current();
    owner.presentedDevice = device;
    return {width, height, summary:count + ' vertices · ' + width + ' × ' + height};
  } finally {
    try { if (!owner.presentedDevice) await queue.onSubmittedWorkDone(); }
    finally {
      for (const item of resources) item.destroy();
      if (!owner.presentedDevice) device.destroy();
    }
  }
}

function shaderSource(path, files) {
  const shader = files.find(file => file.path === path);
  if (!shader || typeof shader.text !== 'string') throw Error('Missing project shader ' + path);
  return shader.text;
}

// For app execution workers that already executed Tower and posted an owned frame.
export async function presentGraphicsFrame({frame, files, canvas, signal}) {
  const owner = ownCanvas(canvas, signal);
  try { return await draw(owner, canvas, frame, files); }
  catch (error) { const aborted = owner.signal.aborted; owner.cancel(); throw aborted ? owner.signal.reason : error; }
}

// Standalone path. Snapshot text before compilation so an edit cannot mix two
// versions of the Tower program and WGSL. Caller aborts on edit or navigation.
export async function runGraphicsProject({project, canvas, signal}) {
  const owner = ownCanvas(canvas, signal);
  try {
    const files = project.files.map(({path,text}) => ({path,text}));
    const {frame, output, outputTruncated} = await compileFrame({...project, files}, owner.signal);
    return {...await draw(owner, canvas, frame, files), output, outputTruncated};
  } catch (error) { const aborted = owner.signal.aborted; owner.cancel(); throw aborted ? owner.signal.reason : error; }
}

export function disposeGraphicsCanvas(canvas) {
  owners.get(canvas)?.cancel();
}
