// Bounded browser/OS boundary diagnostic. Does not alter the shared release gate.
import http from 'node:http';
import {once} from 'node:events';
import path from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {readFile, writeFile, open} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {execFileSync} from 'node:child_process';
import {openBrowserChecks} from './browser_workers.mjs';
import {chromium} from '@playwright/test';

const [mode, workPath, reportPath, frozenSource] = process.argv.slice(2);
const usage = 'Usage: diagnose-worker-retirement.mjs no-wasm|tower|tower-direct WORK.wasm REPORT.json [FROZEN_SOURCE_ROOT]';
if (!mode || !workPath || !reportPath) throw new Error(usage);
const root = fileURLToPath(new URL('../../', import.meta.url));
const sourceRoot = frozenSource ? path.resolve(frozenSource) : root;
const RETIREMENT_MS = 30000, PROBE_MS = 1000, TRIAL_MS = 180000;
const tracePath = process.env.TOWER_WORKER_TRACE;
const TRACE_BUFFER_KIB = 4096, TRACE_FILE_BYTES = 16*1024*1024, TRACE_FLUSH_MS = 5000;
const hash = bytes => createHash('sha256').update(bytes).digest('hex');
let work;
const report = {mode, sourceRoot, launch:{headless:true},
  retirementBudgetMilliseconds:RETIREMENT_MS, sourceHashes:{}, events:[], passed:false};
const record = (event, details = {}) => report.events.push({event,
  at:performance.timeOrigin+performance.now(), ...details});
