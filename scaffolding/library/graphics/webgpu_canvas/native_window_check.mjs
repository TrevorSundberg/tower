// Native X11 window-state check on a dedicated, focused Linux desktop.
import {chromium} from '../../../../playground/node_modules/playwright/index.mjs';
import {spawn, execFileSync} from 'node:child_process';
import {mkdtemp, readFile, rm, mkdir} from 'node:fs/promises';
import {once} from 'node:events';
import {join} from 'node:path';
import {tmpdir} from 'node:os';
import assert from 'node:assert/strict';
import {setTimeout as delay} from 'node:timers/promises';

const [url, output] = process.argv.slice(2);
if (!url || !output) throw Error('Expected URL and evidence directory');
await mkdir(output, {recursive:true});
const profile = await mkdtemp(join(tmpdir(), 'harbor-profile-'));
const args = ['--no-sandbox','--disable-dev-shm-usage','--no-first-run','--no-default-browser-check',
  '--disable-background-networking','--disable-component-update','--disable-sync','--disable-extensions',
  '--enable-unsafe-webgpu','--enable-webgpu-developer-features','--ignore-gpu-blocklist','--enable-features=Vulkan',
  '--disable-vulkan-surface','--use-angle=vulkan','--window-size=1000,850','--remote-debugging-port=0',
  '--remote-debugging-address=127.0.0.1','--user-data-dir=' + profile,url];
console.log('launch',JSON.stringify(args));
const child = spawn(process.env.CHROMIUM, args, {stdio:['ignore','ignore','inherit']});
const exited = once(child, 'exit');
const xdo = (...args) => execFileSync(process.env.XDOTOOL || 'xdotool', args, {encoding:'utf8'}).trim();
const shot = path => execFileSync('python3', ['-c',
  'import os,sys; from PIL import ImageGrab; ImageGrab.grab(xdisplay=os.environ["DISPLAY"]).save(sys.argv[1])', path]);
let browser;
try {
  let port;
  for (let i = 0; i < 100 && !port; i++) {
    try { port = (await readFile(join(profile,'DevToolsActivePort'),'utf8')).split('\n')[0]; }
    catch (error) { if (error.code !== 'ENOENT') throw error; await delay(100); }
  }
  if (!port) throw Error('Chromium did not open its loopback debugging port');
  const endpoint = 'http://127.0.0.1:' + port;
  browser = await chromium.connectOverCDP(endpoint);
  let page = browser.contexts()[0].pages()[0];
  await page.waitForFunction(() => document.querySelector('#status')?.textContent.startsWith('Playing'));
  const inspect = () => page.evaluate(async () => {
    const m = await import('./page.mjs');
    return {element:document.fullscreenElement?.id ?? null, result:m.fullscreenResult,
      identity:m.adapter, canvas:m.latest, screen:[screen.width,screen.height], viewport:[innerWidth,innerHeight]};
  });
  const before = await inspect();
  const win = xdo('search','--onlyvisible','--name','Harbor light').split('\n').at(-1);
  const geometry = () => xdo('getwindowgeometry','--shell',win);
  const wm = () => execFileSync('xprop',['-id',win,'_NET_WM_STATE'],{encoding:'utf8'}).trim();
  const original = geometry();
  console.log('windowed',JSON.stringify({before, original, state:wm()}));
  shot(join(output,'windowed.png'));
  await page.locator('#full').focus();
  await browser.close(); // Disconnect CDP before the native user gesture.
  xdo('windowactivate','--sync',win);
  xdo('key','Return');
  for (let i = 0; i < 100 && !wm().includes('_NET_WM_STATE_FULLSCREEN'); i++) await delay(50);
  assert.match(wm(), /_NET_WM_STATE_FULLSCREEN/);
  browser = await chromium.connectOverCDP(endpoint);
  page = browser.contexts()[0].pages()[0];
  await page.waitForFunction(() => document.fullscreenElement && document.querySelector('canvas').width === screen.width);
  const entered = await inspect();
  assert.equal(entered.element, 'stage');
  assert.equal(entered.result.trusted && entered.result.activation, true);
  assert.equal(entered.canvas.height, entered.viewport[1]);
  console.log('entered',JSON.stringify({entered, geometry:geometry(), state:wm()}));
  shot(join(output,'fullscreen.png'));
  xdo('key','Escape');
  await page.waitForFunction(w => !document.fullscreenElement && document.querySelector('canvas').width === w, before.canvas.width);
  const restored = await inspect();
  assert.equal(restored.canvas.height, before.canvas.height);
  assert.deepEqual(restored.viewport, before.viewport);
  assert.equal(geometry(), original);
  assert.doesNotMatch(wm(), /_NET_WM_STATE_FULLSCREEN/);
  console.log('restored',JSON.stringify({restored, geometry:geometry(), state:wm()}));
  shot(join(output,'escape.png'));
} finally {
  try {
    if (browser?.isConnected()) {
      const cdp = await browser.newBrowserCDPSession();
      await cdp.send('Browser.close');
    } else if (child.exitCode === null) {
      child.kill('SIGTERM');
    }
  } finally {
    await exited;
    await rm(profile, {recursive:true, force:true, maxRetries:6, retryDelay:100});
  }
}
