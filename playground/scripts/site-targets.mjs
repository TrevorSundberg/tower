import {copyFile, mkdir, readFile, writeFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {processAssets, targetInputs, targets} from '../src/targets.mjs';

// The folder "targets" of the site: what programs for other systems need.
//     node scripts/site-targets.mjs FOLDER PACKS SDK
const library = fileURLToPath(new URL('../../scaffolding/library/js/', import.meta.url));

// packs: the folder with what programs for each target link. sdk: the folder with the runtimes,
// for a site that gets published.
export async function siteTargets(folder, {packs, sdk}) {
  const site = (...names) => path.join(folder, 'targets', ...names);
  // A present compiler with missing support files is a broken build, not an
  // absent optional feature. Copy exactly the inputs declared by each target.
  await mkdir(site(), {recursive:true});
  for (const target of Object.values(targets)) {
    const inputs = await targetInputs(target, name => readFile(path.join(packs, path.basename(name))));
    for (const [name, bytes] of Object.entries(inputs)) await writeFile(site(name), bytes);
  }
  if (!sdk) return;
  // The verified site also supplies the installed driver. Keep its files
  // out of browser startup and outside the editable compiler project.
  for (const file of ['browser.wasm', ...Object.values(targets).flatMap(processAssets)])
    await copyFile(path.join(packs, file), site(file));
  await mkdir(site('sdk/library/js'), {recursive:true});
  for (const name of ['runtime-wasm32.ll', 'runtime-wasip1.ll', 'runtime-host-linux-x64.ll'])
    await copyFile(path.join(sdk, name), site('sdk', name));
  for (const name of ['await.mjs', 'bridge.mjs', 'fibers.mjs', 'packed.mjs', 'worker.mjs'])
    await copyFile(path.join(library, name), site('sdk/library/js', name));
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [folder, packs, sdk] = process.argv.slice(2);
  if (process.argv.length !== 5) throw new Error('Usage: node scripts/site-targets.mjs FOLDER PACKS SDK');
  await siteTargets(folder, {packs, sdk});
}
