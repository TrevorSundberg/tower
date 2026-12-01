import {runGraphicsProject} from './graphics.mjs';
export {disposeGraphicsCanvas, presentGraphicsFrame, retireGraphicsWorker} from './graphics.mjs';

export function startGraphicsProject({project, canvas, signal, revision}) {
  const controller = new AbortController();
  const lifetime = signal ? AbortSignal.any([signal, controller.signal]) : controller.signal;
  return {done:runGraphicsProject({project, canvas, revision, signal:lifetime}), dispose:() => controller.abort()};
}
