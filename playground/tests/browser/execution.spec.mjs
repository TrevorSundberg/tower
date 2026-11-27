import {readSource} from './read_source.mjs';
import {outputText} from './output-text.mjs';
import {savedSource, setSource} from './project-helpers.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {editorOperations, pageObservations} from './editor_scenario.mjs';

async function runExecution(entry, scenario, page, info) {
  const executionWorkers = () => page.workers().filter(worker => worker.url().includes('execution-worker'));
  let workers, frontends, obsolete, workerIndex = -1, warmed, release, source;
  let size, bounds, panelIndex, panel;
  await scenario(entry, {
    ...editorOperations(page, info),
    ...pageObservations(page),
    'remember source': async () => { source = await savedSource(page); },
    source: () => source,
    'append fixture to remembered source': path => setSource(page, source + readSource(path)),
    'type slowly': text => page.keyboard.type(text, {delay:70}),
    'hold backend requests': () => page.evaluate(() => {
      const post = Worker.prototype.postMessage, pending = [];
      Worker.prototype.postMessage = function(data,...args) {
        if (data.backend) pending.push(() => post.call(this,data,...args));
        else return post.call(this,data,...args);
      };
      window.releaseExecutionRequests = () => {
        Worker.prototype.postMessage = post;
        for (const send of pending) send();
      };
    }),
    'release backend requests': () => page.evaluate(() => window.releaseExecutionRequests()),
    'monitor UI thread': () => page.evaluate(() => {
      WebAssembly.compile = WebAssembly.instantiate = () => { throw new Error('WASM ran on the UI thread'); };
      window.__ticks = 0; setInterval(() => ++window.__ticks, 10);
    }),
    __ticks: () => page.evaluate(() => window.__ticks),
    'scroll output': id => page.locator('#' + id).scrollIntoViewIfNeeded(),
    'first output keyword': id => page.locator('#' + id + ' .tw-keyword').first(),
    'output length': async id => (await outputText(page, id)).length,
    'viewport dimensions': async dimensions => {
      const [width, height] = dimensions.split('x').map(Number);
      size = {width, height};
      await page.setViewportSize(size);
    },
    'sample page bounds': async () => { panelIndex = 0; bounds = await page.evaluate(() => ({
      width: innerWidth, height: innerHeight, scrollWidth: document.documentElement.scrollWidth,
      scrollHeight: document.documentElement.scrollHeight,
      panels: ['.app-header','.source-panel','.inspector-panel','.execution-panel','.statusbar','#execute'].map(selector => {
        const r = document.querySelector(selector).getBoundingClientRect();
        return { selector, x:r.x, y:r.y, right:r.right, bottom:r.bottom, height:r.height };
      }),
    })); },
    'panel count': () => bounds.panels.length,
    'next panel': () => { panel = bounds.panels[panelIndex++]; },
    'compact screenshot': dimensions => page.screenshot({path:'../build/playground-compact-' + dimensions + '.png'}),
    'document.documentElement.scrollHeight': () => page.evaluate(() => document.documentElement.scrollHeight <= innerHeight),
    'remember execution workers': () => { workers = executionWorkers(); },
    workers: () => workers,
    'worker count': () => workers.length,
    'rewind workers': () => { workerIndex = -1; },
    'next worker': () => { ++workerIndex; },
    'record worker frontends': async () => {
      for (const worker of workers) await worker.evaluate(() => {
        self.__frontendMessages = [];
        const post = self.postMessage.bind(self);
        self.postMessage = (data,...args) => {
          if (data.foundation !== undefined) self.__frontendMessages.push({backend:data.backend,shared:data.timings.frontendShared === true});
          return post(data,...args);
        };
      });
    },
    'read worker frontends': async () => {
      frontends = (await Promise.all(workers.map(worker => worker.evaluate(() => self.__frontendMessages)))).flat();
    },
    frontends: () => [...new Set(frontends.filter(item => !item.shared).map(item => item.backend))],
    'shared frontend backends': () => [...new Set(frontends.filter(item => item.shared).map(item => item.backend))].sort(),
    option: () => page.getByRole('option').filter({hasText:'print'}),
    'hold first ready replies': async () => {
      for (const worker of workers) await worker.evaluate(() => {
        const send=self.postMessage.bind(self);
        self.__readyIds=[]; self.__executedIds=[];
        self.postMessage=(data,...args)=>{
          if(data.phase?.startsWith('Executing'))self.__executedIds.push(data.id);
          if(data.ready){
            self.__readyIds.push(data.id);
            if(self.__readyIds.length===1){self.__sendHeldReady=()=>send(data,...args);return;}
          }
          send(data,...args);
        };
      });
    },
    '__readyIds.length': () => () => workers[workerIndex].evaluate(() => self.__readyIds.length),
    'remember obsolete ids': async () => { obsolete = await Promise.all(workers.map(w => w.evaluate(() => self.__readyIds[0]))); },
    'send held replies': () => Promise.all(workers.map(w => w.evaluate(() => self.__sendHeldReady()))),
    'hold route': pattern => {
      const gate = new Promise(resolve => { release = resolve; });
      return page.route(pattern, async route => { await gate; await route.continue().catch(() => {}); });
    },
    'release route': pattern => { release(); return page.unroute(pattern); },
    'seed syntax document': foundation => page.addInitScript(source=>{
      localStorage.removeItem('tower-project-migrated-v1');localStorage.setItem('tower-playground-document-v1',JSON.stringify({source,filename:'foundation.tower',module:'foundation'}));
      localStorage.setItem('tower-auto-execute-v1','true');
      localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:false,x86:false,arm:false}));
    },foundation),
    'getEntriesByName.length': () => () => page.evaluate(() => performance.getEntriesByName('tower-llvm-warm').length),
    'remember warm worker': () => { warmed = executionWorkers()[0]; },
  }, {
    'same execution workers': () => ({actual:executionWorkers(), reference:workers}),
    'all workers': () => ({actual:page.workers(), reference:warmed}),
    __executedIds: async () => ({actual:await workers[workerIndex].evaluate(() => self.__executedIds), reference:obsolete[workerIndex]}),
    'bounds.scrollWidth': () => ({actual:bounds.scrollWidth, reference:size.width}),
    'bounds.scrollHeight': () => ({actual:bounds.scrollHeight, reference:size.height}),
    ...Object.fromEntries(['x','y','height','right','bottom'].map(field => ['panel.' + field, () => ({
      actual:panel[field], message:panel.selector, reference:field === 'right' ? size.width+1 : size.height+1,
    })])),
  });
}

