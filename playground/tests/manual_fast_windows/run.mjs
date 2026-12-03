import {createServer} from 'node:http';
import {readFile, writeFile, readdir, mkdtemp, rename} from 'node:fs/promises';
import {spawn} from 'node:child_process';
import {resolve, extname, sep} from 'node:path';

const [chrome, reactor, llvm] = process.argv.slice(2);
if (!chrome || !reactor || !llvm) throw Error('Usage: node run.mjs CHROMIUM REACTOR LLVM_REACTOR');
const root = resolve('.');
const output = await mkdtemp(resolve('build/fast-windows-run-'));
console.log(output);
const files = [];
async function collect(directory = '') {
  for (const item of await readdir('scaffolding/' + directory, {withFileTypes:true})) {
    const path = directory + item.name;
    if (item.isDirectory()) await collect(path + '/');
    else if (path.endsWith('.tower')) files.push({path:'.tower/' + path, text:await readFile('scaffolding/' + path,'utf8')});
  }
}
await collect();
const server = createServer(async (request,response) => {

  const url = new URL(request.url,'http://localhost');
  try {
    if (request.method === 'POST') {
      if (!/^\/(result\.json|(?:bulk_expression|parity)\.(?:fast|wasm|foundation))$/.test(url.pathname)) throw Error('Unexpected evidence destination');
      const parts = [];
      for await (const part of request) parts.push(part);
      const temporary = output + url.pathname + '.pending';
      await writeFile(temporary, Buffer.concat(parts));
      await rename(temporary, output + url.pathname);
      response.end('saved');
    } else if (url.pathname === '/') {
      response.setHeader('Content-Type','text/html');
      response.end('<script type="module" src="/playground/tests/manual_fast_windows/browser.mjs"></script>');
    } else if (url.pathname === '/reactor.wasm' || url.pathname === '/llvm.wasm') {
      response.end(await readFile(url.pathname === '/reactor.wasm' ? reactor : llvm));
    } else if (url.pathname === '/sources') {
      response.end(JSON.stringify(files));
    } else {
      const path = resolve(root, '.' + url.pathname);
      if (!path.startsWith(resolve(root,'playground') + sep) || extname(path) !== '.mjs') throw Error('Invalid path');
      response.setHeader('Content-Type',extname(path) === '.mjs' ? 'text/javascript' : 'application/octet-stream');
      response.end(await readFile(path));
    }
  } catch (error) {
    response.statusCode = 500;
    response.end(error.message);
  }
});
await new Promise(done => server.listen(0,'127.0.0.1',done));
const browser = spawn(chrome,['--headless=new','--disable-gpu','--no-sandbox','--no-first-run',
  '--user-data-dir=' + resolve(output,'profile'), 'http://127.0.0.1:' + server.address().port],
  {stdio:'inherit',windowsHide:true});
try {
  for (let attempt = 0; attempt < 180; ++attempt) {
    await new Promise(done => setTimeout(done, 1000));
    const result = await readFile(resolve(output,'result.json'),'utf8').catch(error => {
      if (error.code !== 'ENOENT') throw error;
    });
    if (result) {
      const parsed = JSON.parse(result);
      console.log(parsed.error ?? parsed.summary);
      process.exitCode = Number(Boolean(parsed.error));
      break;
    }
    if (browser.exitCode !== null) throw Error('Chromium exited before sending evidence');
    if (attempt === 179) throw Error('Chromium evidence timed out');
  }
} finally {
  browser.kill();
  server.closeAllConnections();
  server.close();
}
