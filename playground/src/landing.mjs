// Landing page UI. landing-worker.js runs the program on the Tower engine and
// repairs it after each input edit. landing-compiler-worker.js recompiles the
// project when its code changes. Each read_number call registers a control.
import {byteOffsets} from './offsets.mjs';

const runner = new Worker(new URL('./landing-worker.js', import.meta.url), {type:'module'});
const compiler = new Worker(new URL('./landing-compiler-worker.js', import.meta.url), {type:'module'});
const $ = id => document.getElementById(id);
const encoder = new TextEncoder(), decoder = new TextDecoder();
// io.tower registers a control with this stderr line and reads each answer
// as two digits and a newline.
const InputPrefix = 'input: ', Digits = 2, Lowest = 0, Highest = 10 ** Digits - 1;
const CompileDelayMs = 250;
const HeadlineMs = 4500, FirstHeadlineMs = 2 * HeadlineMs, HeadlineExitMs = 1000;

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
  work:null, ran:null, error:null,
  // programText is the text revision the running program was compiled from.
  textRevision:0, programText:0, compileMs:null, compileId:0, compileTimer:0, compilerReady:false,
};
const fileOf = path => state.files.find(file => file.path === path);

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

function sendInput() {
  const stdin = stdinOf(state.values);
  const id = ++state.id;
  runner.postMessage({type:'run', program:state.program, id, stdin, edit:{base:state.sentId, ...splice(state.stdin, stdin)}});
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

// ---- Compiling edits ---------------------------------------------------

function setCompileStatus(text, failed = false) {
  $('compile-status').textContent = text;
  $('compile-status').classList.toggle('failed', failed);
}

function scheduleCompile() {
  clearTimeout(state.compileTimer);
  state.compileTimer = setTimeout(() => {
    state.compileId += 1;
    compiler.postMessage({type:'compile', id:state.compileId, revision:state.textRevision, entry:state.entry,
      files:state.files.map(({path, text}) => ({path, text}))});
    setCompileStatus(state.compilerReady ? 'Compiling…' : 'Starting the compiler…');
  }, CompileDelayMs);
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

function compiled(data) {
  if (data.id !== state.compileId || data.revision !== state.textRevision) return;
  if (!data.ok) {
    const file = fileOf(data.file);
    let where = data.file ?? 'program';
    state.error = null;
    if (file && data.offset !== undefined) {
      const line = lineAt(lineStarts(file.text), byteOffsets(file.text)[data.offset] ?? 0);
      state.error = {file:file.path, line};
      where = `${file.path} line ${line + 1}`;
    }
    const message = data.file && data.error.startsWith(data.file + ': ') ? data.error.slice(data.file.length + 2) : data.error;
    setCompileStatus(`${where}: ${message}`, true);
    renderCode();
    return;
  }
  for (const file of state.files) file.highlights = toUnits(file.text, data.highlights[file.path] ?? []);
  state.error = null;
  state.compileMs = data.ms;
  setCompileStatus(`Compiled in ${Math.round(data.ms)} ms. Running…`);
  // A new program starts with a fresh recording of the current inputs.
  state.program += 1;
  state.programText = data.revision;
  state.work = null;
  state.ran = null;
  state.stdin = stdinOf(state.values);
  state.sentId = ++state.id;
  runner.postMessage({type:'load', program:state.program, id:state.sentId, stdin:state.stdin, image:data.image});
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
    fewer.disabled = !state.live || value <= Lowest;
    more.disabled = !state.live || value >= Highest;
  });
}

function renderCode() {
  const file = fileOf(state.active);
  const {text, highlights} = file;
  const starts = lineStarts(text);
  const work = state.work?.get(file.path), ran = state.ran?.get(file.path);
  $('program').replaceChildren(...starts.map((start, line) => {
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
    const hasWork = work?.has(line), redo = ran?.has(line);
    element.className = 'line' + (state.error?.file === file.path && state.error.line === line ? ' error'
      : redo ? ' redo' : hasWork && ran ? ' kept' : work && !hasWork ? ' idle' : '');
    if (redo) element.dataset.tag = 'ran again';
    else if (hasWork && ran) element.dataset.tag = 'remembered';
    return element;
  }));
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
  state.labels = lines.filter(line => line.startsWith(InputPrefix)).map(line => line.slice(InputPrefix.length));
  // A control the page has not answered yet reads as zero.
  while (state.values.length < state.labels.length) state.values.push(Lowest);
  renderControls();
  const messages = lines.filter(line => !line.startsWith(InputPrefix));
  $('messages').hidden = !messages.length;
  $('messages').textContent = messages.join('\n');
  state.ran = first || !marks ? null : linesRan(receipt.spans);
  renderCode();
  renderOutput(receipt.stdout, first ? [] : receipt.outputChanges);
  const result = $('result');
  result.className = 'result';
  if (receipt.traceOmitted) { result.textContent = 'This run took too many steps to mark each line.'; return; }
  result.title = receipt.rerecorded ?? '';
  if (receipt.rerecorded && state.ran) {
    result.textContent = 'Tower could not reuse its recording for this change, so every line ran again.';
    return;
  }
  if (first) {
    result.textContent = state.live ? 'Press + or −.' : 'Starting Tower…';
    return;
  }
  if (!state.ran) { result.textContent = 'Updated. Stop typing to see which lines ran again.'; return; }
  const work = state.work.get(state.entry), ran = state.ran.get(state.entry);
  const redone = [...work].filter(line => ran.has(line)).length, kept = work.size - redone;
  result.innerHTML = `<span class="redo">${redone} ${redone === 1 ? 'line' : 'lines'} ran again.</span> ` +
    `<span class="kept">${kept} remembered.</span>`;
}

