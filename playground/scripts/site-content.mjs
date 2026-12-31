import {execFileSync} from 'node:child_process';
import {copyFile, mkdir, readFile, readdir, writeFile} from 'node:fs/promises';
import {createRequire} from 'node:module';
import path from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {landingPage} from './landing-page.mjs';

// What the site has besides its scripts, its compilers and the files for other systems: pages,
// the library, examples and licenses.
//     node scripts/site-content.mjs FOLDER PACKAGER LANDING_DEMOS
const root = fileURLToPath(new URL('..', import.meta.url));
const scaffolding = path.join(root, '../scaffolding'), examples = path.join(scaffolding, 'examples');

// demos: the file from prepare-landing-demos.mjs.
export async function siteContent(folder, {demos, capabilities}) {
  const site = (...names) => path.join(folder, ...names);
  // The landing page owns the site root. The playground keeps every asset at
  // the root and loads them through its document base URL.
  await mkdir(site('playground'), {recursive:true});
  for (const [file, destination] of [['landing.css', 'landing.css'],
    ['../distribution/install.sh', 'install.sh'], ['../distribution/install.ps1', 'install.ps1'],
    ['index.html', 'playground/index.html'], ['style.css', 'style.css'], ['CNAME', 'CNAME']])
    await copyFile(path.join(root, file), site(destination));
  await copyFile(demos, site('landing-demos.json'));
  await writeFile(site('index.html'), landingPage(await readFile(path.join(root, 'landing.html'), 'utf8'),
    JSON.parse(await readFile(demos, 'utf8'))));
  const builtinModules = (await readFile(path.join(scaffolding, 'builtin_modules.txt'), 'utf8'))
    .trimEnd().split(/\r?\n/).map(file => file.slice(0, -path.extname(file).length));
  for (const name of builtinModules) {
    await mkdir(path.dirname(site(name)), {recursive:true});
    await copyFile(path.join(scaffolding, name + '.tower'), site(name + '.tower'));
  }
  await writeFile(site('builtins.json'), JSON.stringify(builtinModules));
  await writeFile(site('capabilities.json'), JSON.stringify(capabilities));
  await writeFile(site('THIRD-PARTY-NOTICES.txt'), await notices());
  await writeFile(site('.nojekyll'), '');
  const example = file => readFile(path.join(examples, file), 'utf8');
  await writeFile(site('legacy-perspective-stages.json'), JSON.stringify(await Promise.all(['vertex.shader.json','fragment.shader.json','smooth_vertex.tower','smooth_fragment.tower']
    .map(async name => [name, await example('shader_vertex_color/' + (name.endsWith('.json') ? 'webgpu/perspective/' : '') + name)]))));
  await writeFile(site('legacy-bound-stages.json'), JSON.stringify(await Promise.all(['playground_vertex_color/draw.shader.json', 'shader_vertex_color/vertex.tower',
    'shader_indirect/shaders/flat_fragment.tower'].map(async file => [path.basename(file), await example(file)]))));
}

async function notices() {
  let text = 'Tower playground: third-party notices\n\n';
  for (const [name, file] of [
    ['LLVM / compiler-rt (Apache 2.0 with LLVM exceptions)', 'llvm.txt'],
    ['libc++ / libc++abi', 'libcxx.txt'],
    ['wasi-libc (including musl)', 'wasi-libc.txt'],
    ['wasi-libc MIT license', 'wasi-libc-mit.txt'],
    ['musl', 'musl.txt'],
    ['cloudlibc', 'cloudlibc.txt'],
    ['musl-fts', 'musl-fts.txt'],
  ]) text += `\n${name}\n${await readFile(path.join(root, 'licenses', file), 'utf8')}\n`;
  // The packages may lie in this folder or in one above it.
  const packages = createRequire(import.meta.url);
  for (const name of ['@codemirror/view', '@codemirror/state', '@codemirror/commands', '@codemirror/autocomplete', '@codemirror/language', '@codemirror/streamparser',
    '@lezer/common', '@lezer/highlight', '@lezer/lr', '@marijn/find-cluster-break', 'crelt', 'style-mod', 'w3c-keyname']) {
    let folder = path.dirname(packages.resolve(name));
    while (!folder.endsWith(path.join('node_modules', name))) folder = path.dirname(folder);
    for (const file of await readdir(folder)) if (/^license/i.test(file))
      text += `\n${name} — ${file}\n${await readFile(path.join(folder, file), 'utf8')}\n`;
  }
  return text;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [folder, packager, demos] = process.argv.slice(2);
  if (process.argv.length !== 5) throw new Error('Usage: node scripts/site-content.mjs FOLDER PACKAGER LANDING_DEMOS');
  await siteContent(folder, {demos, capabilities:{llvm:true, cross:true, threads:true, compiler:true}});
  execFileSync(packager, [folder, examples], {stdio:'inherit'});
}
