import {readSource} from './read_source.mjs';
import {fileURLToPath} from 'node:url';
import {test} from './worker-lifecycle.mjs';

const workerGroup = fileURLToPath(new URL('../../src/compiler-worker-group.mjs', import.meta.url));

async function installRoutes(page, headers) {
  // The empty document has no editor, service worker, or other Wasm consumer.
  await page.route('/module-input-errors.html', route => route.fulfill({
    contentType:'text/html', body:'<!doctype html><title>Module input errors</title>', headers,
  }));
  await page.route('/compiler-worker-group.mjs', route => route.fulfill({path:workerGroup, contentType:'text/javascript'}));
  if (Object.keys(headers).length) {
    await page.route(/\/(execution-worker|compiler-thread-worker)\.js$/, async route => {
      const response = await route.fetch();
      await route.fulfill({response, headers:{...response.headers(), ...headers}});
    });
  }
}

// This handle stays in the page with its original worker and captured builtins.
async function openSession(main) {
  const {createCompilerWorker} = await import('./compiler-worker-group.mjs');
  const names = await (await fetch('./builtins.json')).json();
  const builtins = Object.fromEntries(await Promise.all(names.map(async name =>
    [name, await (await fetch('./' + name + '.tower')).text()])));
  const {foundation, bedrock, tower} = builtins;
  const worker = createCompilerWorker('./execution-worker.js', {type:'module'});
  let id = 0;
  return {
    setTowerSuffix(suffix) { builtins.tower = tower + suffix; },
    execute(extra) {
      return new Promise((resolve, reject) => {
        worker.onerror = event => reject(new Error(event.message));
        worker.onmessage = ({data}) => {
          if (data.id !== id) return;
          if (data.ready) worker.postMessage({command:'execute', id});
          if (data.error) resolve(data.error);
          if (data.result && data.result.status !== 'executing') resolve(data.result.error || data.result.output);
        };
        worker.postMessage({id:++id, backend:'interpreter', entry:main.path, source:main.text,
          files:[main], drive:[main, ...extra], builtins, foundation, bedrock});
      });
    },
    close() { worker.terminate(); },
  };
}

for (const [reactor, entry] of [['tower.wasm', 'module_input_errors_portable'], ['tower-threads.wasm', 'module_input_errors_shared']]) {
  test(`warm Execute preserves the first module error and retries failed replacements (${reactor})`, async ({scenario, page}, info) => {
    const requests = [], replies = [];
    let session, source, crossOriginIsolated;
    const close = async () => {
      if (session) {
        try { await session.evaluate(s => s.close()); }
        finally { await session.dispose(); session = undefined; }
      }
    };
    try {
      await scenario(entry, {
        'module routes': headers => installRoutes(page, JSON.parse(headers)),
        'record requests': suffix => page.on('request', request => {
          if (request.url().endsWith(suffix)) requests.push(request.url());
        }),
        crossOriginIsolated: async () => crossOriginIsolated = await page.evaluate(() => self.crossOriginIsolated),
        'read source': path => { source = readSource(path); },
        'open worker': async path => { session = await page.evaluateHandle(openSession, {path, text:source}); },
        'tower suffix': json => session.evaluate((s, suffix) => s.setTowerSuffix(suffix), JSON.parse(json)),
        execute: async json => { replies.push(await session.evaluate((s, extra) => s.execute(extra), JSON.parse(json))); },
        'close worker': close,
        workers: () => () => page.workers().map(worker => worker.url()),
        'attach replies': () => info.attach('module input replies', {contentType:'application/json',
          body:JSON.stringify({crossOriginIsolated, requests, replies, remainingWorkers:page.workers().map(worker => worker.url())})}),
        'reactor requests': () => {
          const directory = new URL('.', page.url()).href;
          return [...new Set(requests)].map(url => url.startsWith(directory) ? url.slice(directory.length) : url);
        },
        replies: () => replies,
      });
    } finally { await close(); }
  });
}
