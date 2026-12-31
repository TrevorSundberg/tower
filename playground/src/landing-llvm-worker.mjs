// LLVM for the landing page. It loads only after the reader picks LLVM or
// edits the syntax listing, and one reactor serves both. The demo compiles
// with Tower's temporal opcode profile and links with the compiled host into
// a replay guest, at -O2 or, with every source operation kept as a step, -O0.
// The guest records a run, and each input edit is a byte splice that it
// repairs. The listing compiles to optimized LLVM IR.
import {getCanonicalSources, loadCompilerWithBuiltins} from './compiler-runtime.mjs';
import {fetchBytes} from './fetch-bytes.mjs';
import {compiledDisplay, linkOpcodeGuest, opcodeHostFile, openOpcodeGuest} from './native-opcode-guest.mjs';
import {splitStreams} from './landing-streams.mjs';

// Dispatches listed per run. A longer run keeps its output but no line marks.
const TraceLimit = 1 << 16;
// Recent demo builds, so Reset and switching engines skip a compile.
const KeptBuilds = 4;
const ListingPath = 'increment.tower';
const ProgressBytes = 1 << 19;

let llvm, host, program;
// Every compile sees the demo files and the listing, so changing the entry
// uploads no module sources again.
const files = new Map();
const builds = new Map(), compiled = new Map();
const project = () => [...files].map(([path, text]) => ({path, text}));

