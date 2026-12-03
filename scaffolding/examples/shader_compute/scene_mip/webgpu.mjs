import {instantiateComputeGuest} from './graphics-imports.mjs';
import {openScenePlanes, sceneRecorder} from './scene_planes.mjs';
import {openMip, mipRecorder} from './array_mip.mjs';

// The caller owns the session, the five-layer rgba32float texture and its
// encoder. Keep the views registered on this session through completion.
export async function openSceneMip(session, texture, mipURL = 'mip.wasm') {
  const planes = await openScenePlanes(session);
  const mip = await openMip(session,mipURL);
  return sceneMipRecorder(session, texture, planes, mip);
}

// Both typed recorders borrow passes from the caller.
export async function openInstalledSceneMip(session, url = 'scene_mip.wasm') {
  const prepare = await instantiateComputeGuest(session, url);
  const scene = await prepare('create_scene_module', 'scene_digest');
  const level = await prepare('create_module', 'mip_digest');
  function record(encoder, views, width, height, layers) {
    if (views.length !== 5) throw Error('Expected color, depth, output, previous and next view handles');
    return session.recordComputeEncoder(encoder, id =>
      scene.app.record_scene_mip(scene.device, id, scene.pipeline, level.pipeline, ...views, width, height, layers));
  }
  return {
    record, planes:sceneRecorder(session, scene), mip:mipRecorder(session, level),
    recorder(texture) {
      const {width,height,depthOrArrayLayers} = texture;
      let selection = session.prepareTextureViews(texture, id => scene.app.select_scene_mip_views(id, depthOrArrayLayers));
      function draw(encoder) {
        if (!selection) throw Error('Scene/mip recorder is released');
        return record(encoder, selection.views, width, height, depthOrArrayLayers);
      }
      draw.release = () => {
        selection?.release();
        selection = undefined;
      };
      return draw;
    },
  };
}

export function sceneMipRecorder(session, texture, planes, mip) {
  const {width,height,depthOrArrayLayers:layers} = texture;
  const borrow = (dimension,baseMipLevel,baseArrayLayer,arrayLayerCount) =>
    session.borrow(texture.createView({dimension,baseMipLevel,mipLevelCount:1,baseArrayLayer,arrayLayerCount}));
  const [color,depth,output] = [1,3,2].map(layer => borrow('2d',0,layer,1));
  const source = borrow('2d-array',0,0,layers);
  const reduced = borrow('2d-array',1,0,layers);
  return encoder => {
    const scenePass = encoder.beginComputePass();
    try { planes(scenePass,color,depth,output,width,height); }
    finally { scenePass.end(); }

    const mipPass = encoder.beginComputePass();
    try { mip.record(mipPass,source,reduced,Math.max(1,width >> 1),Math.max(1,height >> 1),layers); }
    finally { mipPass.end(); }
  };
}
