// The finished site as people find it on the web: every file arrives as it was built, work that an
// older version saved is still there, and what can be downloaded is what the page shows.
// "npx playwright test deployment" checks playground/dist, or the folder that TOWER_SITE names. With
// TOWER_TEST_URL=https://tower-lang.org it checks that the published site is that build.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {gunzipSync} from 'node:zlib';
import {exportProject, importProject} from '../../src/project-archive.mjs';
import {liveComputeProject, newProject} from '../../src/projects.mjs';
import {requireTowerShaderSources, shaderRequests} from '../../src/shader-assets.mjs';
import {shaderReceiptsPath, shaderTarget, verifyShaderPackage} from '../../src/shader-package.mjs';
import {stageArtifactProfile, stageFoundation} from '../../src/stage-artifacts.mjs';
import {targets} from '../../src/targets.mjs';
import {loadTower} from '../../src/tower-host.mjs';
import {expect, test} from './failure-diagnostics.mjs';
import {outputText} from './output-text.mjs';
import {downloadedProject, expectWorkspaceViewport, openExample, revealDiagnostics, savedProject, selectDocument} from './project-helpers.mjs';

// Every test starts like a first visit, or with what an old version saved.
test.use({storageState:{cookies:[], origins:[]}});

const site = pathToFileURL(path.resolve(process.env.TOWER_SITE ?? fileURLToPath(new URL('../../dist', import.meta.url))) + path.sep);
const siteFile = name => readFile(new URL(name, site));
const siteJson = async name => JSON.parse(await siteFile(name));
const digest = bytes => createHash('sha256').update(bytes).digest('hex');
const nativeTargets = Object.entries(targets).filter(([key]) => key !== 'wasm');
const magic = {windows:'4d5a', linux:'7f454c46', mac:'cffaedfe'};
const bytecodeContainerVersion = 1, bytecodeSemanticsVersion = 9, bytecodeExecutionCacheVersion = 6;

