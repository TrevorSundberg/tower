import {runGraphicsProject} from './graphics.mjs';
export {disposeGraphicsCanvas, presentGraphicsFrame, retireGraphicsWorker} from './graphics.mjs';

// Older saved projects delegated the shared GPU externs to the window host.
// Upgrade only its published stub (or a GPU project that predates the stub).
export function upgradeBrowserProvider(project, bundled) {
  const name = 'library/graphics/providers/webgpu_browser';
  const saved = project.builtins[name];
  const stub = '// The Playground supplies these imports at its WebIDL command bridge.\nimport .gpu;\n';
  if (!bundled[name] || !project.builtins['library/graphics/gpu']) return;
  if (saved !== undefined && saved.replaceAll('\r\n', '\n') !== stub) return;
  project.builtins[name] = bundled[name];
  if (project.baseline && typeof project.baseline === 'object') project.baseline[name] = bundled[name];
}

export function startGraphicsProject({project, canvas, signal, revision, modules}) {
  const controller = new AbortController();
  const lifetime = signal ? AbortSignal.any([signal, controller.signal]) : controller.signal;
  return {done:runGraphicsProject({project, canvas, revision, modules, signal:lifetime}), dispose:() => controller.abort()};
}
