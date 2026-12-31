// Landing page UI. landing-worker.js runs the program on Tower's interpreter
// and repairs it after each input edit. landing-compiler-worker.js recompiles
// the project when its code changes and runs the syntax listing. LLVM is a
// 13 MB download, so landing-llvm-worker.js starts only when the reader picks
// LLVM or edits the listing. Each read_number call registers a control.
import {byteOffsets} from './offsets.mjs';
import {patience} from './patience.mjs';

const runner = new Worker(new URL('./landing-worker.js', import.meta.url), {type:'module'});
const compiler = new Worker(new URL('./landing-compiler-worker.js', import.meta.url), {type:'module'});
let llvm;
const $ = id => document.getElementById(id);
const encoder = new TextEncoder(), decoder = new TextDecoder();
// io.tower registers a control with this stderr line and reads each answer
// as two digits and a newline.
const InputPrefix = 'input: ', Digits = 2, Lowest = 0, Highest = 10 ** Digits - 1;
const CompileDelayMs = 150;
const HeadlineMs = 4500, FirstHeadlineMs = 2 * HeadlineMs, HeadlineExitMs = 1000;
// A compiled program cannot be interrupted inside its worker, so the page
// stops the LLVM worker when a run takes longer than this.
const LLVMRunLimitMs = 10000;
const Steps = {interpreter:'interpreter steps', llvm:'LLVM steps'};
// Why a run has no result. A refused repair leaves the last run displayed.
const RunFailure = {load:'The program did not load: ', stopped:'The program stopped: ', refused:'Tower could not repair this edit: '};
const ListingPath = 'increment.tower';

// The headline cycles through Tower's features. Hovering holds the current
// one; with reduced motion it stays on the first.
function rotateHeadlines() {
  const lines = [...$('headline').children];
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) return;
  let shown = 0, held = false;
  $('headline').addEventListener('pointerenter', () => { held = true; });
  $('headline').addEventListener('pointerleave', () => { held = false; });
  // The first headline is the demo's subject, so it stays twice as long.
  const next = () => setTimeout(advance, shown === 0 ? FirstHeadlineMs : HeadlineMs);
  const advance = () => {
    if (held || document.hidden) { next(); return; }
    const left = lines[shown];
    left.classList.replace('active', 'leaving');
    setTimeout(() => left.classList.remove('leaving'), HeadlineExitMs);
    shown = (shown + 1) % lines.length;
    lines[shown].classList.add('active');
    next();
  };
  next();
}
rotateHeadlines();

const state = {
  entry:'', files:[], active:'', original:null,
  // Input waits for the engine's first live run.
  live:false,
  program:1, id:0, sentId:0, stdin:'', values:[], labels:[],
  // error is a compile error's line and trap the line where the run stopped.
  // shown says whether the running program has shown a result.
  work:null, ran:null, error:null, trap:null, shown:false,
  // programText is the text revision the running program was compiled from.
  textRevision:0, programText:0, compileId:0, compileTimer:0, compilerReady:false,
  // awaiting is the compile request without a result yet, and compiledNote
  // starts the status line of the program it produced.
  awaiting:0, compiledNote:null,
  // engine runs the current program and chosen is the switch's selection.
  // halted keeps the inputs off until the chosen engine runs the program.
  engine:'interpreter', chosen:'interpreter', compileEngine:'interpreter', halted:false,
  // LLVM -O2 compiles the demo about five times faster than -O0, which keeps
  // a step for every source operation.
  optimize:true,
  // The interpreter's last program: the packaged demo or a compiled image.
  interpreted:{revision:0, image:undefined},
  llvmReady:false, llvmLoad:'', llvmWaiting:0, watchdog:0,
};
const fileOf = path => state.files.find(file => file.path === path);
const projectFiles = () => state.files.map(({path, text}) => ({path, text}));