const headers = {'Cross-Origin-Opener-Policy':'same-origin', 'Cross-Origin-Embedder-Policy':'require-corp', 'Cache-Control':'no-store'};
const server = http.createServer(async (request, response) => {
  try {
    const pathname = new URL(request.url, 'http://localhost').pathname;
    let bytes, type;
    if (request.method === 'POST' && pathname === '/worker-phase') {
      bytes = JSON.stringify(await checks.nextPhase(request)); type = 'application/json';
    } else if (pathname === '/') { bytes = '<!doctype html><title>Worker retirement boundary</title>'; type = 'text/html'; }
    else if (pathname === '/work.wasm') { bytes = work; type = 'application/wasm'; }
    else if (/^\/playground\/(?:src|tests)\/[a-z0-9_-]+\.mjs$/.test(pathname)) {
      const transportRoot = pathname.endsWith('/worker_retirement_boundary.mjs') ? root : sourceRoot;
      bytes = await readFile(path.join(transportRoot, pathname.slice(1)));
      report.sourceHashes[pathname] = hash(bytes); type = 'text/javascript';
    } else { response.writeHead(404, headers).end(); return; }
    response.writeHead(200, {...headers, 'Content-Type':type}).end(bytes);
  } catch (error) { response.writeHead(500, headers).end(error.message); }
});
let checks, browser, diagnosticPage, deadline, workers = [], live = [];
let traceSession, traceFile, traceStarted = false, traceComplete;
let start = performance.now();
const bounded = async (promise, milliseconds) => {
  let timer;
  try { return await Promise.race([promise, new Promise((_, reject) => {
    timer = setTimeout(() => reject(new Error('Observation deadline expired')), Math.max(0, milliseconds));
  })]); } finally { clearTimeout(timer); }
};
const traceError = (phase, error) => {
  report.trace.errors.push({phase, error:error.stack || error.message});
  process.exitCode = 1;
};
async function startTrace(page) {
  if (!tracePath) return;
  const requestedCategories = ['blink.worker', 'devtools.timeline',
    'disabled-by-default-devtools.timeline', 'toplevel'];
  report.trace = {path:path.resolve(tracePath), session:'page', requestedCategories, bufferKiB:TRACE_BUFFER_KIB,
    fileLimitBytes:TRACE_FILE_BYTES, flushBudgetMilliseconds:TRACE_FLUSH_MS,
    bytes:0, complete:false, errors:[]};
  const startDeadline = performance.now()+TRACE_FLUSH_MS;
  const send = (method, params) => bounded(traceSession.send(method, params), startDeadline-performance.now());
  try {
    // Never replace a prior failure trace. Open before enabling browser capture.
    traceFile = await open(tracePath, 'wx');
    // Use the page tracing endpoint, as Playwright's page-scoped Chromium
    // tracing does, before this page creates any worker. The separately
    // attached browser target may acknowledge commands without a trace stream.
    traceSession = await page.context().newCDPSession(page);
    report.trace.availableCategories = (await send('Tracing.getCategories')).categories;
    // Enumeration can be empty before any renderer exists. It is an inventory,
    // not an admission contract; only returned events establish observation.
    report.trace.unadvertisedCategories = requestedCategories.filter(category => !report.trace.availableCategories.includes(category));
    traceComplete = new Promise(resolve => traceSession.once('Tracing.tracingComplete', resolve));
    traceSession.on('Tracing.bufferUsage', data => { report.trace.lastBufferUsage = data; });
    traceStarted = true; // Also attempt stop if the start reply times out.
    await send('Tracing.start', {transferMode:'ReturnAsStream', streamFormat:'json',
      bufferUsageReportingInterval:1000, traceConfig:{recordMode:'recordUntilFull',
        traceBufferSizeInKb:TRACE_BUFFER_KIB, includedCategories:requestedCategories}});
    record('trace.started');
    // Bracket a native trace marker with the existing external clock; do not
    // assume trace microseconds and epoch milliseconds share an origin.
    report.trace.clockSyncId = 'tower-worker-retirement';
    record('trace.clock-sync.begin', {syncId:report.trace.clockSyncId});
    await send('Tracing.recordClockSyncMarker', {syncId:report.trace.clockSyncId});
    record('trace.clock-sync.end', {syncId:report.trace.clockSyncId});
  } catch (error) { traceError('start', error); }
}
async function stopTrace() {
  if (!report.trace) return;
  let stream;
  const flushDeadline = performance.now()+TRACE_FLUSH_MS;
  const send = (method, params) => bounded(traceSession.send(method, params), flushDeadline-performance.now());
  try {
    if (!traceStarted) return;
    record('trace.stop.begin');
    await send('Tracing.end');
    record('trace.stop.acknowledged');
    const completed = await bounded(traceComplete, flushDeadline-performance.now());
    record('trace.stream.ready');
    report.trace.dataLossOccurred = completed.dataLossOccurred;
    stream = completed.stream;
    if (!stream) throw new Error('Chromium returned no trace stream');
    while (true) {
      const chunk = await send('IO.read', {handle:stream, size:65536});
      const bytes = Buffer.from(chunk.data, chunk.base64Encoded ? 'base64' : 'utf8');
      if (report.trace.bytes+bytes.length > TRACE_FILE_BYTES)
        throw new Error('Trace exceeds file limit; retained file is incomplete');
      await traceFile.writeFile(bytes);
      report.trace.bytes += bytes.length;
      if (chunk.eof) break;
    }
    await traceFile.close(); traceFile = undefined;
    report.trace.sha256 = hash(await readFile(tracePath));
    const {traceEvents, metadata} = JSON.parse(await readFile(tracePath, 'utf8'));
    report.trace.clockCorrelation = checks.clockCorrelation(traceEvents, report.trace.clockSyncId,
      report.events, metadata?.['clock-domain']);
    // Preserve browser-provided fullness/loss counters rather than treating
    // JSON size or an absent periodic bufferUsage event as native occupancy.
    report.trace.bufferStatistics = metadata?.trace_processor_stats?.traced_buf ?? null;
    const counts = new Map();
    for (const event of traceEvents) {
      const key = JSON.stringify([event.cat || '', event.name]);
      counts.set(key, (counts.get(key) || 0)+1);
    }
    report.trace.eventCounts = [...counts].map(([key, count]) => {
      const [category, name] = JSON.parse(key); return {category, name, count};
    });
    checks.run('trace_loss', completed);
    report.trace.complete = true;
    record('trace.stop.saved');
  } catch (error) { traceError('stop', error); }
  finally {
    if (stream) await send('IO.close', {handle:stream}).catch(error => traceError('stream-close', error));
    if (traceFile) await traceFile.close().catch(error => traceError('file-close', error));
  }
}
const invalidMode = new Error(usage);
async function observe() {
  checks = await openBrowserChecks();
  report.assertionCompilerSHA256 = checks.sha256;
  const plan = {mode, frozen:Boolean(frozenSource), fixtures:[]};
  checks.run('retirement_plan', plan);
  if (!plan.trial) throw invalidMode;
  const {capacity, pageOwned, direct} = plan.trial;
  report.capacity = capacity;
  report.childWorkerOwner = pageOwned ? 'page' : 'coordinator';
  const coordinatorPath = direct ? '/playground/tests/shared_compiler_worker.mjs' :
    pageOwned ? '/playground/tests/worker_retirement_group.mjs' : '/playground/tests/worker_retirement_boundary.mjs?mode='+mode;
  const isCoordinator = entry => entry.url.endsWith(coordinatorPath);
  work = await readFile(workPath);
  report.workSHA256 = hash(work);
  let payload = {};
  if (frozenSource) {
    const {files, builtins} = await import(pathToFileURL(path.join(sourceRoot, 'playground/tests/compiler-fixtures.mjs')));
    const fixtures = await Promise.all(plan.fixtures.map(async ({directory, name}) =>
      ({name, source:await readFile(path.join(sourceRoot, directory, name+'.tower'), 'utf8'), output:'0\n'})));
    payload = {files, builtins, fixtures};
    report.resourceSHA256 = hash(JSON.stringify({files, builtins}));
    report.payloadBytes = Buffer.byteLength(JSON.stringify(payload));
  }
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  start = performance.now();
  browser = await chromium.launch(report.launch);
  report.browser = browser.version();
  const discovery = await browser.newBrowserCDPSession();
  const known = new Map();
  discovery.on('Target.targetCreated', ({targetInfo}) => {
    known.set(targetInfo.targetId, targetInfo);
    if (targetInfo.type === 'worker') record('cdp.created', {target:targetInfo});
  });
  discovery.on('Target.targetDestroyed', ({targetId}) => {
    if (known.get(targetId)?.type === 'worker') record('cdp.destroyed', {targetId});
    known.delete(targetId);
  });
  await discovery.send('Target.setDiscoverTargets', {discover:true});
  const context = await browser.newContext(), page = await context.newPage();
  diagnosticPage = page;
  page.on('worker', worker => {
    const entry = {worker, ordinal:workers.length, url:worker.url(), closed:false};
    record('playwright.created', {ordinal:entry.ordinal, url:entry.url});
    entry.finished = new Promise(resolve => worker.once('close', () => {
      entry.closed = true; record('playwright.closed', {ordinal:entry.ordinal, url:entry.url}); resolve();
    }));
    workers.push(entry);
  });
  page.on('pageerror', error => record('page.error', {error:error.message}));
  await page.goto('http://127.0.0.1:'+server.address().port);
  report.host = await page.evaluate(() => ({userAgent:navigator.userAgent,
    hardwareConcurrency:navigator.hardwareConcurrency, isolated:crossOriginIsolated}));
  checks.run('isolation', report.host);
  // Bind tracing after navigation settles, before any worker is created.
  await startTrace(page);
  await page.exposeFunction('joinBoundaryChildren', async () => {
    deadline = performance.now()+RETIREMENT_MS;
    const children = workers.filter(entry => !isCoordinator(entry));
    report.joinedChildren = children.length;
    record('children.join.begin');
    await bounded(Promise.all(children.map(entry => entry.finished)), deadline-performance.now());
    record('children.join.closed');
  });
  report.result = await page.evaluate(async ({direct, capacity, trialMS, payload, pageOwned, coordinatorPath}) => {
    const events = [], record = (event, details = {}) => events.push({event,
      at:performance.timeOrigin+performance.now(), ...details});
    // One coordinator-owned scalar observed atomically by its parent. It proves
    // reaching the reply's microtask checkpoint, not native child-thread join.
    const retireCheckpoint = new Int32Array(new SharedArrayBuffer(Int32Array.BYTES_PER_ELEMENT));
    const worker = pageOwned
      ? (await import('/playground/src/compiler-worker-group.mjs')).createCompilerWorker(coordinatorPath, {type:'module', capacity})
      : new Worker(coordinatorPath, {type:'module'});
    const checkpoint = () => direct ? null : Atomics.load(retireCheckpoint, 0);
    const terminate = () => {
      record('parent.terminate.call', {retireCheckpoint:checkpoint()});
      const result = worker.terminate();
      record('parent.terminate.return', {returnType:typeof result, retireCheckpoint:checkpoint()});
    };
    let result;
    window.boundaryProbeAfterTermination = () => {
      record('parent.post-after-terminate'); worker.postMessage({probe:'after-terminate'});
    };
    window.boundaryEvents = events;
    window.boundaryCheckpoint = checkpoint;
    const start = () => {
      record('parent.start-probe.sent');
      worker.postMessage({probe:'start', retireCheckpoint:retireCheckpoint.buffer});
    };
    return new Promise((resolve, reject) => {
      const timer = setTimeout(() => { terminate(); reject(new Error('Boundary trial exceeded180 seconds')); }, trialMS);
      worker.onerror = event => { clearTimeout(timer); terminate(); reject(new Error(event.message)); };
      worker.onmessage = ({data}) => {
        if (data.boundary) { events.push({...data.boundary, receivedAt:performance.timeOrigin+performance.now()}); return; }
        if (data.boundaryReady) {
          start(); return;
        }
        if (data.probe) record('parent.probe.received', {probe:data.probe});
        if (data.probe === 'start') { worker.postMessage({mode:'pool', capacity, ...payload}); return; }
        if (data.probe === 'retire') {
          clearTimeout(timer); terminate(); resolve({fixture:result}); return;
        }
        if (data.error) { clearTimeout(timer); terminate(); reject(new Error(data.error)); return; }
        if (data.result) {
          result = data.result; record('parent.result.received');
          window.joinBoundaryChildren().then(() => {
            record('parent.retire-probe.sent'); worker.postMessage({probe:'retire'});
          }, error => { clearTimeout(timer); terminate(); reject(error); });
        }
      };
      if (direct) start();
    });
  }, {direct, capacity, trialMS:TRIAL_MS, payload, pageOwned, coordinatorPath});
  const cdp = await context.newCDPSession(page);
  const {targetInfo} = await cdp.send('Target.getTargetInfo');
  let probed = false;
  do {
    live = (await discovery.send('Target.getTargets')).targetInfos.filter(target =>
      target.browserContextId === targetInfo.browserContextId && target.type === 'worker');
    if (live.length && !probed && deadline-performance.now() < RETIREMENT_MS-PROBE_MS) {
      probed = true;
      await page.evaluate(() => window.boundaryProbeAfterTermination());
      const coordinator = workers.find(isCoordinator);
      report.postTerminateEvaluation = await bounded(coordinator.worker.evaluate(() => ({alive:true, url:location.href}))
        .then(value => ({value}), error => ({error:error.message})), Math.min(PROBE_MS, deadline-performance.now()))
        .catch(error => ({error:error.message}));
      record('post-terminate.evaluation', report.postTerminateEvaluation);
    }
    if (live.length) await new Promise(resolve => setTimeout(resolve, 25));
  } while (live.length && performance.now()<deadline);
  report.liveTargetsAtDeadline = live;
  report.pageEvents = await page.evaluate(() => window.boundaryEvents);
  report.retireCheckpoint = await page.evaluate(() => window.boundaryCheckpoint());
  // OS thread names are supplementary: they can outlive a destroyed context.
  if (process.platform === 'linux') report.osThreads = execFileSync('/usr/bin/ps',
    ['-eLo','pid,ppid,lwp,stat,comm,wchan:32'], {encoding:'utf8'});
  await bounded(Promise.all(workers.map(entry => entry.finished)), deadline-performance.now());
}