// Download with progress, then decompress like fetchBytes.
async function download(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} returned HTTP ${response.status}`);
  const total = Number(response.headers.get('Content-Length')) || 0, chunks = [];
  let loaded = 0, shown = 0;
  for (const reader = response.body.getReader();;) {
    const {done, value} = await reader.read();
    if (done) break;
    chunks.push(value);
    loaded += value.length;
    if (loaded - shown >= ProgressBytes) { shown = loaded; postMessage({type:'loading', loaded, total}); }
  }
  const bytes = new Uint8Array(await new Blob(chunks).arrayBuffer());
  if (bytes[0] !== 31 || bytes[1] !== 139) return bytes;
  return new Uint8Array(await new Response(new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer());
}

async function open(module) {
  const started = performance.now();
  const [bytes, builtins] = await Promise.all([module ?? download('./tower-llvm.wasm.gz'), getCanonicalSources()]);
  const downloaded = performance.now();
  if (!module) postMessage({type:'starting'});
  const compiler = await loadCompilerWithBuiltins(bytes);
  postMessage({type:'loaded', timings:{downloadMs:downloaded - started, startMs:performance.now() - downloaded}});
  return {compiler, builtins};
}
function start(module) {
  llvm = open(module).catch(error => { llvm = undefined; throw error; });
}

// A reactor that trapped may hold corrupt state, so the next request gets a
// new instance of the compiled module.
function compiling(loaded, action) {
  try { return action(); }
  catch (error) {
    start(loaded.compiler.module);
    return {ok:false, error:'LLVM stopped: ' + (error.message || String(error))};
  }
}

const failure = result => ({ok:false, error:result.error, file:result.errorFile, offset:result.errorOffset});

// The listing's own functions, without the module header and attributes.
function definedFunctions(ir) {
  const lines = [];
  let inside = false;
  for (const line of ir.split('\n')) {
    if (line.startsWith('define ')) { if (lines.length) lines.push(''); inside = true; }
    if (inside) lines.push(line.replace(/ local_unnamed_addr| #\d+(?= \{$)/g, ''));
    if (line === '}') inside = false;
  }
  return lines.join('\n');
}

function listing({compiler, builtins}, text) {
  files.set(ListingPath, text);
  compiler.configureModules({entry:ListingPath, files:project(), library:'.tower', builtins, replaceBuiltins:true});
  const result = compiler.compile(text, {emit:'wasm', optimize:true});
  return result.status === 'error' ? failure(result) : {ok:true, ir:definedFunctions(result.after)};
}

// The compiled temporal host runtime and the math helpers it links with.
function hostObjects() {
  host ??= Promise.all([fetchBytes('./frame-math.o'), fetchBytes(opcodeHostFile('tower.temporal.opcodes.v2'))])
    .catch(error => { host = undefined; throw error; });
  return host;
}

// Compile and link the demo, or reuse a recent build of the same files.
function build({compiler, builtins}, [math, generic], id, entry, sources, optimize) {
  for (const file of sources) files.set(file.path, file.text);
  const key = JSON.stringify([entry, sources, optimize]);
  const cached = builds.get(key);
  let product = cached;
  if (!product) {
    const result = compiler.compileTemporalProject({entry, files:project(), builtins, library:'.tower'},
      files.get(entry), optimize, 'object', undefined, {'frame-math.o':math});
    if (result.status === 'error') return failure(result);
    opcodeHostFile(result.executionProfile);
    product = {binary:linkOpcodeGuest(compiler, result.object, generic, math), sourceMap:result.sourceMap};
  }
  builds.delete(key);
  builds.set(key, product);
  if (builds.size > KeptBuilds) builds.delete(builds.keys().next().value);
  compiled.clear();
  compiled.set(id, product);
  return {ok:true, cached:!!cached};
}

// Source spans that ran, per project file, as UTF-8 byte ranges.
function executedSpans(dispatch) {
  const spans = {};
  for (const {span} of dispatch) {
    if (!span?.file || span.end <= span.start) continue;
    (spans[span.file] ??= new Map()).set(span.start + ':' + span.end, [span.start, span.end]);
  }
  return Object.fromEntries(Object.entries(spans).map(([file, ranges]) => [file, [...ranges.values()]]));
}

async function load(revision, product) {
  const guest = await openOpcodeGuest(product.binary, product.sourceMap);
  program?.guest?.close();
  program = {revision, guest};
}

// The compiled host refused the repair and kept the accepted run.
const Refused = /^Cannot repair compiled guest · /;

// Record the program, or repair the accepted run after a byte splice of its
// input. A run that traps is still the base for the next edit. A refused
// repair keeps the accepted run and reports the error. Only an explicit
// program load can start a new recording after the host stops.
function run(id, stdin, edit) {
  const {guest, view:previous} = program;
  if (!guest) throw Error('The compiled temporal host stopped. Reload the program to start a new session.');
  const started = performance.now();
  try {
    const candidate = previous ? guest.prepare(previous.id, id, stdin, edit?.base === previous.id ? edit : undefined, TraceLimit)
      : guest.record(id, stdin, TraceLimit, false);
    const ms = performance.now() - started;
    const {view, reply} = compiledDisplay(guest, candidate, previous, id, program.revision);
    if (previous) guest.accept(id);
    program.view = view;
    const {stdout, stderr, changes} = splitStreams(reply.result.output, reply.stream.effects, reply.stream.outputChanges);
    const {executed, occurrences} = candidate.stats;
    // A compiled trap has no source span.
    return {stdout, stderr, outputChanges:changes, ms, ran:executed, reused:occurrences - executed,
      traceOmitted:executed - candidate.dispatch.length, spans:executedSpans(candidate.dispatch),
      stopped:reply.result.status === 'error' ? {message:reply.result.error} : undefined};
  } catch (error) {
    if (!previous || !error.kept) {
      guest.close();
      program.guest = undefined;
    }
    throw error;
  }
}

async function receive(data) {
  if (!llvm) start();
  const loaded = await llvm;
  const started = performance.now();
  if (data.type === 'listing') {
    const result = compiling(loaded, () => listing(loaded, data.text));
    postMessage({type:'listing', id:data.id, ms:performance.now() - started, ...result});
    return;
  }
  if (data.type === 'compile') {
    const objects = await hostObjects();
    const result = compiling(loaded, () => build(loaded, objects, data.id, data.entry, data.files, data.optimize !== false));
    postMessage({type:'compiled', id:data.id, revision:data.revision, ms:performance.now() - started, ...result});
    return;
  }
  // A failed run or load leaves the previous program and its accepted input.
  let failure = 'load';
  try {
    if (data.type === 'load') {
      const product = compiled.get(data.compile);
      if (!product) throw new Error('This LLVM build was replaced. Edit the code to compile it again.');
      await load(data.program, product);
    } else if (data.program !== program?.revision) return;
    failure = program.view ? 'refused' : 'stopped';
    const receipt = run(data.id, data.stdin, data.type === 'run' ? data.edit : undefined);
    postMessage({type:'receipt', program:data.program, id:data.id, receipt});
  } catch (error) {
    const message = error.message || String(error);
    if (failure === 'refused' && !error.kept) failure = 'stopped';
    postMessage({type:'run-error', program:data.program, id:data.id, failure, message:message.replace(Refused, '')});
  }
}

// Requests run in order. A compile or listing request that a newer one of
// the same kind replaced is skipped, since its result could only be stale.
const latest = {};
let queue = Promise.resolve();
self.onmessage = ({data}) => {
  latest[data.type] = data.id;
  queue = queue.then(async () => {
    await new Promise(resolve => setTimeout(resolve, 0));
    if ((data.type === 'compile' || data.type === 'listing') && latest[data.type] !== data.id) return;
    try { await receive(data); }
    catch (error) { postMessage({type:'error', request:data.type, id:data.id, message:error.message || String(error)}); }
  });
};