// Tower reports UTF-8 byte offsets. The page edits UTF-16 text.
const toUnits = (text, spans) => { const units = byteOffsets(text); return spans.map(([from, to, kind]) => [units[from], units[to], kind]); };
function lineStarts(text) {
  const starts = [0];
  for (let i = 0; i < text.length; i++) if (text[i] === '\n') starts.push(i + 1);
  return starts;
}
function lineAt(starts, offset) {
  let line = 0;
  while (line + 1 < starts.length && starts[line + 1] <= offset) line += 1;
  return line;
}
function linesRan(spans) {
  const lines = new Map();
  for (const file of state.files) {
    const units = byteOffsets(file.text), starts = lineStarts(file.text);
    lines.set(file.path, new Set((spans[file.path] ?? []).map(([start]) => lineAt(starts, units[start]))));
  }
  return lines;
}
// A diagnostic's file and line, given its UTF-8 byte offset in that file.
function located(data, text) {
  if (text === undefined || data.offset === undefined) return {where:data.file, line:null};
  const line = lineAt(lineStarts(text), byteOffsets(text)[data.offset] ?? 0);
  return {where:`${data.file} line ${line + 1}`, line};
}
function diagnostic(data, text) {
  const {where, line} = located(data, text);
  const message = data.file && data.error.startsWith(data.file + ': ') ? data.error.slice(data.file.length + 2) : data.error;
  return {text:where ? `${where}: ${message}` : message, line};
}

// Browsers round worker clocks to 0.1 ms, so a shorter time reads as under 0.1.
const milliseconds = ms => ms < 0.1 ? '<0.1' : ms < 10 ? ms.toFixed(1) : String(Math.round(ms));
const count = n => n.toLocaleString('en-US');
const megabytes = bytes => (bytes / 1e6).toFixed(bytes < 1e7 ? 1 : 0);

// ---- Standard input ----------------------------------------------------

const stdinOf = values => values.map(value => String(value).padStart(Digits, '0') + '\n').join('');
// The smallest byte splice that turns one input image into the other.
function splice(before, after) {
  const a = encoder.encode(before), b = encoder.encode(after);
  let start = 0, end = 0;
  while (start < a.length && start < b.length && a[start] === b[start]) start++;
  while (end < a.length - start && end < b.length - start && a[a.length - 1 - end] === b[b.length - 1 - end]) end++;
  return {offset:start, removed:a.length - start - end, text:decoder.decode(b.subarray(start, b.length - end))};
}

// state.stdin is the last input sent to the running program, so each splice
// names the revision before it.
function sendInput() {
  const stdin = stdinOf(state.values);
  const id = ++state.id;
  post(state.engine, {type:'run', program:state.program, id, stdin, edit:{base:state.sentId, ...splice(state.stdin, stdin)}});
  state.stdin = stdin;
  state.sentId = id;
}

function change(index, step) {
  const next = Math.min(Highest, Math.max(Lowest, state.values[index] + step));
  if (next === state.values[index]) return;
  state.values[index] = next;
  renderControls();
  sendInput();
}

// ---- Engines -----------------------------------------------------------

function llvmWorker() {
  if (llvm) return llvm;
  llvm = new Worker(new URL('./landing-llvm-worker.js', import.meta.url), {type:'module'});
  llvm.onmessage = ({data}) => fromLLVM(data);
  llvm.onerror = event => {
    llvm.terminate();
    llvm = undefined;
    state.llvmReady = false;
    if (state.engine === 'llvm') { state.halted = true; renderControls(); }
    llvmError({message:event.message || 'The LLVM worker failed to start.'});
  };
  return llvm;
}

function post(engine, message) {
  if (engine === 'interpreter') { runner.postMessage(message); return; }
  llvmWorker().postMessage(message);
  state.llvmWaiting = message.id;
  clearTimeout(state.watchdog);
  state.watchdog = setTimeout(stopLLVM, patience(LLVMRunLimitMs));
}

// A new program starts with a fresh recording of the current inputs.
function start(engine, request) {
  state.engine = engine;
  state.halted = false;
  state.program += 1;
  state.work = null;
  state.ran = null;
  state.trap = null;
  state.shown = false;
  state.stdin = stdinOf(state.values);
  state.sentId = ++state.id;
  post(engine, {type:'load', program:state.program, id:state.sentId, stdin:state.stdin, ...request});
  renderControls();
}

