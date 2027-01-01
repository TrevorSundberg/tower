// Every file of the finished site: each arrives as it was built, every shader and module belongs to
// the compiler beside it, and the page offers the whole catalog. deployment.spec.mjs opens the pages.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {gunzipSync} from 'node:zlib';
import {importProject} from '../../src/project-archive.mjs';
import {liveComputeProject} from '../../src/projects.mjs';
import {requireTowerShaderSources, shaderRequests} from '../../src/shader-assets.mjs';
import {shaderReceiptsPath, shaderTarget, verifyShaderPackage} from '../../src/shader-package.mjs';
import {stageArtifactProfile, stageFoundation} from '../../src/stage-artifacts.mjs';
import {loadTower} from '../../src/tower-host.mjs';
import {expect, test} from './failure-diagnostics.mjs';
import {expectWorkspaceViewport, openManualEditor} from './project-helpers.mjs';

const site = pathToFileURL(path.resolve(process.env.TOWER_SITE ?? fileURLToPath(new URL('../../dist', import.meta.url))) + path.sep);
const siteFile = name => readFile(new URL(name, site));
const siteJson = async name => JSON.parse(await siteFile(name));
const digest = bytes => createHash('sha256').update(bytes).digest('hex');
async function siteBuiltins() {
  const names = await siteJson('builtins.json');
  return Object.fromEntries(await Promise.all(names.map(async name => [name, new TextDecoder().decode(await siteFile(name + '.tower'))])));
}

test('every file arrives as it was built', {tag:'@desktop-only'}, async ({baseURL}) => {
  const manifest = await siteJson('deployment-manifest.json');
  // .nojekyll tells GitHub how to publish the folder. It does not serve such files.
  const assets = ['deployment-manifest.json', ...Object.keys(manifest.assets).filter(name => name !== '.nojekyll')];
  for (const name of assets) {
    const response = await fetch(new URL(name, baseURL));
    assert.equal(response.status, 200, name);
    const remote = digest(Buffer.from(await response.arrayBuffer())), local = digest(await siteFile(name));
    if (name !== 'deployment-manifest.json') assert.equal(local, manifest.assets[name], name + ' local manifest');
    assert.equal(remote, local, name + ' must match the local build');
    if (name.endsWith('.wasm')) assert.match(response.headers.get('content-type'), /application\/wasm/);
  }
  console.log(`All ${assets.length} files of the site match the local build.`);
});

test('every shader comes from the compiler of the site', {tag:'@desktop-only'}, async () => {
  const manifest = await siteJson('deployment-manifest.json'), catalog = await siteJson('examples.json');
  const builtins = await siteBuiltins();
  assert.deepEqual(await siteJson('builtin-sources.json'), builtins);
  const registry = await siteJson(shaderReceiptsPath);
  assert.deepEqual(registry.target, shaderTarget);
  assert.equal(registry.compilerAssetSha256, manifest.assets['tower-llvm.wasm.gz']);
  assert.equal(registry.compilerSha256, digest(gunzipSync(await siteFile('tower-llvm.wasm.gz'))));
  const graphics = catalog.filter(project => project.runtime === 'graphics');
  assert.notEqual(graphics.length, 0);
  for (const project of graphics) {
    requireTowerShaderSources(project.files);
    const requests = shaderRequests(project.files, project.shaderPackage);
    if (project.shaderPackage?.profile === stageArtifactProfile) {
      const tower = await loadTower(await siteFile('tower.wasm'), undefined, builtins.foundation, undefined, builtins.bedrock,
        {tower:builtins.tower, builtins});
      try {
        assert.equal(digest(stageFoundation(tower, project.files, project.files[0].path).source), project.shaderPackage.foundationSha256);
      } finally { tower.close(); }
    } else if (liveComputeProject(project.shaderPackage)) {
      assert.deepEqual(project.shaderPackage, {profile:'webidl-live-indexed-compute-v1'});
      assert.equal(requests.length, 0);
      const editable = await importProject(new Blob([await siteFile('editable-compute.zip')]));
      assert.deepEqual(editable.files, project.files);
      assert.equal(editable.files[0].path, 'live/app.tower');
      assert.deepEqual(editable.shaderPackage, project.shaderPackage);
      assert.deepEqual(editable.builtins, builtins);
    } else {
      assert.ok(requests.length, project.id + ' missing stage manifest');
      const verified = changes => verifyShaderPackage({...project, builtins:{...builtins, ...changes}}, requests, registry);
      assert.equal((await verified())?.length, requests.length, project.id + ' missing verified shader output');
      // Another text counts for a module that the compiles have read, and another name always.
      const paths = project.shaderPackage.modules.flatMap(({reads}) => reads);
      const read = name => paths.includes(`.tower/${name}.tower`), names = Object.keys(builtins);
      assert.ok(await verified({[names.find(name => !read(name))]:'print(1);'}), project.id + ' depends on a module that it does not read');
      assert.ok(!await verified({[names.findLast(read)]:'print(1);'}), project.id + ' does not depend on a module that it reads');
      assert.ok(!await verified({'library/unknown':'print(1);'}), project.id + ' does not depend on the names');
    }
  }
  const indexed = await importProject(new Blob([await siteFile('indexed-words.zip')]));
  requireTowerShaderSources(indexed.files);
  const requests = shaderRequests(indexed.files);
  assert.equal(requests.length, 1);
  assert.deepEqual(requests[0].stages[0].workgroupSize, [1, 1, 1]);
  assert.deepEqual(requests[0].stages[0].indexedStorage, {group:3, binding:23});
  assert.equal((await verifyShaderPackage(indexed, requests, registry))?.length, 1);
});

// The names of all examples decide how wide the picker is, so this also looks at the whole page.
test('the picker offers every example of the catalog and no retired one', async ({page}) => {
  const idsOf = async name => (await siteJson(name)).map(project => project.id);
  const ids = await idsOf('examples.json'), archived = await idsOf('archived-examples.json');
  const named = names => names.split(' ').map(name => 'example:' + name);
  assert.equal(new Set([...ids, ...archived]).size, ids.length + archived.length);
  assert.deepEqual(archived.sort(), named('gpu_indirect gpu_perspective gpu_vertex_color'));
  for (const id of named('foreach match collections stdin script_import stronghold_counter stronghold_returned_ticket base64 pong')) assert.ok(ids.includes(id), id);
  for (const id of named('tests fare byte_inspector shader_indirect shader_vertex_color shader_perspective')) assert.ok(!ids.includes(id), id);
  await openManualEditor(page);
  const options = page.locator('#project-kind option');
  await expect.poll(() => options.evaluateAll(options => options.map(option => option.value).sort())).toEqual([...ids, 'tower:compiler'].sort());
  await expectWorkspaceViewport(page);
});
