// Run the same texture transport using a module created by the Wasm guest.
import assert from 'node:assert/strict';
import {mkdir, readFile, writeFile} from 'node:fs/promises';
import {join, resolve} from 'node:path';
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';

const [wasm, cases, sealedShader, out] = process.argv.slice(2);
if (!out) throw Error('usage: check_browser.mjs APP.wasm CASES_DIR|- REFERENCE.wgsl NEW_OUTPUT_DIR');
await mkdir(out);
const origin = 'http://localhost';
const files = new Map([['/app.wasm', [resolve(wasm), 'application/wasm']]]);
for (const name of ['webgpu.mjs', 'graphics-imports.mjs', 'host-bytes.mjs']) {
  const path = name === 'webgpu.mjs' ? name : '../../../../playground/src/' + name;
  files.set('/' + name, [new URL(path, import.meta.url).pathname, 'text/javascript']);
}
const ids = cases === '-' ? [] : [0,1,2];
for (const id of ids) for (const file of ['initial.bin', 'expected.bin']) {
  files.set('/' + id + '/' + file, [resolve(cases, String(id), file), 'application/octet-stream']);
}
const browser = await chromium.launch({executablePath: process.env.CHROMIUM, args:[
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--use-angle=vulkan',
  '--enable-features=Vulkan','--disable-vulkan-surface','--ignore-gpu-blocklist',
]});
try {
  const page = await browser.newPage();
  await page.route('**/*', async route => {
    const {pathname, origin: requested} = new URL(route.request().url());
    if (requested !== origin) return route.abort();
    if (pathname === '/') return route.fulfill({contentType:'text/html', body:''});
    if (/^\/[012]\/mapped\.bin$/.test(pathname) && route.request().method() === 'POST') {
      await writeFile(join(out, pathname.slice(1,2) + '.bin'), route.request().postDataBuffer());
      return route.fulfill({body:''});
    }
    const source = files.get(pathname);
    if (!source) return route.abort();
    return route.fulfill({path:source[0], contentType:source[1]});
  });
  await page.goto(origin);
  const report = await page.evaluate(async moduleOnly => {
    const {openBorrowedGraphics} = await import('./graphics-imports.mjs');
    const {capture} = await import('./webgpu.mjs');
    const binary = await WebAssembly.compileStreaming(fetch('app.wasm'));
    let span, submitted;
    async function createModule(device) {
      const session = await openBorrowedGraphics(device);
      let app, module, validation;
      const create = device.createShaderModule;
      try {
        device.createShaderModule = function(descriptor) {
          if (module) throw Error('Expected one guest module');
          submitted = descriptor.code;
          this.pushErrorScope('validation');
          try { module = create.call(this, descriptor); }
          finally { validation = this.popErrorScope(); }
          return module;
        };
        const ctx = {memory: () => new Uint8Array(app.memory.buffer)};
        const env = {};
        for (const {module, name} of WebAssembly.Module.imports(binary)) {
          const fn = session.imports[name];
          if (module !== 'env' || !fn) throw Error('Unexpected guest import ' + module + '.' + name);
          env[name] = fn.wasm ?? ((...args) => fn(ctx, ...args));
        }
        const consume = env.webgpu_device_shader_module;
        env.webgpu_device_shader_module = (deviceId, offset, size) => {
          const bytes = new Uint8Array(app.memory.buffer, offset, size).slice();
          const handle = consume(deviceId, offset, size);
          const text = new TextEncoder().encode(submitted);
          if (text.length !== size || bytes.some((v,i) => v !== text[i])) throw Error('Module text differs from guest span');
          span = {offset, size};
          return handle;
        };
        app = (await WebAssembly.instantiate(binary, {env})).exports;
        if (!app.create_module(env.browser_device()) || !module) throw Error('Missing guest module');
        const error = await validation;
        if (error) throw Error(error.message);
        return {module, code:new TextEncoder().encode(submitted)};
      } finally {
        delete device.createShaderModule;
        await session.finish(false);
      }
    }
    const result = await capture({createModule, moduleOnly, async saveReadback(id, bytes) {
      const response = await fetch(id + '/mapped.bin', {method:'POST', body:bytes});
      if (!response.ok) throw Error('Failed saving mapped bytes');
    }});
    return {...result, span, submitted};
  }, cases === '-');
  const text = Buffer.from(report.submitted);
  delete report.submitted;
  assert.deepEqual(text, await readFile(sealedShader));
  report.fileOffset = (await readFile(wasm)).indexOf(text);
  assert.ok(report.fileOffset >= 0, 'submitted bytes absent from Wasm image');
  for (const id of ids) assert.deepEqual(await readFile(join(out,id+'.bin')), await readFile(join(cases,String(id),'expected.bin')));
  await writeFile(join(out, 'submitted.wgsl'), text);
  await writeFile(join(out, 'device.json'), JSON.stringify({...report, chromium:browser.version()},null,2)+'\n');
} finally { await browser.close(); }