// Switching keeps the files and inputs. Until the chosen engine runs them,
// the inputs wait and the other engine's results are ignored.
function choose(engine) {
  if (!state.live || engine === state.chosen) return;
  state.chosen = engine;
  state.program += 1;
  state.halted = true;
  renderEngine();
  renderControls();
  clearTimeout(state.compileTimer);
  if (engine === 'interpreter' && state.interpreted.revision === state.textRevision) {
    state.compileId += 1;
    state.awaiting = 0;
    state.compiledNote = null;
    state.programText = state.textRevision;
    setCompileStatus('Running…');
    start('interpreter', {image:state.interpreted.image});
    return;
  }
  scheduleCompile(0);
}

// A new LLVM optimization level compiles and records the program again.
function chooseOptimization(optimize) {
  if (!state.live || state.chosen !== 'llvm' || optimize === state.optimize) return;
  state.optimize = optimize;
  state.program += 1;
  state.halted = true;
  renderEngine();
  renderControls();
  scheduleCompile(0);
}

const llvmStep = () => state.llvmLoad || (state.llvmReady ? 'Compiling with LLVM…' : 'Loading LLVM…');
function showLLVMStep() {
  if (state.awaiting && state.compileEngine === 'llvm') setCompileStatus(llvmStep());
  if (listing.awaitingIR && listing.awaitingIR === listing.id) setNote(llvmStep());
}

function fromLLVM(data) {
  if (data.type === 'loading' || data.type === 'starting') {
    state.llvmLoad = data.type === 'starting' ? 'Starting LLVM…' : data.total
      ? `Loading LLVM (${megabytes(data.total)} MB)… ${Math.floor(100 * data.loaded / data.total)}%` : `Loading LLVM… ${megabytes(data.loaded)} MB`;
    showLLVMStep();
    return;
  }
  if (data.type === 'loaded') {
    state.llvmReady = true;
    state.llvmLoad = '';
    $('engine-status').dataset.llvm = JSON.stringify(data.timings);
    showLLVMStep();
    return;
  }
  if (data.type === 'compiled') { compiled(data, 'llvm'); return; }
  if (data.type === 'listing') { listingIR(data); return; }
  if (data.type === 'error') { llvmError(data); return; }
  if (data.id === state.llvmWaiting) clearTimeout(state.watchdog);
  received('llvm', data);
}

function llvmError({request, id, message}) {
  const text = 'LLVM failed: ' + message;
  if (state.awaiting && state.compileEngine === 'llvm' && (request === undefined || (request === 'compile' && id === state.compileId))) {
    state.awaiting = 0;
    setCompileStatus(text, true);
  }
  if (listing.awaitingIR && (request === undefined || (request === 'listing' && id === listing.id))) {
    listing.awaitingIR = 0;
    setNote(text, true);
  }
  if ((request === 'load' || request === 'run') && id === state.sentId) runFailed(text);
}

// The run never finished. Stop LLVM and wait for a new compile.
function stopLLVM() {
  llvm?.terminate();
  llvm = undefined;
  state.llvmReady = false;
  state.halted = true;
  renderControls();
  runFailed(`The program ran for more than ${LLVMRunLimitMs / 1000} seconds.`);
  setCompileStatus(`The page stopped LLVM after ${LLVMRunLimitMs / 1000} seconds. Edit the code to try again.`, true);
  // Requests queued behind the run went with the worker.
  if (state.awaiting && state.compileEngine === 'llvm') scheduleCompile(0);
  if (listing.awaitingIR === listing.id) requestIR();
}

// ---- Compiling edits ---------------------------------------------------

function setCompileStatus(text, failed = false) {
  $('compile-status').textContent = text;
  $('compile-status').classList.toggle('failed', failed);
}

function scheduleCompile(delay = CompileDelayMs) {
  clearTimeout(state.compileTimer);
  state.compileTimer = setTimeout(() => {
    state.compileId += 1;
    state.awaiting = state.compileId;
    state.compileEngine = state.chosen;
    const request = {type:'compile', id:state.compileId, revision:state.textRevision, entry:state.entry, files:projectFiles(), optimize:state.optimize};
    if (state.chosen === 'llvm') {
      llvmWorker().postMessage(request);
      setCompileStatus(llvmStep());
    } else {
      compiler.postMessage(request);
      setCompileStatus(state.compilerReady ? 'Compiling…' : 'Starting the compiler…');
    }
  }, delay);
}

