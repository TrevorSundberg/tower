// Run from the checkout root, against a loopback server (see README).
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';
import png from '../../../../playground/node_modules/pngjs/lib/png.js';
import {readFile, writeFile, mkdir} from 'node:fs/promises';
import {execFileSync} from 'node:child_process';
import assert from 'node:assert/strict';
const [mode, url, output] = process.argv.slice(2);
if (!['software','hardware','hardware-headless'].includes(mode) || !url || !output) throw Error('Expected mode, URL, evidence directory');
await mkdir(output, {recursive:true});
const record = (check, value) => console.log(JSON.stringify({check, value}));
const args = ['--enable-automation','--window-size=1000,850','--enable-unsafe-webgpu','--enable-webgpu-developer-features',
  '--ignore-gpu-blocklist','--enable-features=Vulkan','--disable-vulkan-surface',
  '--use-angle=' + (mode === 'software' ? 'swiftshader' : 'vulkan')];
const browser = await chromium.launch({executablePath:process.env.CHROMIUM, headless:mode === 'hardware-headless', args});
try {
  const cdp = await browser.newBrowserCDPSession();
  record('browser', await cdp.send('Browser.getVersion'));
  record('args', (await cdp.send('Browser.getBrowserCommandLine')).arguments);
  const context = await browser.newContext({viewport:null});
  const page = await context.newPage();
  const errors = [];
  page.on('console', msg => record('console', [msg.type(),msg.text()]));
  page.on('pageerror', error => {errors.push(error.message); record('pageerror', error.message);});
  await page.goto(url + (mode === 'software' ? '?adapter=software' : ''));
  await page.evaluate(async () => {window.demo = await import('./page.mjs');});
  await page.waitForFunction(() => demo.latest && demo.latest.state !== 'adapter');
  record('open', await page.evaluate(() => [demo.latest, demo.adapter]));
  await writeFile(output + '/gpu.json', JSON.stringify((await cdp.send('SystemInfo.getInfo')).gpu, null, 2));
  await page.screenshot({path:output + '/open.png'});
  const identity = await page.evaluate(() => demo.adapter);
  assert.equal(await page.evaluate(() => demo.latest.state), 'submitted', 'No submitted canvas frame');
  if (mode !== 'software') {
    assert.equal(identity.isFallbackAdapter, false);
    assert.match(identity.type, /discrete|integrated/i);
    assert.match(identity.vendor + ' ' + identity.description, /nvidia|quadro/i);
    assert.ok(identity.driver && identity.backend);
  } else {
    assert.equal(identity.isFallbackAdapter, true);
    assert.match(identity.description, /SwiftShader/i);
  }
  const metrics = await context.newCDPSession(page);
  const oracle = await WebAssembly.compile(await readFile('build/display_checks.wasm'));
  async function capture(name) {
    await page.evaluate(() => demo.session.device.queue.onSubmittedWorkDone());
    const state = await page.evaluate(() => demo.latest);
    assert.equal(state.state, 'submitted');
    assert.equal(state.playing, false);
    assert.equal(state.width, Math.round(state.cssWidth * state.dpr));
    assert.equal(state.height, Math.round(state.cssHeight * state.dpr));
    const geom = await page.evaluate(() => {
      const box = document.querySelector('canvas').getBoundingClientRect();
      return {x:box.x, y:box.y, width:box.width, height:box.height, viewport:[innerWidth,innerHeight],
        screen:[screen.width,screen.height], dpr:devicePixelRatio};
    });
    const {data} = await metrics.send('Page.captureScreenshot', {format:'png', fromSurface:true});
    const screenshot = Buffer.from(data, 'base64');
    await writeFile(output + '/' + name + '.png', screenshot);
    const pixels = png.PNG.sync.read(screenshot);
    assert.equal(geom.dpr, state.dpr);
    assert.equal(pixels.width, Math.round(geom.viewport[0] * geom.dpr));
    assert.equal(pixels.height, Math.round(geom.viewport[1] * geom.dpr));
    const samples = [];
    const instance = await WebAssembly.instantiate(oracle, {
      env:{screenshot_pixel(x,y) {
        const px = Math.floor((geom.x + (x + 0.5) * geom.width / 128) * geom.dpr);
        const py = Math.floor((geom.y + (y + 0.5) * geom.height / 72) * geom.dpr);
        const rgba = pixels.data.readUInt32BE((py * pixels.width + px) * 4);
        samples.push({x,y,px,py,rgba:rgba.toString(16).padStart(8,'0')});
        return rgba;
      }},
      tower:{trap() {throw Error('Tower screenshot check failed at ' + JSON.stringify(samples.at(-1)));}},
    });
    try {
      instance.exports.tower_main();
      instance.exports.check_harbor(state.frame);
    } finally { record(name, {state, geom, screenshot:[pixels.width,pixels.height], samples}); }
    return state;
  }
  const latest = () => page.evaluate(() => demo.latest);
  await page.locator('#play').click();
  await page.waitForFunction(() => demo.latest.playing === false);
  const a = await capture('paused-a');
  await page.locator('#play').click();
  await page.waitForFunction(n => demo.latest.frame >= n + 12, a.frame);
  await page.locator('#play').click();
  await page.waitForFunction(() => demo.latest.playing === false);
  const b = await capture('paused-b');
  assert.notEqual((a.frame >>> 1) % 88, (b.frame >>> 1) % 88);
  await page.locator('#step').click();
  await page.waitForFunction(n => demo.latest.frame === n + 1, b.frame);

  await page.locator('#full').focus();
  execFileSync(process.env.XDOTOOL || 'xdotool', ['key','Return']);
  await page.waitForFunction(() => demo.fullscreenResult);
  const full = await page.evaluate(() => ({...demo.fullscreenResult, element:document.fullscreenElement?.id}));
  record('fullscreen-click', full);
  assert.equal(full.state, 'entered');
  assert.equal(full.trusted, true);
  assert.equal(full.activation, true);
  assert.equal(full.element, 'stage');
  await page.waitForFunction(() => document.fullscreenElement && demo.latest.width === innerWidth);
  await capture('fullscreen');
  execFileSync(process.env.XDOTOOL || 'xdotool', ['key','Escape']);
  await page.waitForFunction(w => !document.fullscreenElement && demo.latest.width === w, b.width);
  const restored = await capture('escape-restored');
  assert.equal(restored.height, b.height);
  await page.locator('#full').click();
  await page.waitForFunction(() => document.fullscreenElement && demo.latest.cssWidth === innerWidth);
  await page.locator('#full').click();
  await page.waitForFunction(w => demo.fullscreenResult.state === 'exited' && !document.fullscreenElement && demo.latest.width === w, b.width);
  record('exit-button', await page.evaluate(() => [demo.fullscreenResult,demo.latest]));
  // A real permissions policy denial, with a trusted click in the child document.
  const policy = await context.newPage();
  await policy.goto(url);
  await policy.setContent('<iframe allow="fullscreen \'none\'" src="' + url + '"></iframe>');
  const child = policy.frameLocator('iframe');
  await child.locator('#full').click();
  const deniedFrame = policy.frames().find(frame => frame.parentFrame());
  await deniedFrame.waitForFunction(() => document.querySelector('#notice').textContent.includes('denied'));
  const denial = await deniedFrame.evaluate(async () => {
    const mod = await import('./page.mjs');
    return {...mod.fullscreenResult, enabled:document.fullscreenEnabled, element:!!document.fullscreenElement};
  });
  record('fullscreen-policy', denial);
  assert.equal(denial.state, 'denied');
  assert.equal(denial.trusted, true);
  assert.equal(denial.element, false);
  await policy.screenshot({path:output + '/denied.png'});
  await policy.close();
  await page.bringToFront();

  await metrics.send('Emulation.setDeviceMetricsOverride', {width:734,height:690,deviceScaleFactor:1.5,mobile:false});
  await page.waitForFunction(() => demo.latest.dpr === 1.5);
  const scaled = await capture('resized-dpr');
  assert.notEqual(scaled.cssWidth, b.cssWidth);
  assert.equal(scaled.frame, restored.frame);
  await page.locator('#play').click();
  for (const [name, style] of [['zero-width','width:0;height:120px'],['zero-height','height:0'],['hidden','visibility:hidden'],['display-none','display:none']]) {
    await page.locator('canvas').evaluate((c, css) => {c.style.cssText = css;}, style);
    await page.waitForFunction(() => demo.latest.state === 'suspended');
    const suspended = await latest();
    await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
    assert.equal((await latest()).submitted, suspended.submitted);
    record(name, suspended);
    await page.locator('canvas').evaluate(c => c.removeAttribute('style'));
    await page.waitForFunction(n => demo.latest.state === 'submitted' && demo.latest.submitted > n, suspended.submitted);
  }
  await page.evaluate(() => demo.session.device.destroy());
  await page.waitForFunction(() => demo.latest.state === 'device-lost');
  record('destroy-loss', await latest());
  assert.equal(await page.evaluate(() => document.querySelector('canvas').getContext('webgpu').getConfiguration()), null);
  const late = await page.evaluate(async () => {
    const {presentCanvas} = await import('./presentation.mjs');
    const states = [];
    const presenter = presentCanvas(document.querySelector('canvas'), demo.session.device,
      () => { throw Error('Unexpected frame on a lost device'); }, event => states.push(event.state));
    await new Promise(resolve => requestAnimationFrame(resolve));
    await presenter.close();
    return states;
  });
  assert.deepEqual(late, ['device-lost']);
  record('previously-lost-device', late);
  await page.locator('#retry').click();
  await page.waitForFunction(() => demo.latest.state === 'submitted');
  await page.locator('#play').click();
  await page.waitForFunction(() => demo.latest.playing === false);
  const recoveredIdentity = await page.evaluate(() => demo.session.identity);
  record('recovered-adapter', recoveredIdentity);
  assert.deepEqual(recoveredIdentity, identity, 'Reconnect selected a different adapter identity');
  await capture('recovered');
  // Measure the live page only after its recovered device passes the pixel check.
  const cadence = await page.evaluate(async () => {
    const samples = [];
    for (let sample = 0; sample < 2; sample++) {
      const first = demo.latest.submitted, start = performance.now();
      demo.session.setPlaying(true);
      while (demo.latest.state === 'submitted' && demo.latest.submitted < first + 60)
        await new Promise(requestAnimationFrame);
      if (demo.latest.state !== 'submitted') throw Error('Presentation stopped during cadence sample');
      demo.session.setPlaying(false);
      await demo.session.device.queue.onSubmittedWorkDone();
      samples.push({frames:demo.latest.submitted - first, wallMs:performance.now() - start});
      await new Promise(requestAnimationFrame);
    }
    return samples;
  });
  record('raf-cadence', cadence);
  await page.evaluate(() => Promise.all([demo.session.close(),demo.session.close()]));
  const closed = await latest();
  await page.evaluate(() => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve))));
  assert.deepEqual(await latest(), closed);
  assert.equal(closed.state, 'closed');
  assert.equal(await page.evaluate(() => document.querySelector('canvas').getContext('webgpu').getConfiguration()), null);
  record('teardown', closed);
  assert.deepEqual(errors, []);
  record('result', 'passed');
} finally { await browser.close(); }
