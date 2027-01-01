import {compilerSelection} from './compiler-selection.mjs';
import {createCompilerWorker} from './compiler-worker-group.mjs';
import {projectSources} from './projects.mjs';
import {linkInputsForTarget} from './targets.mjs';
import {patience} from './patience.mjs';

const owners = new WeakMap();
const lastProducts = new WeakMap();

function frameSummary({summary, timestamps, timestampPeriod}) {
  if (!timestamps?.length) return summary;
  const period = timestampPeriod ?? 1;
  const values = timestamps.map(tick => period === 1 ? String(tick) : String(Number(tick) * period));
  return `${summary} · ${timestamps.length} timestamps ${values.join(' ')} ns`;
}

export function presentGraphicsFrame(canvas, frame) {
  const {bitmap} = frame;
  if (!bitmap) {
    canvas.getContext('bitmaprenderer')?.transferFromImageBitmap(null);
    return frameSummary(frame);
  }
  try {
    canvas.width = bitmap.width;
    canvas.height = bitmap.height;
    canvas.getContext('bitmaprenderer').transferFromImageBitmap(bitmap);
    return frameSummary(frame);
  } finally { bitmap.close(); }
}
export function disposeGraphicsCanvas(canvas) {
  lastProducts.delete(canvas);
  owners.get(canvas)?.abort();
  canvas.getContext('bitmaprenderer')?.transferFromImageBitmap(null);
}

// Give an asynchronous owner the opportunity to drain an already-submitted
// queue, even when Cancel crossed the worker's draining notification. A
// synchronous infinite guest cannot service the retirement request.
export function retireGraphicsWorker(worker, draining) {
  let timeout;
  const stop = () => { clearTimeout(timeout); worker.terminate(); };
  worker.onmessage = ({data}) => {
    if (data.draining) { clearTimeout(timeout); return; }
    data.bitmap?.close(); data.graphicsFrame?.bitmap?.close();
    if (data.summary || data.result?.status === 'done' || data.result?.status === 'error' || data.error !== undefined) stop();
  };
  worker.onerror = worker.onmessageerror = stop;
  if (!draining) {
    timeout = setTimeout(stop, patience(1000));
    worker.postMessage({command:'retireGraphics'});
  }
}

export function runGraphicsProject({project, canvas, revision, modules, signal:external}) {
  const controller = new AbortController();
  const signal = external ? AbortSignal.any([controller.signal, external]) : controller.signal;
  return new Promise((resolve, reject) => {
    signal.throwIfAborted();
    owners.get(canvas)?.abort();
    owners.set(canvas, controller);
    signal.addEventListener('abort', () => {
      if (owners.get(canvas) === controller) {
        owners.delete(canvas);
        canvas.getContext('bitmaprenderer')?.transferFromImageBitmap(null);
      }
    }, {once:true});
    const compiler = compilerSelection();
    const inputs = linkInputsForTarget(project.links ?? {}, 'wasm');
    const cacheable = revision !== undefined && Object.keys(inputs).length === 0;
    const last = lastProducts.get(canvas);
    const compiled = cacheable && last?.project === project && last.revision === revision &&
      last.compiler === compiler ? last.compiled : undefined;
    if (!compiled) lastProducts.delete(canvas);
    const worker = createCompilerWorker(new URL(import.meta.url.endsWith('.mjs') ?
      './graphics-worker.mjs' : './graphics-worker.js', import.meta.url), {type:'module'});
    let draining = false;
    const stop = () => {
      signal.removeEventListener('abort', abort);
      worker.terminate();
    };
    const abort = () => {
      retireGraphicsWorker(worker, draining);
      reject(signal.reason);
    };
    signal.addEventListener('abort', abort, {once:true});
    worker.onmessage = ({data}) => {
      if (data.draining) { draining = true; return; }
      stop();
      if (signal.aborted || owners.get(canvas) !== controller) {
        data.bitmap?.close(); reject(new DOMException('Graphics run cancelled', 'AbortError')); return;
      }
      if (data.error !== undefined) reject(Object.assign(Error(data.error), data));
      else {
        try {
          const summary = presentGraphicsFrame(canvas,data);
          if (cacheable && data.compiled) lastProducts.set(canvas, {project, revision, compiler, compiled:data.compiled});
          resolve({summary,shaderModules:data.shaderModules,declaration:data.declaration,output:data.output,outputTruncated:data.outputTruncated});
        } catch (error) { reject(error); }
      }
    };
    worker.onerror = event => { stop(); reject(Error(event.message || 'Graphics worker failed')); };
    worker.onmessageerror = () => { stop(); reject(Error('Invalid graphics worker message')); };
    try {
      worker.postMessage({files:project.files, stdin:project.stdin, ...(compiled ? {compiled} : {
        builtins:project.builtins, library:project.library ?? '.tower', entry:projectSources(project)[0]?.path,
        compiler, inputs, cacheable, modules, shaderPackage:project.shaderPackage, checkedShader:project.checkedShader,
      })});
    } catch (error) { stop(); reject(error); }
  });
}
