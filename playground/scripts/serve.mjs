import http from 'node:http';
import { once } from 'node:events';
import { appendFile, readFile, stat } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
// TOWER_SITE names another folder with a finished site.
const root = path.resolve(process.env.TOWER_SITE ?? fileURLToPath(new URL('../dist/', import.meta.url)));
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8', '.wasm': 'application/wasm', '.json': 'application/json',
  '.tower': 'text/plain; charset=utf-8', '.txt': 'text/plain; charset=utf-8', '.map': 'application/json' };
const requested = new Set();
async function serve(request, response) {
  try {
    const pathname = decodeURIComponent(new URL(request.url, 'http://localhost').pathname);
    const file = path.resolve(root, '.' + pathname, pathname.endsWith('/') ? 'index.html' : '');
    if (file !== root && !file.startsWith(root + path.sep)) { response.writeHead(403).end(); return; }
    if (request.method !== 'GET' && request.method !== 'HEAD') { response.writeHead(405).end(); return; }
    requested.add(file);
    const entry = await stat(file);
    if (!entry.isFile()) { response.writeHead(404).end(); return; }
    // A HEAD request needs only the file metadata, even for large projects.
    const bytes = request.method === 'HEAD' ? undefined : await readFile(file);
    response.writeHead(200, { 'Content-Type': types[path.extname(file)] || 'application/octet-stream',
      'Content-Length': bytes?.length ?? entry.size,
      'Cache-Control': 'no-cache', 'X-Content-Type-Options': 'nosniff' });
    response.end(bytes);
  } catch { response.writeHead(404).end('Not found'); }
}

// Playwright runs global setup in its runner. The listening socket then has
// the same process lifetime as the release checks, including an abrupt exit.
// The system picks a free port, so that several checks can run at the same time.
// The test processes start later and read the address from TOWER_TEST_URL.
export default async function startReleaseServer() {
  // A reload can take longer than an idle socket's lifetime. Let teardown
  // close these connections so a fixture request cannot race that timer.
  const server = http.createServer({keepAliveTimeout: 0}, serve);
  const ready = once(server, 'listening');
  server.listen(0, '127.0.0.1');
  await ready;
  process.env.TOWER_TEST_URL = `http://127.0.0.1:${server.address().port}`;
  return async () => {
    await new Promise((resolve, reject) => {
      server.close(error => error ? reject(error) : resolve());
      server.closeAllConnections();
    });
    if (process.env.TOWER_DEPFILE) await addRequested(process.env.TOWER_DEPFILE);
  };
}
// Adds a rule to a file in Make's format: whatever these checks could learn from the site. It
// also names what they asked for in vain, so a new file counts too. A check on every graphics
// card starts one server after the other, each with its own rule.
async function addRequested(depfile) {
  const escape = file => file.replaceAll('\\', '/').replace(/[ #]/g, '\\$&').replaceAll('$', '$$$$');
  await appendFile(depfile, `${escape(depfile)}:${[...requested].sort().map(file => ' \\\n  ' + escape(file)).join('')}\n`);
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const host = process.env.HOST || '127.0.0.1';
  const server = http.createServer(serve);
  server.listen(Number(process.env.PORT || 4173), host,
    () => console.log(`Tower playground: http://${host}:${server.address().port}`));
}
