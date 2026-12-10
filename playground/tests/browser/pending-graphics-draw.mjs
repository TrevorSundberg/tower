export function observePresentation() {
  const devices = new WeakMap();
  window.Worker = class extends Worker {
    postMessage(data, ...transfer) {
      if (data.backend && data.drive) {
        const hold = data.backend === 'interpreter' && window.holdNextDraw;
        if (hold) {
          window.holdNextDraw = false;
          window.pendingDraw.worker = this;
          window.pendingDraw.id = data.id;
        }
        data = {...data, testAdapter:window.testAdapter, testHold:hold, traceShaderImports:window.traceShaderImports};
      }
      super.postMessage(data, ...transfer);
    }
    constructor(...args) {
      super(...args);
      this.addEventListener('message', ({data}) => {
        if (data.importTrace) (window.importTraces ??= {})[data.backend] = data.importTrace;
        if (data.observedSubmits !== undefined) {
          (window.shaderCompiles ??= {})[data.backend ?? 'graphics'] = data.observedCompiles;
          window.observedSubmits = data.observedSubmits;
          (window.shaderCalls ??= {})[data.backend ?? 'graphics'] = [data.observedModules, data.observedSubmits];
        }
        const bitmap = data.graphicsFrame?.bitmap ?? data.bitmap;
        if (bitmap && data.importTrace && window.captureImportPixels) {
          const ctx = new OffscreenCanvas(bitmap.width, bitmap.height).getContext('2d');
          ctx.drawImage(bitmap, 0, 0);
          (window.importPixels ??= {})[data.backend] = Array.from(ctx.getImageData(0, 0, bitmap.width, bitmap.height).data);
        }
        if (bitmap && data.observedAdapter) devices.set(bitmap, data.observedAdapter);
      });
    }
  };
  const native = ImageBitmapRenderingContext.prototype.transferFromImageBitmap;
  ImageBitmapRenderingContext.prototype.transferFromImageBitmap = function(bitmap) {
    native.call(this,bitmap);
    window.presentedAdapter = devices.get(bitmap) ?? null;
    if (bitmap) window.pendingDraw?.events.push('present');
  };
}
export function traceAdapter() {
  const configure = GPUCanvasContext.prototype.configure;
  const send = self.postMessage.bind(self);
  let importTrace;
  const codes = new WeakMap();
  let adapter, hold, submits = 0, modules = 0, compiles = 0;
  const instantiate = WebAssembly.instantiate;
  WebAssembly.instantiate = async function(...args) {
    const instance = await instantiate(...args);
    if (!instance.exports?.tw_llvm_wgsl) return instance;
    const exports = {...instance.exports};
    for (const name of ['tw_llvm_wgsl','tw_llvm_wgsl_grid','tw_llvm_wgsl_indexed','tw_llvm_graphics_symbol','tw_llvm_compute_symbol']) {
      const emit = exports[name];
      if (emit) exports[name] = (...stage) => {
        ++compiles;
        if (importTrace && name === 'tw_llvm_graphics_symbol') {
          const memory = new Uint8Array(exports.memory.buffer), selector = stage[3];
          importTrace.selectors.push(new TextDecoder().decode(memory.subarray(selector, memory.indexOf(0, selector))));
        }
        return emit(...stage);
      };
    }
    return {exports};
  };
  const create = GPUDevice.prototype.createShaderModule;
  GPUDevice.prototype.createShaderModule = function(...args) {
    ++modules;
    const module = create.apply(this, args);
    if (importTrace) codes.set(module, args[0].code);
    return module;
  };
  const pipeline = GPUDevice.prototype.createRenderPipeline;
  GPUDevice.prototype.createRenderPipeline = function(descriptor) {
    const result = pipeline.call(this, descriptor);
    if (importTrace) importTrace.pipeline = [descriptor.vertex,descriptor.fragment].map(s =>
      ({entry:s.entryPoint, wgsl:codes.get(s.module)}));
    return result;
  };
  const compute = GPUDevice.prototype.createComputePipeline;
  GPUDevice.prototype.createComputePipeline = function(descriptor) {
    const result = compute.call(this, descriptor);
    if (importTrace) {
      const {vendor, device, description, backend, driver, isFallbackAdapter} = this.adapterInfo;
      adapter = {vendor, device, description, backend, driver, isFallbackAdapter};
      const stage = descriptor.compute;
      importTrace.pipeline = {entry:stage.entryPoint, wgsl:codes.get(stage.module)};
    }
    return result;
  };
  const submit = GPUQueue.prototype.submit;
  GPUQueue.prototype.submit = function(...args) {
    ++submits;
    return submit.apply(this, args);
  };
  const gpu = navigator.gpu;
  self.addEventListener('message', ({data}) => {
    if (!data.drive && !data.files) return;
    compiles = submits = modules = 0;
    importTrace = data.traceShaderImports ? {selectors:[], completed:0} : undefined;
    hold = data.testHold;
    Object.defineProperty(navigator, 'gpu', {configurable:true, value:
      data.testAdapter === 'missing' ? undefined : data.testAdapter === 'refused' ? {requestAdapter:async () => null} : gpu});
  });
  GPUCanvasContext.prototype.configure = function(descriptor) {
    configure.call(this,descriptor);
    const {vendor,architecture,device,description,backend,driver,isFallbackAdapter} = this.getConfiguration().device.adapterInfo;
    adapter = {vendor,architecture,device,description,backend,driver,isFallbackAdapter,
      timestamps:descriptor.device.features.has('timestamp-query')};
  };
  self.postMessage = (data,...rest) => send(data.bitmap || data.graphicsFrame || data.summary || data.error || data.result?.status === 'error' ? {...data,importTrace:importTrace && {...importTrace,adapter,submits},observedAdapter:adapter,observedCompiles:compiles,observedModules:modules,observedSubmits:submits} : data,...rest);
  const complete = GPUQueue.prototype.onSubmittedWorkDone, destroy = GPUDevice.prototype.destroy;
  let channel;
  function waitForRelease(event) {
    hold = false;
    channel = new BroadcastChannel('pending-graphics');
    return new Promise(resolve => {
      channel.onmessage = ({data}) => { if (data === 'release') resolve(); };
      channel.postMessage(event);
    });
  }
  GPUQueue.prototype.onSubmittedWorkDone = async function() {
    await complete.call(this);
    if (importTrace) importTrace.completed++;
    if (hold === 'queue') await waitForRelease('held');
  };
  const map = GPUBuffer.prototype.mapAsync;
  GPUBuffer.prototype.mapAsync = function(mode, ...args) {
    const mapped = map.call(this, mode, ...args);
    if (hold !== 'readback' || mode !== GPUMapMode.READ) return mapped;
    return Promise.all([mapped, waitForRelease('map ' + this.mapState)]).then(() => {});
  };
  GPUDevice.prototype.destroy = function() {
    destroy.call(this);
    if (channel) { channel.postMessage('held device destroyed'); channel.close(); channel = undefined; }
  };
}
export async function observePendingDraw(page, operation = 'queue') {
  await page.evaluate(operation => {
    const channel = new BroadcastChannel('pending-graphics');
    window.holdNextDraw = operation;
    const gate = window.pendingDraw = {events:[],held:false,release:() => channel.postMessage('release')};
    channel.onmessage = ({data}) => { gate.events.push(data); if (data === 'held') gate.held = true; };
  }, operation);
}
