import {shaderTarget} from './shader-package.mjs';
import { EditorState, StateEffect, StateField } from '@codemirror/state';
import { EditorView, keymap, lineNumbers, highlightActiveLine, highlightActiveLineGutter, Decoration, closeHoverTooltips } from '@codemirror/view';
import { closeCompletion } from '@codemirror/autocomplete';
import { defaultKeymap, history, historyKeymap, indentWithTab } from '@codemirror/commands';
import { byteOffsets } from './offsets.mjs';
import { editorDiagnostics, goToDiagnostic, setDiagnostic, sourceDiagnostic } from './diagnostics.mjs';
import { DiagnosticDelay } from './diagnostic-delay.mjs';
import {documentLocation,sourceLocation} from './source-location.mjs';
import { expandedCode } from './expanded-code.mjs';
import { replacementLocations } from './replacement-locations.mjs';
import { compareResults } from './comparison.mjs';
import { selectFoundation } from './foundation-storage.mjs';
import { targets, sourceTargets, targetChoices, nativeTargetKeys, emptySelection, savedTargetSelection, targetSelectionKey, linkInputsForTarget } from './targets.mjs';
import { detectBrowserTarget, defaultTargetSelection } from './browser-target.mjs';
import { OutputPane } from './output-pane.mjs';
import {liveComputeProject, filePath, newProject, projectStore, validateProject, isRetiredExample, migrateStockGpuShaders, refreshStockSources, projectSources, refreshCompilerSources} from './projects.mjs';
import {exportProject, importProject} from './project-archive.mjs';
import {compilerLinkReceipts, compilerObjectTransfers, compilerSelection, selectCompiler, onCompilerSelection} from './compiler-selection.mjs';
import { LanguageService } from './language-service.mjs';
import { towerCompletion } from './completion.mjs';
import { paint, highlighting, towerDecorations } from './tower-highlights.mjs';
import { prepareCompilerIsolation } from './compiler-isolation.mjs';
import { createCompilerWorker } from './compiler-worker-group.mjs';

import {paintTrace, executionMarks, traceMarks} from './source-trace.mjs';
import {createTemporalProjectHost} from './temporal-project.mjs';
import {startGraphicsProject, disposeGraphicsCanvas, presentGraphicsFrame, retireGraphicsWorker, upgradeBrowserProvider, frameTargets, installedExamples} from './frame-project.mjs';

await prepareCompilerIsolation();

const $ = id => document.getElementById(id);
const selectSpan = StateEffect.define();
const selectionMark = StateField.define({
  create: () => Decoration.none,
  update(value, transaction) {
    if (transaction.docChanged) value = Decoration.none;
    for (const effect of transaction.effects) if (effect.is(selectSpan)) value = effect.value;
    return value;
  }, provide: field => EditorView.decorations.from(field),
});

function cancelCompilerBuild(message) {
  clearTimeout(compilerBuildTimer); compilerBuildTimer = null;
  ++compilerBuildId;
  compilerBuildWorker?.terminate(); compilerBuildWorker = null;
  $('cancel-compiler-build').disabled = true;
  if (message) $('compiler-build-status').textContent = message;
}
function scheduleCompilerBuild() {
  if (!project?.compilerProject) return;
  const snapshot = JSON.stringify(project.files);
  if (snapshot === compilerBuildSnapshot) return;
  compilerBuildSnapshot = snapshot;
  cancelCompilerBuild('Compiler source changed');
  if (!$('auto-rebuild-compiler').checked) return;
  compilerBuildTimer = setTimeout(() => rebuildCompiler(), 1000);
}
function rebuildCompiler() {
  if (!project?.compilerProject) return;
  captureDocument(); cancelCompilerBuild(); stopExecution();
  const id = compilerBuildId, owner = project, compiler = compilerSelection();
  compilerBuildSnapshot = JSON.stringify(project.files);
  $('cancel-compiler-build').disabled = false;
  $('compiler-build-status').textContent = 'Loading compiler build…';
  const worker = compilerBuildWorker = createCompilerWorker(new URL('./compiler-build-worker.js',import.meta.url),{type:'module'});
  const fail = message => { if (id !== compilerBuildId) return; cancelCompilerBuild('Build failed: '+message); };
  worker.onerror = event => { event.preventDefault(); fail(event.message || 'Compiler build worker stopped'); };
  worker.onmessage = ({data}) => {
    if (id !== compilerBuildId || data.id !== id || project !== owner || compiler !== compilerSelection()) return;
    if (data.error) {
      retainedCompilerObjects = data.returnedInputs;
      fail(data.error);
      return;
    }
    if (data.phase) $('compiler-build-status').textContent = data.phase;
    if (data.modules) {
      cancelCompilerBuild();
      ++compilerGeneration;
      retainedCompilerObjects = data.retained;
      selectCompiler(data.modules, {generator:data.hashes.llvm, reactors:data.links, verification:data.verification});
      const checked = data.stats.timings.length;
      const skipped = data.stats.objectHits ?? 0;
      const reused = skipped + data.stats.timings.filter(unit => unit.irHit).length;
      const buildWork = `Units checked ${checked}/${checked + skipped} · Objects reused ${reused} · Links run ${data.linkStats.calls.length}/${Object.keys(data.modules).length}`;
      const checks = data.linkStats.verificationReused ? 'Reused compiler checks' : 'import, interpreter and LLVM checks passed';
      $('compiler-build-status').textContent = 'Compiler generation '+compilerGeneration+' active · '+buildWork+' · '+checks;
    }
  };
  const retained = retainedCompilerObjects;
  retainedCompilerObjects = undefined;
  worker.postMessage({id,files:project.files,compiler,
    buildWorkers:$('compiler-build-workers').value,previousLinks:compilerLinkReceipts(),retained},
    compilerObjectTransfers(retained));
}

