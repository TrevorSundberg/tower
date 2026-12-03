import {openScenePlanes} from './scene_planes.mjs';
import {openMip} from './array_mip.mjs';

// The caller owns the session, the five-layer rgba32float texture and its
// encoder. Keep the views registered on this session through completion.
export async function openSceneMip(session, texture, mipURL = 'mip.wasm') {
  const planes = await openScenePlanes(session);
  const mip = await openMip(session,mipURL);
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
