import {readSource} from './read_source.mjs';
import {test} from './tower_checks.mjs';
import {editorOperations, pageObservations} from './editor_scenario.mjs';
import {createHash} from 'node:crypto';
import {readFile} from 'node:fs/promises';
import {savedProject} from './project-helpers.mjs';

async function hoverValue(page, text) {
  const position=await page.getByRole('textbox',{name:'Tower source'}).evaluate((editor, text)=>{
    const walker=document.createTreeWalker(editor,NodeFilter.SHOW_TEXT);let node;
    while(walker.nextNode())if(walker.currentNode.textContent.includes(text))node=walker.currentNode;
    const at=node.textContent.lastIndexOf(text),range=document.createRange();
    range.setStart(node,at);range.setEnd(node,at+text.length);const box=range.getBoundingClientRect();
    return {x:box.x+box.width/2,y:box.y+box.height/2};
  }, text);
  await page.mouse.move(position.x,position.y);
}

async function runWorkbench(entry, scenario, page, info) {
  let available, cdp, targetInfo, recipe, recipePath, expected;
  const setting = page.getByLabel('Build workers', {exact:true});
  const buildWorkers = async () => (await cdp.send('Target.getTargets')).targetInfos.filter(target =>
    target.browserContextId === targetInfo.browserContextId && target.type === 'worker' && target.url.endsWith('/compiler-build-worker.js')).length;
  try {
    await scenario(entry, {
      ...editorOperations(page, info), ...pageObservations(page),
      'document.documentElement.scrollWidth': () => page.evaluate(() => document.documentElement.scrollWidth <= innerWidth),
      'el.clientHeight': () => page.locator('#file-tree').evaluate(el => el.clientHeight),
      buildWorkersSetting: () => setting,
      'build workers': value => setting.selectOption(value),
      'remember concurrency': async () => { available = await page.evaluate(() => navigator.hardwareConcurrency || 1); },
      'open target session': async () => {
        cdp = await page.context().newCDPSession(page);
        ({targetInfo} = await cdp.send('Target.getTargetInfo'));
      },
      'detach target session': async () => { await cdp.detach(); cdp = undefined; },
      'saved active source': async () => {
        const project = await savedProject(page);
        return project.files.find(file => file.path === project.active).text;
      },
      'saved file': async path => (await savedProject(page)).files.find(file => file.path === path).text,
      'read recipe file': async path => {
        const root = new URL('../../../',import.meta.url);
        const recipeDir = process.env.TOWER_TEST_COMPILER_PROJECT || 'playground/dist/compiler';
        const recipeFile = new URL(`${recipeDir.replace(/\/$/, '')}/project.json`, root);
        recipe = JSON.parse(await readFile(recipeFile, 'utf8'));
        recipePath = path;
        return recipe.files.find(file => file.path === path).text;
      },
      'expected recipe edit': edited => {
        expected = recipe.files.map(({path, text}) => ({path, text:path === recipePath ? edited : text}));
      },
      'capture next build submission': () => page.evaluate(() => {
    const RealWorker = window.Worker;
    window.Worker = class extends RealWorker {
      constructor(url, options) {
        super(url, options);
        if (new URL(url, document.baseURI).href !== new URL('./compiler-build-worker.js', document.baseURI).href) return;
        window.Worker = RealWorker;
        const post = this.postMessage.bind(this);
        this.postMessage = (message, ...args) => {
          post(message, ...args);
          if (Array.isArray(message?.files)) {
            window.postedCompilerFiles = message.files.map(({path,text}) => ({path,text}));
            delete this.postMessage;
          }
        };
      }
    };
  }),
      'hover last text': text => hoverValue(page, text),
    }, {
      buildWorkers: () => ({actual:buildWorkers, reference:1 + Math.min(4, available)}),
      'receipt.actual': async () => {
        const submission = await page.waitForFunction(() => window.postedCompilerFiles, null, {timeout:30000});
        const actual = await submission.jsonValue();
        const digest = files => createHash('sha256').update(JSON.stringify(files)).digest('hex');
        const summary = files => ({paths:files.length, sha256:digest(files)});
        const receipt = {expected:summary(expected), actual:summary(actual)};
        if (receipt.expected.sha256 !== receipt.actual.sha256) {
          const index = expected.findIndex((f,i) => f.path !== actual[i]?.path || f.text !== actual[i]?.text);
          const at = index === -1 ? expected.length : index;
          receipt.firstDifference = {index:at, expectedPath:expected[at]?.path, actualPath:actual[at]?.path,
            field:expected[at]?.path === actual[at]?.path ? 'text' : 'path'};
        }
        await info.attach('compiler-build-submission',{body:JSON.stringify(receipt),contentType:'application/json'});
        return {actual:receipt.actual, reference:receipt.expected, message:'Posted compiler sources: '+JSON.stringify(receipt)};
      },
    });
  } finally { if (cdp) await cdp.detach(); }
}

