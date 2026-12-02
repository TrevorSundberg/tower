// Observe the compiler controls and the completed WebGPU maps through the editor.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {expect} from '../../../../playground/node_modules/@playwright/test/index.mjs';
import {fetchBytes, sha256} from '../../../../playground/src/fetch-bytes.mjs';

// The same archived source and shader package are opened on both releases.
const stages = {
  matching: {
    manifest: '69136388d821b33ab239b44e9102071a219ba7d205fac9c850501b4aa9a2daed',
    llvm: '91b7ce84d5e142b2a97f9d82df43dc79e7722daa6dea37132f74b8f4b6ae5421',
    stockCompiles: 0,
  },
  successor: {
    manifest: 'eec0febb9a575a4b4f2556579787f5c03ed56f27bb9c34b731b4dcd6e13d6893',
    llvm: '3b353b968c8631be6d775cc61ea6bd19a79592e0eb6d538e1f33efaa9892022d',
    stockCompiles: 2,
  },
};

export async function checkHeaderStage(url, archiveBytes, name = 'matching') {
  if (!Object.hasOwn(stages, name)) throw Error('Unknown dispatch-header stage ' + name);
  const stage = stages[name];
  assert.equal(await sha256(archiveBytes), 'b472930910b19103df40e0b3462be032785a3e802362f53e8515c67b12332924', 'historical project');
  const manifest = await fetchBytes(new URL('deployment-manifest.json', url), stage.manifest);
  const {assets} = JSON.parse(new TextDecoder().decode(manifest));
  const registry = await fetchBytes(new URL('shader-receipts.json', url), assets['shader-receipts.json']);
  assert.equal(JSON.parse(new TextDecoder().decode(registry)).compilerSha256, stage.llvm, 'registry compiler');
  const response = await fetch(new URL('tower-llvm.wasm.gz', url));
  assert.ok(response.ok, 'installed LLVM HTTP ' + response.status);
  const compressed = createHash('sha256'), raw = createHash('sha256');
  const gzip = response.body.pipeThrough(new TransformStream({
    transform(chunk, controller) {
      compressed.update(chunk);
      controller.enqueue(chunk);
    },
  }));
  for await (const chunk of gzip.pipeThrough(new DecompressionStream('gzip'))) raw.update(chunk);
  assert.equal(compressed.digest('hex'), assets['tower-llvm.wasm.gz'], 'installed LLVM gzip');
  assert.equal(raw.digest('hex'), stage.llvm, 'installed LLVM');
  return stage;
}

export async function checkCompilerGeneration(page, out, compilerSha256) {
  const picker = page.locator('#project-kind');
  const archive = await picker.inputValue();
  await picker.selectOption('tower:compiler');
  await page.locator('#auto-rebuild-compiler').uncheck();
  await page.getByLabel('Build workers', {exact:true}).selectOption('4');
  const status = page.locator('#compiler-build-status');
  await page.locator('#rebuild-compiler').click();
  await expect(status).toContainText(/generation 1 active|Build failed:/, {timeout:240000});
  const accepted = await status.innerText();
  assert.match(accepted, /generation 1 active/);
  const hashes = await page.evaluate(() => window.compilerHashes);
  assert.equal(hashes.llvm, compilerSha256);
  await page.locator('#editor .cm-content').focus();
  await page.keyboard.press('ControlOrMeta+End');
  await page.keyboard.insertText('\ninvalid compiler source;');
  await page.locator('#rebuild-compiler').click();
  await expect(status).toContainText('Build failed:', {timeout:90000});
  const rejected = await status.innerText();
  assert.equal(await page.locator('#active-compiler').textContent(), 'Compiler generation 1');
  assert.deepEqual(await page.evaluate(() => window.compilerHashes), hashes);
  await writeFile(join(out,'compiler-generation.json'),JSON.stringify({accepted,rejected,hashes},null,2));
  await picker.selectOption(archive);
}

export async function verifyHeaderReadback({out, name, stock, saved, probe, events, group, binding}) {
  const selected = !!saved.shaderPackage?.request;
  const whole = await readFile(join(out, stock ? 'original.cpu' : 'edited.cpu'));
  const allInputs = await readFile(join(out,'input.bin'));
  const expected = selected ? whole.subarray(whole.length / 2) : whole;
  const inputs = selected ? allInputs.subarray(allInputs.length / 2) : allInputs;
  const packetBytes = 288, storageBytes = 256, count = expected.length / packetBytes;
  assert.equal(count, selected ? 16 : 32);
  assert.equal(inputs.length, expected.length);
  assert.equal(probe.uploads.length, count);
  const reads = events.filter(e => e.op === 'read');
  assert.equal(reads.length, count);
  const done = events.findIndex(e => e.op === 'queue done');
  const submit = events.findIndex(e => e.op === 'submit');
  assert.ok(submit >= 0 && done > submit && done < events.indexOf(reads[0]));
  for (let i = 0; i < count; i++) {
    assert.deepEqual(Buffer.from(probe.uploads[i]), inputs.subarray(i*packetBytes, i*packetBytes+storageBytes));
    assert.deepEqual(probe.copies.slice(i*3, i*3+3), [[0,8,16],[0,0,storageBytes],[0,storageBytes,32]]);
    assert.equal(reads[i].value.length, packetBytes);
  }
  for (const [observed, item] of [[probe.groups,group], [probe.bindings,[binding,0,storageBytes]], [probe.dispatches,[1,1,1]]])
    assert.deepEqual(observed, Array(count).fill(item));
  const bytes = Buffer.concat(reads.map(e => Buffer.from(e.value)));
  await writeFile(join(out,name+'.webgpu'),bytes);
  assert.deepEqual(bytes,expected);
  if (selected) {
    assert.equal(probe.shaders.length,1);
    if (stock) assert.equal(probe.shaders[0], saved.shaderPackage.payload.wgsl);
    await writeFile(join(out,name+'.wgsl'),probe.shaders[0]);
    return;
  }
  assert.equal(probe.shaders.length,2);
  const [words,controls] = saved.shaderPackage.modules;
  assert.equal(probe.shaders[0],words.wgsl);
  if (stock) assert.equal(probe.shaders[1],controls.wgsl);
  else assert.equal(await sha256(Buffer.from(probe.shaders[1])), '82c67f515e839ad8c7fa4280385c1aa18eb07b79aa20d3aa72a822a150c88293', 'divide-by-nine WGSL');
  if (['restored', 'reopened'].includes(name)) assert.equal(probe.shaders[1], await readFile(join(out,'edited-controls.wgsl'),'utf8'));
  await writeFile(join(out,name+'-controls.wgsl'),probe.shaders[1]);
}
