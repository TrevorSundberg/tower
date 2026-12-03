import {openComputeGuest} from './graphics-imports.mjs';

// The caller owns the session, device, pass and views. Borrow views once and
// pass their handles to record on each dispatch.
export async function openScenePlanes(session, url = 'scene.wasm') {
  const {app, device, pipeline} = await openComputeGuest(session, url, 'scene_digest');
  return (pass, color, depth, output, width, height) =>
    session.recordComputePass(pass, id =>
      app.record_scene(device, id, pipeline, color, depth, output, width, height));
}
