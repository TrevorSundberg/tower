import http from 'node:http';
import { once } from 'node:events';
import { createHash } from 'node:crypto';
import { appendFile, readdir, readFile, stat } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
// TOWER_SITE names another folder with a finished site.
const root = path.resolve(process.env.TOWER_SITE ?? fileURLToPath(new URL('../dist/', import.meta.url)));
const types = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript; charset=utf-8', '.mjs': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8', '.wasm': 'application/wasm', '.json': 'application/json',
  '.tower': 'text/plain; charset=utf-8', '.txt': 'text/plain; charset=utf-8', '.map': 'application/json' };

// ---- On what a check of the site depends ----
//
// The check counts until one of the files changes that its pages have asked for. The site packs what
// a page needs at once into few files, such as the whole library, and a check that counted with these
// would run again after nearly every change. So a page says which of their parts it has used
// (usedParts in src/fetch-bytes.mjs, heard by tests/browser/shared-context.mjs), and the check counts
// with the files that hold the same parts one by one. A test that loads such a file itself names the
// parts in the header "tower-parts". If somebody loads one and doesn't say so, all of it counts.
//
// `check --strict` gives the server only the files that counted the last time. It then puts the packed
// files together from these. So a check that passes there has named everything that it needs.
//
// TOWER_DEPFILE names the file that gets the list, and TOWER_SITE_PARTS the folder with the examples
// one by one.
const {TOWER_DEPFILE:depfile, TOWER_SITE_PARTS:parted} = process.env;
const requested = new Set();
let unheard;
const site = name => path.join(root, name);
const example = (list, id) => path.join(parted, list, id.replaceAll(':', '-') + '.json');
async function examples(list) {
  const folder = path.join(parted, list);
  const files = await readdir(folder).catch(() => []);
  return Promise.all(files.map(async file => JSON.parse(await readFile(path.join(folder, file), 'utf8'))));
}
const packages = new Map(Object.entries({
  // Each digest belongs to another file of the site.
  'deployment-manifest.json': {file:site, async join() {
    const names = (await readdir(root, {recursive:true, withFileTypes:true})).filter(entry => entry.isFile())
      .map(entry => path.relative(root, path.join(entry.parentPath, entry.name)).replaceAll('\\', '/'));
    return {assets:Object.fromEntries(await Promise.all(names.map(async name =>
      [name, createHash('sha256').update(await readFile(site(name))).digest('hex')])))};
  }},
  // A new module can hide another one, so their names always count.
  'builtin-sources.json': {file:name => site(name + '.tower'), names:'builtins.json', async join() {
    return Object.fromEntries(await Promise.all(JSON.parse(await readFile(site(this.names), 'utf8')).map(async name =>
      [name, await readFile(this.file(name), 'utf8').catch(() => 'Nobody said that the check reads this module.')])));
  }},
  'examples.json': {file:id => example('examples', id), join:() => examples('examples')},
  'archived-examples.json': {file:id => example('archived-examples', id), join:() => examples('archived-examples')},
}).map(([name, entry]) => [name, {...entry, loads:0, announced:0, parts:new Set()}]));

function use(name, parts) {
  const entry = packages.get(name);
  if (!entry) throw new Error('Nobody knows the parts of ' + name);
  for (const part of parts) entry.parts.add(part);
}
// What a page tells about a packed file: that it loads it, or the parts that it has used.
async function hear(request, response) {
  try {
    const [name, ...parts] = JSON.parse(Buffer.concat(await request.toArray()).toString());
    use(name, parts);
    if (!parts.length) packages.get(name).announced++;
  } catch (error) { unheard ??= error; }
  response.writeHead(204).end();
}
// The files that count, and a line for each packed file that somebody loaded.
function counted() {
  const files = new Set(requested), lines = [];
  for (const [name, {file, names, loads, announced, parts}] of packages) {
    if (!loads && !parts.size) continue;
    if (loads > announced) {
      files.add(site(name));
      lines.push(`This check depends on all of ${name}, because ${loads - announced} of ${loads} requests came from somebody who doesn't say what he uses.`);
      continue;
    }
    for (const part of parts) files.add(file(part));
    if (names) files.add(site(names));
    lines.push(`Parts of ${name} that this check depends on: ${parts.size}`);
  }
  return {files, lines};
}
// Adds a rule to a file in Make's format. It also names what the pages asked for in vain, so a new
// file counts too. A check on every graphics card starts one server after the other, each with its
// own rule.
async function addCounted() {
  if (unheard) throw new Error('The server did not understand what a page uses', {cause:unheard});
  const {files, lines} = counted();
  const escape = file => file.replaceAll('\\', '/').replace(/[ #]/g, '\\$&').replaceAll('$', '$$$$');
  await appendFile(depfile, `${escape(depfile)}:${[...files].sort().map(file => ' \\\n  ' + escape(file)).join('')}\n`);
  for (const line of lines) console.log(line);
}

async function serve(request, response) {
  try {
    const pathname = decodeURIComponent(new URL(request.url, 'http://localhost').pathname);
    const file = path.resolve(root, '.' + pathname, pathname.endsWith('/') ? 'index.html' : '');
    if (file !== root && !file.startsWith(root + path.sep)) { response.writeHead(403).end(); return; }
    if (parted && request.method === 'POST' && pathname === '/tower-tests/used-parts') { await hear(request, response); return; }
    if (request.method !== 'GET' && request.method !== 'HEAD') { response.writeHead(405).end(); return; }
    const name = pathname.slice(1), parts = request.headers['tower-parts'];
    const packed = parted && packages.get(name);
    if (!packed) requested.add(file);
    else if (parts !== undefined) use(name, parts.split(' ').filter(Boolean));
    else packed.loads++;
    const entry = await stat(file).catch(error => { if (!packed) throw error; });
    if (entry && !entry.isFile()) { response.writeHead(404).end(); return; }
    // A HEAD request needs only the file metadata, even for large projects.
    const bytes = !entry ? Buffer.from(JSON.stringify(await packed.join())) : request.method === 'HEAD' ? undefined : await readFile(file);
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
    if (depfile) await addCounted();
  };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const host = process.env.HOST || '127.0.0.1';
  const server = http.createServer(serve);
  server.listen(Number(process.env.PORT || 4173), host,
    () => console.log(`Tower playground: http://${host}:${server.address().port}`));
}
