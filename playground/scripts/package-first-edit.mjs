// Run on an unpublished, freshly packaged site. The worker produces the rows
// with the very same compiler, VFS, target, options and host it will admit.
//     node scripts/package-first-edit.mjs SITE FOLDER [COMPILERS]
// FOLDER gets compiler/first-edit. COMPILERS work side by side, each with up to 1 GB of memory.
import {chromium} from 'playwright';
import {spawn} from 'node:child_process';
import {once} from 'node:events';
import {createInterface} from 'node:readline';
import {createHash} from 'node:crypto';
import {availableParallelism, totalmem} from 'node:os';
import {mkdir, mkdtemp, rename, rm, writeFile} from 'node:fs/promises';
import {fileURLToPath, pathToFileURL} from 'node:url';
import path from 'node:path';

export async function collectFirstEdit(site, folder, compilers) {
  await mkdir(path.join(folder,'compiler'),{recursive:true});
  const stage = await mkdtemp(path.join(folder,'compiler/.first-edit-'));
  const server = spawn(process.execPath, [fileURLToPath(new URL('./serve.mjs',import.meta.url))], {
    env:{...process.env, TOWER_SITE:site, HOST:'127.0.0.1', PORT:'0'}, stdio:['ignore','pipe','inherit'],
  });
  const stopped = once(server, 'close');
  let browser;
  try {
    const lines = createInterface({input:server.stdout});
    const address = await Promise.race([once(lines,'line').then(([line]) => line.match(/http:\/\/127\.0\.0\.1:\d+$/)?.[0]),
      stopped.then(() => { throw new Error('Staging server stopped'); })]);
    if (!address) throw new Error('Staging server address unavailable');
    browser = await chromium.launch({headless:true, timeout:0, executablePath:process.env.CHROME});
    const page = await browser.newPage();
    page.setDefaultTimeout(0);
    await page.goto(address + '/compiler/project.json');
    // Only use the wider pool when the packaging job has the CPU grant and
    // room beside the native builds.
    const wide = Number(process.env.TOWER_BUILD_JOBS) >= 8 && availableParallelism() >= 8 &&
      Math.min(totalmem(), process.constrainedMemory?.() || Infinity) >= 32 * 1024 ** 3;
    const result = await page.evaluate(async buildWorkers => {
      const {files,units} = await fetch('/compiler/project.json').then(r => r.json());
      const worker = new Worker('/compiler-build-worker.js',{type:'module'});
      try {
        const {published,hashes,stats} = await new Promise((resolve,reject) => {
          worker.onmessage = ({data}) => {
            if (data.error) reject(new Error(data.error));
            else if (data.published) resolve(data);
          };
          worker.onerror = event => reject(new Error(event.message));
          worker.postMessage({id:1,compiler:{revision:0},files,buildWorkers,collectShipped:true});
        });
        if (published.objects.length !== units.length) throw new Error('Incomplete shipped object set');
        const encode = bytes => {
          let s = '';
          for (const byte of bytes) s += String.fromCharCode(byte);
          return btoa(s);
        };
        return {key:published.key,hashes,stats,rows:units.map(({object:name},i) => {
          const {reads,readSize,lookupVersion} = published.receipts[i];
          if (lookupVersion !== 1 || !readSize || reads.length !== readSize || reads.at(-1) !== 0)
            throw new Error('Incomplete observed read list for ' + name);
          return {name, readSize, lookupVersion, reads:encode(reads), text:published.texts[i], object:encode(published.objects[i])};
        })};
      } finally { worker.terminate(); }
    },compilers ?? (wide ? '8' : '4'));
    const rows = [];
    for (const {object,...row} of result.rows) {
      const bytes = Buffer.from(object,'base64');
      const hash = createHash('sha256').update(bytes).digest('hex');
      await writeFile(path.join(stage,hash+'.o'),bytes);
      rows.push({...row,hash,size:bytes.length});
    }
    await writeFile(path.join(stage,'index.json'),JSON.stringify({key:result.key,rows}));
    await rename(stage,path.join(folder,'compiler/first-edit'));
    const objects = rows.map(({name,size,hash}) => ({name,size,hash}));
    const bytes = objects.reduce((sum, object) => sum + object.size, 0);
    console.log(JSON.stringify({key:result.key,hashes:result.hashes,units:rows.length,bytes,objects,stats:result.stats}));
  } finally {
    try { await browser?.close(); }
    finally { server.kill(); await stopped; await rm(stage,{recursive:true,force:true}); }
  }
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  const [site, folder, compilers] = process.argv.slice(2);
  if (!folder || process.argv.length > 5) throw new Error('Usage: node scripts/package-first-edit.mjs SITE FOLDER [COMPILERS]');
  await collectFirstEdit(path.resolve(site),path.resolve(folder),compilers);
}