async function runObjectReuse(scenario, page) {
  let shadowPath, shadowText, receipt, units, stockLLVM, stockHashes;
  try {
    await scenario('compiler_project_object_reuse', {
      'load build recipe': async url => {
        units = await page.evaluate(async url => {
          const recipe = await fetch(url).then(response => response.json());
          window.buildState = {recipe, buffers:[]};
          return recipe.units.length;
        }, url);
      },
      'shadow path': path => { shadowPath = path; },
      'shadow fixture': path => { shadowText = readSource(path); },
      'post build': options => page.evaluate(({options, shadowPath, shadowText}) => {
        const state = window.buildState;
        const {revision, ...request} = options;
        if (revision) {
          request.compiler = {...state.result.modules, revision};
          request.stockLLVM = state.stockLLVM;
        }
        const files = shadowPath ? [...state.recipe.files, {path:shadowPath, text:shadowText}] : state.recipe.files;
        const worker = state.worker = new Worker('./compiler-build-worker.js', {type:'module'});
        state.reply = new Promise(resolve => {
          worker.onerror = event => resolve({transportError:event.message});
          worker.onmessageerror = () => resolve({transportError:'Cannot read compiler Build reply'});
          worker.onmessage = ({data}) => { if (data.id === 1 && !data.phase) resolve(data); };
        });
        worker.postMessage({id:1, files, ...request, retained:state.retained}, state.buffers);
        state.bytesAfterPost = state.buffers.reduce((sum, buffer) => sum + buffer.byteLength, 0);
      }, {options:JSON.parse(options), shadowPath, shadowText}),
      'bytes after postMessage': () => page.evaluate(() => window.buildState.bytesAfterPost),
      'receive build': async () => {
        receipt = await page.evaluate(async () => {
          const state = window.buildState;
          const result = state.result = await state.reply;
          state.worker.terminate();
          state.worker = null;
          state.buffers = [];
          state.retained = undefined;
          if (result.transportError) throw new Error(result.transportError);
          return {error:result.error, published:!!(result.retained || result.modules),
            stock:result.packagedGeneratorHash, generation:!result.error && result.stats && {workers:result.stats.workers,
              hits:result.stats.objectHits, compiles:result.stats.timings.length, hashes:result.hashes}};
        });
      },
      'require successful build': () => { if (receipt.error) throw new Error(receipt.error); },
      'remember stock compiler': async () => {
        stockLLVM = receipt.stock;
        stockHashes = receipt.generation.hashes;
        await page.evaluate(hash => { window.buildState.stockLLVM = hash; }, stockLLVM);
      },
      workers: () => receipt.generation.workers,
      'receipt fields': () => Object.keys(receipt.generation).sort(),
      'build error': () => receipt.error,
      published: () => receipt.published,
    }, {
      'converged objects': () => page.evaluate(() => {
        const state = window.buildState;
        const retained = state.retained = state.result.retained;
        const buffers = state.buffers = Array.from(retained?.objects ?? [], object => object?.buffer);
        return {actual:buffers.length, present:!!retained, units:state.recipe.units.length,
          smallest:buffers.reduce((size, buffer) => Math.min(size, buffer?.byteLength ?? 0), Number.MAX_SAFE_INTEGER)};
      }),
      'stock LLVM': () => ({actual:stockLLVM, reference:stockHashes.llvm}),
      'cache hits': () => ({actual:receipt.generation.hits, reference:units}),
      'compiled units': () => ({actual:receipt.generation.compiles, reference:units}),
      hashes: () => ({actual:receipt.generation.hashes, reference:stockHashes}),
    });
  } finally { await page.evaluate(() => window.buildState?.worker?.terminate()); }
}

test('compiler sources, migration comments, cancellation and persistence are available', async ({scenario, page}, info) => {
  test.setTimeout(120000);
  await runWorkbench("compiler_project_project", scenario, page, info);
});

test('browser rebuild activates edited compiler behavior and reset recovers the original', async ({scenario, page}, info) => {
  test.skip(info.project.name !== 'desktop','Full successor builds also run through the portable host test; mobile checks UI/cancellation.');
  test.setTimeout(600000);
  await runWorkbench("compiler_project_activate", scenario, page, info);
});

test('editable compiler reuses a converged object set and rejects a new shadowing import', async ({scenario, page}, info) => {
  test.skip(info.project.name !== 'desktop','Full compiler generation runs on desktop.');
  test.setTimeout(1200000);
  await runObjectReuse(scenario, page);
});