class Engine {
  constructor() { this.id = 0; this.pending = null; this.worker = null; }
  stop(message = 'Superseded') {
    this.worker?.terminate(); this.worker = null;
    if (this.pending) { this.pending.reject(new Error(message)); this.pending = null; }
  }
  request(method, source, scriptCommand) {
    if (this.pending) this.stop();
    if (!this.worker) {
      this.worker = createCompilerWorker(new URL('./worker.js', import.meta.url), { type: 'module' });
      this.worker.onerror = event => { event.preventDefault(); this.stop(event.message || 'Tower worker stopped'); };
      this.worker.onmessage = ({ data }) => {
        const pending = this.pending;
        if (!pending || data.id !== pending.id) return;
        this.pending = null;
        if (data.error) { this.stop(); pending.reject(new Error(data.error)); }
        else pending.resolve(data.result);
      };
    }
    return new Promise((resolve, reject) => {
      const id = ++this.id;
      // Stop and active project switches dispose the worker; edits coalesce.
      // A large valid grammar must not fail because of a wall-clock deadline.
      this.pending = { id, resolve, reject };
      this.worker.postMessage({ compiler:compilerSelection(), library:project.library ?? '.tower', id, method, source, foundation, bedrock, editingModule, projectId:project.id, scriptCommand, traceScript:$('trace-source').checked, files:project.files, builtins:project.builtins, activePath, entry:projectSources(project)[0]?.path });
    });
  }
}
const engine = new Engine();
const editorLanguage = new LanguageService();
let editor, source = '', offsets = [0], result = null, generation = 0;
let frame = 0, queued = null, dirty = true, busy = false;
let executionId = 0, executionError = null, runners = {};
let computeSourceRevision = 0, computeWorker, temporalHost, graphicsRun, projectRunError, projectRunPending = false;
const idleExecutionWorkers = new Map();
const settlingExecutionWorkers = new Map();
let linkInputs = {}, llvmViews = {};
let selectedTargets = { ...emptySelection(), wasm: true, interpreter: true, fast: true }, savedSelection = null, targetsChanged = false;
try { savedSelection = savedTargetSelection(localStorage); } catch {}
if (savedSelection) selectedTargets = savedSelection;
const browserTarget = detectBrowserTarget(navigator);
const outputPanes = new Map(), runnerPanes = new Map();
const outputBody = document.querySelector('.execution-body');
function addPane(config, runner) {
  const pane = new OutputPane(outputBody, config);
  outputPanes.set(config.output, pane);
  if (runner) runnerPanes.set(runner, pane);
  return pane;
}
addPane({title:'Tower instructions', output:'core-instructions', label:'Canonical foundation source', syntax:'tower'});
addPane({id:'interpreter-column', title:'Graph interpreter', output:'execution-output', label:'Graph interpreter output', phase:'interpreter-phase', error:'execution-error', limit:'output-limit'}, 'interpreter');
addPane({id:'fast-column', title:'Fast interpreter', output:'fast-output', label:'Fast interpreter output', phase:'fast-phase', error:'fast-error', limit:'fast-limit'}, 'fast');
addPane({id:'wasm-column', title:'Wasm Execution', output:'llvm-output', label:'LLVM output', phase:'llvm-phase', error:'llvm-error', limit:'llvm-output-limit'}, 'llvm');
addPane({id:'llvm-raw-column', title:'LLVM raw', output:'llvm-before', syntax:'llvm'});
addPane({id:'llvm-optimized-column', title:'LLVM optimized', output:'llvm-after', syntax:'llvm'});
addPane({id:'c-column', title:'C source', description:'Portable C, 64-bit little endian target', output:'c-disassembly', syntax:'c', phase:'c-phase', error:'c-error', downloads:{id:'c-downloads',link:'c-download'}}, 'c');
addPane({id:'roku-column', title:'Roku BrightScript', description:'32-bit profile; physical-device testing pending', output:'roku-disassembly', syntax:'brightscript', phase:'roku-phase', error:'roku-error', downloads:{id:'roku-downloads',link:'roku-download'}}, 'roku');
addPane({id:'fast-disassembly-column', title:'Bytecode disassembly', description:'Compilable foundation reconstructed from the validated .towerbc package', output:'fast-disassembly', label:'Bytecode disassembly as foundation', syntax:'tower', downloads:{id:'fast-downloads', link:'fast-download', size:'fast-size'}});
addPane({id:'wasm-disassembly-column', title:'WebAssembly disassembly', output:'wasm-disassembly', label:'Wasm disassembly', syntax:'wasm', downloads:{id:'wasm-downloads', link:'llvm-download', size:'llvm-status'}});
for (const key of nativeTargetKeys) {
  const target = targets[key];
  addPane({id:key+'-column', title:target.label+' disassembly', description:target.triple, output:key+'-disassembly', syntax:target.syntax, phase:key+'-phase', error:key+'-error', downloads:{id:key+'-downloads'}}, key);
}
function showCode(id, text) { outputPanes.get(id).code.setText(text); }
function setPhase(backend, text = '') { runnerPanes.get(backend).setPhase(text); }
function downloadName(key, extension) { return $('filename').textContent.replace(/\.tower$/, '')+'-'+key+'.'+extension; }
const selectedNativeKeys = () => nativeTargetKeys.filter(key => selectedTargets[key]);
const buildKeys = () => frameTargets(project, [...selectedNativeKeys(), ...Object.keys(sourceTargets).filter(key=>selectedTargets[key])]);
let autoTimer = 0, documentRevision = 0, executedRevision = -1;
let temporalSessionRevision = 0, artifactRevision = 0;
const compositionRetryMs = 200;
let diagnosticPhase = null;
const diagnosticDelay = new DiagnosticDelay((channel, value) => {
  if (channel === 'editor') publishDiagnostic(value?.error ?? null, value?.phase ?? null);
  else { $(channel).textContent = value ?? ''; $(channel).hidden = value === null; }
});
const reportProblem = (channel, value) => diagnosticDelay.update(channel, value, documentRevision);
let foundation = '', bundledFoundation = '', editingModule = '', bedrock = '', bundledBedrock = '', bundledBuiltins = {};
let documentLoadId = 0;
const compilerProjectId = 'tower:compiler';
let compilerOnDemand = false, compilerRequest;
const replacedStdinExamples = new Set(['example:fare','example:byte_inspector']);
let editorExtensions, projects = [], project, storage, activePath = '', saveSequence = 0;
const exampleSources = new Map(), noRestoreSources = new Map();
function restoreSources() { return project.compilerProject ? compilerSources : exampleSources.get(project.id) ?? noRestoreSources; }
const fileStates = new Map(), bundledExamples = new Map(), compilerSources = new Map();
let retainedCompilerObjects;
let compilerBuildWorker, compilerBuildTimer, compilerBuildId = 0, compilerBuildSnapshot = '', compilerGeneration = 0;
const backendIds = ['interpreter', 'fast', 'llvm'];
const selectedBackends = () => frameTargets(project, backendIds).filter(key => selectedTargets[key === 'llvm' ? 'wasm' : key]);
const outputId = backend => backend === 'interpreter' ? 'execution-output' : backend === 'fast' ? 'fast-output' : 'llvm-output';
const errorId = backend => backend === 'interpreter' ? 'execution-error' : backend === 'fast' ? 'fast-error' : 'llvm-error';
function isExecuting() { return projectRunPending || Object.values(runners).some(runner => runner.worker); }
function cancelState() { $('cancel-execution').disabled = !busy && !isExecuting(); }
function warmSelectedTargets() {
  // Rebuilding and activating the compiler uses its own worker and
  // retires idle program runners when the compiler generation changes.
  if (project?.compilerProject) return;
  for (const backend of ['llvm','native']) {
    if (!(backend === 'llvm' ? selectedTargets.wasm : selectedNativeKeys().length) || idleExecutionWorkers.has(backend) || runners[backend]?.worker) continue;
    const worker = createCompilerWorker(new URL(backend === 'llvm' ? './execution-worker.js' : './target-worker.js',import.meta.url),{type:'module'});
    idleExecutionWorkers.set(backend,worker);
    const started = performance.now();
    const discard = () => {
      if (idleExecutionWorkers.get(backend) === worker) { idleExecutionWorkers.delete(backend); worker.terminate(); }
    };
    worker.addEventListener('error',discard,{once:true});
    const warmed = ({data}) => {
      if (!data.warm) return;
      worker.removeEventListener('message',warmed); worker.removeEventListener('error',discard);
      if (data.error) discard();
      else {
        if (backend === 'llvm') worker.warmedLLVM = data.module;
        performance.measure('tower-'+backend+'-warm',{start:started,end:performance.now()});
      }
    };
    worker.addEventListener('message',warmed);
    worker.postMessage({compiler:compilerSelection(), command:'warm',targetKeys:selectedNativeKeys()});
  }
}
function updateColumns() {
  const any = selectedTargets.fast || selectedTargets.wasm || buildKeys().length > 0;
  $('c-column').hidden = !selectedTargets.c;
  $('roku-column').hidden = !selectedTargets.roku;
  $('interpreter-column').hidden = !selectedTargets.interpreter;
  $('fast-column').hidden = !selectedTargets.fast;
  $('fast-disassembly-column').hidden = !selectedTargets.fast;
  $('llvm-raw-column').hidden = $('llvm-optimized-column').hidden = !any;
  $('wasm-column').hidden = !selectedTargets.wasm;
  $('wasm-disassembly-column').hidden = !selectedTargets.wasm;
  for (const key of nativeTargetKeys) $(key+'-column').hidden = !selectedTargets[key];
  const count = 1 + (any ? 2 : 0) + Object.values(selectedTargets).filter(Boolean).length + (selectedTargets.wasm ? 1 : 0) + (selectedTargets.fast ? 1 : 0);
  document.querySelector('.execution-body').style.setProperty('--columns',count);
}
function showLLVM(key,before,after) {
  llvmViews[key] = {before,after};
  renderLLVM();
}
function renderLLVM() {
  const keys = Object.keys(targetChoices).filter(key=>llvmViews[key]);
  for (const [field,id] of [['before','llvm-before'],['after','llvm-after']])
    showCode(id,keys.map(key => (keys.length > 1 ? '; '+targetChoices[key].label+'\n' : '')+llvmViews[key][field]).join('\n\n'));
}
function compileNative(id,text) {
  const keys = buildKeys();
  const worker = idleExecutionWorkers.get('native') ?? createCompilerWorker(new URL('./target-worker.js',import.meta.url),{type:'module'});
  idleExecutionWorkers.delete('native');
  const runner = runners.native = {id,worker,keys,timings:{},failure:null,completed:new Set()};
  for (const key of keys) setPhase(key,'Loading…');
  const fail = (message,key) => {
    runner.failure=message;
    for (const target of key ? [key] : keys.filter(key=>!runner.completed.has(key))) {
      clearNative(target);
      reportProblem(target+'-error',message);
      setPhase(target,'Failed'); runner.completed.add(target);
    }
  };
  const finish = () => {
    worker.onmessage = worker.onerror = null;
    if (runner.failure) worker.terminate(); else { worker.cancelledCompilation=false; idleExecutionWorkers.set('native',worker); }
    runner.worker=null; showTimings(); updateComparison();
  };
  worker.onerror = event => { event.preventDefault(); if(id!==executionId)return; fail(event.message); renderLLVM(); finish(); };
  worker.onmessage = ({data}) => {
    if(id!==executionId || data.id!==id)return;
    if (data.foundation !== undefined && !selectedBackends().length) showCode('core-instructions',data.foundation);
    if(data.phase && !data.done) for (const key of data.target ? [data.target] : keys) setPhase(key,data.phase);
    if(data.error) {
      fail(data.error,data.target);
      if (data.objectAssembly) {
        showCode(data.target+'-disassembly', data.objectAssembly);
        showLLVM(data.target,data.before,data.after);
        setPhase(data.target,'Object emitted · link failed');
      }
      renderLLVM();
    }
    if(data.bytes) {
      const target=targets[data.target] ?? sourceTargets[data.target];
      reportProblem(data.target+'-error',null);
      if (data.before !== undefined) showLLVM(data.target,data.before,data.after);
      showCode(data.target+'-disassembly',data.disassembly);
      outputPanes.get(data.target+'-disassembly').setDownload(data.bytes, {label:data.target==='c'?'Download C':data.target==='roku'?'Download BrightScript':target.label, filename:downloadName(data.target,target.extension), type:target.mime??'application/octet-stream'});
      setPhase(data.target); runner.completed.add(data.target);
      runner.timings[target.label]=data.ms; showTimings();
    }
    if(data.done)finish();
  };
  worker.postMessage({compiler:compilerSelection(), library:project.library ?? '.tower', id,source:text,foundation,bedrock,targetKeys:keys,inputs:linkInputs, files:editingModule ? undefined : projectSources(project), drive:project.files, builtins:project.builtins, entry:editingModule ? activePath : projectSources(project)[0]?.path,optimize:$('optimize').checked,comments:$('preserve-comments').checked});
}
function showTimings() {
  const a = runners.interpreter?.timings ?? {}, b = runners.llvm?.timings ?? {};
  const values = [['Tower load', a.load, a.loadCached], ['Tower compile', a.tower], ['Instructions', a.instructions],
    ['Graph run', a.execute], ['Fast LLVM', runners.fast?.timings?.optimize], ['Fast reconstruction', runners.fast?.timings?.reconstruct], ['Fast prepare', runners.fast?.timings?.prepare], ['Bytecode package', runners.fast?.timings?.package], ['Fast run', runners.fast?.timings?.execute], ['LLVM load', b.llvmLoad, b.llvmLoadCached], ['LLVM parse', b.parse],
    ['LLVM raw', b.before], ['LLVM optimize', b.after], ['LLVM emit', b.emit], ['Link', b.link],
    ['LLVM disassembly', b.disassembly], ['LLVM compile total', b.llvm], ['LLVM run', b.execute]];
  for(const [label,ms] of Object.entries(runners.native?.timings??{})) values.push([label+' compile',ms]);
  const shown = values.filter(([label]) => selectedTargets.wasm || !label.startsWith('LLVM') && label !== 'Link');
  const existing = new Map([...$('timings').children].map(value=>[value.dataset.label,value]));
  const elements = shown.map(([label, ms, cached]) => {
    const value = existing.get(label) ?? node('span'); value.dataset.label = label;
    const text = `${label} ${ms === undefined ? '—' : ms.toFixed(1) + ' ms'}${cached ? ' (cached)' : ''}`;
    if (value.textContent !== text) value.textContent = text;
    value.title = cached ? 'Time measured this run to reuse cached compiler state.' :
      label === 'LLVM compile total' ? 'Total includes the LLVM phases above; it is not an additional stage.' :
      label === 'Instructions' ? 'Format shared Foundation nodes as compilable Tower source; no separate bytecode is built.' : label;
    return value;
  });
  if (elements.some((element,index)=>$('timings').children[index]!==element) || elements.length!==$('timings').children.length) $('timings').replaceChildren(...elements);
  $('timings').title = 'Backend branches run in parallel; each is listed in pipeline order. Totals include their detailed phases.';
  if (runners.interpreter?.result?.steps !== undefined) $('steps').textContent = `${runners.interpreter.result.steps.toLocaleString()} steps`;
}
function clearNative(key) {
  outputPanes.get(key+'-disassembly').clearDownload();
  delete llvmViews[key];
  showCode(key+'-disassembly','');
  reportProblem(key+'-error',null);
}
function clearWasm() {
  outputPanes.get('wasm-disassembly').clearDownload();
  showCode('wasm-disassembly',''); delete llvmViews.wasm;
}
function clearCompiled() {
  ++artifactRevision;
  outputPanes.get('fast-disassembly').clearDownload(); showCode('fast-disassembly','');
  for(const key of [...nativeTargetKeys,...Object.keys(sourceTargets)]) { clearNative(key); setPhase(key); }
  clearWasm(); llvmViews={}; $('steps').textContent = '';
  for (const id of ['core-instructions', 'llvm-before', 'llvm-after']) showCode(id,'');
  runners = {}; showTimings();
  $('compiler-inputs').textContent = $('wasm-build').textContent = $('guest-run').textContent = '';
  for (const backend of backendIds) {
    runnerPanes.get(backend).setGraphicsStatus('');
    runnerPanes.get(backend).clearOutputReceipt();
    $(outputId(backend)).textContent = ''; reportProblem(errorId(backend),null);
    setPhase(backend);
  }
  $('fast-limit').hidden = $('output-limit').hidden = $('llvm-output-limit').hidden = true;
}
function setExecutionStatus(text) {
  if ($('execution-status').textContent !== text) $('execution-status').textContent = text;
}
try { $('auto-execute').checked = localStorage.getItem('tower-auto-execute-v1') !== 'false'; } catch {}
function recordingOrdinaryScript() {
  return ordinaryScriptRoots.size > 0 && $('record-script').checked;
}
function standaloneScript(path) {
  return descriptorRoots.size > 0 && markedScripts.has(path) && path !== projectSources(project)[0]?.path && !project.dependencies?.includes(path);
}
function hasProjectRuntime() {
  return project?.runtime === 'temporal' || project?.runtime === 'graphics';
}
// The picker can send several changes while moving to a single backend.
// Stop obsolete work immediately, but compile only the settled selection.
const targetPickerDelayMs = 200;
function scheduleAutoExecution(delayMs = 0) {
  clearTimeout(autoTimer); autoTimer = 0;
  if (project?.compilerProject) return;
  if (!$('auto-execute').checked || dirty || executedRevision === documentRevision) return;
  if (standaloneScript(activePath) && !liveComputeProject(project.shaderPackage)) {
    if (!isExecuting()) setExecutionStatus('Finished');
    return;
  }
  if (!hasProjectRuntime() && result?.end?.status !== 'done' && (editingModule || activePath === projectSources(project)[0]?.path)) {
    $('guest-run').textContent = 'Guest · waiting for valid source';
    setExecutionStatus('Waiting for valid source'); return;
  }
  const entry = projectSources(project)[0]?.path;
  const importsProgram = !editingModule && (project.dependencies ?? []).some(path =>
    ![entry, '.tower/bedrock.tower', '.tower/foundation.tower', '.tower/tower.tower'].includes(path));
  if (!hasProjectRuntime() && (editingModule || activePath === entry) && !importsProgram && !result.events.some(event => event.status === 'statement' && event.nodes.some(item => item.production !== null && item.label.startsWith('Core')))) {
    clearCompiled(); setExecutionStatus('Syntax only'); return;
  }
  setExecutionStatus('Updating…');
  const revision = documentRevision;
  autoTimer = setTimeout(() => {
    autoTimer = 0;
    if (revision !== documentRevision || dirty || !$('auto-execute').checked) return;
    if (editor.composing) { scheduleAutoExecution(); return; }
    execute(false);
  }, editor.composing ? compositionRetryMs : delayMs);
}
let sourceTrace;
let preferredTraceBackend = 'interpreter';
function paintSourceTrace() {
  if (!sourceTrace) return;
  const invocation = Number($('trace-call').value);
  const marks = traceMarks(sourceTrace, invocation, activePath, editor.state.doc.toString());
  editor.dispatch({effects:paintTrace.of(marks)});
  $('trace-detail').textContent = '';
}
function showSourceTrace(trace) {
  sourceTrace = trace;
  const select = $('trace-call');
  if (!$('trace-source').checked) {
    $('source-trace').hidden = true;
    select.replaceChildren();
    paintSourceTrace();
    return;
  }
  select.replaceChildren(new Option('All invocations', '0'));
  for (const call of trace.calls) {
    const bytes = call.outputEnd > call.outputStart ? ' · output [' + call.outputStart + ', ' + call.outputEnd + ')' : '';
    select.add(new Option('#' + call.id + ' ' + (call.name || 'entry') + ' · occurrence ' + call.occurrence + bytes, String(call.id)));
  }
  const full = trace.calls.filter(call => call.mode === 'full').length;
  $('trace-status').textContent = 'Revision ' + trace.revision + ' · recorded calls ' + trace.calls.length
    + (trace.mapped ? '' : ' · full ' + full + ' · replay ' + (trace.calls.length - full))
    + (trace.omitted ? ' · truncated (' + trace.omitted + ' omitted)' : '');
  $('source-trace').hidden = !$('trace-source').checked;
  paintSourceTrace();
}
$('trace-call').onchange = paintSourceTrace;
$('trace-backend').onchange = event => {
  preferredTraceBackend = event.target.value;
  showSourceTrace(runners[preferredTraceBackend].trace);
};
function showBackendTrace(backend, trace) {
  runners[backend].trace = trace;
  const available = backendIds.filter(key => runners[key]?.trace);
  const select = $('trace-backend');
  select.replaceChildren(...available.map(key => new Option(targetChoices[key === 'llvm' ? 'wasm' : key].label,key)));
  select.value = available.includes(preferredTraceBackend) ? preferredTraceBackend : available[0];
  select.parentElement.hidden = false;
  const selected = runners[select.value].trace;
  if (selected !== sourceTrace) showSourceTrace(selected);
}
$('editor').addEventListener('click', event => {
  const mark = event.target.closest('.tw-executed, .tw-entered');
  if (sourceTrace && mark) $('trace-detail').textContent = mark.title;
});
function clearSourceTrace() {
  sourceTrace = undefined;
  $('trace-backend').parentElement.hidden = true;
  $('source-trace').hidden = true;
  // An edit listener runs inside the editor transaction. Its state field has
  // already dropped stale ranges. File selection can restore an older state.
  if (editor?.state.field(executionMarks, false)?.size) queueMicrotask(() => {
    if (!sourceTrace) editor.dispatch({effects:paintTrace.of(Decoration.none)});
  });
}
function stopExecution(message, preserveCompilation = false) {
  clearSourceTrace();
  clearTimeout(autoTimer); autoTimer = 0; ++executionId;
  if (computeWorker) {
    const worker = computeWorker, runner = runners.llvm;
    if (runner?.worker === worker) {
      worker.postMessage({command:'cancel',id:runner.id});
      runner.worker = null;
    }
    if (!preserveCompilation) {
      computeWorker = undefined;
      // A synchronous guest may never yield. Once the worker acknowledges
      // close, let it drain all submitted work before releasing its group.
      const timer = setTimeout(() => worker.terminate(),1000);
      worker.onmessage = ({data}) => {
        if (data.closingCompute || data.closedCompute) clearTimeout(timer);
        if (data.closedCompute) {
          if (data.error) console.error('Compute session close failed',data.error);
          worker.terminate();
        }
      };
      worker.postMessage({command:'closeCompute'});
    }
  }
  if (projectRunPending) temporalHost?.cancel();
  graphicsRun?.dispose(preserveCompilation); graphicsRun = undefined;
  projectRunPending = false; projectRunError = undefined;
  if (!preserveCompilation) for (const [worker,timer] of settlingExecutionWorkers) {
    clearTimeout(timer); worker.terminate(); settlingExecutionWorkers.delete(worker);
  }
  if (!preserveCompilation) for (const [backend,worker] of idleExecutionWorkers) {
    if (!worker.cancelledCompilation) continue;
    worker.terminate(); idleExecutionWorkers.delete(backend);
  }
  for (const backend of Object.keys(runners)) {
    const runner = runners[backend];
    if (runner?.worker) {
      const worker = runner.worker;
      const displayedGraph = runner.graphInputKey && runner.graphInputKey === worker.displayedGraphKey;
      if (runner.executing && runner.graphics) {
        retireGraphicsWorker(worker, runner.draining);
      } else if (displayedGraph || (preserveCompilation && !runner.executing)) {
        // Graph yields between bounded opcode steps. Cancel its ticket while
        // keeping the worker that owns the last displayed history.
        worker.postMessage({command:'cancel',id:runner.id});
        worker.onmessage = null;
        worker.onerror = event => {
          event.preventDefault(); worker.terminate();
          if (idleExecutionWorkers.get(backend) === worker) idleExecutionWorkers.delete(backend);
        };
        worker.cancelledCompilation = !displayedGraph;
        idleExecutionWorkers.set(backend,worker);
      } else if (preserveCompilation) {
        // A terminal reply may already be queued when the edit arrives. Give
        // that reply one UI task to return the warm worker; otherwise terminate
        // it, including a synchronous/infinite Wasm run. Explicit Cancel skips
        // this settlement and always terminates immediately.
        const retire = () => {
          clearTimeout(settlingExecutionWorkers.get(worker));
          settlingExecutionWorkers.delete(worker); worker.terminate();
        };
        settlingExecutionWorkers.set(worker,setTimeout(retire,0));
        worker.onerror = event => { event.preventDefault(); retire(); };
        worker.onmessage = ({data}) => {
          if (data.id !== runner.id || !data.result || data.result.status === 'executing') return;
          clearTimeout(settlingExecutionWorkers.get(worker)); settlingExecutionWorkers.delete(worker);
          worker.onmessage = worker.onerror = null;
          if (idleExecutionWorkers.has(backend) || runners[backend]?.worker || data.error) worker.terminate();
          else { worker.cancelledCompilation=false; idleExecutionWorkers.set(backend,worker); }
        };
      } else worker.terminate();
      runner.worker = null;
      if (project.runtime === 'graphics' && backend !== 'native') runnerPanes.get(backend).setGraphicsStatus('Cancelled');
      for (const key of backend === 'native' ? runner.keys.filter(key=>!runner.completed.has(key)) : [backend]) setPhase(key,'Cancelled');
    }
  }
  $('execute').disabled = !editor;
  $('execution-panel').setAttribute('aria-busy', 'false');
  cancelState();
  if (message) setExecutionStatus(message);
}
function executionDiagnostic(error) {
  reportProblem('editor', error ? {error,phase:'execution'} : null);
}
function publishDiagnostic(error, phase) {
  if (error?.errorFile && error.errorFile !== activePath) {
    const text=project.files.find(file=>file.path===error.errorFile)?.text ??
      (error.errorFile.startsWith('.tower/')?project.builtins[error.errorFile.slice(7,-6)]:undefined);
    let location=error.errorFile;
    if(text!==undefined && Number.isInteger(error.errorOffset)) {
      const doc=EditorState.create({doc:text}).doc;
      const diagnostic=sourceDiagnostic(doc,byteOffsets(text),error,[],error.errorFile);
      location=sourceLocation(diagnostic.file,diagnostic.line,diagnostic.column);
    }
    showError(location + ': ' + error.error); return;
  }
  diagnosticPhase = error ? phase : null;
  const diagnostic = sourceDiagnostic(editor.state.doc, byteOffsets(editor.state.doc.toString()), error, result?.snapshot?.highlights ?? [], activePath);
  editor.dispatch({ effects: setDiagnostic.of(diagnostic) });
  $('editor-error').hidden = !diagnostic;
  $('diagnostic').hidden = true;
  if (error && !diagnostic) showError(error.error);
  if (diagnostic) {
    const location=sourceLocation(diagnostic.file,diagnostic.line,diagnostic.column);
    $('editor-error').textContent = `Error · ${location}`;
    $('editor-error').setAttribute('aria-label', `Go to error at ${location}`);
    $('editor-error').title = diagnostic.message;
  }
}
function updateComparison() {
  const active = selectedBackends().map(key => runners[key]);
  const complete = active.every(runner => runner?.result);
  const a = active[0];
  const differences = complete && a ? active.slice(1).flatMap(runner => compareResults(a.result, runner.result)) : null;
  const nativeRunning = runners.native?.worker;
  $('execution-panel').setAttribute('aria-busy', String(isExecuting()));
  let status;
  if (isExecuting()) status = 'Updating…';
  else if (active.some(runner => runner?.failure)) status = 'Comparison unavailable';
  else if (differences) {
    status = differences.length ? 'Backend mismatch · ' + [...new Set(differences)].join(', ') :
      (a.result.status === 'error' ? 'Failed' : 'Finished') + (active.length > 1 ? a.result.outputTruncated ? ' · captured results match (output limited)' : ' · backends match' : '');
  } else status = active.length ? 'Updating…' : 'No execution targets selected';
  if (!active.length && !isExecuting() && project.runtime === 'graphics') status = 'Finished';
  if (!isExecuting() && projectRunError) status = 'Failed';
  if(!nativeRunning && runners.native?.failure) status += ' · target build failed';
  setExecutionStatus(status);
  $('execute').disabled = isExecuting();
  if (!isExecuting() && !executionError && result?.end?.status === 'done') executionDiagnostic(null);
  cancelState();
}
function retainShaderModules(modules) {
  if (!modules || !project.shaderPackage?.imports) return;
  project.shaderPackage.target = shaderTarget;
  project.shaderPackage.modules = modules;
  project.shaderPackage.compilerSha256 = modules[0].compilerSha256;
  persist();
}
function retainComputeDeclaration(payload) {
  if (!payload || !project.shaderPackage?.request) return;
  project.shaderPackage.payload = payload;
  project.checkedShader = {key:payload.key, sha256:payload.sha256};
  persist();
}