function fail(message) {
  $('engine-status').classList.add('failed');
  $('result').textContent = 'The demo stopped: ' + message;
  $('result').className = 'result failed';
  for (const button of document.querySelectorAll('#controls button')) button.disabled = true;
}

// Put back the packaged files and inputs. Their highlights are byte ranges.
function restoreDemo() {
  const {files, stdin} = state.original;
  state.active = state.entry;
  state.files = files.map(file => ({path:file.path, text:file.text, highlights:toUnits(file.text, file.highlights)}));
  state.values = stdin.split('\n').filter(Boolean).map(Number);
  state.stdin = stdin;
  $('editor').value = fileOf(state.active).text;
  renderTabs();
  renderCode();
}

// Reset drops any pending compile and records the packaged program again.
$('reset').addEventListener('click', () => {
  clearTimeout(state.compileTimer);
  state.compileId += 1;
  state.textRevision += 1;
  state.programText = state.textRevision;
  state.compileMs = null;
  state.error = null;
  state.work = null;
  state.ran = null;
  restoreDemo();
  if (state.compilerReady) setCompileStatus('Edit the code. It runs again as you type.');
  state.program += 1;
  state.sentId = ++state.id;
  runner.postMessage({type:'load', program:state.program, id:state.sentId, stdin:state.stdin});
});

function goLive() {
  state.live = true;
  $('editor').readOnly = false;
  $('reset').disabled = false;
  renderControls();
}

// The build writes the demo's recorded first run into the page, so the code,
// inputs and output show before the engine starts.
function showFirstRun() {
  const recorded = $('first-run')?.textContent.trim();
  if (!recorded) { fail('This page was built without its first run. Run the playground build.'); return; }
  state.original = JSON.parse(recorded);
  state.entry = state.original.entry;
  restoreDemo();
  $('editor').readOnly = true;
  render({stdout:state.original.stdout, stderr:state.original.stderr, outputChanges:[], spans:{}, traceOmitted:0}, true, false);
}

// ---- Workers -----------------------------------------------------------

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
    compiler.postMessage({type:'open', engineHash:data.engineHash, entry:state.entry,
      files:state.files.map(({path, text}) => ({path, text}))});
    return;
  }
  if (data.type === 'run-error') {
    if (data.program === state.program && data.current !== state.program) state.program = data.current;
    if (data.id === state.sentId) {
      $('result').textContent = 'The program stopped: ' + data.message;
      $('result').className = 'result failed';
    }
    return;
  }
  if (data.type !== 'receipt' || data.program !== state.program) return;
  // The first run of each program defines which lines do work at all. Its
  // spans describe the compiled text, so skip marks once the text has moved on.
  const marks = state.programText === state.textRevision && !data.receipt.traceOmitted;
  // A new recording after a refused repair also redefines the working lines.
  if (marks && data.receipt.rerecorded) state.work = linesRan(data.receipt.spans);
  const first = !state.work;
  if (first && marks) state.work = linesRan(data.receipt.spans);
  if (data.id !== state.sentId) return;
  const recorded = !state.live && state.original;
  if (recorded) goLive();
  if (first && state.compileMs !== null) setCompileStatus(`Compiled in ${Math.round(state.compileMs)} ms and ran in ${Math.round(data.receipt.ms)} ms.`);
  render(data.receipt, first, marks && !!state.work);
  // The page showed the build's recording of this run. A difference means
  // the page and the engine disagree, so say so instead of hiding it.
  if (recorded && (data.receipt.stdout !== recorded.stdout || data.receipt.stderr !== recorded.stderr)) {
    $('result').textContent = 'Tower printed different output than this page was built with. Showing the live output.';
    $('result').className = 'result failed';
  }
};
runner.onerror = event => fail(event.message || 'The Tower worker failed to start.');

compiler.onmessage = ({data}) => {
  if (data.type === 'ready') {
    state.compilerReady = true;
    setCompileStatus('Edit the code. It runs again as you type.');
    return;
  }
  if (data.type === 'error') { setCompileStatus('The compiler stopped: ' + data.message, true); return; }
  if (data.type === 'compiled') compiled(data);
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
  renderCode();
  setCompileStatus('Waiting for you to stop typing…');
  scheduleCompile();
});

runner.postMessage({type:'open'});

showFirstRun();