async function siteBuiltins() {
  const names = await siteJson('builtins.json');
  return Object.fromEntries(await Promise.all(names.map(async name => [name, new TextDecoder().decode(await siteFile(name + '.tower'))])));
}
const backendsMatch = page => expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
// What a link offers that the page itself made.
const linkedText = async link => {
  await expect(link).toHaveAttribute('href', /^blob:/);
  return link.evaluate(link => fetch(link.href).then(response => response.text()));
};
async function clicked(page, button) {
  const download = page.waitForEvent('download');
  await button.click();
  return download;
}
async function replaceSource(page, text) {
  await page.locator('#editor').click({position:{x:80, y:20}});
  await page.getByRole('textbox', {name:'Tower source'}).press('ControlOrMeta+a');
  await page.keyboard.insertText(text);
}
// The errors of a page, up to the end of its test.
function pageErrors(page) {
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  return errors;
}
async function openWorkspace(page, example) {
  const preference = await page.addInitScript(() => localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:true})));
  try { await openExample(page, example); } finally { await preference.dispose(); }
  await backendsMatch(page);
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
      assert.deepEqual(editable.shaderPackage, project.shaderPackage);
      assert.deepEqual(editable.builtins, builtins);
    } else {
      assert.ok(requests.length, project.id + ' missing stage manifest');
      const modules = await verifyShaderPackage({...project, builtins}, requests, registry);
      assert.equal(modules?.length, requests.length, project.id + ' missing verified shader output');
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

test('what an old version saved still opens, and every form of a program downloads', {tag:'@desktop-only'}, async ({page}) => {
  const {foundation, bedrock} = await siteBuiltins(), errors = pageErrors(page);
  const bundled = [...(await siteJson('examples.json')).map(project => project.id), 'tower:compiler'].sort();
  const legacy = await readFile(new URL('../fixtures/foundation_legacy.tower', import.meta.url), 'utf8');
  const program = 'import foundation; import types;\n// deployment C comment\nfn answer(): i32 { return state.value; }\nvar state: Later;\nstate.value = add(20, 22);\nvar result: i32 = answer();\nprint(result);\nstruct Later { value: i32; }\nfn add(a: i32, b: i32): i32 { var sum: i32 = a + b; return sum; }';
  await page.addInitScript(({foundation, legacy, program}) => {
    if (localStorage.getItem('deployment-check')) return;
    localStorage.setItem('tower-playground-foundation-v1', legacy);
    localStorage.setItem('tower-playground-foundation-base-v1', foundation);
    localStorage.setItem('tower-playground-source-v1', program);
    localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:true}));
    localStorage.setItem('deployment-check', '1');
  }, {foundation, legacy, program});

  // The start page compiles packaged Foundation on tower.wasm and repairs an edit.
  await page.goto('/');
  await expect(page.locator('#engine-status')).toHaveClass(/ready/);
  await expect(page.locator('#output')).toHaveText('apples cost 6\npears cost  12\ntotal       18\n');
  await page.getByRole('button', {name:'More 🍎 Apples'}).click();
  await expect(page.locator('#output')).toHaveText('apples cost 8\npears cost  12\ntotal       20\n');
  await expect(page.locator('#result')).toHaveText('5 lines ran again. 3 remembered.');

  // The program that the old version saved.
  await page.goto('/playground/');
  await backendsMatch(page);
  for (const id of ['execution-output', 'fast-output', 'llvm-output']) await expect(page.locator('#' + id)).toHaveText('42\n');
  const options = page.locator('#project-kind option:is([value^="example:"], [value="tower:compiler"])');
  await expect.poll(() => options.evaluateAll(options => options.map(option => option.value).sort())).toEqual(bundled);
  await expect.poll(() => outputText(page, 'core-instructions')).toContain('fn answer');

  // C and BrightScript, with and without the optimizer and the comments.
  const settings = page.locator('#build-targets summary');
  const c = () => outputText(page, 'c-disassembly'), roku = () => outputText(page, 'roku-disassembly');
  await settings.click();
  await expect(page.locator('#target-c')).not.toBeChecked();
  await page.locator('#optimize').uncheck();
  await page.locator('#target-c').check();
  await expect(page.locator('#c-download')).toHaveAttribute('href', /^blob:/);
  await expect.poll(c).toContain('deployment C comment');
  await expect(page.locator('#c-disassembly .tw-keyword').first()).toBeVisible();
  const order = await page.locator('.execution-column').evaluateAll(nodes => nodes.map(node => node.id));
  assert.equal(order.indexOf('c-column'), order.indexOf('llvm-optimized-column') + 1);
  assert.equal(order.indexOf('roku-column'), order.indexOf('c-column') + 1);
  assert.equal(order.indexOf('fast-disassembly-column'), order.indexOf('roku-column') + 1);
  const raw = await clicked(page, page.locator('#c-download')), rawC = await readFile(await raw.path(), 'utf8');
  assert.match(raw.suggestedFilename(), /\.c$/);
  assert.match(rawC, /int main\(void\)/);
  await settings.click();
  await page.locator('#optimize').check();
  // A pane that was only cleared also differs from rawC.
  await expect.poll(async () => { const source = await c(); return source.includes('int main(void)') && source !== rawC; }).toBe(true);
  await expect.poll(c).toContain('deployment C comment');
  assert.equal(await linkedText(page.locator('#c-download')), await c());
  await page.locator('#target-roku').check();
  const rokuSource = await linkedText(page.locator('#roku-download'));
  for (const part of ['function TowerRun(', 'deployment C comment', '32-bit byte addresses']) assert.ok(rokuSource.includes(part), part);
  await page.locator('#preserve-comments').uncheck();
  await expect.poll(async () => { const source = await c(); return source.includes('int main(void)') && !source.includes('deployment C comment'); }).toBe(true);
  await expect(page.locator('#c-download')).toHaveAttribute('href', /^blob:/);
  assert.ok(!(await c()).includes('deployment C comment'));
  await expect.poll(async () => { const source = await roku(); return source.includes('function TowerRun(') && !source.includes('deployment C comment'); }).toBe(true);
  await expect.poll(() => outputText(page, 'core-instructions')).not.toContain('deployment C comment');
  await page.locator('#preserve-comments').check();
  await page.locator('#target-c').uncheck();
  await page.locator('#target-roku').uncheck();
  await settings.click();
  await backendsMatch(page);

  await expect.poll(() => outputText(page, 'fast-disassembly')).toContain('label(');
  const bytecode = await clicked(page, page.locator('#fast-download')), bytes = await readFile(await bytecode.path());
  assert.match(bytecode.suggestedFilename(), /\.towerbc$/);
  assert.equal(bytes.subarray(0, 7).toString(), 'TOWERBC');
  assert.deepEqual([8, 12, 16, 24].map(at => bytes.readUInt32LE(at)),
    [bytecodeContainerVersion, bytecodeSemanticsVersion, bytecodeExecutionCacheVersion, 1]);
  await expect.poll(() => outputText(page, 'llvm-before')).toContain('define');
  await expect.poll(() => outputText(page, 'llvm-after')).toContain('define');

  // The modules of the language. The old version had saved one, and the page has a new one.
  await expect(page.locator('#example-kind')).toHaveCount(0);
  await expect(page.locator('#file-tree button[data-path=".tower/bedrock.tower"]')).toBeVisible();
  await expect(page.locator('#file-tree button[data-path=".tower/foundation.tower"]')).toBeVisible();
  await selectDocument(page, 'foundation.tower');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#execution-panel')).toBeVisible();
  await expect.poll(() => outputText(page, 'core-instructions')).toBe('');
  await expect(page.getByRole('textbox', {name:'Tower source'})).not.toContainText('skip Whitespace');
  const saved = await downloadedProject(await clicked(page, page.getByRole('button', {name:'Save', exact:true})));
  assert.equal(saved.builtins.foundation, foundation);
  assert.equal(await page.evaluate(() => localStorage.getItem('tower-playground-foundation-v1')), legacy);
  await selectDocument(page, 'bedrock.tower');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#execution-panel')).toBeVisible();
  await expect.poll(() => outputText(page, 'core-instructions')).toBe('');
  await expect(page.locator('#tree')).toContainText('Whitespace');
  await expectWorkspaceViewport(page);

  // Mistakes show at their place.
  const message = page.locator('.tw-inline-error-message'), heading = page.locator('.tw-inline-error-heading');
  await replaceSource(page, bedrock.replace('[A-Za-z_][A-Za-z0-9_]*', 'ffff[A-Za-z_][A-Za-z0-9_]*'));
  await revealDiagnostics(page);
  await expect(page.locator('#status')).toContainText('Stopped');
  await page.locator('#editor-error').click();
  await expect(message).toContainText('No token rule matches source');
  await expect(page.locator('.has-bubble-outline')).toBeVisible();
  const badLine = bedrock.slice(0, bedrock.indexOf('token String')).split('\n').length;
  await expect(heading).toHaveText(`Error${await page.locator('#filename').innerText()}:${badLine}:2`);
  await page.getByRole('button', {name:'Restore', exact:true}).click();
  await expect(page.locator('#status')).toContainText('Complete');
  await page.reload();
  await expect(page.locator('#filename')).toHaveText('bedrock.tower');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#execution-panel')).toBeVisible();
  assert.equal((await savedProject(page)).builtins.foundation, foundation);
  await selectDocument(page, 'foreach.tower');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.getByRole('button', {name:'Example', exact:true})).toHaveCount(0);
  await replaceSource(page, "parse Statement = '';\n");
  await revealDiagnostics(page);
  await expect(message).toHaveText('Token literal is empty. Expected at least one character between the quotes.');
  await expect(page.locator('.tw-error-range')).toHaveText("''");
  await replaceSource(page, 'import foundation;\nprint(42)\nvar answer: i32;');
  await revealDiagnostics(page);
  await expect(message).toContainText("Missing ';' before 'var'.");
  await expect(message).toContainText('foundation_syntax.tower:');
  await expect(heading).toHaveText(`Error${await page.locator('#filename').innerText()}:2:10`);
  await expect(page.locator('.tw-error-point')).toHaveCount(1);
  await page.getByRole('button', {name:'Restore', exact:true}).click();
  await expect(page.locator('#status')).toContainText('Complete');
  // Examples that only describe a syntax do not run by themselves.
  await expect(page.locator('#execution-status')).toHaveText('Syntax only');
  await expect(message).toHaveCount(0);
  await replaceSource(page, 'import foundation; var alias: i32*;;');
  await revealDiagnostics(page);
  await expect(message).toHaveText("Unexpected ';'. Expected a statement or grammar declaration.");
  await expect(page.locator('.tw-error-range')).toHaveText(';');

  // Three examples, down to their instructions.
  const instructions = () => outputText(page, 'core-instructions');
  await selectDocument(page, 'increment.tower');
  await backendsMatch(page);
  await expect(page.locator('#execution-output')).toHaveText('5\n6\n7\n7\n9\n');
  await expect(page.locator('#llvm-output')).toHaveText('5\n6\n7\n7\n9\n');
  for (const text of [' = post_increment(&value);', ' = pre_increment(&value);', ' + 1;']) await expect.poll(instructions).toContain(text);
  await expect.poll(() => outputText(page, 'llvm-after')).not.toContain('post_increment');
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
  await selectDocument(page, 'inference.tower');
  await backendsMatch(page);
  await expect(page.locator('#execution-output')).toHaveText('42\ntrue\n43\n42\n');
  await expect(page.locator('#llvm-output')).toHaveText('42\ntrue\n43\n42\n');
  await expect.poll(instructions).toMatch(/^var i32: type = integer_type\(32, 1\);$/m);
  for (const text of ['var answer: i32 = ', ' = add_one(41);', 'var pointer: i32* = ', ' = &answer;']) await expect.poll(instructions).toContain(text);
  await selectDocument(page, 'templates.tower');
  await expect(page.locator('#execution-output')).toHaveText('20\n10\n');
  await expect(page.locator('#llvm-output')).toHaveText('20\n10\n');
  await backendsMatch(page);
  await expect.poll(instructions).toContain('struct `buffer(i32, 4)`');
  assert.deepEqual(errors, []);
});

