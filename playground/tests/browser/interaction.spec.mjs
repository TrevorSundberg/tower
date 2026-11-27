import {readSource} from './read_source.mjs';
import { outputText } from './output-text.mjs';
import {selectDocument, savedSource, revealDiagnostics, downloadedProject} from './project-helpers.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';
async function edit(page,text){
 await page.locator('#editor').click({position:{x:80,y:20}});
 await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+a');
 await page.keyboard.insertText(text);
}
test.beforeEach(async({page})=>{await page.goto('/');await waitForPlaygroundReady(page);});

const badType = readSource('inputs/interaction/bad_type.tower');
// Foundation's call statement has a required semicolon at this insertion point.
const missingSemicolon = readSource('../../../scaffolding/compiler/format_diagnostic_cases/inputs/missing_separator.tower');
const corrected = readSource('inputs/interaction/corrected.tower');
const typeDiagnostic = 'Expected i32, got bool; use an explicit conversion';
const semicolonDiagnostic = "Missing ';' before 'var'.";

async function showTypeError(observe, page) {
 await edit(page, badType);
 await revealDiagnostics(page);
 await observe.locator("#execution-status");
 await observe.locator(".tw-inline-error-message");
 await observe.locator(".tw-error-range");
 await observe.locator(".tw-inline-error-heading");
}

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
     if (event.data.ready) window.releaseFrontend = () => {
      this.onmessage = receive;
      for (const reply of held) receive.call(this, reply);
     };
    };
   }
   return post.call(this, request, ...args);
  };
 }, source);
}

test('typing resets the quiet period and keeps errors until the replacement result',async({observations, page})=>{
  const observe = observations("interaction_quiet_period", page);
 await showTypeError(observe, page);
 await page.clock.install();
 await page.clock.pauseAt(new Date(Date.now()+1000));
 // Analysis continues while typing. Only presentation of a new error waits
 // ten seconds from the last edit. The mapped previous error remains visible.
 await edit(page, readSource('inputs/interaction/missing_semicolon_comment.tower'));
 await page.clock.fastForward(9000);
 await observe.locator("#status");
 await page.keyboard.insertText('a');
 await page.clock.fastForward(9999);
 await observe.locator("#status");
 await observe.locator(".tw-inline-error-message");
 await page.clock.fastForward(1);
 await observe.locator(".tw-inline-error-message");
 await page.clock.resume();
 await edit(page, corrected);
 await observe.locator("#execution-output");
 await observe.locator("#execution-status");
 await observe.locator(".tw-inline-error");
});

test('parse errors clear on successful analysis even while execution replies are held',async({observations, page},info)=>{
  const observe = observations("interaction_parse_repair", page);
 await edit(page, missingSemicolon);
 await revealDiagnostics(page);
 await observe.locator(".tw-inline-error-message");
 await observe.locator(".tw-inline-error-heading", {reference:`Error${await page.locator('#filename').innerText()}:2:10`});
 await observe.locator(".tw-error-point");
 await page.locator('#editor').screenshot({path:`../build/diagnostics-semicolon-${info.project.name}.png`});
 await holdFrontendReplies(page, corrected);
 await edit(page, corrected);
 await page.waitForFunction(() => !!window.releaseFrontend);
 await observe.locator("#status");
 await observe.locator("#execution-status");
 await observe.locator(".tw-inline-error");
 await page.evaluate(() => window.releaseFrontend());
 await observe.locator("#execution-output");
 await observe.locator("#execution-status");
});

test('old semantic errors clear after compilation while a new infinite loop is still running',async({observations, page})=>{
  const observe = observations("interaction_semantic_repair", page);
 await showTypeError(observe, page);
 const loop = readSource('inputs/interaction/printing_loop.tower');
 await holdFrontendReplies(page, loop);
 await edit(page, loop);
 await page.waitForFunction(() => !!window.releaseFrontend);
 await observe.locator("#status");
 await observe.locator(".tw-inline-error-message");
 await page.evaluate(() => window.releaseFrontend());
 try {
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe.locator("#execution-output");
  await observe.locator("#execution-status");
  await observe.locator(".tw-inline-error");
 } finally {
  await page.locator('#cancel-execution').click();
 }
 await observe.locator("#execution-status");
 await observe.locator("#execution-panel");
 await edit(page, corrected);
 await observe.locator("#execution-output");
 await observe.locator("#execution-status");
});

