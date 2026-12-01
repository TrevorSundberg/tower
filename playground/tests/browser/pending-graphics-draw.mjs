// Instrument the actual WebIDL receiver in the execution worker. Test-only
// messages use a separate channel so they cannot settle an Execute request.
export async function observeGraphics(page, setup) {
  await page.context().route('**/graphics-worker.js', async route => {
    const response = await route.fetch();
    await route.fulfill({response, body:'(' + setup.toString() + ')();\n' + await response.text()});
  }, {times:1});
}
export function observePresentation() {
  const devices = new WeakMap();
  window.Worker = class extends Worker {
    constructor(...args) {
      super(...args);
      this.addEventListener('message', ({data}) => {
        if ('observedSubmits' in data) window.observedSubmits = data.observedSubmits;
        if (data.bitmap && data.observedAdapter) {
          devices.set(data.bitmap, data.observedAdapter);
          window.reusedGraphicsProduct = data.observedReuse;
        }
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
  let adapter, reused, submits = 0;
  const submit = GPUQueue.prototype.submit;
  GPUQueue.prototype.submit = function(...args) {
    ++submits;
    return submit.apply(this, args);
  };
  self.addEventListener('message', ({data}) => { if (data.files) reused = !!data.compiled; });
  GPUCanvasContext.prototype.configure = function(descriptor) {
    configure.call(this,descriptor);
    const {vendor,architecture,device,description,isFallbackAdapter} = this.getConfiguration().device.adapterInfo;
    adapter = {vendor,architecture,device,description,isFallbackAdapter};
  };
  self.postMessage = (data,...rest) => send((data.bitmap || data.error) ? {...data,observedAdapter:adapter,observedReuse:reused,observedSubmits:submits} : data,...rest);
}
export async function observePendingDraw(page) {
  await page.evaluate(() => {
    const channel = new BroadcastChannel('pending-graphics');
    const gate = window.pendingDraw = {events:[],held:false,release:() => channel.postMessage('release')};
    channel.onmessage = ({data}) => { gate.events.push(data); if (data === 'held') gate.held = true; };
  });
  await observeGraphics(page, () => {
    const channel = new BroadcastChannel('pending-graphics');
    const complete = GPUQueue.prototype.onSubmittedWorkDone, destroy = GPUDevice.prototype.destroy;
    GPUQueue.prototype.onSubmittedWorkDone = async function() {
      const result = await complete.call(this);
      await new Promise(resolve => {
        channel.onmessage = ({data}) => { if (data === 'release') resolve(); };
        channel.postMessage('held');
      });
      return result;
    };
    GPUDevice.prototype.destroy = function() {
      destroy.call(this);
      channel.postMessage('held device destroyed');
    };
  });
}