test('a first visit selects WebAssembly and the own system, whatever old versions saved', async ({page, isMobile}) => {
  const errors = pageErrors(page);
  await page.addInitScript(({mobile}) => {
    localStorage.setItem('tower-build-targets-v1', JSON.stringify({wasm:true, x86:true}));
    localStorage.setItem('tower-build-targets-v2', JSON.stringify({wasm:true, windows:true, linux:true, 'linux-arm':true, mac:true, 'mac-arm':true}));
    Object.defineProperty(navigator, 'userAgentData', {value:{platform:mobile ? 'Android' : 'Windows',
      getHighEntropyValues:async () => ({architecture:mobile ? 'arm' : 'x86', bitness:'64'})}});
  }, {mobile:!!isMobile});
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#build-targets summary').click();
  await expect(page.locator('#target-options input:checked')).toHaveCount(isMobile ? 3 : 4);
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#wasm-column')).toBeVisible();
  await expect(page.locator('#target-default')).toHaveCount(0);
  if (isMobile) await expect(page.locator('#target-options')).not.toContainText('(detected)');
  else {
    await expect(page.locator('#target-windows')).toBeChecked();
    await expect(page.locator('#target-label-windows')).toContainText('Windows x64 (detected)');
  }
  assert.deepEqual(errors, []);
});

