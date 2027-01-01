import {fetchBytes, fetchPackage, sha256, usedParts} from './fetch-bytes.mjs';

// This describes the one application/provider combination used by the playground.
export const shaderTarget = Object.freeze({
  applicationTarget:'wasm32-unknown-unknown', hostAbi:'webidl', graphicsApi:'webgpu',
  output:'wgsl', compilerProfile:'tw_llvm_wgsl-v1',
});
export const shaderReceiptsPath = 'shader-receipts.json';
const encoder = new TextEncoder();
export const textDigest = text => sha256(encoder.encode(text));

// Hash what a compile of shaders has read, and the ordered names of all other files, because a new
// file can hide an imported module.
export function shaderSourceDigest({files, builtins, library = '.tower'}, reads) {
  const modules = Object.entries(builtins).map(([name, text]) => ({path:`.tower/${name}.tower`, name, text}));
  usedParts('builtin-sources.json', modules.filter(({path}) => reads.includes(path)).map(({name}) => name));
  return textDigest(JSON.stringify([library, reads, [...files, ...modules].map(({path, text}) => reads.includes(path) ? [path, text] : [path])]));
}

export function moduleKey(compilerSha256, sourceSha256, path, stages) {
  return textDigest(JSON.stringify([shaderTarget, compilerSha256, sourceSha256, path, stages]));
}

export async function packageShaderModule(project, compilerSha256, request, output) {
  const {path, stages} = request, {wgsl, reads} = output;
  const sourceSha256 = await shaderSourceDigest(project, reads);
  const key = await moduleKey(compilerSha256, sourceSha256, path, stages);
  return {path, stages, reads, compilerSha256, sourceSha256, key, sha256:await textDigest(wgsl), wgsl};
}

let release;
async function loadShaderReceipts() {
  const response = await fetchPackage('deployment-manifest.json');
  if (!response.ok) return;
  const {assets} = await response.json();
  usedParts('deployment-manifest.json', [shaderReceiptsPath, 'tower-llvm.wasm.gz']);
  const pin = assets[shaderReceiptsPath];
  if (!/^[a-f0-9]{64}$/.test(pin)) return;
  const registry = JSON.parse(new TextDecoder().decode(await fetchBytes('./' + shaderReceiptsPath, pin)));
  if (registry.modules && typeof registry.modules === 'object' &&
      /^[a-f0-9]{64}$/.test(registry.compilerAssetSha256) && registry.compilerAssetSha256 === assets['tower-llvm.wasm.gz'] &&
      /^[a-f0-9]{64}$/.test(registry.compilerSha256) &&
      JSON.stringify(registry.target) === JSON.stringify(shaderTarget)) return registry;
}

export function shaderReceipts() {
  return release ??= loadShaderReceipts().catch(() => undefined);
}

export async function verifiedShaderModules(project, requests, partial) {
  const candidate = project.shaderPackage;
  if (!candidate || project.compiler?.llvm || !globalThis.crypto?.subtle) return;
  // A missing deployment receipt is recoverable by invoking the checked compiler.
  const registry = await shaderReceipts();
  if (registry) return verifyShaderPackage(project, requests, registry, partial);
}

export async function verifyShaderPackage(project, requests, registry, partial = false) {
  const candidate = project.shaderPackage;
  if (!candidate || !Array.isArray(candidate.modules) || candidate.modules.length !== requests.length ||
      JSON.stringify(candidate.target) !== JSON.stringify(shaderTarget) ||
      candidate.compilerSha256 !== registry.compilerSha256) return;
  const modules = [];
  for (const [i, request] of requests.entries()) {
    const module = await verifyModule(project, request, candidate.modules[i], registry);
    if (!module && !partial) return;
    modules.push(module);
  }
  return modules;
}

async function verifyModule(project, {path, stages}, asset, registry) {
  if (asset?.path !== path || typeof asset.wgsl !== 'string' ||
      JSON.stringify(asset.stages) !== JSON.stringify(stages)) return;
  if (!Array.isArray(asset.reads) || !stages.every(({source}) => asset.reads.includes(source))) return;
  const symbol = stages[0].symbol, compilerSha256 = registry.compilerSha256;
  const sourceSha256 = await shaderSourceDigest(project, asset.reads);
  const key = await moduleKey(compilerSha256, sourceSha256, path, stages);
  if (asset.key !== key || asset.sha256 !== registry.modules[key] ||
      await textDigest(asset.wgsl) !== asset.sha256) return;
  const varyings = registry.varyings?.[key];
  return {path, wgsl:asset.wgsl, ...(varyings && {varyings}), ...(symbol && {
    symbol, stage:stages[0].stage, reads:asset.reads, artifact:{path, stages, reads:asset.reads, compilerSha256,
      sourceSha256, key, wgsl:asset.wgsl, sha256:asset.sha256},
  })};
}
