// A client owns its device and resources. This object owns one canvas context,
// its RAF, the frame encoder, and submission of the client's synchronous work.
const owners = new WeakSet();

const lostHandlers = new WeakMap();
function subscribeToLoss(device, handler) {
  if (!lostHandlers.has(device)) {
    const state = {handlers: new Set(), loss: null};
    lostHandlers.set(device, state);
    device.lost.then(info => {
      state.loss = info;
      for (const notify of state.handlers) notify(info);
      state.handlers.clear();
    });
  }
  const state = lostHandlers.get(device);
  if (state.loss) queueMicrotask(() => handler(state.loss));
  else state.handlers.add(handler);
  return () => state.handlers.delete(handler);
}

export function presentCanvas(canvas, device, render, onStatus = () => {}, {
  format = navigator.gpu.getPreferredCanvasFormat(), usage = GPUTextureUsage.RENDER_ATTACHMENT, onDensityChange,
} = {}) {
  if (owners.has(canvas)) throw Error('Canvas already has a presenter');
  const context = canvas.getContext('webgpu');
  if (!context) throw Error('WebGPU canvas context unavailable');
  owners.add(canvas);
  let raf, closed, closing = false, configured = false, playing = true, step = false;
  let dirty = true, suspended = false, submitted = 0, lastDpr = 0;
  function close(reason = 'closed', detail = '') {
    if (closing) return closed;
    closing = true;
    cancelAnimationFrame(raf);
    unsubscribeLoss();
    device.removeEventListener('uncapturederror', onError);
    closed = (async () => {
      try {
        await device.queue.onSubmittedWorkDone();
      } finally {
        try { if (configured) context.unconfigure(); }
        finally {
          owners.delete(canvas);
          onStatus({state: reason, detail, submitted});
        }
      }
    })();
    return closed;
  }
  function terminate(reason, detail) {
    close(reason, detail).catch(error => onStatus({state:'drain-error', detail:String(error), submitted}));
  }
  function onError(event) { terminate('gpu-error', event.error.message); }
  device.addEventListener('uncapturederror', onError);
  function onLost(info) { terminate('device-lost', info.reason + ' ' + info.message); }
  const unsubscribeLoss = subscribeToLoss(device, onLost);

  function tick(time) {
    if (closing) return;
    try {
      const dpr = window.devicePixelRatio;
      const densityChanged = lastDpr !== dpr;
      lastDpr = dpr;
      if (densityChanged) onDensityChange?.(dpr);
      const rect = canvas.getBoundingClientRect();
      const width = Math.round(rect.width * dpr), height = Math.round(rect.height * dpr);
      if (width === 0 || height === 0 || document.hidden ||
          !canvas.checkVisibility({visibilityProperty:true, opacityProperty:true})) {
        if (!suspended) onStatus({state:'suspended', width, height, submitted});
        suspended = dirty = true;
      } else {
        if (Math.max(width, height) > device.limits.maxTextureDimension2D)
          throw Error('Canvas extent exceeds maxTextureDimension2D: ' + width + ' × ' + height);
        const resized = canvas.width !== width || canvas.height !== height;
        if (canvas.width !== width) canvas.width = width;
        if (canvas.height !== height) canvas.height = height;
        if (!configured) {
          context.configure({device, format, usage, alphaMode:'opaque', colorSpace:'srgb'});
          configured = true;
        }
        if (resized || dirty || playing || step || densityChanged) {
          const encoder = device.createCommandEncoder();
          const texture = context.getCurrentTexture();
          const frame = render({encoder, texture, width, height, time, advance:playing || step});
          if (frame?.then) throw Error('Canvas render callback must finish synchronously');
          device.queue.submit([encoder.finish()]);
          onStatus({state:'submitted', submitted:++submitted, frame, width, height,
            cssWidth:rect.width, cssHeight:rect.height, dpr, format, playing});
          dirty = step = false;
        }
        suspended = false;
      }
      if (!closing) raf = requestAnimationFrame(tick);
    } catch (error) { terminate('render-error', String(error)); }
  }
  raf = requestAnimationFrame(tick);
  return {
    setPlaying(value) { playing = Boolean(value); dirty = true; },
    step() { playing = false; step = true; },
    close,
  };
}
