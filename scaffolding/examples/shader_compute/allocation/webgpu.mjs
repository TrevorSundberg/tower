// Browser transport for the guarded little-endian windows consumed by cases.tower.
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [shader, casesPath, referenceOrOutput, checkedOutput, layout, guardedSha256] = process.argv.slice(2);
const guest = shader?.endsWith('.wasm');
const output = checkedOutput ?? (guest ? referenceOrOutput : undefined);
const expected = checkedOutput ? referenceOrOutput : undefined;
if (!output || (guest ? layout !== undefined : !['ordinary', 'compact'].includes(layout))) throw Error('usage: webgpu.mjs app.wasm cases [expected] output  OR  module.wgsl cases expected output ordinary|compact [guarded-sha256]');
const guard = 32, frame = 128, control = 11200;
const window = 3 * guard + frame + control, stride = window + 2 * Uint32Array.BYTES_PER_ELEMENT;
const input = await readFile(casesPath);
assert(input.length && input.length % stride === 0, 'incomplete ALLOCATE fixture record');
const count = input.length / stride;
const guarded = Buffer.alloc(count * window);
for (let i = 0; i < count; i++) {
  input.copy(guarded, i * window, i * stride, i * stride + window);
}
const browser = await chromium.launch({executablePath: process.env.CHROMIUM, args: [
  '--enable-unsafe-webgpu', '--enable-webgpu-developer-features', '--ignore-gpu-blocklist',
  '--enable-features=Vulkan', '--disable-vulkan-surface', '--use-angle=vulkan',
]});
try {
  const page = await browser.newPage();
  await page.route('http://localhost/replay', route => route.fulfill({contentType: 'text/html', body: ''}));
  await page.route('http://localhost/input', route => route.fulfill({body: guarded}));
  await page.route('http://localhost/output', async route => {
    await writeFile(output, route.request().postDataBuffer());
    await route.fulfill({body: ''});
  });
  if (guest) {
    await page.route('http://localhost/guest', route => route.fulfill({path: shader, contentType: 'application/wasm'}));
    for (const name of ['graphics-imports.mjs', 'host-bytes.mjs']) {
      const path = new URL('../../../../playground/src/' + name, import.meta.url).pathname;
      await page.route('http://localhost/' + name, route => route.fulfill({path, contentType: 'text/javascript'}));
    }
  }
  await page.goto('http://localhost/replay');
  const receipt = await page.evaluate(async ({code, guest, compact, guard, frame, control, window, count, guardedSha256}) => {
    const adapter = await navigator.gpu.requestAdapter();
    if (!adapter) throw Error('WebGPU adapter unavailable');
    const {vendor, device: deviceId, description, backend, driver, isFallbackAdapter} = adapter.info;
    let binding = compact ? 951 : 1, uniformBinding = 30, member = compact ? 126626256 : 0;
    let app, device, module, sourceSpan;
    if (guest) {
      const {guestShaderSource} = await import('/graphics-imports.mjs');
      const binary = await WebAssembly.compileStreaming(fetch('/guest'));
      const env = Object.fromEntries(WebAssembly.Module.imports(binary).map(({name}) =>
        [name, () => { throw Error('Unexpected guest call ' + name); }]));
      env.webgpu_device_shader_module = (id, offset, size) => {
        if (id !== 1 || module) throw Error('Unexpected device or duplicate module');
        code = guestShaderSource({memory: () => new Uint8Array(app.memory.buffer)}, offset, size);
        if (code === null) throw Error('Invalid guest WGSL');
        sourceSpan = {offset, size};
        module = device.createShaderModule({code});
        return 1;
      };
      app = (await WebAssembly.instantiate(binary, {env})).exports;
      if (!app.compatible_layout()) throw Error('Incompatible frame or bind group layout');
      binding = app.storage_binding(); uniformBinding = app.uniform_binding();
      member = app.storage_offset(); compact = member !== 0;
    }
    device = await adapter.requestDevice({requiredLimits: {maxBindingsPerBindGroup: Math.max(uniformBinding, binding) + 1}});
    try {
      device.pushErrorScope('validation');
      if (app) {
        if (!app.create_module(1) || !module) throw Error('Guest rejected shader span');
      } else module = device.createShaderModule({code});
      const {messages} = await module.getCompilationInfo();
      if (messages.length) throw Error(messages.map(m => m.type + ' ' + m.message).join('\n'));
      const pipeline = await device.createComputePipelineAsync({layout: 'auto', compute: {module, entryPoint: 'main'}});
      const packet = await (await fetch('/input')).arrayBuffer();
      if (packet.byteLength !== count * window) throw Error('incorrect guarded input length');
      const arena = device.limits.minStorageBufferOffsetAlignment;
      const logical = arena + member;
      const make = (size, usage) => device.createBuffer({size, usage});
      const transfer = GPUBufferUsage.COPY_SRC | GPUBufferUsage.COPY_DST;
      const storage = make(logical + control + guard, GPUBufferUsage.STORAGE | transfer);
      // A uniform offset must also respect device alignment. Keep its leading
      // and trailing guard in contiguous bytes in the same allocation.
      const frameAt = device.limits.minUniformBufferOffsetAlignment;
      const uniform = make(frameAt + frame + guard, GPUBufferUsage.UNIFORM | transfer);
      const src = device.createBuffer({size: packet.byteLength, mappedAtCreation: true, usage: GPUBufferUsage.COPY_SRC});
      const mapped = src.getMappedRange();
      new Uint8Array(mapped).set(new Uint8Array(packet));
      const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', mapped));
      const uploadSha256 = Array.from(digest, b => b.toString(16).padStart(2, '0')).join('');
      if (guardedSha256 && uploadSha256 !== guardedSha256) throw Error('guarded upload SHA-256 mismatch: ' + uploadSha256);
      src.unmap();
      const dst = make(count * window, GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ);
      const guardStride = compact ? 2 * guard : guard;
      const canaries = make(count * guardStride, GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ);
      const group = device.createBindGroup({layout: pipeline.getBindGroupLayout(0), entries: [
        {binding: uniformBinding, resource: {buffer: uniform, offset: frameAt, size: frame}},
        {binding, resource: {buffer: storage, offset: arena, size: member + control}},
      ]});
      const cmd = device.createCommandEncoder();
      for (let i = 0; i < count; ++i) {
        const at = i * window;
        cmd.copyBufferToBuffer(src, at, uniform, frameAt - guard, guard + frame + guard);
        cmd.copyBufferToBuffer(src, at + guard + frame, storage, logical - guard, guard + control + guard);
        if (compact) cmd.copyBufferToBuffer(src, at, storage, arena, guard);
        const pass = cmd.beginComputePass();
        pass.setPipeline(pipeline);
        pass.setBindGroup(0, group);
        pass.dispatchWorkgroups(1, 1, 1);
        pass.end();
        cmd.copyBufferToBuffer(uniform, frameAt - guard, dst, at, guard + frame + guard);
        cmd.copyBufferToBuffer(storage, logical, dst, at + guard + frame + guard, control + guard);
        cmd.copyBufferToBuffer(storage, logical - guard, canaries, i * guardStride, guard);
        if (compact) cmd.copyBufferToBuffer(storage, arena, canaries, i * guardStride + guard, guard);
      }
      device.queue.submit([cmd.finish()]);
      await device.queue.onSubmittedWorkDone();
      const error = await device.popErrorScope();
      if (error) throw Error(error.message);
      await canaries.mapAsync(GPUMapMode.READ);
      const guards = new Uint8Array(canaries.getMappedRange()), source = new Uint8Array(packet);
      for (let i = 0; i < count; i++) {
        for (let j = 0; j < guard; j++) {
          if (guards[i * guardStride + j] !== source[i * window + guard + frame + j]) throw Error('storage leading guard mismatch');
          if (compact && guards[i * guardStride + guard + j] !== source[i * window + j]) throw Error('arena guard mismatch');
        }
      }
      await dst.mapAsync(GPUMapMode.READ);
      const result = await fetch('/output', {method: 'POST', body: dst.getMappedRange().slice(0)});
      if (!result.ok) throw Error('readback transport failed');
      return {sourceSpan, submittedCode: guest ? code : undefined, vendor, deviceId, description, driver, backend, isFallbackAdapter, count, binding, arena, member,
        completion: 'queue and maps complete', uploadBytes: src.size, uploadSha256, comparedBytes: count * window};
    } finally { device.destroy(); }
  }, {code: guest ? null : await readFile(shader, 'utf8'), guest, compact: layout === 'compact', guard, frame, control, window, count, guardedSha256});
  if (guest) {
    const code = Buffer.from(receipt.submittedCode);
    assert.equal(code.length, receipt.sourceSpan.size);
    assert.ok((await readFile(shader)).includes(code), 'submitted WGSL absent from guest image');
    await writeFile(output + '.wgsl', code);
    delete receipt.submittedCode;
  }
  if (expected) assert.deepEqual(await readFile(output), await readFile(expected));
  console.log(JSON.stringify({chromium: browser.version(), ...receipt}));
} finally { await browser.close(); }