async function runEditorProject(id) {
  const panel = $('project-output'), canvas = $('graphics-canvas');
  panel.hidden = false;
  projectRunPending = true;
  $('execution-panel').setAttribute('aria-busy', 'true');
  try {
    if (project.runtime === 'graphics') {
      if (liveComputeProject(project.shaderPackage)) throw Error('Select WebAssembly to execute the editable compute import');
      graphicsRun = startGraphicsProject({project, canvas, revision:documentRevision});
      const result = await graphicsRun.done;
      if (id !== executionId) return;
      retainShaderModules(result.shaderModules);
      retainComputeDeclaration(result.declaration);
      panel.textContent = [result.summary, result.output].filter(Boolean).join('\n');
    } else {
      temporalHost ??= createTemporalProjectHost();
      const owner = project, requested = owner.stdin;
      const receipt = await temporalHost.run({...owner,
        stdin:() => $('auto-execute').checked ? owner.stdin : requested});
      if (id !== executionId) return;
      const heading = (receipt.retained ? 'Retained input' : 'Initial input') +
        ' · ' + receipt.callbackEntries + (receipt.callbackEntries === 1 ? ' callback entry' : ' callback entries');
      panel.replaceChildren(node('strong', '', heading));
      for (const {label, value, entries} of receipt.rows) {
        const row = node('span', 'receipt-row', label + ' = ' + value + ' · ' + entries + (entries === 1 ? ' entry' : ' entries'));
        row.dataset.temporalRow = label; row.dataset.entries = String(entries);
        if (entries) row.classList.add('execution-ping');
        panel.append(row);
      }
      if (receipt.output) panel.append(node('span', 'guest-stdout', receipt.output));
    }

  } catch (error) {
    if (id !== executionId) return;
    panel.textContent = error.message;
    projectRunError = error;
    setExecutionStatus('Failed');
  } finally {
    if (id === executionId) {
      projectRunPending = false;
      updateComparison();
      controls();
    }
  }
}
function execute(freshProgram = true) {
  if (project?.compilerProject) { rebuildCompiler(); return; }
  stopExecution(undefined,true); runners = {};
  executedRevision = documentRevision; executionError = null;
  $('compiler-inputs').textContent = $('wasm-build').textContent = '';
  $('guest-run').textContent = '';
  setExecutionStatus('Updating…');
  $('execute').disabled = true; $('cancel-execution').disabled = false;
  const id = executionId, text = editor.state.doc.toString();
  const scriptProgram = recordingOrdinaryScript() && !editingModule ? project.id : undefined;
  const backends = selectedBackends(), compute = liveComputeProject(project.shaderPackage);
  const frontendBackend = compute && backends.includes('llvm') ? 'llvm' : backends[0];
  const graphics = project.runtime === 'graphics';
  const panel = $('project-output');
  panel.replaceChildren();
  panel.hidden = !hasProjectRuntime();
  if (project.runtime === 'temporal' || (graphics && !frontendBackend)) runEditorProject(id);
  // Borrow code only from this generation's live worker. Each backend owns
  // its compiler instance, linear memory and retained execution separately.
  const warmedLLVM = () => (idleExecutionWorkers.get('llvm') ?? runners.llvm?.worker)?.warmedLLVM;
  const dispatchDependents = formatted => {
    if (id !== executionId) return;
    for (const backend of backends) {
      const runner = runners[backend];
      if (!runner?.request || !runner.worker) continue;
      if (backend === 'fast') runner.request.warmedLLVM = warmedLLVM();
      runner.worker.postMessage({...runner.request,formatted});
      runner.request = null;
    }
  };
  for (const backend of backends) {
    const retained = compute && backend === 'llvm';
    const worker = (retained ? computeWorker : idleExecutionWorkers.get(backend)) ?? createCompilerWorker(new URL('./execution-worker.js', import.meta.url), { type: 'module' });
    if (retained) computeWorker = worker; else idleExecutionWorkers.delete(backend);
    const runner = runners[backend] = { id, worker, output: '', timings: {} };
    if (graphics) {
      reportProblem(errorId(backend),null);
      runnerPanes.get(backend).setGraphicsStatus('Preparing frame…');
    }
    setPhase(backend,'Loading…');
    const finish = () => {
      runner.request = null;
      // If frontend production failed, let waiting backends report their own
      // diagnostic through the ordinary request path instead of stranding them.
      if (backend === frontendBackend) dispatchDependents();
      worker.onmessage = worker.onerror = null;
      if (retained) {
        if (runner.crashed) { computeWorker = undefined; worker.terminate(); }
        else worker.onerror = () => { if (computeWorker === worker) computeWorker = undefined; };
      } else if (runner.failure && !runner.retainedGraph && (!scriptProgram || runner.crashed)) worker.terminate(); else { worker.cancelledCompilation=false; idleExecutionWorkers.set(backend, worker); }
      runner.worker = null; showTimings(); updateComparison();
    };
    const fail = message => {
      if (graphics) runnerPanes.get(backend).setGraphicsStatus('');
      if (backend === frontendBackend) $('guest-run').textContent = runner.entered ? 'Guest · execution stopped' : 'Guest · compiler unavailable before entry';
      if (graphics && backend === frontendBackend) {
        panel.textContent = message;
        projectRunError = message;
      }
      if (backend === 'fast' && !runner.hasBytecode) { outputPanes.get('fast-disassembly').clearDownload(); showCode('fast-disassembly',''); }
      if (!scriptProgram && !runner.retainedGraph) {
        runnerPanes.get(backend).clearOutputReceipt();
        $(outputId(backend)).textContent='';
      }
      runner.failure = message; reportProblem(errorId(backend),message);
      setPhase(backend,'Unavailable'); finish();
    };
    worker.onerror = event => { event.preventDefault(); runner.crashed = true; if (id === executionId) fail(event.message || 'Execution worker stopped'); };
    worker.onmessage = async ({ data }) => {
      if (id !== executionId || data.id !== id) return;
      if (data.opcodeReceipt?.writeBase !== undefined && data.opcodeReceipt.writes === undefined) {
        if (data.opcodeReceipt.writeBase !== worker.displayedStreamId || !worker.displayedWrites ||
            data.opcodeReceipt.revision !== worker.displayedGraphSource || runner.graphInputKey !== worker.displayedGraphKey) {
          fail('Missing displayed temporal write table');
          return;
        }
        data.opcodeReceipt.writes = data.stream.effects = worker.displayedWrites;
      }
      if (data.draining) { runner.draining = true; return; }
      if (data.ready) {
        runner.graphics = data.graphics;
        if (graphics && runner.graphics) runnerPanes.get(backend).setGraphicsStatus('Drawing…');
        runner.executing = true; worker.cancelledCompilation = false;
        worker.postMessage({command:'execute',id});
        return;
      }
      if (data.timings) { runner.timings = data.timings; showTimings(); }
      if (backend === frontendBackend && data.timings?.compilerInputs) {
        const {retained, uploads, bytes} = data.timings.compilerInputs;
        $('compiler-inputs').textContent = `Compiler · ${retained ? 'retained' : 'new'} module environment · ${uploads} source upload${uploads === 1 ? '' : 's'} (${bytes} bytes)`;
      }
      if (backend === frontendBackend && data.timings?.packagedProgram)
        $('compiler-inputs').textContent = 'Compiler · loaded packaged script image';
      else if (backend === frontendBackend && data.timings?.reusedScriptFrontend)
        $('compiler-inputs').textContent = 'Compiler · reused checked script inputs';
      if (data.error) {
        const rejected = data.graphInputRejected;
        runner.retainedGraph = runner.graphInputKey && rejected?.version === 2 &&
          rejected.acceptedRevision === worker.displayedStreamId && rejected.sourceRevision === worker.displayedGraphSource;
        const engine = backend === 'llvm' ? 'LLVM' : backend === 'fast' ? 'Fast' : 'Graph';
        fail(runner.retainedGraph ? data.error + ' · displaying ' + engine + ' revision ' + rejected.acceptedRevision : data.error);
        return;
      }
      if (data.guestStarted) {
        runner.entered = true;
        if (backend === frontendBackend) $('guest-run').textContent = 'Guest · running from entry';
      }
      if (data.timings?.wasmBuild) $('wasm-build').textContent = 'Wasm · ' + data.timings.wasmBuild;
      if (data.phase) setPhase(backend,data.phase);
      if (data.foundation !== undefined) {
        if (backend === frontendBackend) dispatchDependents(data.formatted);
        // Semantic compilation has succeeded. A previous run's diagnostic no
        // longer applies, even if this new program executes indefinitely.
        if (!executionError && diagnosticPhase === 'execution') executionDiagnostic(null);
        runner.formatted=true;
        if (backend === selectedBackends()[0]) showCode('core-instructions',data.foundation);
      }
      if (data.bytecode) {
        runner.hasBytecode = true;
        showCode('fast-disassembly',data.disassembly);
        outputPanes.get('fast-disassembly').setDownload(data.bytecode,{label:'.towerbc v1',filename:downloadName('fast','towerbc')});
        $('fast-size').title = `${data.cache.codeBytes} bytes of packed code; ${data.cache.cacheCapacityBytes} bytes of cache storage. Package also includes canonical foundation for validation and reconstruction.`;
      }
      if(data.fastLLVM) showLLVM('fast',data.fastLLVM.before,data.fastLLVM.after);
      if (data.llvm) {
        runner.compiled=true;
        showLLVM('wasm',data.llvm.before,data.llvm.after);
        showCode('wasm-disassembly',data.llvm.disassembly);
        outputPanes.get('wasm-disassembly').setDownload(data.llvm.wasm, {label:'WASM', filename:downloadName('wasm','wasm'), type:'application/wasm'});
      }
      const answer = data.result;
      if (!answer) return;
      if (scriptProgram) {
        if (answer.status === 'executing') return;
        reportProblem(errorId(backend),null);
        if (answer.script) {
          const panel = $(outputId(backend)), decoder = new TextDecoder();
          const rows = answer.script.rows;
          if (!panel.hasAttribute('data-generation')) {
            runnerPanes.get(backend).clearOutputReceipt();
            panel.replaceChildren();
          }
          panel.dataset.generation = answer.script.generation;
          for (const [i,row] of rows.entries()) {
            const text = decoder.decode(row.bytes,{stream:i + 1 < rows.length});
            const span = panel.children[i] ?? panel.appendChild(document.createElement('span'));
            if (row.reused || !text) span.textContent = text;
            else span.replaceChildren(node('mark','stdout-change',text));
            span.dataset.entries = row.entries;
            span.dataset.reused = row.reused;
            span.title = row.reused ? 'Retained output' : row.entries + ' function entries';
            runner.output += text;
          }
          while (panel.children.length > rows.length) panel.lastElementChild.remove();
        }
      } else if (data.stream && answer.status !== 'executing') {
        // A temporal terminal reply owns the complete displayed text.
        // showStream installs its text and marks together below.
        runner.output = answer.output ?? '';
        runner.displayStarted = true;
        reportProblem(errorId(backend),null);
      } else {
        if (!runner.displayStarted) {
          runnerPanes.get(backend).clearOutputReceipt();
          $(outputId(backend)).textContent=''; reportProblem(errorId(backend),null);
          runner.displayStarted=true;
        }
        if (answer.output) { runner.output += answer.output; $(outputId(backend)).append(document.createTextNode(answer.output)); }
      }
      $(backend === 'interpreter' ? 'output-limit' : backend === 'fast' ? 'fast-limit' : 'llvm-output-limit').hidden = !answer.outputTruncated;
      if (answer.status === 'executing') return;
      if (backend === frontendBackend) {
        const ran = runner.timings.execute !== undefined;
        $('guest-run').textContent = ran ? `Guest · ${answer.status === 'done' ? 'finished' : 'failed'}${answer.steps === undefined ? '' : ' · ' + answer.steps + ' steps'}` : 'Guest · compile failed before entry';
      }
      if (answer.script && backend === frontendBackend) {
        const entries = answer.script.rows.reduce((sum,row) => sum + row.entries,0);
        $('guest-run').textContent = 'Guest · generation ' + answer.script.generation + ' · ' + entries + ' function entries';
      }
      if (data.graphicsFrame) {
        if (backend === frontendBackend) {
          try {
            const summary = presentGraphicsFrame($('graphics-canvas'), data.graphicsFrame);
            retainShaderModules(data.graphicsFrame.shaderModules);
            retainComputeDeclaration(data.graphicsFrame.declaration);
            $('guest-run').textContent += ' · ' + summary;
            if (graphics) panel.textContent = summary;
          }
          catch (error) { fail(error.message); return; }
        } else data.graphicsFrame.bitmap?.close();
      }
      if (graphics) runnerPanes.get(backend).setGraphicsStatus(data.graphicsFrame?.summary ?? '');
      if (data.stream) {
        runnerPanes.get(backend).showStream(runner.output,data.stream);
        worker.displayedStreamId = id;
        worker.displayedWrites = data.opcodeReceipt?.writes;
        worker.displayedGraphSource = data.opcodeReceipt?.revision;
        worker.displayedGraphKey = runner.graphInputKey;
        worker.displayedStdin = runner.stdin;
        worker.supportsInputSplice = data.supportsSplice;
        worker.artifactRevision = artifactRevision;
      }
      else if (data.streamStatus) runnerPanes.get(backend).streamStatus(data.streamStatus);
      if (data.trace?.revision === id && !standaloneScript(activePath)) {
        if (data.stream?.mode === 'wholeProgramTemporal' && $('trace-source').checked)
          showBackendTrace(backend,data.trace);
        else if (backend === frontendBackend) showSourceTrace(data.trace);
      }
      runner.result = { ...answer, output: runner.output };
      setPhase(backend,answer.status === 'error' ? 'Failed' : '');
      if (answer.status === 'error') {
        if (graphics && backend === frontendBackend) panel.textContent = answer.error;
        if (backend === 'fast' && !runner.formatted) { outputPanes.get('fast-disassembly').clearDownload(); showCode('fast-disassembly',''); }
        if (backend === selectedBackends()[0] && !runner.formatted) showCode('core-instructions','');
        if (backend === 'llvm' && !data.llvm && !runner.compiled && data.accepted === undefined) { clearWasm(); renderLLVM(); }
        reportProblem(errorId(backend),answer.error);
        if (!executionError) { executionError = answer; executionDiagnostic(answer); }
      }
      finish();
    };
    const entry = editingModule ? activePath : projectSources(project)[0]?.path;
    const pointerBytes = selectedTargets.wasm || !selectedNativeKeys().length ? 4 : 8;
    const optimize = $('optimize').checked, comments = $('preserve-comments').checked;
    const wholeProgramTemporal = project.temporalInput === true && !scriptProgram;
    const stdin = project.stdin ?? '';
    const temporalInput = {};
    if (wholeProgramTemporal) {
      const streamKey = JSON.stringify([project.id,documentRevision,temporalSessionRevision,entry,pointerBytes,optimize,comments]);
      runner.graphInputKey = streamKey;
      runner.stdin = stdin;
      Object.assign(temporalInput,{streamKey,graphTemporalVersion:2,displayedStreamId:worker.displayedStreamId});
      if (worker.displayedGraphKey === streamKey) {
        if (stdinEdit && stdinEdit.previous === worker.displayedStdin && stdinEdit.current === stdin) {
          temporalInput.stdinReplacement = {base:worker.displayedStreamId,offset:stdinEdit.offset,removed:stdinEdit.removed,text:stdinEdit.text};
        } else if (stdin === worker.displayedStdin) {
          temporalInput.stdinReplacement = {base:worker.displayedStreamId,offset:0,removed:0,text:''};
        }
        if (!compute && worker.supportsInputSplice && worker.artifactRevision === artifactRevision) {
          runner.formatted = true;
          runner.compiled = backend === 'llvm';
          runner.hasBytecode = backend === 'fast';
          worker.postMessage({command:'repairInput',id,backend,wholeProgramTemporal,sourceRevision:worker.displayedGraphSource,
            ...temporalInput,...(worker.displayedWrites && {retainedWriteTable:worker.displayedStreamId}),
            ...(!temporalInput.stdinReplacement && {stdin})});
          continue;
        }
      }
    }
    const request = {scriptProgram, freshProgram, trace:backend === 'interpreter' && $('trace-source').checked,
      compiler:compilerSelection(),library:project.library ?? '.tower',id,source:text,foundation,bedrock,backend,
      files:editingModule ? undefined : projectSources(project),drive:project.files,shaderPackage:project.shaderPackage,
      checkedShader:project.checkedShader,builtins:project.builtins,stdin,entry,pointerBytes,inputs:linkInputsForTarget(linkInputs,'wasm'),
      optimize,comments,wholeProgramTemporal,...temporalInput};
    if (compute) {
      request.entry = projectSources(project)[0].path;
      request.sourceRevision = computeSourceRevision;
    }
    if (compute || backend === frontendBackend) {
      if (backend === 'fast') request.warmedLLVM = warmedLLVM();
      worker.postMessage(request);
    }
    // Editing mutates project sources before the next compilation is admitted.
    // Installed reactor/link buffers are immutable; keep those borrowed until
    // postMessage rather than copying large compiler binaries an extra time.
    else runner.request = {...request,...structuredClone({files:request.files,drive:request.drive,builtins:request.builtins})};
  }
  if(buildKeys().length) compileNative(id,text);
  updateComparison();
}
function node(tag, className, text) {
  const value = document.createElement(tag);
  if (className) value.className = className;
  if (text !== undefined) value.textContent = text;
  return value;
}
function empty(container, title, description) {
  const box = node('div', 'empty');
  box.append(node('span', 'empty-icon', '{ }'), node('strong', '', title), node('p', '', description));
  container.replaceChildren(box);
}
function controls() {
  cancelState();
  $('auto-execute').disabled = !editor;
  $('whole-program-temporal').disabled = !editor || !project || !!project.compilerProject;
  $('execute').disabled = !editor || isExecuting();
  for (const id of ['open', 'save', 'new-project', 'new-file', 'project-kind']) $(id).disabled = !editor;
  $('restore').disabled = !editor || !editingModule && !restoreSources().has(activePath);
  // Keep the last result visible while typing, but do not use its old spans.
  for (const id of ['tree']) {
    $(id).inert = dirty;
    $(id).setAttribute('aria-busy', String(dirty));
  }
}
function showError(message) {
  $('diagnostic').hidden = false;
  $('error-message').textContent = message;
}
function clearInspection() {
  diagnosticDelay.reset(documentRevision);
  diagnosticPhase = null;
  result = null;
  $('diagnostic').hidden = true;
  $('editor-error').hidden = true;
  if (editor) editor.dispatch({ effects: setDiagnostic.of(null) });
  $('revision').textContent = 'Revision 0';
  $('tree-caption').textContent = 'Document';
  $('keywords').replaceChildren(); $('rules').replaceChildren(); $('token-rules').replaceChildren();
  $('node-info').textContent = 'Tree spans refer to UTF-8 source bytes.';
  empty($('tree'), 'Document', '');
}
function sourceRange(start, end, scroll = true) {
  const from = offsets[Math.min(start, offsets.length - 1)] ?? 0;
  const to = offsets[Math.min(end, offsets.length - 1)] ?? from;
  const effects = [selectSpan.of(from < to ? Decoration.set([Decoration.mark({ class: 'tw-selected' }).range(from, to)]) : Decoration.none)];
  if (scroll) effects.push(EditorView.scrollIntoView(from, { y: 'center' }));
  editor.dispatch({ effects });
}
function chooseNode(item, target, event) {
  $('tree').querySelectorAll('.selected').forEach(element => element.classList.remove('selected'));
  target.classList.add('selected');
  sourceRange(item.start, item.end);
  const rule = item.production === null ? 'token' : `production ${item.production}`;
  $('node-info').textContent = `${item.role ? item.role + ' · ' : ''}${item.label} · ${rule} · bytes [${item.start}, ${item.end}) · node ${item.id}`;
  if (item.origin) {
    const trace = event.expansions?.[item.origin.expansion];
    $('node-info').textContent += ` · ${item.origin.generated ? 'generated' : 'captured'}${trace ? ' by ' + trace.rule : ''} · template bytes [${item.origin.templateStart}, ${item.origin.templateEnd})`;
  }
}
function renderTree() {
  $('tree-caption').textContent = 'Document';
  const list = node('ul'), row = node('li'), documentTree = node('details'); documentTree.open = true;
  const heading = node('summary', 'document-root', 'Document'), roots = node('ul', 'document-children');
  heading.addEventListener('click', () => {
    chooseNode({ label: 'Document', start: 0, end: offsets.length - 1, production: 'root', id: 'document' }, heading, {});
  });
  documentTree.append(heading, roots); row.append(documentTree); list.append(row);
  const events = result?.events ?? [];
  const firstStatement = events.findIndex(event => event.status === 'statement');
  events.forEach((event, eventIndex) => {
    const nodes = event.nodes, children = nodes.map(() => []);
    nodes.forEach((item, index) => { if (item.parent !== null) children[item.parent].push(index); });
    const locations = replacementLocations(event);
    const showTokens = $('tokens').checked;
    function append(index, parent, depth) {
      const item = nodes[index];
      if (!showTokens && item.production === null && !item.role) return;
      const row = node('li'); row.dataset.eventIndex = eventIndex; row.dataset.nodeIndex = index;
      const childIndexes = children[index].filter(i => showTokens || nodes[i].production !== null || nodes[i].role);
      const traces = locations.get(index) ?? [];
      const expandable = childIndexes.length || traces.length;
      const control = node(expandable ? 'summary' : 'button', expandable ? '' : 'leaf');
      if (item.role) control.append(node('span', 'node-role', '$' + item.role));
      const label = index === 0 && event.status === 'declaration'
        ? nodes.filter(n => n.production === null).slice(0, 2).map(n => n.label).join(' ')
        : item.label.startsWith('capture(') && item.role ? 'capture list' : item.label;
      control.append(node('span', item.production === null ? 'node-token' : 'node-label', label), node('span', 'node-span', item.start + '...' + item.end));
      if (index === 0 && event.status === 'statement') {
        const excerpt = source.slice(offsets[item.start], offsets[item.end]).split('\n')[0].slice(0, 70);
        control.append(node('span', 'node-preview', excerpt));
      }
      control.title = item.label + ' | bytes [' + item.start + ', ' + item.end + ')';
      if (item.origin?.generated) control.append(node('span', 'node-span', 'generated'));
      control.addEventListener('click', () => { chooseNode(item, control, event); });
      if (expandable) {
        const details = node('details'), descendants = node('ul'); let loaded = false;
        const populate = () => {
          if (loaded || !details.open) return; loaded = true;
          if (traces.length) {
            const replacement = node('li', 'replacement-preview');
            for (const trace of traces) {
              const button = node('button', 'leaf replacement', 'replace ' + trace.rule);
              button.addEventListener('click', () => {
                chooseNode({ label: 'replace ' + trace.rule, start: trace.start, end: trace.end, production: 'replacement', id: index }, button, event);
                $('node-info').textContent += ' | definition bytes [' + trace.definitionStart + ', ' + trace.definitionEnd + ')';
              });
              replacement.append(button);
            }
            const selected = [], pending = [index];
            while (pending.length) { const i = pending.pop(); selected.push(nodes[i]); pending.push(...children[i].slice().reverse()); }
            const code = node('pre', 'expanded-code', expandedCode(selected));
            code.setAttribute('aria-label', 'Fully expanded replacement');
            code.title = 'Final replacement subtree; spacing normalized, skipped comments omitted.';
            replacement.append(code); descendants.append(replacement);
          }
          for (const child of childIndexes) append(child, descendants, depth + 1);
        };
        details.open = eventIndex === firstStatement && depth < 3;
        details.append(control, descendants); details.addEventListener('toggle', populate);
        row.append(details); populate();
      } else row.append(control);
      parent.append(row);
    }
    if (nodes.length) append(0, roots, 0);
  });
  $('tree').replaceChildren(list);
}
function renderGrammar(snapshot) {
  $('revision').textContent = `Revision ${snapshot?.revision ?? 0}`;
  $('keywords').replaceChildren(...(snapshot?.keywords ?? ['parse']).map(word => node('code', '', word)));
  $('rules').replaceChildren();
  for (const rule of snapshot?.rules ?? []) {
    const row = node('div', 'rule'); row.append(node('strong', '', rule.name + (rule.pending ? ' (pending)' : '')), node('code', '', rule.definition)); $('rules').append(row);
  }
  if (!snapshot?.rules.length) $('rules').append(node('p', 'empty', 'Only the bootstrap declaration grammar is installed.'));
  $('token-rules').replaceChildren(node('p', 'eyebrow', 'TOKEN RULES'));
  for (const token of snapshot?.tokens ?? []) {
    const row = node('div', 'rule');
    row.append(node('strong', '', `${token.skip ? 'skip' : 'token'} ${token.name}`),
      node('code', '', `/${token.pattern}/${token.contextual ? ' when expected' : ''}${token.kind ? ' as ' + token.kind : ''}`));
    $('token-rules').append(row);
  }
}
function render() {
  const snapshot = result.snapshot;
  const decorations = towerDecorations(editor.state.doc.toString(), snapshot.highlights);
  const error = result.end?.status === 'error' ? result.end : executionError;
  const awaitingExecution = diagnosticPhase === 'execution' && result.end?.status === 'done' && $('auto-execute').checked &&
    (executedRevision !== documentRevision || isExecuting()) &&
    result.events.some(event => event.status === 'statement' && event.nodes.some(item => item.production !== null && item.label.startsWith('Core')));
  editor.dispatch({effects:paint.of(decorations)});
  if (!awaitingExecution) reportProblem('editor', error ? {error,phase:result.end?.status === 'error' ? 'parse' : 'execution'} : null);
  renderTree(); renderGrammar(snapshot);
  const prefix = result.end?.status === 'error' ? 'Stopped' : result.end?.status === 'done' ? 'Complete' : 'Paused';
  $('status').textContent = `${prefix} · ${snapshot.revision} grammar revisions · ${result.ms.toFixed(1)} ms`;
  $('runtime').classList.add('ready'); $('runtime-text').textContent = 'WASM ready';
}
async function perform(method) {
  // One request in flight, one latest pending request. Completed requests keep
  // the warm worker; newer edits coalesce while obsolete replies are discarded.
  if (busy) { queued = method; return; }
  cancelAnimationFrame(frame); frame = 0; queued = null;
  const ticket = ++generation;
  if (/\.wgsl$/i.test(activePath) || activePath.endsWith('.shader.json')) {
    dirty = false; result = null; clearInspection(); controls();
    $('status').textContent = /\.wgsl$/i.test(activePath) ? 'Archived WGSL · open for inspection or export' : 'WebGPU stage declarations';
    scheduleAutoExecution(); return;
  }
  method = 'analyze';
  source = editor.state.doc.toString(); offsets = byteOffsets(source);
  busy = true; controls(); $('status').textContent = 'Tower is parsing…';
  try {
    const command = pendingScriptCommand; pendingScriptCommand = undefined;
    const answer = await engine.request(method, source, command);
    if (ticket !== generation) return;
    result = answer; dirty = false;
    project.dependencies = answer.dependencies ?? []; scriptRoots = new Set(answer.scriptRoots);
    if (answer.ordinaryScriptRoots) ordinaryScriptRoots = new Set(answer.ordinaryScriptRoots);
    descriptorRoots = new Set(answer.descriptors);
    renderScript(answer.script, answer.scriptFiles);
    if (standaloneScript(activePath) && $('trace-source').checked) {
      if (scriptPublication?.trace) showSourceTrace(scriptPublication.trace);
      else clearSourceTrace();
    }
    if (answer.script && !scriptPublication && !command && scriptRoots.size && !pendingScriptCommand) submitScriptInput('load');
    renderFiles();
    render(); scheduleAutoExecution();
  } catch (error) {
    if (ticket !== generation) return;
    dirty = true; scriptRoots.clear(); renderScript(); renderFiles(); clearInspection(); showError(error.message);
    $('status').textContent = 'Unable to finish. Edit the source to retry.';
    $('runtime').classList.remove('ready'); $('runtime-text').textContent = 'WASM stopped';
  } finally {
    busy = false; controls();
    if (queued) schedule(queued);
  }
}
function schedule(method = 'analyze') {
  queued = method;
  if (frame || busy) return;
  frame = requestAnimationFrame(() => {
    frame = 0;
    // Do not disturb a mobile/IME composition with parse decorations.
    if (editor.composing) { schedule(queued); return; }
    perform(queued);
  });
}
function captureDocument() {
  if (!project || !editor || !activePath) return;
  const text = editor.state.doc.toString();
  if (editingModule) project.builtins[editingModule] = text;
  else project.files.find(file => file.path === activePath).text = text;
  foundation = project.builtins.foundation; bedrock = project.builtins.bedrock;
  project.active = activePath; project.links = linkInputs;
}
async function persist() {
  captureDocument();
  if (!project) return;
  const sequence = ++saveSequence;
  $('project-storage').textContent = 'Saving...';
  try {
    if (!storage) throw new Error('Browser storage unavailable');
    await storage.save(project);
    if (sequence === saveSequence) $('project-storage').textContent = 'Saved in browser';
  } catch (error) {
    if (sequence === saveSequence) $('project-storage').textContent = 'Not saved: ' + error.message + '. Use Save to download.';
  }
}
window.addEventListener('pagehide', () => {
  cancelCompilerOpen();
  retainedCompilerObjects = undefined;
  cancelCompilerBuild();
  storage?.checkpoint();
  editorLanguage.stop();
  stopExecution();
  temporalHost?.dispose(); temporalHost = undefined;
  disposeGraphicsCanvas($('graphics-canvas'));
});
document.addEventListener('visibilitychange', () => { if (document.hidden) storage?.checkpoint(); });
function changed(deferDiagnostics = editor.hasFocus) {
  ++saveSequence; // an older write must not mark these newer edits as saved
  cancelAnimationFrame(frame); frame=0;
  ++documentRevision;
  if (deferDiagnostics) diagnosticDelay.edit(documentRevision);
  else diagnosticDelay.reset(documentRevision);
  if (standaloneScript(activePath) && !liveComputeProject(project.shaderPackage)) clearSourceTrace();
  else stopExecution($('auto-execute').checked ? 'Updating…' : isExecuting() ? 'Cancelled by edit' : 'Ready',true);
  executionError = null; captureDocument();
  ++generation;
  dirty = true; controls();
  $('node-info').textContent = 'Tree spans refer to UTF-8 source bytes.';
  $('status').textContent = 'Updating...';
  $('project-storage').textContent = 'Unsaved changes';
  persist();
  scheduleCompilerBuild();
  schedule();
}
function replaceSource(text) {
  editor.dispatch({ changes: { from: 0, to: editor.state.doc.length, insert: text } });
  schedule();
}
let scriptRoots = new Set(), ordinaryScriptRoots = new Set(), descriptorRoots = new Set(), markedScripts = new Set(), pendingScriptCommand, scriptPublication;
function renderScript(script, files) {
  markedScripts = new Set(files);
  scriptPublication = script?.receipt;
  const controls = $('script-controls'), status = $('script-source-status'), select = $('script-path');
  controls.hidden = status.hidden = !script;
  const previous = select.value;
  select.replaceChildren(...[...descriptorRoots].map(path => new Option(path,path)));
  if (descriptorRoots.has(previous)) select.value = previous;
  if (script) {
    const {files,ranges} = script.edit;
    status.textContent = script.edit.error ?? `Script sources · ${files} file update${files === 1 ? '' : 's'} · ${ranges} changed range${ranges === 1 ? '' : 's'}.`;
  }
  const r = scriptPublication;
  const details = [];
  if (r) {
    details.push(r.action);
    if (r.error) details.push(r.error);
    if (r.generation && r.generation !== '0') details.push('generation ' + r.generation, 'value ' + r.value);
    if (r.entries !== undefined) details.push(r.entries + (r.entries === 1 ? ' guest entry' : ' guest entries'));
    if (r.compilations !== undefined) details.push(r.compilations + (r.compilations === 1 ? ' compilation' : ' compilations'));
  }
  $('script-result').textContent = details.join(' · ');
}
function submitScriptInput(action) {
  // A reply already in flight describes the previous script selection or input.
  ++generation;
  if (standaloneScript(activePath)) clearSourceTrace();
  pendingScriptCommand = {action, path:$('script-path').value, input:project.stdin ?? ''};
  schedule();
}
$('script-path').onchange = () => submitScriptInput('load');
function renderFiles() {
  const visible = projects.filter(p => !replacedStdinExamples.has(p.id) || p === project);
  $('project-kind').replaceChildren(...visible.map(p => new Option(p.name, p.id)));
  if (compilerOnDemand) $('project-kind').add(new Option('Tower Compiler', compilerProjectId));
  $('project-kind').value = compilerRequest ? compilerProjectId : project.id;
  const tree = $('file-tree');
  const opened = new Map([...tree.querySelectorAll('details')].map(el => [el.dataset.path, el.open]));
  tree.replaceChildren();
  const add = (parent, path, label, builtin = false) => {
    const button = node('button', 'file-entry', label); button.dataset.path = path;
    button.setAttribute('aria-current', String(path === activePath)); button.title = path;
    if (builtin) button.append(node('span', 'builtin-badge', 'library'));
    if (!builtin && markedScripts.has(path)) {
      button.append(node('span', 'builtin-badge', 'script'));
      button.title = scriptRoots.has(path) ? path + ' · Direct script import' : path + ' · Imported by the script';
    }
    button.onclick = () => selectFile(path); parent.append(button);
  };
  for (const path of project.dependencies ?? []) {
    const name = path.startsWith('.tower/') ? path.slice(7, -6) : '';
    if (Object.hasOwn(project.builtins, name)) add(tree, path, name + '.tower', true);
  }
  if (descriptorRoots.size || recordingOrdinaryScript()) {
    const service = node('div', 'file-entry', 'Script compiler services');
    service.title = descriptorRoots.size ? 'Checked byte-entry session' : 'Ordered output recording for ordinary script calls';
    service.append(node('span', 'builtin-badge', 'implicit runtime'));
    tree.append(service);
  }
  const root = node('div', 'project-files'); tree.append(root);
  root.append(node('div', 'project-root', project.name));
  const folders = new Map([['', root]]);
  for (const file of project.files) {
    const parts = file.path.split('/'); let parent = root, path = '';
    for (const part of parts.slice(0,-1)) {
      path = path ? path + '/' + part : part;
      if (!folders.has(path)) {
        const folder = node('details', 'file-folder'); folder.dataset.path = path; folder.open = opened.get(path) ?? (!project.compilerProject || activePath.startsWith(path + '/'));
        folder.append(node('summary', '', part)); parent.append(folder); folders.set(path, folder);
      }
      parent = folders.get(path);
    }
    add(parent, file.path, parts.at(-1));
  }
  for (const id of ['rename-file','delete-file','move-file-up']) $(id).disabled = !!editingModule;
  $('delete-file').disabled ||= project.files.length === 1;
  $('move-file-up').disabled ||= project.files[0].path === activePath;
  $('restore').disabled = !editingModule && !restoreSources().has(activePath);
  $('compiler-controls').hidden = !project.compilerProject;
  $('execute').textContent = project.compilerProject ? 'Rebuild compiler' : 'Execute';
}
// Keep undo and selection in each file. Hover and completion belong to the outgoing query.
function savedFileState() {
  closeCompletion(editor);
  return editor.state.update({effects:closeHoverTooltips}).state;
}
function selectFile(path, fresh = false) {
  if (!fresh && path === activePath) return;
  if (!fresh && editor) { persist(); fileStates.set(activePath, savedFileState()); }
  activePath = project.active = path;
  editingModule = path.startsWith('.tower/') ? path.slice(7, -6) : '';
  foundation = project.builtins.foundation; bedrock = project.builtins.bedrock;
  const text = editingModule ? project.builtins[editingModule] : project.files.find(f => f.path === path).text;
  $('file-language').textContent = /\.wgsl$/i.test(path) ? 'WGSL' : path.endsWith('.shader.json') ? 'JSON' : 'Tower';
  $('filename').textContent = editingModule ? editingModule + '.tower' : path;
  editor.setState(fileStates.get(path) ?? EditorState.create({doc:text, extensions:editorExtensions}));
  showPosition(editor.state);
  if (fresh || (!recordingOrdinaryScript() && !standaloneScript(path))) { stopExecution(undefined,!!computeWorker || !!project.shaderPackage?.requestedFrames); clearCompiled(); }
  clearInspection(); renderFiles(); changed(false); schedule();
}
function showPosition(state) {
  const location=documentLocation(state.doc,state.selection.main.head,activePath);
  $('position').textContent=sourceLocation(location.file,location.line,location.column);
}
function cancelCompilerOpen() {
  if (!compilerRequest) return;
  compilerRequest.abort();
  compilerRequest = undefined;
  $('project-kind').value = project.id;
  $('project-kind').removeAttribute('aria-busy');
  $('compiler-open').hidden = true;
}
async function openBundledCompiler() {
  // Keep the displayed document and its execution session until the complete
  // project is available. A later picker change or ZIP Open owns the selection.
  ++documentLoadId;
  const request = compilerRequest = new AbortController();
  $('project-kind').setAttribute('aria-busy','true');
  const status = $('compiler-open');
  status.textContent = 'Loading Tower Compiler…';
  status.hidden = false;
  try {
    const recipe = await loadCompilerRecipe(request.signal);
    if (request.signal.aborted) return;
    if (!Array.isArray(recipe?.files) || !recipe.files.length) throw new Error('Compiler project unavailable');
    installBundledCompiler(recipe);
  } catch (error) {
    if (request.signal.aborted) return;
    cancelCompilerOpen();
    status.textContent = 'Could not open Tower Compiler. ' + error.message;
    status.hidden = false;
    return;
  }
  selectProject(compilerProjectId);
}
function selectProject(id) {
  cancelCompilerOpen();
  $('compiler-open').hidden = true;
  if (id === compilerProjectId && compilerOnDemand) return openBundledCompiler();
  const next = projects.find(p => p.id === id); if (!next || next === project) return;
  if (project) persist();
  ++documentLoadId; ++generation;
  if (engine.pending) engine.stop();
  stopExecution(); temporalHost?.dispose(); temporalHost = undefined;
  disposeGraphicsCanvas($('graphics-canvas'));
  $('project-output').hidden = true; $('project-output').replaceChildren();
  editorLanguage.stop(); fileStates.clear();
  cancelCompilerBuild();
  scriptRoots.clear(); descriptorRoots.clear(); ordinaryScriptRoots.clear(); pendingScriptCommand = undefined; renderScript(); project = next;
  $('program-input').disabled = false;
  $('whole-program-temporal').checked = project.temporalInput === true;
  project.stdin ??= '';
  $('program-input').value = project.stdin; linkInputs = project.links; activePath = '';
  try { localStorage.setItem('tower-project-selected-v1', id); } catch {}
  updateLinkFiles(); selectFile(project.active, true);
}
function projectAction(action) {
  try { action(); } catch (error) { showError(error.message); }
}
$('project-kind').onchange = () => selectProject($('project-kind').value);
$('new-project').onclick = () => projectAction(() => {
  const name = prompt('Project name', 'Untitled'); if (!name?.trim()) return;
  const next = newProject(name.trim(), {...bundledBuiltins});
  projects.push(next); selectProject(next.id);
});
$('new-file').onclick = () => projectAction(() => {
  const path = prompt('File path (folders use /)', 'src/main.tower'); if (!path) return;
  filePath(path); validateProject({...project, files:[...project.files, {path, text:''}]});
  project.files.push({path, text:''}); selectFile(path);
});
$('rename-file').onclick = () => projectAction(() => {
  const path = prompt('File path', activePath); if (!path || path === activePath) return;
  filePath(path); captureDocument();
  validateProject({...project, files:project.files.map(f => f.path === activePath ? {...f, path} : f)});
  project.files.find(f => f.path === activePath).path = path;
  fileStates.set(path, savedFileState()); fileStates.delete(activePath); selectFile(path, true);
});
$('delete-file').onclick = () => {
  if (!confirm('Delete ' + activePath + ' from this project?')) return;
  project.files = project.files.filter(f => f.path !== activePath); fileStates.delete(activePath);
  selectFile(project.files[0].path, true);
};
$('move-file-up').onclick = () => {
  const index = project.files.findIndex(f => f.path === activePath);
  if (index > 0) { [project.files[index-1], project.files[index]] = [project.files[index], project.files[index-1]]; renderFiles(); changed(); }
};

