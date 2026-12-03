import {graphicsEntry} from './graphics-imports.mjs';

export const stageArtifactProfile = 'webidl-stage-artifacts-v1';

// Keep all editable modules at their authored paths. The selected compiler
// writes its stage literals into the same Foundation consumed by the runners.
export function stageFoundation(tower, files, entry) {
  const root = graphicsEntry(files,entry,true);
  tower.configureModules({entry:root.path,files});
  const handle = tower.compile(root.text);
  try {
    const checked = tower.execute(handle,0);
    if (checked.status === 'error') throw Object.assign(Error(checked.error),checked);
    return tower.webgpuFoundation(handle);
  } finally { tower.destroyExecution(handle); }
}
