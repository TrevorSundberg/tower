import {test} from 'node:test';
import assert from 'node:assert/strict';
import {mkdtemp, mkdir, cp, symlink, writeFile, readFile, rm, readdir} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {createRequire} from 'node:module';
import {gunzipSync} from 'node:zlib';
import {assetPackager} from '../scripts/asset-packager.mjs';
import {targets, processAssets} from '../src/targets.mjs';
import {fetchBytes} from '../src/fetch-bytes.mjs';
import {refreshStockSources} from '../src/projects.mjs';

const repository = fileURLToPath(new URL('../../', import.meta.url));
const packager = assetPackager(repository);
test('deployment bundles remove stale backends, require complete packs and checksum all assets', async t => {
  const fixture = await mkdtemp(path.join(tmpdir(), 'tower-package-'));
  try {
    for (const name of ['playground/scripts/build.mjs', 'playground/scripts/landing-page.mjs', 'playground/scripts/site-bundles.mjs', 'playground/scripts/site-content.mjs', 'playground/scripts/site-targets.mjs', 'playground/scripts/asset-packager.mjs', 'playground/scripts/package-first-edit.mjs', 'playground/scripts/package-shaders.mjs',
      'playground/scripts/serve.mjs', 'playground/src', 'playground/index.html', 'playground/landing.html', 'playground/landing.css',
      'distribution/install.sh', 'distribution/install.ps1',
      'playground/style.css', 'playground/CNAME', 'playground/licenses', 'scaffolding/examples', 'scaffolding/bedrock.tower',
      'scaffolding/builtin_modules.txt', 'scaffolding/foundation.tower', 'scaffolding/foundation_syntax.tower', 'scaffolding/types.tower',
      'scaffolding/tower.tower', 'scaffolding/library', 'scaffolding/stronghold', 'scaffolding/backend/foreign_grammar.tower']) {
      await mkdir(path.dirname(path.join(fixture, name)), {recursive:true});
      await cp(path.join(repository, name), path.join(fixture, name), {recursive:true});
    }
    // The packages may lie in this folder or in one above it.
    const packages = path.join(createRequire(import.meta.url).resolve('esbuild/package.json'), '../..');
    await symlink(packages, path.join(fixture, 'playground/node_modules'), 'junction');
    const put = async (name, bytes = 'fixture') => {
      await mkdir(path.dirname(path.join(fixture, name)), {recursive:true});
      await writeFile(path.join(fixture, name), bytes);
    };
    // The bundles must not follow what a folder above the playground, such as a home folder, may have.
    // esbuild only warns about a file without exports, so this one is no JavaScript at all.
    await put('elsewhere.mjs', 'No bundle may contain this file.');
    await put('tsconfig.json', JSON.stringify({compilerOptions:{paths:{'@codemirror/state':['./elsewhere.mjs']}}}));
    // Only exercise filesystem/packaging contracts: none of these synthetic
    // compiler, archive or notice bytes are runtime/deployment acceptance inputs.
    await put('build/browser-wasi/tower.wasm');
    await put('build/browser-wasi/frame-math.o');
    await put('build/browser-wasi/native_generic_host.o');
    await put('build/browser-wasi/dynamic-wasm32.a');
    await put('build/browser-wasi/script_recorder.wasm');
    await put('build/browser-wasi/stream_history.wasm');
    await put('build/browser-wasi/script_runtime.wasm');
    const fixtureHash = createHash('sha256').update('fixture').digest('hex');
    await put('build/browser-wasi/script_program.json',
      JSON.stringify({graphHash:fixtureHash,runtimeHash:fixtureHash,recorderHash:fixtureHash}));
    // The text includes a closing script tag to check how the page embeds it.
    const firstRun = {entry:'main.tower', stdin:'03\n', files:[{path:'main.tower', text:'var a = 1; // </script>', highlights:[[0, 3, 'keyword']]}],
      stdout:'cost 6\n', stderr:'input: A\n'};
    const landingDemos = JSON.stringify({version:1, engineHash:fixtureHash, builtins:{}, demos:[{id:'fruit', ...firstRun, expected:'input: A\ncost 6\n'}]});
    await put('build/browser-wasi/landing_demos.json', landingDemos);
    await put('build/browser-wasi-threads/tower.wasm');
    await put('build/browser-wasi-llvm/tower-llvm.wasm');
    await put('build/browser-wasi-llvm/tower-cross.wasm');
    await put('build/compiler-project/project.json', JSON.stringify({reactors:{tower:{support:['support-tower-0.a.gz']}}}));
    await put('build/compiler-project/support-tower-0.a.gz');
    await put('build/compiler-project/obsolete-support.o.gz');
    for (const target of Object.values(targets)) if (target.pointerBytes !== 4)
      for (const name of [target.triple + '-runtime.o', ...target.inputs]) await put('build/targets/' + name);
    await put('build/targets/browser.wasm');
    for (const name of Object.values(targets).flatMap(processAssets)) await put('build/targets/' + name);
    for (const name of ['runtime-wasm32.ll', 'runtime-wasip1.ll', 'runtime-host-linux-x64.ll'])
      await put('build/native/share/tower/' + name);
    // Each case owns both requirements, independent of the outer release suite.
    const build = (backends = false, threads = false) => {
      const result = spawnSync(process.execPath, [path.join(fixture, 'playground/scripts/build.mjs')], {
        encoding:'utf8', env:{...process.env, TOWER_PLAYGROUND_ASSET_PACKAGER:packager,
          // Exercise the producer failure boundary without installing Chromium for the Node suite.
          CHROME:path.join(fixture, 'missing-fixture-chromium'),
          TOWER_REQUIRE_BACKENDS:backends ? '1' : '0', TOWER_REQUIRE_THREADS:threads ? '1' : '0'},
      });
      assert.ifError(result.error);
      assert.equal(result.signal, null, result.stderr);
      return result;
    };
    let result = build(true, true);
    assert.notEqual(result.status, 0, 'release must propagate a producer error');
    assert.match(result.stderr, /missing-fixture-chromium/);
    const dist = path.join(fixture, 'playground/dist');
    const staging = JSON.parse(await readFile(path.join(dist, 'deployment-manifest.json')));
    assert.deepEqual(staging.assets, {
      'compiler/support-tower-0.a.gz':fixtureHash,
      'tower-llvm.wasm.gz':createHash('sha256').update(await readFile(path.join(dist, 'tower-llvm.wasm.gz'))).digest('hex'),
    });
    assert.equal(await readFile(path.join(dist,'targets/browser.wasm'),'utf8'), 'fixture');
    for (const name of [...Object.values(targets).flatMap(processAssets), 'sdk/runtime-wasip1.ll', 'sdk/runtime-host-linux-x64.ll', 'sdk/runtime-wasm32.ll'])
      assert.equal(await readFile(path.join(dist, 'targets', name), 'utf8'), 'fixture', name);
    for (const name of ['await.mjs', 'bridge.mjs', 'fibers.mjs', 'packed.mjs', 'worker.mjs'])
      assert.deepEqual(await readFile(path.join(dist, 'targets/sdk/library/js', name)),
        await readFile(path.join(repository, 'scaffolding/library/js', name)));
    result = build(false, true);
    assert.equal(result.status, 0, result.stderr);
    const cname = await readFile(path.join(repository, 'playground/CNAME'), 'utf8');
    const checkManifest = async () => {
      assert.equal(await readFile(path.join(dist, 'CNAME'), 'utf8'), cname);
      const manifest = JSON.parse(await readFile(path.join(dist, 'deployment-manifest.json')));
      assert.ok(manifest.assets['native_generic_host.o'], 'missing compiled temporal host');
      assert.ok(!manifest.assets['native_opcode_host.o'], 'shipped the retired recorded-shape host');
      assert.ok(manifest.assets['dynamic-wasm32.a'], 'missing dynamic import runtime');
      for (const worker of ['temporal-project-worker.js', 'graphics-worker.js'])
        assert.ok(manifest.assets[worker], 'missing project worker: ' + worker);
      for (const scene of ['shader_vertex_color', 'shader_perspective'])
        await assert.rejects(readdir(path.join(dist, scene)), {code:'ENOENT'});
      const files = (await readdir(dist, {recursive:true, withFileTypes:true})).filter(entry => entry.isFile());
      assert.equal(Object.keys(manifest.assets).length, files.length - 1);
      for (const [name, hash] of Object.entries(manifest.assets))
        assert.equal(createHash('sha256').update(await readFile(path.join(dist, name))).digest('hex'), hash, name);
      t.diagnostic(`Verified ${Object.keys(manifest.assets).length} emitted asset hashes and CNAME`);
    };
    assert.deepEqual(JSON.parse(await readFile(path.join(dist, 'capabilities.json'))), {llvm:true, cross:true, threads:true, compiler:true});
    assert.equal(await readFile(path.join(dist,'tower-threads.wasm'),'utf8'), 'fixture');
    assert.equal(await readFile(path.join(dist,'compiler/support-tower-0.a.gz'),'utf8'), 'fixture');
    await assert.rejects(readFile(path.join(dist,'compiler/obsolete-support.o.gz')), {code:'ENOENT'});
    for (const name of ['tower-llvm.wasm.gz', 'tower-cross.wasm.gz']) {
      const compressed = await readFile(path.join(dist,name));
      assert.equal(gunzipSync(compressed).toString(), 'fixture');
      const loaded = await fetchBytes('data:application/gzip;base64,' + compressed.toString('base64'));
      assert.equal(new TextDecoder().decode(loaded), 'fixture');
    }
    for (const name of ['tower-llvm.wasm', 'tower-cross.wasm'])
      await assert.rejects(readFile(path.join(dist,name)), {code:'ENOENT'});
    await checkManifest();
    await assert.rejects(readFile(path.join(dist,'targets/browser.wasm')), {code:'ENOENT'});
    // The landing page owns the root. The playground document moves under it.
    // It carries the demo's first run, with "<" escaped inside its script element.
    const embedded = JSON.stringify(firstRun).replace(/</g, '\\u003c');
    assert.equal(await readFile(path.join(dist, 'index.html'), 'utf8'), (await readFile(path.join(fixture, 'playground/landing.html'), 'utf8'))
      .replace('id="first-run"></script>', 'id="first-run">' + embedded + '</script>'));
    assert.deepEqual(JSON.parse(embedded), firstRun);
    assert.equal(await readFile(path.join(dist, 'playground/index.html'), 'utf8'), await readFile(path.join(fixture, 'playground/index.html'), 'utf8'));
    assert.match(await readFile(path.join(dist, 'playground/index.html'), 'utf8'), /<base href="\.\.\/">/);
    assert.equal(await readFile(path.join(dist, 'landing-demos.json'), 'utf8'), landingDemos);
    for (const name of ['landing.js', 'landing-worker.js', 'landing-compiler-worker.js', 'landing-llvm-worker.js', 'landing.css', 'install.sh', 'install.ps1'])
      assert.ok(JSON.parse(await readFile(path.join(dist, 'deployment-manifest.json'))).assets[name], 'missing landing asset ' + name);
    const catalog = JSON.parse(await readFile(path.join(dist, 'examples.json')));
    const archived = JSON.parse(await readFile(path.join(dist, 'archived-examples.json')));
    const ids = catalog.map(project => project.id);
    assert.equal(new Set(ids).size, ids.length, 'every project has a unique dropdown value');
    assert.ok(!ids.includes('example:tests'));
    assert.equal(catalog.find(p => p.id === 'example:pong')?.name, 'Pong');
    for (const [stem, name] of [['checked_successor', 'Checked successor'], ['checked_capacity', 'Checked capacity'], ['stronghold_counter', 'Stronghold counter'], ['stronghold_control', 'Stronghold loops and branches'], ['stronghold_exports', 'Stronghold exports'], ['stronghold_arithmetic', 'Stronghold arithmetic'], ['stronghold_unsigned', 'Stronghold unsigned clock'], ['stronghold_conversion', 'Stronghold checked conversion'], ['stronghold_range_error', 'Stronghold range error'], ['stronghold_partial_output', 'Stronghold output before failure'], ['stronghold_void', 'Stronghold direct void calls'], ['stronghold_void_saved_nested', 'Stronghold borrowed counters'], ['stronghold_aliases', 'Stronghold shared addresses']]) {
      const file = stem + '.tower';
      const text = await readFile(path.join(repository, 'scaffolding/examples', file), 'utf8');
      assert.deepEqual(catalog.find(p => p.id === 'example:' + stem), {id:'example:' + stem, name, files:[{path:file, text}]});
      assert.equal(await readFile(path.join(dist, file), 'utf8'), text);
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
        assert.equal(file.text, await readFile(path.join(repository, 'scaffolding', file.path), 'utf8'));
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
      const expected = await readFile(path.join(fixture, 'scaffolding/examples/editable_program', name), 'utf8');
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
    for (const [project, directory] of [[editable, 'dispatch_header'], [tile, '']]) {
      for (const file of project.files)
        assert.equal(file.text, await readFile(path.join(fixture, 'scaffolding/examples/shader_compute', directory, file.path), 'utf8'));
    }
    const compute = catalog.find(project => project.id === 'example:gpu_compute');
    assert.equal(compute.runtime, 'graphics');
    const computePaths = ['webgpu/guarded.tower', 'transforms.tower', 'webgpu/selected.tower', 'webgpu/word_batch.tower'];
    assert.deepEqual(compute.shaderPackage.imports, [{source:'webgpu/selected.tower',symbol:'selected_mix',stage:'compute'}]);
    assert.deepEqual(compute.files.map(file => file.path), computePaths);
    for (const file of compute.files)
      assert.equal(file.text, await readFile(path.join(fixture, 'scaffolding/examples/shader_compute', file.path), 'utf8'));
    for (const [name, sources] of Object.entries(projectSources)) {
      const project = catalog.concat(archived).find(entry => entry.id === 'example:' + name);
      assert.ok(project, name + ' missing from catalog');
      if (project.runtime === 'graphics') {
        assert.match(project.files[0].text, /import library\.graphics\.gpu;/);
        assert.doesNotMatch(project.files[0].text, /webgpu_draw_|\.wgsl"/);
      }
      assert.equal(project.files.length, sources.length, name + ' catalog file count');
      for (const [i, source] of sources.entries()) {
        const expected = await readFile(path.join(fixture, 'scaffolding/examples', source), 'utf8');
        const projectPath = name === 'gpu_vertex_color' ? source : path.basename(source);
        const file = project.files[i];
        assert.equal(file?.path, projectPath, name + ' project path');
        assert.equal(file?.text, expected, name + ' source ' + source);
      }
    }
    const bound = archived.find(p => p.id === 'example:gpu_vertex_color');
    assert.equal(bound.shaderPackage.profile, 'webidl-stage-artifacts-v1');
    const legacyFiles = [{path:'main.tower', text:await readFile(path.join(fixture,
      'scaffolding/examples/playground_vertex_color/main.tower'), 'utf8')},
      ...JSON.parse(await readFile(path.join(dist, 'legacy-bound-stages.json'))).map(([path,text]) => ({path,text}))];
    const prior = {id:bound.id, files:legacyFiles, active:'flat_fragment.tower'};
    const edited = structuredClone(prior);
    edited.files[0].text += '\n// personal edit';
    assert.equal(await refreshStockSources(edited, bound.files, bound.shaderPackage), false);
    assert.equal(await refreshStockSources(prior, bound.files, bound.shaderPackage), true);
    assert.deepEqual(prior.files, bound.files);
    assert.deepEqual(prior.shaderPackage, bound.shaderPackage);
    assert.equal(prior.active, 'playground_vertex_color/my_fragment_shader.tower');
    assert.ok(!ids.includes('tower:compiler'), 'the compiler project comes from its own recipe');
    t.diagnostic(`Verified ${ids.length} catalog examples`);
    const retired = ['temporal_receipt/index.html', 'byte_inspector/index.html',
      'shader_indirect/index.html', 'library/graphics/webgpu.tower', 'temporal_receipt/fare.wasm',
      'byte_inspector/byte_inspector.wasm'];
    for (const name of retired) await assert.rejects(readFile(path.join(dist, name)), {code:'ENOENT'});
    await assert.rejects(readdir(path.join(dist, 'downloads')), {code:'ENOENT'});
    for (const page of ['index.html', 'playground/index.html'])
      assert.doesNotMatch(await readFile(path.join(dist, page), 'utf8'), /href=["'][^"']*downloads\//i);
    await put('build/browser-wasi/landing_demos.json', JSON.stringify({version:1, engineHash:'0'.repeat(64)}));
    result = build(true, true);
    assert.notEqual(result.status, 0, 'landing demos must belong to the packaged tower.wasm');
    assert.match(result.stderr, /Landing demos belong to a different tower\.wasm/);
    await put('build/browser-wasi/landing_demos.json', landingDemos);
    await rm(path.join(fixture, 'build/browser-wasi/script_runtime.wasm'));
    result = build(true, true);
    assert.notEqual(result.status, 0, 'script controls require the checked script runtime');
    assert.match(result.stderr, /script_runtime\.wasm/);
    await put('build/browser-wasi/script_runtime.wasm', 'different compiler');
    result = build(true, true);
    assert.notEqual(result.status, 0);
    assert.match(result.stderr, /script image runtime mismatch for script_runtime\.wasm/);
    await put('build/browser-wasi/script_runtime.wasm');
    await rm(path.join(fixture, 'build/browser-wasi-threads/tower.wasm'));
    result = build(true, true);
    assert.notEqual(result.status, 0, 'mandatory threads must reject a missing artifact');
    assert.match(result.stderr, /Threaded deployment requires build-threads\.sh/);
    t.diagnostic('Rejected missing required threads');
    await put('build/browser-wasi-threads/tower.wasm');
    await rm(path.join(fixture, 'build/compiler-project/support-tower-0.a.gz'));
    result = build(true, true);
    assert.notEqual(result.status, 0, 'compiler recipe support files must exist');
    assert.match(result.stderr, /support-tower-0\.a\.gz/);
    t.diagnostic('Rejected missing declared compiler support archive');
    await put('build/compiler-project/support-tower-0.a.gz');
    await rm(path.join(fixture, 'build/compiler-project'), {recursive:true});
    result = build(true, true);
    assert.notEqual(result.status, 0, 'full deployment must include the compiler project');
    assert.match(result.stderr, /Full deployment requires the compiler project/);
    t.diagnostic('Rejected missing required compiler project');
    await rm(path.join(fixture, 'build/targets/kernel32.lib'));
    result = build();
    assert.notEqual(result.status, 0, 'present cross compiler requires all target inputs');
    assert.match(result.stderr, /kernel32\.lib/);
    t.diagnostic('Rejected incomplete target inputs with a present cross compiler');
    await rm(path.join(fixture, 'build/browser-wasi-llvm'), {recursive:true});
    await rm(path.join(fixture, 'build/browser-wasi-threads'), {recursive:true});
    await put('playground/dist/obsolete-worker.js');
    for (const name of retired) await put('playground/dist/' + name, 'stale');
    for (const name of ['tower-llvm.wasm', 'tower-llvm.wasm.gz', 'tower-cross.wasm.gz', 'tower-threads.wasm', 'targets/stale.o', 'compiler/project.json'])
      await put('playground/dist/' + name, 'stale');
    result = build();
    assert.equal(result.status, 0, result.stderr);
    assert.deepEqual(JSON.parse(await readFile(path.join(dist, 'capabilities.json'))), {llvm:false, cross:false, threads:false, compiler:false});
    for (const name of [...retired, 'obsolete-worker.js', 'tower-llvm.wasm', 'tower-llvm.wasm.gz', 'tower-cross.wasm.gz', 'tower-threads.wasm', 'targets', 'compiler/project.json'])
      await assert.rejects(readFile(path.join(dist, name)), {code:'ENOENT'});
    await checkManifest();
    t.diagnostic('Optional capabilities absent; stale assets removed');
    result = build(true);
    assert.notEqual(result.status, 0, 'full deployment must reject parser-only builds');
    assert.match(result.stderr, /Full deployment requires both LLVM reactors and target support packs/);
    t.diagnostic('Rejected missing required backends');
  } finally {
    await rm(fixture, {recursive:true, force:true});
  }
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
