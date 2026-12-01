import {compilerSelection} from './compiler-selection.mjs';
import {projectSources} from './projects.mjs';
import {linkInputsForTarget} from './targets.mjs';

const owners = new WeakMap();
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

// These tables translate the public Tower descriptor values to WebIDL enums.
const targetFormats = new Map([[1,'rgba8unorm']]);
const vertexFormats = new Map([[1,'sint16x2'],[2,'uint32'],[3,'float32']]);
const topologies = new Map([[1,'triangle-list']]);

function translate(table, value, label) {
  if (!table.has(value)) throw Error('Unsupported GPU ' + label + ' ' + value);
  return table.get(value);
}

async function draw(owner, canvas, frame, files) {
  const {signal} = owner;
  signal.throwIfAborted();
  const {width, height} = frame;
  const format = translate(targetFormats, frame.format, 'target format');
  const adapter = await navigator.gpu?.requestAdapter();
  signal.throwIfAborted();
  if (!adapter) throw Error('WebGPU adapter unavailable');
  const device = await adapter.requestDevice();
  const objects = new Map(), resources = [], reads = new Map();
  const queue = device.queue;
  let lost, count = 0;
  device.lost.then(info => { lost = Error('WebGPU device lost: ' + (info.message || info.reason)); });
  function current() {
    signal.throwIfAborted();
    if (lost) throw lost;
  }
  try {
    current();
    const size = {width, height};
    const target = await checked(device, async () => {
      const texture = device.createTexture({size, format, usage:GPUTextureUsage.RENDER_ATTACHMENT | GPUTextureUsage.COPY_SRC});
      resources.push(texture);
      const view = texture.createView();
      const encoder = device.createCommandEncoder();
      for (const [op,id,...args] of frame.commands) {
        current();
        const obj = objects.get(id);
        switch (op) {
          case 'shader': {
            const path = args[0] + '.wgsl';
            objects.set(id,await shaderModule(device,path,shaderSource(path,files)));
            break;
          }
          case 'buffer': {
            const [usage,length,initial] = args;
            const buffer = device.createBuffer({size:length,usage,mappedAtCreation:initial !== null});
            resources.push(buffer);
            if (initial) { new Uint8Array(buffer.getMappedRange()).set(initial); buffer.unmap(); }
            objects.set(id,buffer);
            break;
          }
          case 'render-pipeline': {
            const [vs,ve,fs,fe,topology,streams] = args;
            const buffers = streams.map(s => ({arrayStride:s.stride,stepMode:'vertex',attributes:[{
              format:translate(vertexFormats,s.format,'vertex format'),shaderLocation:s.location,offset:s.offset}]}));
            objects.set(id,await device.createRenderPipelineAsync({layout:'auto',
              vertex:{module:objects.get(vs),entryPoint:ve,buffers},
              fragment:{module:objects.get(fs),entryPoint:fe,targets:[{format}]},
              primitive:{topology:translate(topologies,topology,'topology')}}));
            break;
          }
          case 'compute-pipeline':
            objects.set(id,await device.createComputePipelineAsync({layout:'auto',
              compute:{module:objects.get(args[0]),entryPoint:args[1]}}));
            break;
          case 'copy':
            encoder.copyBufferToBuffer(obj,args[0],objects.get(args[1]),args[2],args[3]);
            break;
          case 'begin-render': {
            const rgb = args[0];
            const clearValue = [(rgb & 255)/255,((rgb >>> 8) & 255)/255,((rgb >>> 16) & 255)/255,1];
            objects.set(id,encoder.beginRenderPass({colorAttachments:[{view,loadOp:'clear',storeOp:'store',clearValue}]}));
            break;
          }
          case 'begin-compute': objects.set(id,encoder.beginComputePass()); break;
          case 'pipeline': obj.setPipeline(objects.get(args[0])); break;
          case 'vertex': obj.setVertexBuffer(args[0],objects.get(args[1])); break;
          case 'bind': {
            const [pipeline,group,binding,buf,offset,length] = args;
            obj.setBindGroup(group,device.createBindGroup({layout:objects.get(pipeline).getBindGroupLayout(group),
              entries:[{binding,resource:{buffer:objects.get(buf),offset,size:length}}]}));
            break;
          }
          case 'dispatch': obj.dispatchWorkgroups(...args); break;
          case 'draw': obj.draw(...args); count = args[0]; break;
          case 'indirect': obj.drawIndirect(objects.get(args[0]),args[1]); break;
          case 'end': obj.end(); break;
          case 'expect':
          case 'count': {
            if (!reads.has(obj)) reads.set(obj,[]);
            reads.get(obj).push([op,...args]);
            break;
          }
          default: throw Error('Unknown GPU command ' + op);
        }
      }
      current();
      return {texture,commands:encoder.finish()};
    });
    current();
    await checked(device, () => queue.submit([target.commands]));
    for (const [buffer,requests] of reads) {
      await buffer.mapAsync(GPUMapMode.READ);
      try {
        const bytes = new Uint8Array(buffer.getMappedRange());
        for (const [kind,offset,expected] of requests) {
          if (kind === 'count') count = new DataView(bytes.buffer).getUint32(offset,true);
          else if (offset + expected.byteLength > bytes.byteLength || !expected.every((v,i) => bytes[offset+i] === v))
            throw Error('GPU readback differs from the expected bytes at offset ' + offset);
        }
      } finally { buffer.unmap(); }
    }
    current();
    await checked(device, () => {
      const context = canvas.getContext('webgpu');
      if (!context) throw Error('Canvas does not support WebGPU');
      owner.context = context;
      canvas.width = width;
      canvas.height = height;
      context.configure({device,format,alphaMode:'opaque',usage:GPUTextureUsage.COPY_DST | GPUTextureUsage.RENDER_ATTACHMENT});
      const encoder = device.createCommandEncoder();
      encoder.copyTextureToTexture({texture:target.texture},{texture:context.getCurrentTexture()},size);
      queue.submit([encoder.finish()]);
    });
    await queue.onSubmittedWorkDone();
    current();
    owner.presentedDevice = device;
    return {width,height,summary:count + ' vertices · ' + width + ' × ' + height};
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