function showTab(which) {
  for (const tab of ['tree', 'grammar']) {
    const active = tab === which;
    $(tab + '-tab').setAttribute('aria-selected', String(active));
    $(tab + '-tab').tabIndex = active ? 0 : -1;
    $(tab + '-pane').hidden = !active;
  }
}
for (const tab of ['tree', 'grammar']) {
  $(tab + '-tab').onclick = () => showTab(tab);
  $(tab + '-tab').onkeydown = event => {
    if (event.key === 'ArrowLeft' || event.key === 'ArrowRight') { event.preventDefault(); const other = tab === 'tree' ? 'grammar' : 'tree'; showTab(other); $(other + '-tab').focus(); }
  };
}
$('rebuild-compiler').onclick = rebuildCompiler;
$('cancel-compiler-build').onclick = () => cancelCompilerBuild('Compiler build cancelled');
$('auto-rebuild-compiler').onchange = () => {
  if (!$('auto-rebuild-compiler').checked) cancelCompilerBuild('Auto rebuild off');
  else { compilerBuildSnapshot = ''; scheduleCompilerBuild(); }
};
$('reset-compiler').onclick = () => {
  retainedCompilerObjects = undefined;
  cancelCompilerBuild(); compilerGeneration = 0; selectCompiler();
  $('compiler-build-status').textContent = 'Original compiler restored · source edits retained';
};
onCompilerSelection(selection => {
  engine.stop(); stopExecution();
  for (const worker of idleExecutionWorkers.values()) worker.terminate();
  idleExecutionWorkers.clear();
  $('active-compiler').textContent = selection.tower ? 'Compiler generation '+compilerGeneration : 'Original compiler';
  $('reset-compiler').disabled = !selection.tower;
  ++generation; dirty = true; executedRevision = -1; clearCompiled(); clearInspection(); controls(); schedule();
});
let stdinSelection, stdinEdit;
const stdinEncoder = new TextEncoder();
$('program-input').onbeforeinput = event => {
  const editor = event.target;
  stdinSelection = !event.isComposing && /^(insert|delete)/.test(event.inputType)
    ? {previous:editor.value, start:editor.selectionStart, end:editor.selectionEnd, type:event.inputType} : undefined;
};
$('program-input').oninput = () => {
  const stdin = $('program-input').value;
  const selection = stdinSelection;
  stdinSelection = undefined;
  stdinEdit = undefined;
  if (selection && selection.previous === project.stdin) {
    const {previous,type} = selection;
    let {start,end} = selection;
    if (start === end && previous.length > stdin.length) {
      const deleted = previous.length - stdin.length;
      if (type.endsWith('Backward')) start = Math.max(0, start - deleted);
      if (type.endsWith('Forward')) end = Math.min(previous.length, end + deleted);
    }
    const prefix = previous.slice(0,start), suffix = previous.slice(end);
    if (start + suffix.length <= stdin.length && stdin.startsWith(prefix) && stdin.endsWith(suffix)
        && !/[\uD800-\uDBFF]$/.test(prefix) && !/^[\uDC00-\uDFFF]/.test(suffix)) {
      stdinEdit = {previous,current:stdin,offset:stdinEncoder.encode(prefix).length,
        removed:stdinEncoder.encode(previous.slice(start,end)).length,text:stdin.slice(start,stdin.length-suffix.length)};
    }
  }
  project.stdin = stdin;
  ++saveSequence;
  persist();
  if (descriptorRoots.size) {
    submitScriptInput('input');
    if (!ordinaryScriptRoots.size) return;
  }
  if (project.compilerProject || (project.runtime === 'temporal' && projectRunPending && $('auto-execute').checked)) return;
  stopExecution(undefined, true);
  executedRevision = -1;
  scheduleAutoExecution();
};
$('whole-program-temporal').onchange = event => {
  project.temporalInput = event.target.checked;
  ++temporalSessionRevision;
  stopExecution('Temporal execution setting changed', true);
  for (const backend of backendIds) runnerPanes.get(backend).clearStreamActivity();
  executedRevision = -1;
  persist();
  scheduleAutoExecution();
};
$('record-script').onchange = $('trace-source').onchange = event => {
  if (event.target.id === 'trace-source' && descriptorRoots.size) {
    ++generation;
    schedule();
  }
  renderFiles();
  stopExecution(undefined, true);
  executedRevision = -1;
  scheduleAutoExecution();
};
$('tokens').onchange = () => renderTree();
$('execute').onclick = () => { diagnosticDelay.reveal(); warmSelectedTargets(); execute(); };
$('cancel-execution').onclick = () => {
  if (compilerBuildTimer) cancelCompilerBuild('Compiler build cancelled');
  executedRevision = documentRevision;
  if (busy) {
    ++generation; queued = null;
    engine.stop('Cancelled'); dirty = true;
    $('status').textContent = 'Parsing cancelled';
  }
  stopExecution('Cancelled');
};
function languagePointerBytes() { return selectedTargets.wasm || !selectedNativeKeys().length ? 4 : 8; }
for(const [key,target] of Object.entries(targetChoices)) {
  const label=node('label'), input=node('input'), caption=node('span','',target.label);
  caption.id='target-label-'+key;
  input.type='checkbox'; input.id='target-'+key; input.checked=!!selectedTargets[key];
  if(target.description) caption.append(node('small','',target.description));
  else if(key!=='wasm') caption.append(node('small','',target.triple));
  else caption.append(node('small','','32-bit · browser module'));
  label.append(input,caption); $('target-options').append(label);
  input.onchange=()=>{
    targetsChanged=true;
    const previousWidth = languagePointerBytes();
    selectedTargets[key]=input.checked;
    if (previousWidth !== languagePointerBytes() && editor) {
      editorLanguage.stop();
      editor.setState(savedFileState());
    }
    if (!selectedTargets[key]) {
      const backend = key === 'wasm' ? 'llvm' : nativeTargetKeys.includes(key) ? 'native' : key;
      if (backend!=='native' || !selectedNativeKeys().length) {
        idleExecutionWorkers.get(backend)?.terminate(); idleExecutionWorkers.delete(backend);
      }
    }
    try {localStorage.setItem(targetSelectionKey,JSON.stringify(selectedTargets));}catch{}
    stopExecution('Targets changed'); clearCompiled(); updateColumns(); executedRevision=-1; warmSelectedTargets(); scheduleAutoExecution(targetPickerDelayMs);
  };
}
updateColumns();
document.addEventListener('click',event=>{if(!$('build-targets').contains(event.target))$('build-targets').open=false;});
$('build-targets').addEventListener('keydown',event=>{if(event.key==='Escape')$('build-targets').open=false;});
function fitTargetMenu() {
  if (!$('build-targets').open) return;
  const menu=$('build-targets').querySelector('.target-menu');
  // The menu opens above its positioned parent (the heading on mobile).
  // Keep its first options reachable even after scrolling to the last option.
  const available=menu.offsetParent.getBoundingClientRect().top-12;
  menu.style.maxHeight=`min(60vh, ${Math.max(0,available)}px)`;
}
$('build-targets').addEventListener('toggle',fitTargetMenu);
window.addEventListener('resize',fitTargetMenu);
const targetMenuLayout=new ResizeObserver(fitTargetMenu);
targetMenuLayout.observe(document.querySelector('.workspace'));
targetMenuLayout.observe(document.querySelector('.execution-heading'));
try { $('optimize').checked = localStorage.getItem('tower-optimize-v1') !== 'false'; } catch {}
$('optimize').onchange = () => {
  try { localStorage.setItem('tower-optimize-v1',String($('optimize').checked)); } catch {}
  stopExecution('Optimization changed'); clearCompiled(); executedRevision=-1; scheduleAutoExecution(targetPickerDelayMs);
};
try { $('preserve-comments').checked = localStorage.getItem('tower-comments-v1') !== 'false'; } catch {}
$('preserve-comments').onchange = () => {
  try { localStorage.setItem('tower-comments-v1',String($('preserve-comments').checked)); } catch {}
  stopExecution('Comments changed'); clearCompiled(); executedRevision=-1; scheduleAutoExecution(targetPickerDelayMs);
};
$('link-files').onclick = () => $('link-input').click();
function updateLinkFiles() {
  ++temporalSessionRevision;
  if (project) { project.links = linkInputs; persist(); }
  const names = Object.keys(linkInputs);
  $('link-files').textContent = names.length ? `Link files (${names.length})` : 'Link files';
  $('link-files').title = names.length ? names.join('\n') : 'Add object files or static libraries';
  $('clear-link-files').hidden = !names.length;
  stopExecution('Link inputs changed'); clearCompiled(); executedRevision=-1; scheduleAutoExecution();
}
$('link-input').onchange = async () => {
  const owner = project;
  try {
    const additions = {};
    for (const file of $('link-input').files) {
      if (file.size > 64 * 1024 * 1024 || !/^[a-zA-Z0-9._-]{1,128}$/.test(file.name) || file.name.startsWith('tower-')) throw new Error('Link inputs need a simple filename and must be at most 64 MiB: ' + file.name);
      additions[file.name] = new Uint8Array(await file.arrayBuffer());
    }
    if (Object.keys({ ...linkInputs, ...additions }).length > 60) throw new Error('At most 60 link inputs');
    if (owner !== project) return;
    Object.assign(linkInputs, additions); updateLinkFiles();
  } catch (error) { $('build-status').textContent = error.message; }
  finally { $('link-input').value = ''; }
};
$('clear-link-files').onclick = () => { linkInputs = {}; updateLinkFiles(); };
$('auto-execute').onchange = () => {
  try { localStorage.setItem('tower-auto-execute-v1', String($('auto-execute').checked)); } catch {}
  if ($('auto-execute').checked) {
    warmSelectedTargets();
    executedRevision = -1;
    if (!dirty && !result?.end) perform('analyze');
    else scheduleAutoExecution();
  } else stopExecution('Auto off',!!computeWorker);
};
$('restore').onclick = () => replaceSource(editingModule ? bundledBuiltins[editingModule] : restoreSources().get(activePath));
$('open').onclick = () => $('file').click();
$('file').onchange = async () => {
  const file = $('file').files[0]; if (!file) return;
  cancelCompilerOpen();
  const ticket = ++documentLoadId;
  try {
    const next = await importProject(file);
    await migrateStockGpuShaders(next, exampleSources);
    // A ZIP can pair the current prelude with an older stock grammar.
    // Ignore its baseline here so a custom grammar is kept even on first open.
    if (next.builtins.tower === bundledBuiltins.tower)
      next.builtins.bedrock = await selectFoundation(bundledBedrock, next.builtins.bedrock, null, {moduleName:'bedrock'});
    if (ticket !== documentLoadId) return;
    upgradeBrowserProvider(next, bundledBuiltins);
    projects.push(next); selectProject(next.id);
  } catch (error) { showError(error.message); }
  $('file').value = '';
};
$('save').onclick = () => projectAction(() => {
  persist();
  const url = URL.createObjectURL(exportProject(project));
  const link = node('a'); link.href = url; link.download = project.name.replace(/[^a-zA-Z0-9._-]/g, '_') + '.zip'; link.click(); setTimeout(() => URL.revokeObjectURL(url), 1000);
});
$('editor-error').onclick = () => goToDiagnostic(editor);



