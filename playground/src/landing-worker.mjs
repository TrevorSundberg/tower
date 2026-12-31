// Runner for the landing page. The Tower reactor compiles a mapped Foundation
// program, records its Graph execution and repairs it after a byte splice of
// standard input. This worker forwards splices and reports what ran.
import {loadTower} from './tower-host.mjs';
import {executionSpanProjection} from './foundation-source.mjs';
import {sha256} from './fetch-bytes.mjs';
import {splitStreams} from './landing-streams.mjs';

// Interpreter steps per slice, and the slices a run may take before it stops.
const StepSlice = 1 << 20, StepSlices = 64;
// The most trace events the interpreter records per run (InterpreterTraceLimit).
const TraceLimit = 8192;
let engine, program;

async function fetchOk(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} returned HTTP ${response.status}`);
  return response;
}

async function open() {
  const started = performance.now();
  const [bytes, catalog] = await Promise.all([
    fetchOk('./tower.wasm').then(response => response.arrayBuffer()),
    fetchOk('./landing-demos.json').then(response => response.json()),
  ]);
  if (catalog.version !== 1) throw new Error('Unsupported landing demo catalog');
  // Execution ranges belong to the reactor that formatted the Foundation.
  const engineHash = await sha256(bytes);
  if (engineHash !== catalog.engineHash) throw new Error('landing-demos.json was prepared for a different tower.wasm');
  const module = await WebAssembly.compile(bytes);
  const {builtins} = catalog;
  const tower = await loadTower(module, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, project:{entry:'input.tower', files:[], library:'.tower', builtins, replaceBuiltins:true}});
  const [demo] = catalog.demos;
  load(tower, 1, demo);
  return {tower, engineHash, packaged:demo, demo:{entry:demo.entry, files:demo.files, stdin:demo.stdin},
    timings:{totalMs:performance.now() - started}};
}

// Replace the running program. Spans are projected through the Foundation
// text back to the original project files.
function load(tower, revision, image) {
  const handle = tower.compile(image.foundation, {pointerBytes:4});
  const checked = tower.execute(handle, 0);
  if (checked.status === 'error') { tower.destroyExecution(handle); throw new Error(checked.error); }
  const projectSpan = executionSpanProjection([{source:image.foundation, executionRanges:image.executionRanges, sourceMap:image.sourceMap}]);
  const session = tower.openGraphInput(handle, revision, {projectSpan, traceLimit:TraceLimit});
  if (program) tower.destroyExecution(program.handle);
  program = {tower, image, handle, session, revision, displayed:undefined};
}

// Source spans that ran, per project file, as UTF-8 byte ranges.
function executedSpans(trace) {
  const files = {};
  for (const {span} of trace.rows) {
    if (!span?.file || span.end <= span.start) continue;
    (files[span.file] ??= new Map()).set(span.start + ':' + span.end, [span.start, span.end]);
  }
  return Object.fromEntries(Object.entries(files).map(([file, spans]) => [file, [...spans.values()]]));
}

// A trap is the run's result. Its row in the recording gives its source span.
function trapped(reply, id) {
  const {trap} = reply.opcodeReceipt;
  if (reply.result.status !== 'error' || !trap) return undefined;
  const [row] = program.session.inspect({sourceRevision:program.revision, displayedStreamId:id, table:'rows', first:trap.occurrence - 1, count:1}).items;
  return {message:reply.result.error, file:row?.source?.file, offset:row?.source?.start};
}

function summarize(reply, ms, stopped) {
  const {stdout, stderr, changes} = splitStreams(reply.result.output, reply.stream.effects, reply.stream.outputChanges);
  // A truncated trace cannot say which lines were remembered.
  return {stdout, stderr, outputChanges:changes, mode:reply.stream.executionMode, ms,
    ran:reply.stream.newSteps, reused:reply.stream.reusedSteps, traceOmitted:reply.trace.omitted ?? 0,
    spans:executedSpans(reply.trace), stopped};
}

// Record the program, or repair the displayed run after a splice of its
// input. A run that traps is still the base for the next edit. If the engine
// refuses a repair, the displayed run stays and the error is reported.
function run(id, stdin, edit) {
  const {session} = program;
  const started = performance.now();
  // A splice must name the displayed revision. Otherwise submit the complete
  // input image and let the recorder compare it with the retained bytes.
  const replacement = edit && program.displayed !== undefined && edit.base === program.displayed ? edit : undefined;
  session.begin(stdin, id, program.displayed, replacement && {base:replacement.base, offset:replacement.offset,
    removed:replacement.removed, text:replacement.text});
  let reply;
  for (let slice = 1; !(reply = session.step(id, StepSlice)); slice++) {
    if (slice === StepSlices) {
      session.discardRunning();
      throw Object.assign(new Error(`The program ran for more than ${StepSlice * StepSlices} steps without finishing`), {stopped:true});
    }
  }
  const ms = performance.now() - started;
  program.displayed = id;
  return summarize(reply, ms, trapped(reply, id));
}

self.onmessage = async ({data}) => {
  let tower, opened;
  try {
    engine ??= open();
    opened = await engine;
    tower = opened.tower;
    if (data.type === 'open') {
      postMessage({type:'ready', demo:opened.demo, engineHash:opened.engineHash, timings:opened.timings});
      return;
    }
  } catch (error) {
    postMessage({type:'error', message:error.message || String(error)});
    return;
  }
  // A failed run or load leaves the previous program and its accepted input.
  // The failure says whether the program did not load, stopped, or had its
  // repair refused.
  let failure = 'load';
  try {
    // A load without an image restores the packaged demo.
    if (data.type === 'load') load(tower, data.program, data.image ?? opened.packaged);
    else if (data.program !== program.revision) return;
    failure = program.displayed === undefined ? 'stopped' : 'refused';
    const receipt = run(data.id, data.stdin, data.type === 'run' ? data.edit : undefined);
    postMessage({type:'receipt', program:data.program, id:data.id, receipt});
  } catch (error) {
    postMessage({type:'run-error', program:data.program, id:data.id,
      failure:error.stopped ? 'stopped' : failure, message:error.message || String(error)});
  }
};