try {
  try { await observe(); }
  catch (error) {
    checks?.cancelPhases();
    if (error === invalidMode) throw error;
    report.error = error.stack || error.message;
    process.exitCode = 1;
  }
  if (!report.pageEvents && diagnosticPage) report.pageEvents = await diagnosticPage.evaluate(() => window.boundaryEvents).catch(() => null);
  report.observedWorkers = workers.map(({ordinal, url, closed}) => ({ordinal, url, closed}));
  report.wallMilliseconds = performance.now()-start;
  // Preserve both timelines before browser teardown, including failed trials.
  await stopTrace();
  if (!report.error) {
    try {
      const pool = report.result.fixture;
      // Frozen coordinators can predate the child-set observation. Those
      // workers checked the set before they sent their pool result.
      const legacy = frozenSource && !Object.hasOwn(pool, 'remainingChildren') ? {legacyPool:true} : {};
      checks.run('lifecycle', {...pool, ...legacy, mode, capacity:report.capacity, ownership:false, joinedChildren:report.joinedChildren,
        browserWorkersObserved:report.observedWorkers.length,
        browserWorkersClosed:report.observedWorkers.filter(worker => worker.closed).length,
        browserWorkersAfterClose:live.length});
      report.passed = true;
    } catch (error) { report.error = error.stack || error.message; process.exitCode = 1; }
  }
  report.retirementPassed = report.passed;
  if (report.trace?.errors.length) report.passed = false;
  await writeFile(reportPath, JSON.stringify(report, null, 2)+'\n');
} finally {
  checks?.close();
  await browser?.close();
  if (server.listening) await new Promise(resolve => server.close(resolve));
}
console.log((report.passed ? 'PASS' : 'FAIL')+' '+mode+' '+reportPath);
