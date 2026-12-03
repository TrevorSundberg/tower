// Browser transport for two independently guarded storage bindings.
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFile, writeFile} from 'node:fs/promises';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [shader, casesPath, expected, output, slot] = process.argv.slice(2);
const guest = slot === undefined;
if (!output || (!guest && !['1', '2'].includes(slot))) {
  throw Error('usage: webgpu.mjs app.wasm inputs.bin expected.bin output.bin OR module.wgsl inputs.bin expected.bin output.bin second-binding(1|2)');
}
const sizes = [11200, 3624], guard = 32;
const row = sizes[0] + sizes[1] + 4 * guard;
const input = await readFile(casesPath);
assert(input.length && input.length % row === 0, 'incomplete paired storage record');
const browser = await chromium.launch({executablePath: process.env.CHROMIUM, args: [
  '--enable-unsafe-webgpu', '--enable-webgpu-developer-features', '--ignore-gpu-blocklist',
  '--enable-features=Vulkan', '--disable-vulkan-surface', '--use-angle=vulkan',
]});
try {
  const page = await browser.newPage();
  await page.route('http://localhost/replay', route => route.fulfill({contentType: 'text/html', body: ''}));
  await page.route('http://localhost/input', route => route.fulfill({body: input}));
  await page.route('http://localhost/output', async route => {
    await writeFile(output, route.request().postDataBuffer());
    await route.fulfill({body: ''});
  });
  if (guest) {
    await page.route('http://localhost/app.wasm', route => route.fulfill({path: shader, contentType: 'application/wasm'}));
    for (const name of ['graphics-imports.mjs', 'host-bytes.mjs']) {
      const file = new URL('../../../../playground/src/' + name, import.meta.url);
      await page.route('http://localhost/' + name, route => route.fulfill({path: file.pathname, contentType: 'text/javascript'}));
    }
  }
  await page.goto('http://localhost/replay');
  const receipt = await page.evaluate(async ({code, guest, sizes, guard, row, binding}) => {
    const adapter = await navigator.gpu.requestAdapter();
    if (!adapter) throw Error('WebGPU adapter unavailable');
    const {vendor, device: deviceId, description, backend, driver, isFallbackAdapter} = adapter.info;
    const device = await adapter.requestDevice();
    try {
      device.pushErrorScope('validation');
      let module, span, layout;
      if (guest) {
        const {openBorrowedGraphics} = await import('./graphics-imports.mjs');
        const binary = await WebAssembly.compileStreaming(fetch('/app.wasm'));
        const session = await openBorrowedGraphics(device);
        let app, validation;
        const memory = () => new Uint8Array(app.memory.buffer);
        const create = device.createShaderModule;
        try {
          device.createShaderModule = function(descriptor) {
            if (module || descriptor.code !== code) throw Error('Guest span differs from shader module descriptor');
            device.pushErrorScope('validation');
            try { module = create.call(device, descriptor); }
            finally { validation = device.popErrorScope(); }
            return module;
          };
          const env = {};
          for (const {module: namespace, name} of WebAssembly.Module.imports(binary)) {
            const fn = session.imports[name];
            if (namespace !== 'env' || !fn) throw Error('Unresolved guest import ' + namespace + '.' + name);
            env[name] = fn.wasm ?? ((...args) => fn({memory}, ...args));
          }
          const consume = env.webgpu_device_shader_module;
          env.webgpu_device_shader_module = (id, offset, size) => {
            const bytes = new Uint8Array(app.memory.buffer, offset, size);
            code = new TextDecoder('utf-8', {fatal: true}).decode(bytes);
            span = {offset, size};
            return consume(id, offset, size);
          };
          app = (await WebAssembly.instantiate(binary, {env})).exports;
          if (!app.create_module(env.browser_device()) || !module) throw Error('Guest module creation failed');
          const error = await validation;
          if (error) throw Error(error.message);
          layout = [[app.control_group(), app.control_binding()], [app.command_group(), app.command_binding()]];
        } finally {
          delete device.createShaderModule;
          await session.finish(false);
        }
      } else {
        module = device.createShaderModule({code});
        layout = [[0, 1], [1, binding]];
      }
      const {messages} = await module.getCompilationInfo();
      if (messages.length) throw Error(messages.map(m => m.type + ' ' + m.message).join('\n'));
      const pipeline = await device.createComputePipelineAsync({layout: 'auto', compute: {module, entryPoint: 'main'}});
      const packet = await (await fetch('/input')).arrayBuffer();
      const count = packet.byteLength / row;
      const base = Math.max(guard, device.limits.minStorageBufferOffsetAlignment);
      const buffers = sizes.map(size => device.createBuffer({size: base + size + guard,
        usage: GPUBufferUsage.STORAGE | GPUBufferUsage.COPY_SRC | GPUBufferUsage.COPY_DST}));
      const groups = buffers.map((buffer, i) => device.createBindGroup({layout: pipeline.getBindGroupLayout(layout[i][0]),
        entries: [{binding: layout[i][1], resource: {buffer, offset: base, size: sizes[i]}}]}));
      const src = device.createBuffer({size: packet.byteLength, usage: GPUBufferUsage.COPY_SRC, mappedAtCreation: true});
      new Uint8Array(src.getMappedRange()).set(new Uint8Array(packet));
      src.unmap();
      const dst = device.createBuffer({size: packet.byteLength, usage: GPUBufferUsage.COPY_DST | GPUBufferUsage.MAP_READ});
      const starts = [0, sizes[0] + 2 * guard];
      const cmd = device.createCommandEncoder();
      for (let at = 0; at < packet.byteLength; at += row) {
        buffers.forEach((b, i) => cmd.copyBufferToBuffer(src, at + starts[i], b, base - guard, sizes[i] + 2 * guard));
        const pass = cmd.beginComputePass();
        pass.setPipeline(pipeline);
        groups.forEach((group, i) => pass.setBindGroup(layout[i][0], group));
        pass.dispatchWorkgroups(1);
        pass.end();
        buffers.forEach((b, i) => cmd.copyBufferToBuffer(b, base - guard, dst, at + starts[i], sizes[i] + 2 * guard));
      }
      device.queue.submit([cmd.finish()]);
      await device.queue.onSubmittedWorkDone();
      const error = await device.popErrorScope();
      if (error) throw Error(error.message);
      await dst.mapAsync(GPUMapMode.READ);
      const result = await fetch('/output', {method: 'POST', body: dst.getMappedRange().slice(0)});
      if (!result.ok) throw Error('readback transport failed');
      return {vendor, deviceId, description, driver, backend, isFallbackAdapter, count, binding: layout[1][1], layout, span, submitted: guest ? code : undefined,
        completion: 'queue and map complete', comparedBytes: packet.byteLength};
    } finally { device.destroy(); }
  }, {guest, code: guest ? null : await readFile(shader, 'utf8'), sizes, guard, row, binding: Number(slot)});
  assert((await readFile(output)).equals(await readFile(expected)), "full guarded storage readback differs");
  if (guest) {
    const bytes = Buffer.from(receipt.submitted);
    delete receipt.submitted;
    assert.equal(bytes.length, receipt.span.size);
    receipt.fileOffset = (await readFile(shader)).indexOf(bytes);
    assert.ok(receipt.fileOffset >= 0, 'submitted WGSL missing from executable');
    receipt.shaderSha256 = createHash('sha256').update(bytes).digest('hex');
    await writeFile(output + '.wgsl', bytes);
  }
  console.log(JSON.stringify({chromium: browser.version(), ...receipt}));
} finally { await browser.close(); }
