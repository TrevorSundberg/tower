// One browser context for all tests of a worker. A page needs the compiler, tens of megabytes of
// WebAssembly, and the browser compiles it again when no page has it any more. So an empty page
// stays open and keeps the modules that the tests have loaded. Every test still has a page of its
// own and starts with the storage that its options name, as in a new context. Only the service
// worker that isolates the pages stays, as on a second visit, because the open page still uses it.
//
//     test.use({ownContext: true});   // a new one, for a first visit or a page that is not isolated
const keeperPath = '/tower-tests/keeper.html';
const isolation = {'Cross-Origin-Opener-Policy':'same-origin', 'Cross-Origin-Embedder-Policy':'require-corp'};

// The browser gives isolated pages, such as the editor, a process of their own. So each kind of page has its keeper.
async function openKeeper(context, origin, isolated) {
  const page = await context.newPage();
  await page.route('**' + keeperPath, route => route.fulfill({contentType:'text/html', body:'<!doctype html>', headers:isolated ? isolation : {}}));
  await page.goto(origin + keeperPath);
  return {page, kept:new Set()};
}
async function openContext(browser, origin) {
  const context = await browser.newContext(), loaded = new Set();
  const shared = {context, origin, loaded, keepers:new Map([[true, await openKeeper(context, origin, true)]])};
  context.on('response', response => {
    if (response.ok() && /\.wasm(\.gz)?$/.test(new URL(response.url()).pathname)) loaded.add(response.url());
  });
  // Playwright cannot give a context its own clock back.
  const install = context.clock.install;
  context.clock.install = function(...options) { shared.clock = true; return install.apply(this, options); };
  return shared;
}
// The keepers take what the pages of a test have loaded before these pages close.
async function keepModules({context, origin, loaded, keepers}) {
  const empty = new Set([...keepers.values()].map(({page}) => page)), pages = context.pages().filter(page => !empty.has(page));
  const kinds = new Set(await Promise.all(pages.map(page => page.evaluate(() => crossOriginIsolated))));
  for (const isolated of loaded.size ? kinds : []) {
    if (!keepers.has(isolated)) keepers.set(isolated, await openKeeper(context, origin, isolated));
    const {page, kept} = keepers.get(isolated);
    await page.evaluate(compileModules, [...loaded].filter(address => !kept.has(address)));
    for (const address of loaded) kept.add(address);
  }
  loaded.clear();
  for (const page of pages) await page.close();
}

// The next two run in a keeper.
async function resetStorage(entries) {
  for (const name of await caches.keys()) await caches.delete(name);
  for (const {name} of await indexedDB.databases()) await new Promise((resolve, reject) => {
    const request = indexedDB.deleteDatabase(name);
    request.onsuccess = resolve; request.onerror = () => reject(request.error);
  });
  localStorage.clear();
  for (const {name, value} of entries) localStorage.setItem(name, value);
}
async function compileModules(addresses) {
  globalThis.modules ??= [];
  for (const address of addresses) {
    let {body} = await fetch(address);
    if (address.endsWith('.gz')) body = body.pipeThrough(new DecompressionStream('gzip'));
    globalThis.modules.push(await WebAssembly.compile(await new Response(body).arrayBuffer()));
  }
}

export const sharedContext = {
  ownContext:[false, {option:true}],
  workerContext:[async ({}, use) => {
    const holder = {};
    await use(holder);
    await holder.shared?.context.close();
  }, {scope:'worker'}],
  context:async ({browser, ownContext, workerContext:holder, storageState, baseURL}, use, info) => {
    // After a failed test the worker ends, and Playwright still wants a picture of its pages.
    const failed = () => info.status !== info.expectedStatus;
    if (ownContext) {
      const context = await browser.newContext();
      await use(context);
      if (!failed()) await context.close();
      return;
    }
    const origin = new URL(baseURL).origin;
    holder.shared ??= await openContext(browser, origin);
    const {context, keepers} = holder.shared;
    await keepers.get(true).page.evaluate(resetStorage, storageState.origins.find(entry => entry.origin === origin)?.localStorage ?? []);
    await use(context);
    if (failed()) return;
    await context.unrouteAll({behavior:'ignoreErrors'});
    if (holder.shared.clock) { await context.close(); delete holder.shared; }
    else await keepModules(holder.shared);
  },
};