test('reload restores the selected document and its text together',async({observations, page,request},info)=>{
  const observe = observations("interaction_restore_document", page);
 const source=await(await request.get('/execution.tower')).text();
 await selectDocument(page, 'execution.tower');
 await observe.locator("#execution-output");
 const firstEdit = source+'\n// saved execution edit';
 const latest = firstEdit+' 2';
 await edit(page,firstEdit);
 await page.keyboard.insertText(' 2');
 await page.reload();
 await observe.locator("#status");
 await observe.locator("#filename");
 await observe("savedSource", await savedSource(page), {reference:latest});
 await observe("editor", await outputText(page,'editor'), {reference:latest});
 const download = page.waitForEvent('download');
 await page.locator('#save').click();
 const exported = await downloadedProject(await download);
 await observe("exported.active", exported.active);
 await observe("exported.files", exported.files, {reference:[{path:'execution.tower',text:latest}]});
 await observe("exported", exported);
 await page.screenshot({path:`../build/reload-execution-${info.project.name}.png`});
 await selectDocument(page, 'foundation.tower');
 await observe.locator("#status");
 await page.reload();
 await observe.locator("#filename");
 await observe.locator("#status");
 await selectDocument(page, 'execution.tower');
 await observe.locator("#execution-output");
 await page.locator('#restore').click();
 await page.reload();
 await observe.locator("#status");
 await observe.locator("#filename");
 await observe("editor", await outputText(page,'editor'), {reference:source});
 await observe("savedSource", await savedSource(page), {reference:source});
});

test('legacy saved example text recovers its filename without discarding edits',async({observations, page,request})=>{
  const observe = observations("interaction_legacy_filename", page);
 const source=await(await request.get('/execution.tower')).text();
 await page.addInitScript(source=>{localStorage.removeItem('tower-playground-document-v1');localStorage.removeItem('tower-project-migrated-v1');localStorage.setItem('tower-playground-source-v1',source);},source);
 await page.reload();
 await observe.locator("#execution-output");
 await observe.locator("#filename");
 await observe("savedSource", await savedSource(page), {reference:source});
});

test('timings follow pipeline order and label current-run cached loads; controls share gaps',async({observations, page},info)=>{
  const observe = observations("interaction_timings", page);
 await edit(page,readSource('../module_resolution_cases/inputs/print_answer.tower'));
 await observe.locator("#llvm-output");
 await observe.locator("#execution-status");
 await observe.locator("#timings [data-label=\"LLVM load\"]");

 const next = readSource('inputs/interaction/print_43.tower');
 // Compare the display with the worker measurements for the 43 run. Reusing
 // a compiler can take any duration, including one that rounds to 0.0 ms.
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
 }, next);
 await edit(page,next);
 await observe.locator("#llvm-output");
 await observe.locator("#execution-status");
 const loads = await page.evaluate(() => window.currentLoads);
 for (const [backend,label] of [['interpreter','Tower load'],['llvm','LLVM load']]) {
  await observe("backend in loads.cached", loads[backend].cached);
  await observe("backend in loads.ms", loads[backend].ms);
  await observe("#timings [data-label=\"label\"]", page.locator(`#timings [data-label="${label}"]`), {reference:`${label} ${loads[backend].ms.toFixed(1)} ms (cached)`});
 }
 const labels=await page.locator('#timings span').evaluateAll(items=>items.map(item=>item.dataset.label));
 await observe("labels", labels);
 await observe.locator("#timings");
 const editorBox=await page.locator('#editor').boundingBox();
 await page.locator('#timing-details > summary').click();
 await observe.locator("#timings");
 await observe("boundingBox", await page.locator('#editor').boundingBox(), {reference:editorBox});
 const gaps=await page.locator('.execution-controls,.file-controls,.export-controls').evaluateAll(items=>items.map(item=>getComputedStyle(item).columnGap));
 await observe("gaps", gaps);
 await page.screenshot({path:`../build/timings-controls-${info.project.name}.png`});
 if(info.project.name==='mobile'){
  await page.setViewportSize({width:320,height:568});
  await observe("items", await page.locator('.execution-controls,.file-controls,.export-controls').evaluateAll(items=>items.map(item=>getComputedStyle(item).columnGap)));
 }
});
