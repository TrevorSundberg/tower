// Native X11 input and compositor capture for the loopback WebGPU sample.
// The caller supplies the retained Tower CPU captures and the built Tower checker.
import {chromium} from '../../../playground/node_modules/playwright/index.mjs';
import {spawn, execFileSync} from 'node:child_process';
import {mkdir, mkdtemp, readFile, rm, writeFile} from 'node:fs/promises';
import {once} from 'node:events';
import {join} from 'node:path';
import {tmpdir} from 'node:os';
import {setTimeout as delay} from 'node:timers/promises';
import {createHash} from 'node:crypto';
import assert from 'node:assert/strict';

const [url, out, inputs, checker] = process.argv.slice(2);
if (!checker) throw Error('Expected URL, capture directory, CPU fixtures directory and Tower checker');
await mkdir(out, {recursive:true});
const log = (name, value) => console.log(JSON.stringify({name, value}));
const digest = bytes => createHash('sha256').update(bytes).digest('hex');
const xdo = (...args) => execFileSync('xdotool', args, {encoding:'utf8'}).trim();
const profile = await mkdtemp(join(tmpdir(), 'three-regions-'));
const args = ['--no-first-run','--no-default-browser-check','--disable-background-networking',
  '--disable-component-update','--disable-sync','--disable-extensions','--no-sandbox','--disable-dev-shm-usage',
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist','--enable-features=Vulkan',
  '--disable-vulkan-surface','--use-angle=vulkan','--window-size=1100,850','--remote-debugging-port=0',
  '--remote-debugging-address=127.0.0.1','--user-data-dir=' + profile,'about:blank'];
