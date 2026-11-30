// Gate delivery of a real validation result after the draw submits its work,
// before the editor can configure/acquire the visible surface for presentation.
export function observePendingDraw() {
  const events = [];
  const gate = window.pendingDraw = {events, held:false};
  let submitted = false, heldDevice;
  function observe(prototype, name, after) {
    const native = prototype[name];
    prototype[name] = function(...args) { return after(native.apply(this, args), this); };
  }
  for (const method of ['configure', 'getCurrentTexture']) {
    observe(GPUCanvasContext.prototype, method, value => { events.push(method); return value; });
  }
  observe(GPUQueue.prototype, 'submit', value => {
    events.push('submit');
    submitted = true;
    return value;
  });
  observe(GPUDevice.prototype, 'popErrorScope', (result, device) => {
    if (!submitted || heldDevice) return result;
    heldDevice = device;
    return result.then(async error => {
      events.push('held');
      gate.held = true;
      await new Promise(resolve => { gate.release = resolve; });
      return error;
    });
  });
  observe(GPUDevice.prototype, 'destroy', (value, device) => {
    if (device === heldDevice) events.push('held device destroyed');
    return value;
  });
}
