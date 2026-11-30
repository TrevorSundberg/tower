import {runGraphicsProject, presentGraphicsFrame} from './graphics.mjs';

export {disposeGraphicsCanvas} from './graphics.mjs';

// A worker-provided frame was already produced by the ordinary guest. Without
// one, compile and execute the current project's entry in a cancellable worker.
export function startGraphicsProject({project, canvas, frame, signal}) {
  const controller = new AbortController();
  const lifetime = signal ? AbortSignal.any([signal, controller.signal]) : controller.signal;
  const done = frame ? presentGraphicsFrame({frame, files:project.files, canvas, signal:lifetime})
    .then(result => ({...result, output:'', outputTruncated:false}))
    : runGraphicsProject({project, canvas, signal:lifetime});
  return {done, dispose:() => controller.abort()};
}