// Shift known highlights past an edit until the compiler classifies the new text.
function shiftHighlights(spans, before, after) {
  let start = 0, end = 0;
  while (start < before.length && start < after.length && before[start] === after[start]) start++;
  while (end < before.length - start && end < after.length - start && before[before.length - 1 - end] === after[after.length - 1 - end]) end++;
  const oldEnd = before.length - end, delta = after.length - before.length;
  return spans.filter(([from, to]) => to <= start || from >= oldEnd)
    .map(([from, to, kind]) => from >= oldEnd ? [from + delta, to + delta, kind] : [from, to, kind]);
}

function compiled(data, engine) {
  if (data.id !== state.compileId || data.revision !== state.textRevision || engine !== state.compileEngine) return;
  state.awaiting = 0;
  if (!data.ok) {
    const file = fileOf(data.file), {text, line} = diagnostic(data, file?.text);
    state.error = line === null ? null : {file:file.path, line};
    setCompileStatus(text, true);
    renderCode();
    return;
  }
  state.error = null;
  state.compiledNote = engine === 'interpreter' ? `Compiled in ${milliseconds(data.ms)} ms.`
    : data.cached ? 'Reused the LLVM build.' : `Compiled with LLVM in ${milliseconds(data.ms)} ms.`;
  setCompileStatus(state.compiledNote + ' Running…');
  state.programText = data.revision;
  if (engine === 'interpreter') state.interpreted = {revision:data.revision, image:data.image};
  // The interpreter's compiler still classifies the text for highlighting.
  else compiler.postMessage({type:'highlight', id:data.id, revision:data.revision, entry:state.entry, files:projectFiles()});
  start(engine, engine === 'interpreter' ? {image:data.image} : {compile:data.id});
  renderCode();
}

// Highlights arrive after the program, for the same text.
function highlighted(data) {
  if (data.id !== state.compileId || data.revision !== state.textRevision) return;
  for (const file of state.files) file.highlights = toUnits(file.text, data.highlights[file.path] ?? []);
  renderCode();
}

// ---- Rendering ---------------------------------------------------------

function renderControls() {
  const controls = $('controls');
  if (controls.children.length !== state.labels.length ||
      [...controls.children].some((row, index) => row.dataset.label !== state.labels[index])) {
    controls.replaceChildren(...state.labels.map((label, index) => {
      const row = document.createElement('div');
      row.className = 'counter';
      row.dataset.label = label;
      const name = document.createElement('span');
      name.className = 'counter-label';
      name.textContent = label;
      const button = (step, text, verb) => {
        const element = document.createElement('button');
        element.type = 'button';
        element.textContent = text;
        element.setAttribute('aria-label', `${verb} ${label}`);
        element.addEventListener('click', () => change(index, step));
        return element;
      };
      row.append(name, button(-1, '−', 'Fewer'), document.createElement('output'), button(1, '+', 'More'));
      return row;
    }));
  }
  [...controls.children].forEach((row, index) => {
    const value = state.values[index];
    row.querySelector('output').textContent = value;
    const [fewer, more] = row.querySelectorAll('button');
    fewer.disabled = !state.live || state.halted || value <= Lowest;
    more.disabled = !state.live || state.halted || value >= Highest;
  });
}

function renderEngine() {
  for (const button of $('engine').children) {
    button.setAttribute('aria-pressed', String(button.dataset.engine === state.chosen));
    button.disabled = !state.live;
  }
  $('optimize').hidden = state.chosen !== 'llvm';
  for (const button of $('optimize').children) {
    button.setAttribute('aria-pressed', String((button.dataset.level !== '0') === state.optimize));
    button.disabled = !state.live;
  }
}

// Draw highlighted source as one element per line. mark(line) returns the
// line's class and an optional tag.
function drawLines(target, text, highlights, mark) {
  const starts = lineStarts(text);
  target.replaceChildren(...starts.map((start, line) => {
    const end = line + 1 < starts.length ? starts[line + 1] - 1 : text.length;
    const element = document.createElement('span');
    let at = start;
    for (const [from, to, kind] of highlights) {
      if (to <= start || from >= end) continue;
      if (from > at) element.append(text.slice(at, from));
      const token = document.createElement('span');
      token.className = 'tw-' + kind;
      token.textContent = text.slice(Math.max(from, start), Math.min(to, end));
      element.append(token);
      at = Math.min(to, end);
    }
    element.append(text.slice(at, end));
    // Keep blank lines one line tall.
    if (end === start) element.append('\u200b');
    const [kind, tag] = mark(line);
    element.className = 'line' + (kind ? ' ' + kind : '');
    if (tag) element.dataset.tag = tag;
    return element;
  }));
}

