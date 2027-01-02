import {test} from 'node:test';
import assert from 'node:assert/strict';
import {cp, mkdtemp, mkdir, readFile, readdir, rm, symlink, writeFile} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {createHash} from 'node:crypto';
import {createRequire} from 'node:module';
import {landingPage} from '../scripts/landing-page.mjs';
import {processAssets, targetInputs, targets} from '../src/targets.mjs';
import {fetchBytes} from '../src/fetch-bytes.mjs';
import {refreshStockSources} from '../src/projects.mjs';

// The finished site, in playground/dist or the folder that TOWER_SITE names. Nothing here opens a page or
// starts a compiler. deployment-files.spec.mjs and deployment.spec.mjs in browser/ do that.
const repository = fileURLToPath(new URL('../../', import.meta.url));
const site = path.resolve(process.env.TOWER_SITE ?? path.join(repository, 'playground/dist'));
const siteText = name => readFile(path.join(site, name), 'utf8');
const siteJson = async name => JSON.parse(await siteText(name));
const source = name => readFile(path.join(repository, name), 'utf8');
const digest = bytes => createHash('sha256').update(bytes).digest('hex');

test('the site has all of its files, no others, and a digest for each', async t => {
  const {assets} = await siteJson('deployment-manifest.json');
  const files = (await readdir(site, {recursive:true, withFileTypes:true})).filter(entry => entry.isFile())
    .map(entry => path.relative(site, path.join(entry.parentPath, entry.name)).replaceAll('\\', '/')).sort();
  assert.deepEqual(Object.keys(assets).sort(), files.filter(name => name !== 'deployment-manifest.json'));
  for (const [name, hash] of Object.entries(assets)) assert.equal(digest(await readFile(path.join(site, name))), hash, name);
  t.diagnostic(`Verified the digests of ${files.length - 1} files`);

  assert.deepEqual(await siteJson('capabilities.json'), {llvm:true, cross:true, threads:true, compiler:true});
  for (const name of ['tower.wasm', 'tower-threads.wasm', 'native_generic_host.a', 'dynamic-wasm32.a', 'temporal-project-worker.js', 'graphics-worker.js',
    'landing.js', 'landing-worker.js', 'landing-compiler-worker.js', 'landing-llvm-worker.js', 'landing.css', 'install.sh', 'install.ps1'])
    assert.ok(assets[name], 'missing ' + name);
  // What programs for other systems need, in the page and for the installed compiler.
  const scripts = ['await.mjs', 'bridge.mjs', 'fibers.mjs', 'packed.mjs', 'worker.mjs'];
  const needed = new Set(['browser.wasm', 'sdk/runtime-wasm32.ll', 'sdk/runtime-wasip1.ll', 'sdk/runtime-host-linux-x64.ll', ...scripts.map(name => 'sdk/library/js/' + name),
    ...Object.values(targets).flatMap(processAssets)].map(name => 'targets/' + name));
  for (const target of Object.values(targets)) await targetInputs(target, async name => needed.add(name.slice('./'.length)));
  assert.deepEqual(files.filter(name => name.startsWith('targets/')), [...needed].sort());
  for (const name of scripts) assert.equal(await siteText('targets/sdk/library/js/' + name), await source('scaffolding/library/js/' + name), name);
  // What somebody needs who changes the compiler. first-edit/ has its own list.
  const {reactors} = await siteJson('compiler/project.json');
  assert.deepEqual(files.filter(name => /^compiler\/[^/]+$/.test(name)),
    ['project.json', ...new Set(Object.values(reactors).flatMap(reactor => reactor.support))].map(name => 'compiler/' + name).sort());
  // Older versions had these, and a page loads the large compilers only when they are packed.
  for (const name of ['native_opcode_host.o', 'script_runtime.wasm', 'tower-llvm.wasm', 'tower-cross.wasm', 'temporal_receipt', 'byte_inspector', 'shader_indirect', 'shader_vertex_color',
    'shader_perspective', 'library/graphics/webgpu.tower', 'downloads']) assert.ok(!files.some(file => file === name || file.startsWith(name + '/')), name);
});