async function loadExampleProjects() {
  const [builtins, activeExamples, archivedExamples] = await Promise.all(['builtin-sources.json', 'examples.json', 'archived-examples.json'].map(async path => {
    const response = await fetch('./' + path);
    if (!response.ok) throw new Error('Unable to load ' + path);
    return response.json();
  }));
  const exampleProjects = activeExamples.concat(archivedExamples);
  bundledBuiltins = builtins;
  bundledBedrock = builtins.bedrock; bundledFoundation = builtins.foundation;
  for (const {id, files} of exampleProjects) {
    exampleSources.set(id, new Map(files.map(({path, text}) => [path, text])));
    if (files.length === 1) bundledExamples.set(files[0].path, files[0].text);
  }
  let firstInstall = false;
  try { storage = await projectStore(); const saved = (await storage.list()).map(validateProject);
    firstInstall = saved.length === 0;
    const retired = await Promise.all(saved.map(isRetiredExample));
    projects = saved.filter((_, i) => !retired[i]);
    // Old example IDs can contain personal edits. Keep those accessible without
    // advertising a retired project as a bundled example on the next visit.
    for (const p of projects) {
      if (!replacedStdinExamples.has(p.id)) continue;
      $('earlier-projects').hidden = false;
      const button = node('button', 'quiet', p.name);
      button.onclick = () => selectProject(p.id);
      $('earlier-projects').append(button);
    }
  }
  catch (error) { $('project-storage').textContent = 'Browser storage unavailable: ' + error.message; }
  const initialExamples = [];
  for (const example of installedExamples(projects, exampleProjects)) {
    const {id, name, files, stdin = '', runtime, temporalInput} = example;
    const saved = projects.find(p => p.id === id);
    if (id === 'example:script_import' && saved && projectSources(saved)[0]?.path === 'browser_host.tower') {
      const replacement = Object.assign(newProject(name,builtins,files),{id,stdin,runtime,temporalInput});
      const upgraded = await storage.upgradeScriptProject(replacement);
      projects.splice(projects.indexOf(saved),1,...upgraded);
      continue;
    }
    if (saved) {
      saved.stdin ??= stdin; saved.runtime ??= runtime; saved.temporalInput ??= temporalInput;
      const renamed = id === 'example:base64' && saved.name === 'Base64' && name === 'Temporal Base64';
      if (renamed) saved.name = name;
      if (await refreshStockSources(saved,files,example.shaderPackage,builtins) || renamed) {
        try { await storage.save(saved); }
        catch (error) { $('project-storage').textContent = 'Not saved: ' + error.message; }
      }
      continue;
    }
    const initial = newProject(name, builtins, files);
    if (example.shaderPackage) initial.shaderPackage = example.shaderPackage;
    Object.assign(initial, {id, stdin, runtime, temporalInput}); projects.push(initial);
    if (firstInstall) initialExamples.push(initial);
    else if (storage) try { await storage.save(initial); }
    catch (error) { $('project-storage').textContent = 'Not saved: ' + error.message; }
  }
  if (firstInstall) try { await storage.installExamples(initialExamples); }
  catch (error) { $('project-storage').textContent = 'Not saved: ' + error.message; }
  return builtins;
}