function renderCode() {
  const file = fileOf(state.active);
  const work = state.work?.get(file.path), ran = state.ran?.get(file.path);
  drawLines($('program'), file.text, file.highlights, line => {
    if ([state.error, state.trap].some(at => at?.file === file.path && at.line === line)) return ['error'];
    if (ran?.has(line)) return ['redo', 'ran again'];
    if (work?.has(line) && ran) return ['kept', 'remembered'];
    return [work && !work.has(line) ? 'idle' : ''];
  });
}

function renderTabs() {
  $('tabs').replaceChildren(...state.files.map(file => {
    const tab = document.createElement('button');
    tab.type = 'button';
    tab.setAttribute('role', 'tab');
    tab.setAttribute('aria-selected', String(file.path === state.active));
    tab.textContent = file.path;
    tab.addEventListener('click', () => {
      state.active = file.path;
      $('editor').value = file.text;
      renderTabs();
      renderCode();
    });
    return tab;
  }));
}

function renderOutput(text, changes) {
  // Mark each printed line that the edit rewrote.
  const output = $('output');
  output.replaceChildren();
  let start = 0;
  for (const line of text.split(/(?<=\n)/)) {
    const end = start + line.length;
    const element = document.createElement('span');
    if (changes.some(([from, to]) => from < end && to > start)) element.className = 'changed';
    element.textContent = line.replace(/\n$/, '');
    output.append(element, line.endsWith('\n') ? '\n' : '');
    start = end;
  }
}

function render(receipt, first, marks) {
  const lines = receipt.stderr.split('\n').filter(Boolean);
  const labels = lines.filter(line => line.startsWith(InputPrefix)).map(line => line.slice(InputPrefix.length));
  // A run that stopped early keeps the controls it did not reach.
  state.labels = receipt.stopped ? [...labels, ...state.labels.slice(labels.length)] : labels;
  // A control the page has not answered yet reads as zero.
  while (state.values.length < state.labels.length) state.values.push(Lowest);
  renderControls();
  const messages = lines.filter(line => !line.startsWith(InputPrefix));
  $('messages').hidden = !messages.length;
  $('messages').textContent = messages.join('\n');
  // Lines after a trap did not run, so a stopped run marks only the trap.
  const {stopped:trap} = receipt;
  state.ran = first || !marks || trap ? null : linesRan(receipt.spans);
  const at = trap?.file && state.programText === state.textRevision && located(trap, fileOf(trap.file)?.text);
  state.trap = at && at.line !== null ? {file:trap.file, line:at.line} : null;
  renderCode();
  renderOutput(receipt.stdout, first ? [] : receipt.outputChanges);
  const result = $('result');
  result.className = 'result';
  if (trap) { stopped(RunFailure.stopped + trap.message); return; }
  if (receipt.traceOmitted) { result.textContent = 'This run took too many steps to mark each line.'; return; }
  if (first) {
    result.textContent = state.live ? '' : 'Starting Tower…';
    return;
  }
  if (!state.ran) { result.textContent = 'Updated. Stop typing to see which lines ran again.'; return; }
  const work = state.work.get(state.entry), ran = state.ran.get(state.entry);
  const redone = [...work].filter(line => ran.has(line)).length, kept = work.size - redone;
  result.innerHTML = `<span class="redo">${redone} ${redone === 1 ? 'line' : 'lines'} ran again.</span> ` +
    `<span class="kept">${kept} remembered.</span>`;
}

function stopped(message) {
  $('result').textContent = message;
  $('result').className = 'result failed';
}

function fail(message) {
  $('engine-status').classList.add('failed');
  stopped('The demo stopped: ' + message);
  for (const button of document.querySelectorAll('#controls button')) button.disabled = true;
}

