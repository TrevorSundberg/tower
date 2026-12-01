import {fetchBytes, sha256} from './fetch-bytes.mjs';

// This describes the one application/provider combination used by the playground.
export const shaderTarget = Object.freeze({
  applicationTarget:'wasm32-unknown-unknown', hostAbi:'webidl', graphicsApi:'webgpu',
  output:'wgsl', compilerProfile:'tw_llvm_wgsl-v1',
});
export const shaderReceiptsPath = 'shader-receipts.json';
const encoder = new TextEncoder();
export const textDigest = text => sha256(encoder.encode(text));

// Hash the complete ordered compiler namespace, including the library root.
// This also invalidates a hit when an added file shadows an imported module.
export function shaderSourceDigest({files, builtins, library = '.tower'}) {
  return textDigest(JSON.stringify([library, files.map(({path,text}) => [path,text]), Object.entries(builtins)]));
}

export function moduleKey(compilerSha256, sourceSha256, path, stages) {
  return textDigest(JSON.stringify([shaderTarget, compilerSha256, sourceSha256, path, stages]));
}

let release;
async function loadShaderReceipts() {
  const response = await fetch('./deployment-manifest.json');
  if (!response.ok) return;
  const {assets} = await response.json();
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

export async function verifiedShaderModules(project, requests) {
  const candidate = project.shaderPackage;
  if (!candidate || project.compiler?.llvm || !globalThis.crypto?.subtle) return;
  // A missing deployment receipt is recoverable by invoking the checked compiler.
  const registry = await shaderReceipts();
  if (registry) return verifyShaderPackage(project, requests, registry);
}

export async function verifyShaderPackage(project, requests, registry) {
  const candidate = project.shaderPackage;
  if (!candidate || !Array.isArray(candidate.modules) || candidate.modules.length !== requests.length ||
      JSON.stringify(candidate.target) !== JSON.stringify(shaderTarget) ||
      candidate.compilerSha256 !== registry.compilerSha256) return;
  const sourceSha256 = await shaderSourceDigest(project);
  if (candidate.sourceSha256 !== sourceSha256) return;
  const modules = [];
  for (const [i, {path, stages}] of requests.entries()) {
    const asset = candidate.modules[i];
    if (asset?.path !== path || typeof asset.wgsl !== 'string' ||
        JSON.stringify(asset.stages) !== JSON.stringify(stages)) return;
    const key = await moduleKey(registry.compilerSha256, sourceSha256, path, stages);
    if (asset.key !== key || asset.sha256 !== registry.modules[key] ||
        await textDigest(asset.wgsl) !== asset.sha256) return;
    const varyings = registry.varyings?.[key];
    modules.push({path, wgsl:asset.wgsl, ...(varyings && {varyings})});
  }
  return modules;
}