async function loadCompilerRecipe(signal) {
  const response = await fetch('./compiler/project.json', {signal});
  if (response.ok) return response.json();
}
function installBundledCompiler(recipe) {
  const next = newProject('Tower Compiler', bundledBuiltins, recipe.files);
  for (const file of recipe.files) compilerSources.set(file.path,file.text);
  Object.assign(next,{id:compilerProjectId,compilerProject:true,library:'.'});
  next.sourceBaseline = Object.fromEntries(compilerSources);
  compilerBuildSnapshot = JSON.stringify(next.files);
  projects.push(next);
  compilerOnDemand = false;
}

async function compilerCatalog(signal) {
  // A new workspace needs only a picker entry. Saved workspaces also need
  // the source baseline during startup to merge local edits after upgrades.
  let selected;
  try { selected = localStorage.getItem('tower-project-selected-v1'); } catch {}
  if (selected === compilerProjectId) return loadCompilerRecipe(signal);
  const response = await fetch('./compiler/project.json',{method:'HEAD',signal});
  if (response.status === 405 || response.status === 501) return loadCompilerRecipe(signal);
  compilerOnDemand = response.ok;
}

async function start() {
  const detection = await browserTarget;
  if (detection.strongMatch) $('target-label-'+detection.key).firstChild.appendData(' (detected)');
  if (!savedSelection && !targetsChanged) {
    selectedTargets=defaultTargetSelection(detection);
    for (const key of Object.keys(targetChoices)) $('target-'+key).checked=selectedTargets[key];
    updateColumns();
  }
  // Finish stock reconciliation before reporting a bad recipe. If the catalog
  // itself fails, the recipe is no longer needed for this startup.
  const recipeRequest = new AbortController();
  const [examples, compiler] = await Promise.allSettled([
    loadExampleProjects().catch(error => { recipeRequest.abort(); throw error; }),
    compilerCatalog(recipeRequest.signal),
  ]);
  if (examples.status === 'rejected') throw examples.reason;
  if (compiler.status === 'rejected') throw compiler.reason;
  const builtins = examples.value;
  const compilerProject = projects.find(p => p.id === compilerProjectId);
  if (compilerProject) {
    const recipe = compilerOnDemand ? await loadCompilerRecipe(recipeRequest.signal) : compiler.value;
    compilerOnDemand = false;
    if (recipe) {
      for (const file of recipe.files) compilerSources.set(file.path,file.text);
      refreshCompilerSources(compilerProject, recipe);
      if (storage) try { await storage.save(compilerProject); }
      catch (error) { $('project-storage').textContent = 'Not saved: ' + error.message; }
      compilerBuildSnapshot = JSON.stringify(compilerProject.files);
    }
  } else if (compiler.value) installBundledCompiler(compiler.value);
  // One-time migration leaves localStorage documents intact as backup.
  try {
    if (!localStorage.getItem('tower-project-migrated-v1')) {
      const old = JSON.parse(localStorage.getItem('tower-playground-document-v1') || 'null');
      const text = old?.source ?? localStorage.getItem('tower-playground-source-v1');
      const savedBedrock = await selectFoundation(bundledBedrock, localStorage.getItem('tower-playground-bedrock-v1'), localStorage.getItem('tower-playground-bedrock-base-v1'), {moduleName:'bedrock'});
      const savedFoundation = await selectFoundation(bundledFoundation, localStorage.getItem('tower-playground-foundation-v1'), localStorage.getItem('tower-playground-foundation-base-v1'), {bedrock:savedBedrock});
      if (text !== null || savedBedrock !== bundledBedrock || savedFoundation !== bundledFoundation) {
        const legacy = newProject('Recovered workspace', {bedrock:savedBedrock, foundation:savedFoundation}, [{path:old?.filename || [...bundledExamples].find(([,source]) => source === text)?.[0] || 'scratch.tower', text:text ?? bundledExamples.get('foreach.tower')}]);
        if (['bedrock','foundation'].includes(old?.module)) legacy.active = '.tower/' + old.module + '.tower';
        legacy.baseline = builtins;
        if (storage) { await storage.save(legacy); localStorage.setItem('tower-project-migrated-v1','true'); }
        projects.push(legacy); localStorage.setItem('tower-project-selected-v1',legacy.id);
      } else if (storage) localStorage.setItem('tower-project-migrated-v1','true');
    }
  } catch (error) { $('project-storage').textContent = 'Previous workspace could not migrate: ' + error.message; }
  for (const p of projects) {
    upgradeBrowserProvider(p, builtins);
    if (await migrateStockGpuShaders(p, exampleSources) && storage) {
      try { await storage.save(p); }
      catch (error) { $('project-storage').textContent = 'Not saved: ' + error.message; }
    }
    // Remove the retired bundled explanation from saved copies too, retaining
    // every other edit to the example.
    const example = p.files.find(file => file.path === 'foreach.tower');
    if (example) {
      const updated = example.text.replace(/^\/\/ This feature is defined here, not in the C\+\+ parser\.(?:\r?\n|$)/gm, '');
      if (updated !== example.text) {
        example.text = updated;
        if (storage) try { await storage.save(p); }
        catch (error) { $('project-storage').textContent = 'Not saved: ' + error.message; }
      }
    }
    // Upgrade Bedrock first so Foundation can compare inherited lexer declarations.
    p.builtins.bedrock = await selectFoundation(bundledBedrock, p.builtins.bedrock, p.baseline?.bedrock ?? null, {moduleName:'bedrock'});
    for (const [name, text] of Object.entries(builtins)) {
      if (name === 'bedrock') continue;
      p.builtins[name] = await selectFoundation(text, p.builtins[name] ?? null, p.baseline?.[name] ?? null,
        {moduleName:name, bedrock:name === 'foundation' ? p.builtins.bedrock : undefined});
    }
    p.baseline = {...builtins};
  }
  editorExtensions = [
    towerCompletion(editorLanguage, () => ({library:project.library ?? '.tower', foundation, bedrock, editingModule, files:project.files, builtins:project.builtins, activePath,
      pointerBytes:languagePointerBytes()})),
    lineNumbers(), highlightActiveLineGutter(), highlightActiveLine(), history(), highlighting, executionMarks, selectionMark, editorDiagnostics,
    EditorView.lineWrapping, EditorView.theme({ '&': { color: '#d4e0e2', backgroundColor: '#121a1e' } }, { dark: true }),
    EditorView.contentAttributes.of({ 'aria-label': 'Tower source', spellcheck: 'false', autocapitalize: 'off', autocorrect: 'off' }),
    keymap.of([{ key: 'Mod-Enter', run: () => { diagnosticDelay.reveal(); perform('analyze'); return true; } }, ...defaultKeymap, ...historyKeymap, indentWithTab]),
    EditorView.domEventHandlers({blur: () => { queueMicrotask(() => diagnosticDelay.reveal()); }}),
    EditorView.updateListener.of(update => {
      if (update.docChanged) {
        if (liveComputeProject(project.shaderPackage)) ++computeSourceRevision;
        changed();
      }
      else if (update.selectionSet && !update.startState.selection.eq(update.state.selection) && !update.view.composing)
        queueMicrotask(() => diagnosticDelay.reveal());
      if (update.selectionSet || update.docChanged) {
        showPosition(update.state);
      }
    }),
  ];
  editor = new EditorView({ parent: $('editor'), state: EditorState.create({ doc: '', extensions: editorExtensions }) });
  let selected; try { selected = localStorage.getItem('tower-project-selected-v1'); } catch {}
  selectProject(replacedStdinExamples.has(selected) ? 'example:base64' :
    projects.find(p => p.id === selected)?.id ?? 'example:foreach');
  clearCompiled(); clearInspection(); showTab('tree'); controls();
  // A saved manual session can edit and analyze without loading execution backends.
  if ($('auto-execute').checked) warmSelectedTargets();
  await perform('analyze');
}
controls();
start().catch(error => { showError(error.message); $('status').textContent = 'Could not start. Serve the dist folder over HTTP and reload.'; });