// Put back the packaged files and inputs. Their highlights are byte ranges.
// The running program keeps the input it was last sent.
function restoreDemo() {
  const {files, stdin} = state.original;
  state.active = state.entry;
  state.files = files.map(file => ({path:file.path, text:file.text, highlights:toUnits(file.text, file.highlights)}));
  state.values = stdin.split('\n').filter(Boolean).map(Number);
  $('editor').value = fileOf(state.active).text;
  renderTabs();
  renderCode();
}

// Reset drops any pending compile and records the packaged program again.
// LLVM compiles it, or reuses a recent build of it.
$('reset').addEventListener('click', () => {
  clearTimeout(state.compileTimer);
  state.compileId += 1;
  state.awaiting = 0;
  state.textRevision += 1;
  state.compiledNote = null;
  state.error = null;
  state.trap = null;
  state.work = null;
  state.ran = null;
  restoreDemo();
  if (state.chosen === 'llvm') { scheduleCompile(0); return; }
  state.programText = state.textRevision;
  state.interpreted = {revision:state.textRevision, image:undefined};
  if (state.compilerReady) setCompileStatus('Edit the code. It runs again as you type.');
  start('interpreter', {});
});

for (const button of $('engine').children) button.addEventListener('click', () => choose(button.dataset.engine));
for (const button of $('optimize').children) button.addEventListener('click', () => chooseOptimization(button.dataset.level !== '0'));

function goLive() {
  state.live = true;
  $('editor').readOnly = false;
  $('reset').disabled = false;
  renderControls();
  renderEngine();
}

// The build writes the demo's recorded first run into the page, so the code,
// inputs and output show before the engine starts.
function showFirstRun() {
  const recorded = $('first-run')?.textContent.trim();
  if (!recorded) { fail('This page was built without its first run. Run the playground build.'); return; }
  state.original = JSON.parse(recorded);
  state.entry = state.original.entry;
  state.stdin = state.original.stdin;
  restoreDemo();
  $('editor').readOnly = true;
  render({stdout:state.original.stdout, stderr:state.original.stderr, outputChanges:[], spans:{}, traceOmitted:0}, true, false);
}

// ---- Receipts ----------------------------------------------------------

// A run without a result. A program that never ran shows no output from an
// earlier program, and its compile status no longer says it is running.
function runFailed(text) {
  if (!state.shown) {
    state.ran = null;
    renderOutput('', []);
    $('messages').hidden = true;
    renderCode();
    if (state.programText === state.textRevision && !state.awaiting) setCompileStatus(state.compiledNote ?? '');
  }
  stopped(text);
}

function received(engine, data) {
  if (data.type === 'run-error') {
    // The engine keeps its previous program after a failed load and ignores
    // input for this one, so the input waits for a new program.
    const stoppedHost = engine === 'llvm' && data.failure === 'stopped';
    if ((data.failure === 'load' || stoppedHost) && data.program === state.program) {
      state.halted = true;
      renderControls();
      runFailed(RunFailure[data.failure] + data.message + (stoppedHost ? ' Edit the source to load a new program.' : ''));
    } else if (data.id === state.sentId) runFailed((RunFailure[data.failure] ?? RunFailure.stopped) + data.message);
    return;
  }
  if (data.type !== 'receipt' || data.program !== state.program) return;
  state.shown = true;
  // The lines that do work are those the program's first run reached and
  // any that a later run reaches. Spans describe the compiled text, so skip
  // marks once the text has moved on.
  const marks = state.programText === state.textRevision && !data.receipt.traceOmitted;
  const reached = marks ? linesRan(data.receipt.spans) : null;
  const first = !state.work;
  if (reached && first) state.work = reached;
  else if (reached) for (const [file, lines] of reached) for (const line of lines) state.work.get(file)?.add(line);
  if (data.id !== state.sentId) return;
  const recorded = !state.live && state.original;
  if (recorded) goLive();
  // Steps explain the time: a fresh run records every step, and an input
  // edit reruns only some of them. Keep a compile error or typing notice in
  // place, since the running program is then not the shown text.
  const {ran, reused, ms} = data.receipt, steps = Steps[engine];
  if (!recorded && state.programText === state.textRevision && !state.awaiting) {
    if (first) setCompileStatus(`${state.compiledNote ? state.compiledNote + ' ' : ''}Ran ${count(ran)} ${steps} in ${milliseconds(ms)} ms.`);
    else setCompileStatus(`Reran ${count(ran)} of ${count(ran + reused)} ${steps} in ${milliseconds(ms)} ms.`);
  }
  render(data.receipt, first, marks && !!state.work);
  // The page showed the build's recording of this run. A difference means
  // the page and the engine disagree, so say so instead of hiding it.
  if (recorded && (data.receipt.stdout !== recorded.stdout || data.receipt.stderr !== recorded.stderr))
    stopped('Tower printed different output than this page was built with. Showing the live output.');
}