test('the browser itself tells on which system it runs', {tag:'@desktop-only'}, async ({browser, baseURL}) => {
  const system = {win32:'windows', linux:'linux', darwin:'mac'}[process.platform] + (process.arch === 'arm64' ? '-arm' : '');
  assert.ok(system in targets, 'Tower has no target for ' + system);
  // Without the names that the profile of a device gives to the browser.
  const context = await browser.newContext({baseURL, userAgent:undefined, viewport:undefined, deviceScaleFactor:undefined,
    storageState:{cookies:[], origins:[]}});
  const page = await context.newPage();
  await page.goto('/playground/');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#target-options input:checked')).toHaveCount(4);
  await expect(page.locator('#target-wasm')).toBeChecked();
  await expect(page.locator('#target-' + system)).toBeChecked();
  console.log('The page selects ' + targets[system].label + ' for this browser.');
  await context.close();
});

test('an example and a project from an archive are still there after a reload', {tag:'@mobile-only'}, async ({page}) => {
  const errors = pageErrors(page);
  await openWorkspace(page, 'templates');
  await selectDocument(page, 'execution.tower');
  await backendsMatch(page);
  await page.reload();
  await expect(page.locator('#filename')).toHaveText('execution.tower');
  await expect(page.locator('#execution-output')).toHaveText('15\n16\n');
  await backendsMatch(page);
  const project = newProject('Deployment project', await siteBuiltins(), [
    {path:'main.tower', text:'import foundation; import lib.answer as left; import other.answer as right; import lib.answer as again; var total: i32 = left.answer() + right.answer(); print(total);'},
    {path:'lib/answer.tower', text:'import foundation; fn answer(): i32 { return 20; }'},
    {path:'other/answer.tower', text:'import foundation; fn answer(): i32 { return 22; }'},
    {path:'assets/notes.txt', text:'Project archive verification'},
  ]);
  await page.locator('#file').setInputFiles({name:'deployment.zip', mimeType:'application/zip', buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  // The status of the project before stays until the new one compiles.
  await expect(page.locator('#project-kind option:checked')).toHaveText('Deployment project');
  await expect(page.locator('#execution-output')).toHaveText('42\n');
  await backendsMatch(page);
  await expect(page.locator('#project-storage')).toHaveText('Saved in browser');
  const words = (kind, text) => page.locator(kind.split(',').map(name => '#editor .tw-' + name).join()).filter({hasText:text});
  await expect(words('identifier', /^foundation$/)).toHaveCount(1);
  await expect(words('identifier', /^lib$/)).toHaveCount(2);
  await expect(words('keyword', /^as$/)).toHaveCount(3);
  await expect(words('keyword,rule', /^(foundation|lib|answer)$/)).toHaveCount(0);
  await page.reload();
  await expect(page.locator('#project-kind option:checked')).toHaveText('Deployment project');
  await backendsMatch(page);
  assert.deepEqual((await savedProject(page)).files, project.files);
  assert.deepEqual((await downloadedProject(await clicked(page, page.locator('#save')))).files, project.files);
  assert.deepEqual(errors, []);
});

test('programs for every system, completion, and the compiler as a project', {tag:'@desktop-only'}, async ({page}) => {
  const errors = pageErrors(page);
  await openWorkspace(page, 'memory');
  // A second run uses the compilers that the first one loaded. Loading or compiling them again takes
  // its full time in every run. A busy computer interrupts only some.
  const files = {'Tower load':'/tower.wasm', 'LLVM load':'/tower-llvm.wasm.gz'};
  const again = Object.fromEntries(await Promise.all(Object.entries(files).map(async ([label, file]) => [label, await page.evaluate(async file => {
    const start = performance.now(), {body} = await fetch(file);
    const bytes = file.endsWith('.gz') ? body.pipeThrough(new DecompressionStream('gzip')) : body;
    await WebAssembly.compile(await new Response(bytes).arrayBuffer());
    return performance.now() - start;
  }, file)])));
  const best = {};
  for (let run = 0; run < 10; run++) {
    await page.locator('#execute').click();
    await backendsMatch(page);
    for (const label in files) {
      const timing = page.locator(`#timings [data-label="${label}"]`);
      await expect(timing).toContainText('(cached)');
      best[label] = Math.min(best[label] ?? Infinity, Number((await timing.textContent()).match(/([\d.]+) ms/)[1]));
    }
    if (Object.keys(files).every(label => best[label] < again[label] / 5)) break;
  }
  for (const label in files) assert.ok(best[label] < again[label] / 5, `cached ${label} took ${best[label]} ms, and a new one ${again[label]} ms`);

  // Without WebAssembly, for every system.
  const settings = page.locator('#build-targets summary');
  await page.locator('#auto-execute').uncheck();
  await settings.click();
  await page.locator('#target-wasm').uncheck();
  for (const [key] of nativeTargets) await page.locator('#target-' + key).check();
  await settings.click();
  await page.locator('#auto-execute').check();
  await expect(page.locator('#mac-arm-downloads a')).toHaveCount(1);
  await expect(page.locator('#wasm-column')).toBeHidden();
  await expect(page.locator('#execution-output')).toHaveText('5\n84\n42\n');
  const widths = await page.locator('.execution-column:visible').evaluateAll(items => items.map(item => item.getBoundingClientRect().width));
  assert.ok(Math.max(...widths) - Math.min(...widths) < 2);
  for (const [key, target] of nativeTargets) {
    await expect.poll(() => outputText(page, key + '-disassembly')).toContain('ret');
    await expect(page.locator(`#${key}-column h2`)).toHaveText(target.label + ' disassembly');
    await page.locator(`#${key}-disassembly`).scrollIntoViewIfNeeded();
    await expect(page.locator(`#${key}-disassembly .tw-keyword`).first()).toBeVisible();
    const program = await clicked(page, page.locator(`#${key}-downloads`).getByRole('link', {name:target.label, exact:true}));
    assert.ok((await readFile(await program.path())).toString('hex').startsWith(magic[target.os]), 'no program for ' + target.label);
  }
  await expect(page.locator('#core-instructions .tw-identifier').first()).toBeAttached();

  // What the editor suggests.
  await page.locator('#auto-execute').uncheck();
  const editor = page.locator('#editor .cm-content'), options = page.locator('.cm-tooltip-autocomplete [role=option]');
  const type = async text => { await page.keyboard.press('ControlOrMeta+a'); await page.keyboard.insertText(text); };
  await editor.focus();
  await type('import tower; pri');
  await page.keyboard.press('Control+Space');
  await expect(options.filter({hasText:'print'})).toBeVisible();
  await page.keyboard.press('Tab');
  await expect(editor.locator('.cm-line')).toHaveText('import tower; print');
  await type('import tower; struct Point { x: i32; y: i32; } var point: Point; point.');
  await page.keyboard.press('Control+Space');
  await expect(options).toHaveCount(2);
  await page.keyboard.press('Escape');
  await type('import tower; var value: i32 = 1; print(va');
  await page.keyboard.press('Control+Space');
  await expect(options).toHaveCount(1);
  await expect(options).toContainText('value');
  await expect(options).not.toContainText('active grammar');
  await page.keyboard.press('Escape');
  await type('import tower; var value: i32 = 1; var valid: bool = true; fn check(flag: bool): void {} check(va');
  await page.keyboard.press('Control+Space');
  await expect(options).toHaveCount(1);
  await expect(options).toContainText('valid');
  await page.keyboard.press('Escape');
  // Selecting everything shows the error of the text before. After correct text, only a new one can show.
  await type('import foundation; print(42);');
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(page.locator('#editor-error')).toBeHidden();
  await type('import foundation; print(42)');
  await expect(page.locator('#status')).toContainText('Stopped');
  await expect(page.locator('#editor-error')).toBeHidden();
  await expect(page.locator('.tw-inline-error')).toHaveCount(0);
  await page.keyboard.press('ArrowLeft');
  await expect(page.locator('.tw-inline-error-message')).toContainText("Missing ';'");
  await type('import tower; struct Point { instant:i32; } var point:Point; point');
  await page.keyboard.press('Escape');
  // Usually the page has asked the compiler before the dot. The answer is the same if it has not.
  await page.waitForTimeout(200);
  await page.keyboard.press('.');
  await expect(page.locator('.cm-completionLabel')).toHaveText(['instant']);

  // The compiler's own sources open, and building them can be stopped.
  await page.locator('#project-kind').selectOption('tower:compiler');
  await expect(page.locator('#compiler-controls')).toBeVisible();
  await expect(page.locator('#status')).toContainText('Complete');
  await expect(editor).toContainText('import tower resolves the project file tower.tower');
  await expect(page.locator('button[data-path="tower.tower"]')).toBeVisible();
  await expect(page.locator('button[data-path=".tower/tower.tower"]')).toHaveCount(0);
  assert.ok(await page.locator('#file-tree').evaluate(tree => tree.clientHeight > 40));
  await page.locator('#rebuild-compiler').click();
  await expect(page.locator('#cancel-compiler-build')).toBeEnabled();
  await page.locator('#cancel-compiler-build').click();
  await expect(page.locator('#compiler-build-status')).toHaveText('Compiler build cancelled');
  await expect(page.locator('#active-compiler')).toHaveText('Original compiler');
  assert.deepEqual(errors, []);
});
