import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {editorOperations, downloadOperations} from './editor_scenario.mjs';
import {revealDiagnostics, savedSource} from './project-helpers.mjs';

test.beforeEach(async ({page}) => {
  await page.goto('/');
  await waitForPlaygroundReady(page);
});

// Hold real inbound replies for this source and run ID. The frontend produces
// Foundation before the page dispatches the Fast and LLVM requests.
async function holdFrontendReplies(page, source) {
 await page.evaluate(source => {
  const post = Worker.prototype.postMessage;
  Worker.prototype.postMessage = function(request, ...args) {
   if (request.backend === 'interpreter' && request.files?.[0]?.text === source) {
    Worker.prototype.postMessage = post;
    const held = [];
    const receive = this.onmessage;
    this.onmessage = event => {
     if (event.data.id !== request.id) return receive.call(this, event);
     held.push(event);
     if (event.data.ready) {
      window.heldFrontend = held.length;
      window.releaseFrontend = () => {
       this.onmessage = receive;
       let released = 0;
       for (const reply of held) { receive.call(this, reply); ++released; }
       return {id:request.id, held:window.heldFrontend, released};
      };
     }
    };
   }
   return post.call(this, request, ...args);
  };
 }, source);
}

async function recordLoads(page, source) {
 await page.evaluate(source => {
  window.currentLoads = {};
  const post = Worker.prototype.postMessage;
  Worker.prototype.postMessage = function(request, ...args) {
   if (request.files?.[0]?.text === source && ['interpreter','llvm'].includes(request.backend)) {
    const receive = ({data}) => {
     if (data.id !== request.id || data.result?.status !== 'done') return;
     this.removeEventListener('message', receive);
     const field = request.backend === 'llvm' ? 'llvmLoad' : 'load';
     window.currentLoads[request.backend] = {ms:data.timings[field], cached:data.timings[field+'Cached']};
    };
    this.addEventListener('message', receive);
   }
   return post.call(this, request, ...args);
  };
 }, source);
}

async function runInteraction(entry, scenario, page, info) {
  const downloads = downloadOperations(page);
  let cancel, exported, expectedPath, bounds, load;
  const cancelExecution = async () => { await page.locator('#cancel-execution').click(); cancel = false; };
  try {
    await scenario(entry, {
      ...editorOperations(page, info), ...downloads,
      'install clock': () => page.clock.install(),
      'pause from host time': ms => page.clock.pauseAt(new Date(Date.now() + Number(ms))),
      'resume clock': () => page.clock.resume(),
      'reveal diagnostics': () => revealDiagnostics(page),
      'inner text': selector => page.locator(selector).innerText(),
      'hold frontend replies': source => holdFrontendReplies(page, source),
      'held ready replies': async () => (await page.waitForFunction(() => window.heldFrontend)).jsonValue(),
      'release frontend replies': async () => {
        const receipt = await page.evaluate(() => window.releaseFrontend());
        await info.attach('frontend-replies', {body:JSON.stringify(receipt), contentType:'application/json'});
        return receipt.released;
      },
      'arm cancellation': () => { cancel = true; },
      'cancel execution': cancelExecution,
      'stored source': () => savedSource(page),
      'decode download': async () => { exported = await downloads['downloaded project'](); },
      'exported active': () => exported.active,
      'expected file path': path => { expectedPath = path; },
      'exported project': () => exported,
      'install legacy source': source => page.addInitScript(text => {
        localStorage.removeItem('tower-playground-document-v1');
        localStorage.removeItem('tower-project-migrated-v1');
        localStorage.setItem('tower-playground-source-v1', text);
      }, source),
      'record loads': source => recordLoads(page, source),
      'worker timing': async backend => { load = await page.evaluate(key => window.currentLoads[key], backend); },
      'load cached': () => load.cached,
      'load ms': () => load.ms,
      'rounded load ms': () => load.ms.toFixed(1),
      labels: () => page.locator('#timings span').evaluateAll(items => items.map(item => item.dataset.label)),
      'remember editor bounds': async () => { bounds = await page.locator('#editor').boundingBox(); },
      gaps: () => page.locator('.execution-controls,.file-controls,.export-controls')
        .evaluateAll(items => items.map(item => getComputedStyle(item).columnGap)),
    }, {
      'exported files': text => ({actual:exported.files, reference:[{path:expectedPath, text}]}),
      boundingBox: async () => ({actual:await page.locator('#editor').boundingBox(), reference:bounds}),
    });
  } finally {
    if (cancel) await cancelExecution();
  }
}

test('typing resets the quiet period and keeps errors until the replacement result', async ({scenario, page}, info) => {
  await runInteraction('interaction_quiet_period', scenario, page, info);
});

test('parse errors clear on successful analysis even while execution replies are held', async ({scenario, page}, info) => {
  await runInteraction('interaction_parse_repair', scenario, page, info);
});

test('old semantic errors clear after compilation while a new infinite loop is still running', async ({scenario, page}, info) => {
  await runInteraction('interaction_semantic_repair', scenario, page, info);
});

test('reload restores the selected document and its text together', async ({scenario, page}, info) => {
  await runInteraction('interaction_restore_document', scenario, page, info);
});

test('legacy saved example text recovers its filename without discarding edits', async ({scenario, page}, info) => {
  await runInteraction('interaction_legacy_filename', scenario, page, info);
});

test('timings follow pipeline order and label current-run cached loads; controls share gaps', async ({scenario, page}, info) => {
  await runInteraction('interaction_timings', scenario, page, info);
});