runner.onmessage = ({data}) => {
  if (data.type === 'error') { fail(data.message); return; }
  if (data.type === 'ready') {
    const {demo} = data, first = state.original;
    if (demo.entry !== first.entry || demo.stdin !== first.stdin || demo.files.length !== first.files.length ||
        demo.files.some((file, index) => file.path !== first.files[index].path || file.text !== first.files[index].text)) {
      fail('This page and landing-demos.json come from different builds. Reload the page.');
      return;
    }
    $('engine-status').classList.add('ready');
    state.sentId = ++state.id;
    runner.postMessage({type:'run', program:state.program, id:state.sentId, stdin:state.stdin});
    // Warm the editor's compiler once the demo has started.
    compiler.postMessage({type:'open', engineHash:data.engineHash, entry:state.entry, files:projectFiles()});
    return;
  }
  received('interpreter', data);
};
runner.onerror = event => fail(event.message || 'The Tower worker failed to start.');

compiler.onmessage = ({data}) => {
  if (data.type === 'ready') {
    state.compilerReady = true;
    if (!state.awaiting && state.chosen === 'interpreter') setCompileStatus('Edit the code. It runs again as you type.');
    $('grow-editor').readOnly = false;
    setListingStatus('Edit the code. It runs as you type.');
    // Warm the listing's grammar. Its result has no listing id, so it is not shown.
    compiler.postMessage({type:'listing', id:-1, text:listing.original.text});
    return;
  }
  if (data.type === 'error') {
    const text = 'The compiler stopped: ' + data.message;
    if (data.request === 'listing') { if (data.id === listing.id) setListingStatus(text, true); }
    else setCompileStatus(text, true);
    return;
  }
  if (data.type === 'compiled') compiled(data, 'interpreter');
  if (data.type === 'highlighted') highlighted(data);
  if (data.type === 'listing') listingRan(data);
  if (data.type === 'listing-highlighted') listingHighlighted(data);
};
compiler.onerror = event => setCompileStatus('The compiler failed to start: ' + (event.message || 'unknown error'), true);

$('editor').addEventListener('input', () => {
  const file = fileOf(state.active);
  if (!file) return;
  const after = $('editor').value;
  file.highlights = shiftHighlights(file.highlights, file.text, after);
  file.text = after;
  state.textRevision += 1;
  // Line marks and errors belong to the text that was compiled.
  state.ran = null;
  state.error = null;
  state.trap = null;
  renderCode();
  setCompileStatus('Waiting for you to stop typing…');
  scheduleCompile();
});

// ---- Syntax listing ----------------------------------------------------
// The listing is static HTML until the reader edits it. Its highlighted
// lines hold the original text. Tower's interpreter runs each edit, and LLVM
// shows the optimized IR.

const listing = {text:'', highlights:[], error:null, id:0, timer:0, awaitingIR:0, original:null};

function setListingStatus(text, failed = false) {
  $('grow-status').textContent = text;
  $('grow-status').classList.toggle('failed', failed);
}
function setNote(text, failed = false) {
  $('grow-note').textContent = text;
  $('grow-note').classList.toggle('failed', failed);
}

function readListing() {
  let text = '';
  const highlights = [];
  [...$('grow-program').children].forEach((line, index) => {
    if (index) text += '\n';
    for (const node of line.childNodes) {
      const value = node.textContent.replaceAll('\u200b', '');
      const kind = node.nodeType === Node.ELEMENT_NODE && node.className.match(/^tw-(\S+)$/)?.[1];
      if (kind) highlights.push([text.length, text.length + value.length, kind]);
      text += value;
    }
  });
  return {text, highlights};
}