log('launch', args);
const proc = spawn(process.env.CHROMIUM, args, {stdio:['ignore','ignore','inherit']});
const exited = once(proc, 'exit');
let browser;
try {
  let port;
  for (let i = 0; i < 100 && !port; i++) {
    try { port = (await readFile(join(profile, 'DevToolsActivePort'), 'utf8')).split('\n')[0]; }
    catch (err) { if (err.code !== 'ENOENT') throw err; await delay(100); }
  }
  if (!port) throw Error('Chromium debugging port did not open');
  const connect = () => chromium.connectOverCDP('http://127.0.0.1:' + port);
  browser = await connect();
  const cdp = await browser.newBrowserCDPSession();
  log('version', await cdp.send('Browser.getVersion'));
  await writeFile(join(out, 'gpu.json'), JSON.stringify((await cdp.send('SystemInfo.getInfo')).gpu, null, 2));
  let page = browser.contexts()[0].pages()[0];
  await page.addInitScript(() => {
    const trace = window.trace = {modules:{}, submissions:0, errors:[]};
    window.addEventListener('error', e => trace.errors.push(e.message));
    window.addEventListener('unhandledrejection', e => trace.errors.push(String(e.reason)));
    document.addEventListener('click', e => {
      if (e.target.id === 'full') trace.gesture = {trusted:e.isTrusted, activation:navigator.userActivation.isActive};
    }, true);
    if (!navigator.gpu) return;
    const request = GPUAdapter.prototype.requestDevice;
    GPUAdapter.prototype.requestDevice = async function(...args) {
      const info = this.info;
      trace.adapter = Object.fromEntries(['vendor','architecture','device','description','backend','driver',
        'type','isFallbackAdapter'].map(k => [k, info[k]]));
      trace.device = await request.apply(this, args);
      trace.device.addEventListener('uncapturederror', e => trace.errors.push(e.error.message));
      return trace.device;
    };
    const create = GPUDevice.prototype.createShaderModule;
    GPUDevice.prototype.createShaderModule = function(desc) {
      trace.modules[desc.label] = desc.code;
      return create.call(this, desc);
    };
    const bind = GPURenderPassEncoder.prototype.setPipeline;
    GPURenderPassEncoder.prototype.setPipeline = function(pipeline) {
      trace.bound = pipeline.label;
      return bind.call(this, pipeline);
    };
    const submit = GPUQueue.prototype.submit;
    GPUQueue.prototype.submit = function(commands) {
      submit.call(this, commands);
      trace.frame = trace.bound;
      trace.submissions++;
    };
  });
  await page.goto(url);
  const frame = async (name, w, h) => {
    await page.waitForFunction(([name,w,h]) => {
      const c = document.querySelector('canvas');
      if (document.querySelector('#error').textContent) throw Error(document.querySelector('#error').textContent);
      return trace.frame === name && c.width === w && c.height === h;
    }, [name,w,h]);
    return page.evaluate(async () => {
      await trace.device.queue.onSubmittedWorkDone();
      await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
      const c = document.querySelector('canvas');
      const r = c.getBoundingClientRect();
      return {variant:trace.frame, submitted:trace.submissions, error:trace.errors,
        format:c.getContext('webgpu').getConfiguration().format,
        rect:[r.x,r.y,r.width,r.height], dpr:devicePixelRatio, viewport:[innerWidth,innerHeight],
        backing:[c.width,c.height], fullscreen:document.fullscreenElement === c,
        gesture:trace.gesture, queueCompleted:true};
    });
  };
  await frame('original',720,450);
  const adapter = await page.evaluate(() => trace.adapter);
  log('selected-adapter', adapter);
  assert.equal(adapter.isFallbackAdapter, false);
  assert.match(adapter.description, /Quadro RTX 6000/);
  assert.match(adapter.type, /discrete/i);
  assert.match(adapter.backend, /vulkan/i);
  assert.match(adapter.driver, /NVIDIA/i);
  const modules = await page.evaluate(() => trace.modules);
  for (const name of ['triangle','original','edited']) {
    const path = 'shaders/' + name + '.wgsl';
    const bytes = Buffer.from(modules[path], 'utf8');
    await writeFile(join(out, name + '.consumed.wgsl'), bytes);
    assert.deepEqual(bytes, await readFile(new URL('./webgpu/' + path, import.meta.url)));
    log('createShaderModule', {path, bytes:bytes.length, sha256:digest(bytes)});
  }
  assert.equal(Object.keys(modules).length, 3);
  async function capture(name,w,h,tag) {
    const state = await frame(name,w,h);
    assert.deepEqual(state.error, []);
    assert.equal(state.dpr,1);
    const [x,y,width,height] = state.rect;
    assert.ok(Number.isInteger(x) && Number.isInteger(y));
    assert.deepEqual([width,height],[w,h]);
    const prefix = join(out, name + '-' + tag);
    const session = await page.context().newCDPSession(page);
    const {data} = await session.send('Page.captureScreenshot', {format:'png',fromSurface:true});
    await session.detach();
    await writeFile(prefix + '.png', Buffer.from(data,'base64'));
    // Decode the unscaled compositor PNG and serialize its complete canvas rectangle.
    execFileSync('python3', ['-c',
      `from PIL import Image
import sys
prefix = sys.argv[1]
with Image.open(prefix + '.png') as image:
    assert image.size == tuple(map(int, sys.argv[6:8]))
    canvas = image.crop(tuple(map(int, sys.argv[2:6])))
    with open(prefix + '.rgb', 'wb') as out:
        out.write(canvas.convert('RGB').tobytes())`,
      prefix,...[x,y,x+w,y+h,...state.viewport].map(String)]);
    const rgb = await readFile(prefix + '.rgb');
    assert.equal(rgb.length,w*h*3);
    if (tag !== 'full') {
      const cpu = join(inputs,name + '-' + w + 'x' + h + '.cpu.rgb');
      execFileSync('cmp',[prefix + '.rgb',cpu]);
    }
    log('capture',{tag,...state, rgbBytes:rgb.length, sha256:digest(rgb)});
    return state;
  }
  function regions(tag,w,h) {
    const result = execFileSync(checker,[String(w),String(h),join(out,'original-' + tag + '.rgb'),
      join(out,'edited-' + tag + '.rgb')],{encoding:'utf8'});
    log('Tower coordinate check',{tag,w,h,result:result.trim()});
  }
  for (const [w,h] of [[720,450],[511,293]]) {
    const tag = w + 'x' + h;
    await page.locator('#extent').selectOption(tag);
    for (const name of ['original','edited']) {
      await page.locator('#' + name).click();
      await capture(name,w,h,tag);
    }
    regions(tag,w,h);
  }
  const win = xdo('search','--onlyvisible','--name','Three regions').split('\n').at(-1);
  const geometry = () => xdo('getwindowgeometry','--shell',win);
  const wm = () => execFileSync('xprop',['-id',win,'_NET_WM_STATE'],{encoding:'utf8'}).trim();
  const before = geometry();
  await page.locator('#full').focus();
  await browser.close();
  xdo('windowactivate','--sync',win);
  xdo('key','Return');
  for (let i=0; i<100 && !wm().includes('_NET_WM_STATE_FULLSCREEN'); i++) await delay(50);
  assert.match(wm(), /_NET_WM_STATE_FULLSCREEN/);
  browser = await connect();
  page = browser.contexts()[0].pages()[0];
  await page.waitForFunction(() => document.fullscreenElement && innerWidth === screen.width);
  const [fw,fh] = await page.evaluate(() => [innerWidth,innerHeight]);
  const entered = await capture('edited',fw,fh,'full');
  assert.deepEqual(entered.gesture,{trusted:true,activation:true});
  assert.equal(entered.fullscreen,true);
  log('native-fullscreen',{before,entered:geometry(),wm:wm()});
  const desktop = name => execFileSync('python3',['-c',
    'from PIL import ImageGrab; import os,sys; ImageGrab.grab(xdisplay=os.environ["DISPLAY"]).save(sys.argv[1])',
    join(out, name + '.desktop.png')]);
  desktop('entered');
  await page.evaluate(() => document.getElementById('original').click());
  await capture('original',fw,fh,'full');
  regions('full',fw,fh);
  xdo('key','Escape');
  await page.waitForFunction(() => !document.fullscreenElement);
  const restored = await capture('original',511,293,'restored');
  assert.equal(restored.fullscreen,false);
  assert.equal(geometry(),before);
  assert.doesNotMatch(wm(),/_NET_WM_STATE_FULLSCREEN/);
  log('native-escape',{geometry:geometry(),wm:wm()});
  desktop('restored');

  // Use an actual Permissions Policy denial with trusted input.
  await page.setContent('<iframe allow="fullscreen \'none\'" src="' + url + '"></iframe>');
  const child = page.frameLocator('iframe');
  await child.locator('#full').waitFor();
  const denied = page.frames().find(f => f.parentFrame());
  await denied.evaluate(() => document.getElementById('full').addEventListener('click', e => {
    window.deniedGesture = {trusted:e.isTrusted, activation:navigator.userActivation.isActive};
  }, {capture:true,once:true}));
  await child.locator('#full').click();
  await denied.waitForFunction(() => document.querySelector('#error').textContent.length > 0);
  const refusal = await denied.evaluate(() => ({enabled:document.fullscreenEnabled,
    entered:!!document.fullscreenElement,detail:document.querySelector('#error').textContent,gesture:window.deniedGesture}));
  log('policy-refusal',refusal);
  assert.deepEqual(refusal.gesture,{trusted:true,activation:true});
  assert.equal(refusal.entered || refusal.enabled,false);
  assert.match(refusal.detail,/permissions policy/i);
  log('result','passed');
} finally {
  if (browser?.isConnected()) {
    const cdp = await browser.newBrowserCDPSession();
    await cdp.send('Browser.close').catch(() => proc.kill());
  } else if (proc.exitCode === null) proc.kill();
  await exited;
  await rm(profile, {recursive:true, force:true, maxRetries:6, retryDelay:100});
}
