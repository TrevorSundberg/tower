// Observe the compiler controls and the completed WebGPU maps through the editor.
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import {join} from 'node:path';
import {expect} from '../../../../playground/node_modules/@playwright/test/index.mjs';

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
  else assert.notEqual(probe.shaders[1],controls.wgsl);
  if (['restored', 'reopened'].includes(name)) assert.equal(probe.shaders[1], await readFile(join(out,'edited-controls.wgsl'),'utf8'));
  await writeFile(join(out,name+'-controls.wgsl'),probe.shaders[1]);
}