function renderListing() {
  drawLines($('grow-program'), listing.text, listing.highlights, line => [line === listing.error ? 'error' : '']);
}

// LLVM IR colors, as in the static listings: comments, globals, locals,
// types, labels, numbers and keywords.
const IRToken = /(;.*)|(@[-\w.$]+)|(%[-\w.$]+)|\b(i\d+|ptr|void|half|float|double)\b|(^[-\w.$]+:)|(-?\b\d+\b)|([a-z_][\w.]*)/g;
const IRClass = ['tw-comment', 'ir-global', 'ir-local', 'ir-type', 'ir-label', 'tw-number', 'tw-keyword'];
function drawIR(text) {
  $('grow-ir').classList.remove('stale');
  $('grow-ir').replaceChildren(...text.split('\n').map(line => {
    const element = document.createElement('span');
    element.className = 'ln';
    let at = 0;
    for (const match of line.matchAll(IRToken)) {
      element.append(line.slice(at, match.index));
      const token = document.createElement('span');
      token.className = IRClass[match.slice(1).findIndex(group => group !== undefined)];
      token.textContent = match[0];
      element.append(token);
      at = match.index + match[0].length;
    }
    element.append(line.slice(at));
    return element;
  }));
}

function requestIR() {
  listing.awaitingIR = listing.id;
  llvmWorker().postMessage({type:'listing', id:listing.id, text:listing.text});
  setNote(llvmStep());
}

function runListing() {
  compiler.postMessage({type:'listing', id:listing.id, text:listing.text});
  setListingStatus('Running…');
  requestIR();
}

function listingRan(data) {
  if (data.id !== listing.id) return;
  $('grow-output').textContent = data.output.replace(/\n$/, '');
  listing.error = null;
  if (data.ok) setListingStatus(`Compiled and ran in ${milliseconds(data.ms)} ms.`);
  else {
    const {text, line} = diagnostic(data, data.file === ListingPath ? listing.text : undefined);
    listing.error = line;
    setListingStatus(text, true);
  }
  renderListing();
}

function listingHighlighted(data) {
  if (data.id !== listing.id) return;
  listing.highlights = toUnits(listing.text, data.highlights);
  renderListing();
}

// A listing that does not compile keeps its last IR, dimmed. The status
// under the listing has the whole message.
function listingIR(data) {
  if (data.id !== listing.id) return;
  listing.awaitingIR = 0;
  if (!data.ok) {
    $('grow-ir').classList.add('stale');
    setNote(diagnostic(data, data.file === ListingPath ? listing.text : undefined).text.split('\n')[0], true);
    return;
  }
  drawIR(data.ir);
  setNote(`Compiled with LLVM in ${milliseconds(data.ms)} ms.`);
}

$('grow-editor').addEventListener('input', () => {
  const after = $('grow-editor').value;
  listing.highlights = shiftHighlights(listing.highlights, listing.text, after);
  listing.text = after;
  listing.id += 1;
  listing.error = null;
  renderListing();
  $('grow-reset').disabled = false;
  setListingStatus('Waiting for you to stop typing…');
  clearTimeout(listing.timer);
  listing.timer = setTimeout(runListing, CompileDelayMs);
});

$('grow-reset').addEventListener('click', () => {
  clearTimeout(listing.timer);
  const {original} = listing;
  Object.assign(listing, {text:original.text, highlights:original.highlights, error:null, awaitingIR:0});
  listing.id += 1;
  $('grow-editor').value = listing.text;
  renderListing();
  $('grow-output').textContent = original.output;
  $('grow-ir').classList.remove('stale');
  $('grow-ir').innerHTML = original.ir;
  $('grow-note').classList.remove('failed');
  $('grow-note').innerHTML = original.note;
  setListingStatus('Edit the code. It runs as you type.');
  $('grow-reset').disabled = true;
});

function openListing() {
  const {text, highlights} = readListing();
  listing.original = {text, highlights, output:$('grow-output').textContent, ir:$('grow-ir').innerHTML, note:$('grow-note').innerHTML};
  Object.assign(listing, {text, highlights});
  $('grow-editor').value = text;
}

runner.postMessage({type:'open'});

showFirstRun();
openListing();
