// Browser transport benchmark; both pages use identical canvas geometry and request sequencing.
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {readFile} from 'node:fs/promises';
import {pathToFileURL} from 'node:url';
const {chromium} = await import(pathToFileURL(process.env.PLAYWRIGHT_MODULE));
const [url,orange,green,oracle,flags] = process.argv.slice(2);
const launch = JSON.parse((await readFile(flags,'utf8')).split('\n')[0]).value;
const args = launch.filter(arg => !arg.startsWith('--remote-debugging') && !arg.startsWith('--user-data-dir=') && arg !== 'about:blank');
const browser = await chromium.launch({executablePath:process.env.CHROMIUM,headless:false,args});
try {
  const page = await browser.newPage({viewport:{width:1100,height:850},deviceScaleFactor:1});
  await page.addInitScript(() => {
    const device = GPUAdapter.prototype.requestDevice;
    GPUAdapter.prototype.requestDevice = async function(...args) {
      window.adapterName = this.info.description;
      window.queue = (window.device = await device.apply(this,args)).queue;
      return window.device;
    };
    let completed = 0;
    const submit = GPUQueue.prototype.submit;
    GPUQueue.prototype.submit = function(commands) {
      submit.call(this,commands);
      window.count = ++completed;
      window.submitted?.();
    };
    window.selectColor = async id => {
      await new Promise(resolve => { window.submitted = resolve; document.getElementById(id).click(); });
      window.submitted = undefined;
      await queue.onSubmittedWorkDone();
    };
  });
  await page.goto(url);
  await page.waitForFunction(() => window.count > 0);
  assert.match(await page.evaluate(() => window.adapterName),/Quadro RTX 6000/);
  for (const [name,id] of [['orange',orange],['green',green]]) {
    await page.evaluate(id => selectColor(id),id);
    await page.evaluate(() => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(r))));
    const png = await page.locator('canvas').screenshot();
    const rgb = execFileSync('python3',['-c','from PIL import Image; import sys; im=Image.open(sys.stdin.buffer); assert im.size==(720,450); sys.stdout.buffer.write(im.convert("RGB").tobytes())'],{input:png,maxBuffer:2**21});
    assert.deepEqual(rgb,await readFile(oracle+'/720x450-'+name+'.cpu.rgb'));
  }
  for (let sample=0;sample<4;sample++) {
    const result = await page.evaluate(async ids => {
      const before=count,start=performance.now();
      for (let i=0;i<60;i++) await selectColor(ids[i%2]);
      return {submissions:count-before,elapsedMs:performance.now()-start};
    },[orange,green]);
    assert.equal(result.submissions,60);
    console.log(JSON.stringify({url,sample,...result}));
  }
} finally { await browser.close(); }