test('the parts that a compiler has made belong to the compilers of the site', async () => {
  const {assets} = await siteJson('deployment-manifest.json'), script = await siteJson('script_program.json');
  assert.equal((await siteJson('landing-demos.json')).engineHash, assets['tower.wasm']);
  assert.equal(script.graphHash, assets['tower.wasm']);
  assert.equal(script.recorderHash, assets['script_recorder.wasm']);
  const [llvm, cross] = await Promise.all(['tower-llvm', 'tower-cross'].map(async name =>
    fetchBytes(URL.createObjectURL(new Blob([await readFile(path.join(site, name + '.wasm.gz'))])))));
  assert.equal(script.compilerHash, digest(llvm));
  assert.equal(Buffer.from(cross.subarray(0, 4)).toString(), '\0asm');
});

test('the start page has the first run of its demo, and the playground is below it', async () => {
  assert.equal(await siteText('CNAME'), await source('playground/CNAME'));
  const firstRun = ({entry, stdin, files, stdout, stderr}) => JSON.stringify({entry, stdin, files, stdout, stderr}).replace(/</g, '\\u003c');
  const page = (html, demo) => html.replace('id="first-run"></script>', () => 'id="first-run">' + firstRun(demo) + '</script>');
  const landing = await source('playground/landing.html'), {demos:[demo]} = await siteJson('landing-demos.json');
  assert.equal(await siteText('index.html'), page(landing, demo));
  // A text in it cannot end the script element.
  const closing = {entry:'main.tower', stdin:'03\n', files:[{path:'main.tower', text:'var a = 1; // </script>', highlights:[[0, 3, 'keyword']]}], stdout:'cost 6\n', stderr:'input: A\n'};
  assert.equal(landingPage(landing, {demos:[{id:'fruit', ...closing, expected:'input: A\ncost 6\n'}]}), page(landing, closing));
  assert.deepEqual(JSON.parse(firstRun(closing)), closing);
  const playground = await siteText('playground/index.html');
  assert.equal(playground, await source('playground/index.html'));
  assert.match(playground, /<base href="\.\.\/">/);
  for (const html of [landing, playground]) assert.doesNotMatch(html, /href=["'][^"']*downloads\//i);
});

test('the catalog has every example with its sources', async t => {
  const example = name => source('scaffolding/examples/' + name);
  const catalog = await siteJson('examples.json');
  const archived = await siteJson('archived-examples.json');
  const ids = catalog.map(project => project.id);
  assert.equal(new Set(ids).size, ids.length, 'every project has a unique dropdown value');
  assert.ok(!ids.includes('example:tests'));
  assert.equal(catalog.find(p => p.id === 'example:pong')?.name, 'Pong');
  for (const [stem, name] of [['checked_successor', 'Checked successor'], ['checked_capacity', 'Checked capacity'], ['stronghold_counter', 'Stronghold counter'], ['stronghold_control', 'Stronghold loops and branches'], ['stronghold_exports', 'Stronghold exports'], ['stronghold_arithmetic', 'Stronghold arithmetic'], ['stronghold_unsigned', 'Stronghold unsigned clock'], ['stronghold_conversion', 'Stronghold checked conversion'], ['stronghold_range_error', 'Stronghold range error'], ['stronghold_partial_output', 'Stronghold output before failure'], ['stronghold_void', 'Stronghold direct void calls'], ['stronghold_void_saved_nested', 'Stronghold borrowed counters'], ['stronghold_aliases', 'Stronghold shared addresses']]) {
    const file = stem + '.tower';
    const text = await example(file);
    assert.deepEqual(catalog.find(p => p.id === 'example:' + stem), {id:'example:' + stem, name, files:[{path:file, text}]});
    assert.equal(await siteText(file), text);
  }
  for (const [id, modules] of [
    ['sum_contract', ['contracts', 'graph', 'sum', 'obligations', 'bounds', 'witness']],
    ['sort_contract', ['sorting', 'graph', 'passes', 'obligations', 'order']],
    ['row_access', ['access', 'batch', 'effects', 'graph']],
  ]) {
    const project = catalog.find(p => p.id === 'example:' + id);
    const paths = [`examples/${id}.tower`, ...modules.map(name => `stronghold/${name}.tower`)];
    if (id === 'row_access') paths.splice(1, 0, 'examples/row_operations.tower');
    if (id === 'sum_contract' || id === 'row_access') paths.push('library/proof/linear.tower');
    assert.deepEqual(project.files.map(file => file.path), paths);
    for (const file of project.files)
      assert.equal(file.text, await source('scaffolding/' + file.path));
  }
  assert.deepEqual(archived.map(p => p.id), ['example:gpu_indirect','example:gpu_vertex_color','example:gpu_perspective']);
  assert.ok(archived.every(p => p.archived && !ids.includes(p.id)));
  const stdin = catalog.find(project => project.id === 'example:stdin');
  assert.equal(stdin?.name, 'Standard input');
  assert.equal(stdin?.runtime, 'program');
  assert.equal(stdin?.stdin, 'Hello, Tower!\n');
  assert.deepEqual(stdin.files.map(file => file.path), ['main.tower']);
  assert.equal(catalog.find(p => p.id === 'example:base64').name, 'Temporal Base64');
  assert.deepEqual(catalog.filter(p => p.temporalInput).map(p => p.id), ['example:base64']);
  assert.deepEqual(catalog.find(p => p.id === 'example:base64').files.map(f => f.path), ['main.tower']);
  const script = catalog.find(project => project.id === 'example:script_import');
  for (const name of ['main.tower','scripts/score.tower','scripts/points.tower']) {
    const expected = await example('editable_program/' + name);
    assert.equal(script.files.find(file => file.path === name)?.text, expected);
  }
  const projectSources = {
    stronghold_returned_ticket:['proofs/stronghold_returned_ticket.tower'],
    stdin:['stdin/main.tower'],
    base64:['base64/main.tower'],
    gpu_perspective:['main','perspective_vertex','perspective_fragment','smooth_vertex','smooth_fragment']
      .map(name => 'shader_vertex_color/' + name + '.tower'),
    gpu_indirect:['playground_indirect/main.tower','playground_indirect/draw.shader.json',
      ...['count','flat_vertex','flat_fragment','triangle','draw_color'].map(name => 'shader_indirect/shaders/' + name + '.tower')],
    gpu_vertex_color:['playground_vertex_color/webgpu.tower','playground_vertex_color/linked_stages.tower',
      'playground_vertex_color/my_vertex_shader.tower','playground_vertex_color/my_fragment_shader.tower'],
  };
  const editable = catalog.find(project => project.id === 'example:editable_compute');
  assert.deepEqual(editable.shaderPackage,{profile:'webidl-live-indexed-compute-v1'});
  assert.deepEqual(editable.files.map(file => file.path),['live/app.tower','live/select.tower','controls.tower','packet.tower','cases.tower']);
  const tile = catalog.find(project => project.id === 'example:gpu_workgroup_tile');
  assert.deepEqual(tile.files.map(file => file.path), ['tile/editor.tower','tile/exchange.tower','tile/exchange.shader.json',
    'grid/dispatch.tower','grid/packet.tower','transforms.tower']);
  for (const [project, directory] of [[editable, 'dispatch_header/'], [tile, '']]) {
    for (const file of project.files)
      assert.equal(file.text, await example(`shader_compute/${directory}${file.path}`));
  }
  const compute = catalog.find(project => project.id === 'example:gpu_compute');
  assert.equal(compute.runtime, 'graphics');
  const computePaths = ['webgpu/guarded.tower', 'transforms.tower', 'webgpu/selected.tower', 'webgpu/word_batch.tower'];
  assert.deepEqual(compute.shaderPackage.imports, [{source:'webgpu/selected.tower',symbol:'selected_mix',stage:'compute'}]);
  assert.deepEqual(compute.files.map(file => file.path), computePaths);
  for (const file of compute.files)
    assert.equal(file.text, await example('shader_compute/' + file.path));
  for (const [name, sources] of Object.entries(projectSources)) {
    const project = catalog.concat(archived).find(entry => entry.id === 'example:' + name);
    assert.ok(project, name + ' missing from catalog');
    if (project.runtime === 'graphics') {
      assert.match(project.files[0].text, /import library\.graphics\.gpu;/);
      assert.doesNotMatch(project.files[0].text, /webgpu_draw_|\.wgsl"/);
    }
    assert.equal(project.files.length, sources.length, name + ' catalog file count');
    for (const [i, origin] of sources.entries()) {
      const expected = await example(origin);
      const projectPath = name === 'gpu_vertex_color' ? origin : path.basename(origin);
      const file = project.files[i];
      assert.equal(file?.path, projectPath, name + ' project path');
      assert.equal(file?.text, expected, name + ' source ' + origin);
    }
  }
  const bound = archived.find(p => p.id === 'example:gpu_vertex_color');
  assert.equal(bound.shaderPackage.profile, 'webidl-stage-artifacts-v1');
  const legacyFiles = [{path:'main.tower', text:await example('playground_vertex_color/main.tower')},
    ...(await siteJson('legacy-bound-stages.json')).map(([path, text]) => ({path, text}))];
  const prior = {id:bound.id, files:legacyFiles, active:'flat_fragment.tower'};
  const edited = structuredClone(prior);
  edited.files[0].text += '\n// personal edit';
  assert.equal(await refreshStockSources(edited, bound.files, bound.shaderPackage), false);
  assert.equal(await refreshStockSources(prior, bound.files, bound.shaderPackage), true);
  assert.deepEqual(prior.files, bound.files);
  assert.deepEqual(prior.shaderPackage, bound.shaderPackage);
  assert.equal(prior.active, 'playground_vertex_color/my_fragment_shader.tower');
  assert.ok(!ids.includes('tower:compiler'), 'the compiler project comes from its own recipe');
  t.diagnostic(`Verified ${ids.length} examples`);
});

// esbuild looks for a tsconfig.json in all folders above, such as your home folder.
test('the scripts of the site are the same whatever a folder above the playground has', async () => {
  const folder = await mkdtemp(path.join(tmpdir(), 'tower-bundles-')), playground = path.join(folder, 'playground');
  try {
    for (const name of ['src', 'scripts/site-bundles.mjs']) await cp(path.join(repository, 'playground', name), path.join(playground, name), {recursive:true});
    // The packages may lie in the folder of the playground or in one above it.
    await symlink(path.join(createRequire(import.meta.url).resolve('esbuild/package.json'), '../..'), path.join(playground, 'node_modules'), 'junction');
    // esbuild only warns about a file without exports, so this one is no JavaScript at all.
    await writeFile(path.join(folder, 'elsewhere.mjs'), 'No bundle may contain this file.');
    await writeFile(path.join(folder, 'tsconfig.json'), JSON.stringify({compilerOptions:{paths:{'@codemirror/state':['./elsewhere.mjs']}}}));
    const {bundleSite} = await import(pathToFileURL(path.join(playground, 'scripts/site-bundles.mjs')));
    await bundleSite(path.join(folder, 'bundles'));
    const scripts = (await readdir(path.join(folder, 'bundles'))).filter(name => name.endsWith('.js'));
    assert.ok(scripts.includes('app.js'));
    for (const name of scripts) assert.equal(await readFile(path.join(folder, 'bundles', name), 'utf8'), await siteText(name), name);
  } finally { await rm(folder, {recursive:true, force:true}); }
});

test('a check of the site depends on the files that its pages asked for and the parts that they used', async () => {
  const folder = await mkdtemp(path.join(tmpdir(), 'tower-serve-')), saved = {...process.env};
  const files = {
    'site/app.js':'app', 'site/other.js':'other', 'site/builtins.json':'["library/used","library/other"]',
    'site/library/used.tower':'used', 'site/library/other.tower':'other',
    'site/builtin-sources.json':'{"library/used":"used","library/other":"other"}',
    'site/examples.json':'[{"id":"example:used"},{"id":"example:other"}]', 'site/deployment-manifest.json':'{"assets":{}}',
    'examples/examples/example-used.json':'{"id":"example:used"}', 'examples/examples/example-other.json':'{"id":"example:other"}',
  };
  let servers = 0;
  // What one server writes down. `pages` stands for the pages of a check, and for those who listen to them.
  async function listed(pages) {
    const {default:start} = await import('../scripts/serve.mjs?' + servers++), stop = await start(), url = process.env.TOWER_TEST_URL + '/';
    try {
      await pages({
        load:async (name, parts) => (await fetch(url + name, {headers:parts === undefined ? {} : {'tower-parts':parts}})).text(),
        say:(...message) => fetch(url + 'tower-tests/used-parts', {method:'POST', body:JSON.stringify(message)}),
      });
    } finally { await stop(); }
    const rule = await readFile(process.env.TOWER_DEPFILE, 'utf8');
    await rm(process.env.TOWER_DEPFILE);
    return rule.trim().split(' \\\n  ').slice(1).map(file => path.relative(folder, file).replaceAll('\\', '/'));
  }
  try {
    for (const [name, text] of Object.entries(files)) {
      await mkdir(path.dirname(path.join(folder, name)), {recursive:true});
      await writeFile(path.join(folder, name), text);
    }
    Object.assign(process.env, {TOWER_SITE:path.join(folder, 'site'), TOWER_SITE_PARTS:path.join(folder, 'examples'), TOWER_DEPFILE:path.join(folder, 'list.d')});
    // A page says that it loads the library, and later what it has used. A test names an example with its request.
    const used = ['examples/examples/example-used.json', 'site/app.js', 'site/builtins.json', 'site/library/used.tower', 'site/missing.js'];
    assert.deepEqual(await listed(async ({load, say}) => {
      await load('app.js');
      await load('missing.js');
      await say('builtin-sources.json');
      await load('builtin-sources.json');
      await say('builtin-sources.json', 'library/used');
      await load('examples.json', 'example:used');
    }), used);
    // Somebody beside it loads the same file and doesn't say what he uses.
    assert.deepEqual(await listed(async ({load, say}) => {
      await say('builtin-sources.json');
      await load('builtin-sources.json');
      await say('builtin-sources.json', 'library/used');
      await load('builtin-sources.json');
    }), ['site/builtin-sources.json']);
    await assert.rejects(listed(({say}) => say('unknown.json', 'part')), /did not understand/);
    // `check --strict` gives the server only the files of the list.
    for (const name of Object.keys(files)) if (!used.includes(name)) await rm(path.join(folder, name));
    await listed(async ({load}) => {
      assert.deepEqual(JSON.parse(await load('builtin-sources.json', '')), {'library/used':'used', 'library/other':'Nobody said that the check reads this module.'});
      assert.equal(await load('examples.json', ''), '[{"id":"example:used"}]');
      const {assets} = JSON.parse(await load('deployment-manifest.json', ''));
      assert.deepEqual(Object.keys(assets).sort(), ['app.js', 'builtins.json', 'library/used.tower']);
      assert.equal(assets['app.js'], createHash('sha256').update('app').digest('hex'));
    });
  } finally {
    for (const name of ['TOWER_SITE', 'TOWER_SITE_PARTS', 'TOWER_DEPFILE', 'TOWER_TEST_URL'])
      if (saved[name] === undefined) delete process.env[name]; else process.env[name] = saved[name];
    await rm(folder, {recursive:true, force:true});
  }
});