test.beforeEach(async ({ page }) => {
  await page.goto('/'); await waitForPlaygroundReady(page);
});

test('initializer inference shows explicit checked types and clear dependency errors', async ({scenario, page}, info) => {
  await runExecution("execution_inference", scenario, page, info);
});

test('replacement errors explain the required syntax inline and recover after correction', async ({scenario, page}, info) => {
  await runExecution("execution_replacement_error", scenario, page, info);
});

test('extra semicolons have concise context and increment demonstrates both returned values', async ({scenario, page}, info) => {
  await runExecution("execution_increment", scenario, page, info);
});

test('infinite execution stays responsive, cancels, and rejects results after edits', async ({scenario, page}, info) => {
  await runExecution("execution_cancellation", scenario, page, info);
});

test('compile and runtime errors appear inline and clear after editing', async ({scenario, page}, info) => {
  await runExecution("execution_inline_errors", scenario, page, info);
});

test('cancellation also stops compilation and loading', async ({scenario, page}, info) => {
  await runExecution("execution_compile_cancellation", scenario, page, info);
});

test('auto execution follows edits, waits for valid syntax, and recovers from infinite programs', async ({scenario, page}, info) => {
  await runExecution("execution_automatic", scenario, page, info);
});

test('auto execution can be disabled, persisted and enabled again', async ({scenario, page}, info) => {
  await runExecution("execution_auto_preference", scenario, page, info);
});

test('workspace fits the viewport with output, instructions and errors', async ({scenario, page}, info) => {
  await runExecution("execution_viewport", scenario, page, info);
});

test('functions compile and execute off the UI thread with matching backends', async ({scenario, page, request}, info) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  await runExecution("execution_functions", scenario, page, info);
});

test('projects and edits reuse idle execution workers with replaced environments', async ({scenario, page, request}, info) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  await runExecution("execution_workers", scenario, page, info);
});

test('superseded compilation cannot execute while waiting for its UI permit', async ({scenario, page}, info) => {
  await runExecution("execution_permit", scenario, page, info);
});

test('LLVM infinite execution cancels on edits and traps remain inline', async ({scenario, page, request}, info) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  await runExecution("execution_llvm_cancel", scenario, page, info);
});

test('LLVM loading can be cancelled without obsolete results replacing a new run', async ({scenario, page, request}, info) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  await runExecution("execution_llvm_load", scenario, page, info);
});

test('LLVM warms on a syntax-only document and the first program reuses that worker', async ({scenario, page, request}, info) => {
  test.skip(!(await (await request.get('/capabilities.json')).json()).llvm);
  await runExecution("execution_llvm_warm", scenario, page, info);
});
