// Observe native objects in the device's realm. Send the trace with its
// terminal reply so the editor can retire the worker immediately afterwards.
export function traceFrameResources() {
  let events = [], next = 0, readbackAdapter;
  const buffers = new WeakMap(), images = new WeakMap();
  function record(op, id, value) {
    events.push({op,id,value,ms:performance.now()});
  }
  function wrap(type, method, observe) {
    const original = type.prototype[method];
    type.prototype[method] = function(...args) {
      const result = original.apply(this,args);
      observe(this,result,args);
      return result;
    };
  }
  wrap(GPUDevice,'createBuffer',(device,buffer) => {
    buffers.set(buffer,++next);
    record('buffer',next,buffer.usage);
    if (buffer.usage & GPUBufferUsage.MAP_READ) {
      const {vendor,device:id,description,isFallbackAdapter} = device.adapterInfo;
      readbackAdapter = {vendor,device:id,description,isFallbackAdapter};
    }
  });
  wrap(GPUQueue,'submit',() => record('submit'));
  const complete = GPUQueue.prototype.onSubmittedWorkDone;
  GPUQueue.prototype.onSubmittedWorkDone = async function() {
    await complete.call(this);
    record('queue done');
  };
  wrap(GPUBuffer,'getMappedRange',(buffer,range) => {
    if (buffer.usage & GPUBufferUsage.MAP_READ) record('read',buffers.get(buffer),Array.from(new Uint8Array(range)));
  });
  wrap(GPUBuffer,'unmap',buffer => record('unmap',buffers.get(buffer)));
  wrap(GPUBuffer,'destroy',buffer => record('destroy',buffers.get(buffer)));
  wrap(OffscreenCanvas,'transferToImageBitmap',(_,image) => {
    images.set(image,++next);
    record('capture',next);
  });
  wrap(ImageBitmap,'close',image => record('close',images.get(image)));
  wrap(GPUDevice,'destroy',() => record('release device'));
  const send = self.postMessage.bind(self);
  self.postMessage = (data,...args) => {
    const bitmap = data.graphicsFrame?.bitmap ?? data.bitmap;
    if (events.length && (data.error || data.result || data.summary || bitmap) && data.result?.status !== 'executing') {
      data = {...data, frameEvents:events, frameImage:images.get(bitmap), readbackAdapter};
      events = []; next = 0; readbackAdapter = undefined;
    }
    return send(data,...args);
  };
}

export function observeFrameReplies() {
  window.frameReplies = [];
  const images = new WeakMap();
  let nextWorker = 0;
  window.Worker = class extends Worker {
    postMessage(data, ...transfer) {
      if (window.frameRequests && data.backend && data.drive) {
        const source = data.drive.find(file => file.path === data.entry)?.text;
        window.frameRequests.push({worker:this.frameWorker, id:data.id, backend:data.backend, entry:data.entry, source});
      }
      return super.postMessage(data, ...transfer);
    }
    constructor(...args) {
      super(...args);
      this.frameWorker = ++nextWorker;
      this.addEventListener('message', ({data}) => {
        if (!data.frameEvents) return;
        const reply = {backend:data.backend ?? 'graphics', id:data.id, heldWorker:this === window.pendingDraw?.worker,
          readbackAdapter:data.readbackAdapter, events:data.frameEvents, image:data.frameImage, error:data.error || data.result?.error || undefined,
          summary:data.graphicsFrame?.summary ?? data.summary, adapter:data.observedAdapter, closes:0, presents:0,
          worker:this.frameWorker, status:data.result?.status, output:data.result?.output};
        window.frameReplies.push(reply);
        const bitmap = data.graphicsFrame?.bitmap ?? data.bitmap;
        if (bitmap) images.set(bitmap,reply);
      });
    }
  };
  const present = ImageBitmapRenderingContext.prototype.transferFromImageBitmap;
  ImageBitmapRenderingContext.prototype.transferFromImageBitmap = function(bitmap) {
    const result = present.call(this, bitmap);
    const reply = images.get(bitmap);
    if (reply) reply.presents++;
    return result;
  };
  const close = ImageBitmap.prototype.close;
  ImageBitmap.prototype.close = function() {
    const reply = images.get(this);
    if (reply) reply.closes++;
    return close.call(this);
  };
}
