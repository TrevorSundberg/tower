import {openBorrowedGraphics} from './graphics-imports.mjs';
export function attachCanvasInput(canvas, guest, owner, signal, lockOnSecondary = false) {
signal.throwIfAborted();
const doc = canvas.ownerDocument, win = doc.defaultView;
const oldTab = canvas.getAttribute('tabindex');
const oldOutline = canvas.style.outline;
canvas.tabIndex = 0;
let locked = false;
const unlock = () => { if (doc.pointerLockElement === canvas) doc.exitPointerLock(); };
const focus = active => {
if (!active) unlock();
canvas.style.outline = active ? '2px solid Highlight' : oldOutline;
guest.canvas_input_focus(owner, active, win.performance.now());
};
canvas.addEventListener('focus', () => focus(true), {signal});
canvas.addEventListener('blur', () => focus(false), {signal});
win.addEventListener('focus', () => focus(doc.activeElement === canvas), {signal});
win.addEventListener('blur', () => focus(false), {signal});
canvas.addEventListener('pointerdown', () => canvas.focus({preventScroll:true}), {signal});
if (lockOnSecondary) {
canvas.addEventListener('contextmenu', e => { if (doc.activeElement === canvas) {e.preventDefault(); canvas.requestPointerLock()?.catch(console.error)} }, {signal});
doc.addEventListener('pointerlockchange', () => { const next = doc.pointerLockElement === canvas; if (locked && !next) guest.canvas_input_cancel(owner,win.performance.now()); locked = next; }, {signal});
}
const keys = new Map([['KeyW',1
],['KeyS',2
],['ArrowUp',4
],['ArrowDown',8
],['ArrowLeft',16
],['ArrowRight',32
],]);
const key = (down,e) => {const button = keys.get(e.code);
if (button && guest.canvas_input_key(owner,button,down,e.repeat,e.altKey || e.ctrlKey || e.metaKey || e.isComposing,e.timeStamp)) e.preventDefault();
};
canvas.addEventListener('keydown', key.bind(null,true), {signal});
canvas.addEventListener('keyup', key.bind(null,false), {signal});
const pointerKinds = new Map([['mouse',1
],['pen',2
],['touch',3
]]);
const motion = e => { if (!e.isPrimary || doc.activeElement !== canvas) return;
if (doc.pointerLockElement === canvas) guest.canvas_input_locked_motion?.(owner,e.movementX,e.movementY,e.timeStamp);
const rect = canvas.getBoundingClientRect();
const css = win.getComputedStyle(canvas);
const sx = rect.width / canvas.offsetWidth, sy = rect.height / canvas.offsetHeight;
const left = parseFloat(css.paddingLeft), top = parseFloat(css.paddingTop);
guest.canvas_input_motion(owner,pointerKinds.get(e.pointerType) ?? 0,e.pointerId,e.timeStamp,(e.clientX-rect.left)/sx-canvas.clientLeft-left,(e.clientY-rect.top)/sy-canvas.clientTop-top,e.movementX/sx,e.movementY/sy,canvas.clientWidth-left-parseFloat(css.paddingRight),canvas.clientHeight-top-parseFloat(css.paddingBottom),canvas.width,canvas.height);
};
canvas.addEventListener('pointermove', motion, {signal});
canvas.addEventListener('pointercancel', e => {if (e.isPrimary) {unlock(); guest.canvas_input_cancel(owner,e.timeStamp)}}, {signal});
signal.addEventListener('abort', () => {
unlock();
guest.canvas_input_focus(owner,false,win.performance.now());
canvas.style.outline = oldOutline;
if (oldTab === null) canvas.removeAttribute('tabindex'); else canvas.setAttribute('tabindex',oldTab);
}, {once:true});
focus(doc.activeElement === canvas && doc.hasFocus());
}
export async function openCourt(canvas, module, signal, report, autoplay = true) {
signal.throwIfAborted();
const adapter = await navigator.gpu.requestAdapter();
if (!adapter) throw Error('WebGPU adapter unavailable');
signal.throwIfAborted();
const device = await adapter.requestDevice();
let guest, gpu, listeners, observer, closed = false, draining, retirement, scoped = false, edit = 0;
const env = {}, context = {memory:() => new Uint8Array(guest.memory.buffer)};
const life = new AbortController();
const stop = () => { ++edit; listeners?.abort(); listeners = undefined; guest?.pong_stop(); };
const close = () => retirement ??= (async () => {closed = true; life.abort(); observer?.disconnect(); stop(); guest?.pong_close(); try {await draining; if (scoped) {scoped=false; await device.popErrorScope();} if (gpu) {const last = gpu; gpu = undefined; await last.finish(false);}} finally {guest?.pong_release_compute(); device.destroy();}})();
const fail = error => {report(error); void close().catch(report);};
try {
signal.throwIfAborted();
canvas.dataset.vendor = adapter.info.vendor;
canvas.dataset.architecture = adapter.info.architecture;
canvas.dataset.device = adapter.info.device;
canvas.dataset.description = adapter.info.description;
canvas.dataset.fallback = adapter.info.isFallbackAdapter;
env.browser_now_ms = performance.now.bind(performance);
env.browser_cancel_frame = window.cancelAnimationFrame.bind(window);
env.browser_arm_frame = (pump, serial) => {
return window.requestAnimationFrame(guest.browser_display_event.bind(null, pump, serial));
};
env.browser_width = () => {
return Math.min(canvas.width, canvas.clientWidth);
};
env.browser_height = () => {
return Math.min(canvas.height, canvas.clientHeight);
};
env.browser_arm_frame = (pump,serial) => {
return window.requestAnimationFrame(ms => {try {guest.browser_display_event(pump,serial,ms)} catch (e) {fail(e)}});
};
env.canvas_backing_width = () => {
return canvas.width;
};
env.canvas_backing_height = () => {
return canvas.height;
};
gpu = await openBorrowedGraphics(device);
for (const {module:ns,name} of WebAssembly.Module.imports(module)) {
if (ns !== 'env' || Object.hasOwn(env,name) || name === 'court_submitted' || name === 'court_begin_submission') continue;
const call = gpu.imports[name]; if (!call) throw Error('Unsupported frame import ' + name);
env[name] = call.wasm ? (...args) => gpu.imports[name].wasm(...args) : (...args) => gpu.imports[name](context,...args);
}
const surface = canvas.getContext('bitmaprenderer');
let frames = 0;
env.court_begin_submission = () => {
device.pushErrorScope('validation');
scoped = true;
};
env.court_submitted = (serial) => {
const submitted = gpu; gpu = undefined; scoped = false;
const validation = device.popErrorScope();
draining = (async () => {
let finishing = false, result; try {const error = await validation; if (error) throw Error(error.message); await device.queue.onSubmittedWorkDone(); finishing = true; result = await submitted.finish(true);} catch (error) {if (!finishing) {try {await submitted.finish(false)} catch (cleanup) {throw new AggregateError([error,cleanup],error.message)}} throw error;}
try { if (!closed && guest.pong_visible(serial) && result.bitmap.width === canvas.width && result.bitmap.height === canvas.height) {
surface.transferFromImageBitmap(result.bitmap);
canvas.dataset.frames = ++frames;
} } finally {result.bitmap.close();}
if (!closed) gpu = await openBorrowedGraphics(device);
})().then(() => guest.pong_completed(serial)).catch(fail);
};
const tower = {trap() {throw Error('Pong frame trapped')}};
const instance = await WebAssembly.instantiate(module,{env,tower});
guest = instance.exports;
signal.throwIfAborted();
guest.tower_main();
guest.pong_open();
const resize = () => { if (closed) return; const w = Math.round(canvas.clientWidth*devicePixelRatio), h = Math.round(canvas.clientHeight*devicePixelRatio);
if (canvas.width !== w) canvas.width=w; if (canvas.height !== h) canvas.height=h; guest.pong_resize(); };
canvas.style.width = '100%';
canvas.style.maxWidth = canvas.width + 'px';
canvas.style.aspectRatio = canvas.width + '/' + canvas.height;
observer = new ResizeObserver(resize);
observer.observe(canvas,{box:'device-pixel-content-box'});
window.addEventListener('resize',resize,{signal:life.signal});
signal.addEventListener('abort',() => void close().catch(report),{once:true,signal:life.signal});
device.addEventListener('uncapturederror',e => fail(e.error),{signal:life.signal});
device.lost.then(info => {if (!closed) fail(Error(info.message || 'WebGPU device lost'))});
const play = () => { if (!closed && !listeners) {listeners = new AbortController(); attachCanvasInput(canvas,guest,guest.pong_play(),listeners.signal);} };
const replaceCompute = async compile => {const revision = ++edit; const result = await compile();
if (closed || edit !== revision) return false; if (result.status !== 'ready') throw Error(result.error);
const shader = device.createShaderModule({code:result.wgsl});
await device.createComputePipelineAsync({layout:'auto',compute:{module:shader,entryPoint:'main'}});
if (closed || edit !== revision) return false; const bytes = new TextEncoder().encode(result.wgsl);
const pointer = guest.pong_install_compute(bytes.length);
if (!pointer) throw Error('Cannot retain compute module');
context.memory().set(bytes,pointer);
return true;};
resize(); if (autoplay) play(); return {play,stop,close,replaceCompute};
} catch (error) {await close(); throw error;}
}
import {startGraphicsProject as oneShot,disposeGraphicsCanvas as clearCanvas} from './graphics-project.mjs';
export {presentGraphicsFrame,retireGraphicsWorker,upgradeBrowserProvider} from './graphics-project.mjs';
import {compilerSelection} from './compiler-selection.mjs';
import {createCompilerWorker} from './compiler-worker-group.mjs';
const owners=new WeakMap();
export const frameTargets=(project,targets)=>project?.shaderPackage?.requestedFrames?[]:targets;
export const installedExamples=(projects,seeds)=>seeds.filter(s=>!s.archived||projects.some(p=>p.id===s.id));
export function disposeGraphicsCanvas(canvas){owners.get(canvas)?.destroy();clearCanvas(canvas);}
export function startGraphicsProject(request){const {canvas,project}=request; if (!project.shaderPackage?.requestedFrames) return oneShot(request);
let owner=owners.get(canvas); if (!owner || owner.project!==project) {owner?.destroy(); owner=frameOwner(canvas,project); owners.set(canvas,owner);}
const done=owner.update(); return {done,dispose:preserve=>preserve?owner.pause():owner.destroy()};}
function frameOwner(canvas,project){const controls=document.getElementById('frame-controls'),profile=controls.querySelector('select'),status=controls.querySelector('output');
const life=new AbortController(), options={signal:life.signal}; let court, candidate, accepted, worker, pending, revision=0, stopRequested=false, closed=false;
controls.hidden=false; status.value=''; profile.value='script';canvas.width=640;canvas.height=384; const report=e=>{status.value=e.message; console.error(e);};
function drop(){candidate?.abort();candidate=undefined;if(pending){pending.reject(Error('Superseded frame compilation'));pending=undefined;worker?.terminate();worker=undefined;}}
function pause(){++revision;drop();court?.stop();}
function destroy(){if(closed)return;closed=true;pause();life.abort();worker?.terminate();worker=undefined;court?.close().catch(report);court=undefined;owners.delete(canvas);controls.hidden=true;status.value='';}
function compile(input){if(!worker){worker=createCompilerWorker(new URL('./frame-worker.js',import.meta.url),{type:'module'});worker.onmessage=({data})=>{if(pending?.id!==data.id)return;const reply=pending;pending=undefined;data.error?reply.reject(Error(data.error)):reply.resolve(data);};worker.onerror=e=>{const wait=pending;pending=undefined;worker.terminate();worker=undefined;wait?.reject(Error(e.message));};}
return new Promise((resolve,reject)=>{pending={id:input.id,resolve,reject};worker.postMessage(input);});}
async function update(){pause();const id=revision, mode=profile.value,optimize=document.getElementById('optimize').checked,compiler=compilerSelection();
const snapshot=structuredClone({files:project.files,builtins:project.builtins,links:project.links,library:project.library,shaderPackage:project.shaderPackage}); const sources=key=>JSON.stringify([snapshot.files.map(f=>[f.path,f.path===key?null:f.text]),snapshot.builtins,snapshot.library,snapshot.shaderPackage,mode,optimize,compiler.revision]);
const stageOnly=mode==='script'&&accepted?.root && !Object.keys(snapshot.links??{}).length && sources(accepted.root)===accepted.key ? accepted.root:undefined;
status.value='Compiling '+mode+' project';try {const result=await compile({id,project:snapshot,compiler,profile:mode,optimize,stageOnly});if(id!==revision||closed)throw Error('Superseded frame compilation');
if(result.module){const controller=new AbortController();candidate=controller;const next=await openCourt(canvas,result.module,controller.signal,report,false);if(id!==revision||closed){await next.close();throw Error('Superseded frame owner');}
try {if(result.compute && !await next.replaceCompute(()=>result.compute))throw Error('Compute edit superseded');}catch(e){await next.close();throw e;}
if(id!==revision||closed){await next.close();throw Error('Superseded frame owner');} const old=court;court=next;candidate=undefined;old?.close().catch(report);}
else if(!court || !await court.replaceCompute(()=>result.compute))throw Error('Compute edit superseded');
if(id!==revision||closed)throw Error('Superseded frame owner');const root=(result.standalone || stageOnly) ? result.compute?.declarationFile : undefined;accepted={root,key:sources(root)};if(!stopRequested)court.play();
status.value=(result.module?'Recompiled '+mode+' project':'Applied dynamic import')+' · revision '+id;return {summary:status.value};
}catch(error){if(id!==revision||closed)return {summary:'Stopped'};status.value=error.message;throw error;}}
controls.querySelector('[name=play]').addEventListener('click',()=>{stopRequested=false;court?.play();},options);
controls.querySelector('[name=stop]').addEventListener('click',()=>{stopRequested=true;pause();status.value='Stopped';},options);
profile.addEventListener('change',()=>document.getElementById('execute').click(),options);
return {project,update,pause,destroy};}
