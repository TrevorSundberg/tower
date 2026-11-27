import {readSource} from './read_source.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {savedSource} from './project-helpers.mjs';

const missingSemicolon = readSource('../../../scaffolding/compiler/format_diagnostic_cases/inputs/missing_eof.tower');
const wrongType = readSource('inputs/diagnostic_delay/wrong_type.tower');

async function edit(observe, page,text) {
  const editor = page.getByRole('textbox',{name:'Tower source'});
  await editor.focus();
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(text);
  await page.keyboard.press('Escape');
  await observe("savedSource", ()=>savedSource(page), {reference:text});
}
async function expectMissingSemicolon(observe, page) {
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-inline-error-heading");
  await observe.locator(".tw-error-point");
}
test.beforeEach(async({page})=>{
  await page.addInitScript(()=>localStorage.setItem('tower-build-targets-v3',JSON.stringify({wasm:false,interpreter:true,fast:false})));
  await page.goto('/');await waitForPlaygroundReady(page);
});
test('new parse errors wait ten seconds from the last edit while analysis continues',async({observations, page})=>{
  const observe = observations("diagnostic_delay_idle", page);
  await observe.locator("#filename");
  await page.clock.install();await page.clock.pauseAt(new Date(Date.now()+1000));
  await edit(observe, page,missingSemicolon);await page.clock.runFor(500);
  await observe.locator("#status");
  await observe.locator(".tw-inline-error");
  await page.clock.fastForward(9000);
  await observe.locator("#editor-error");
  await page.keyboard.insertText(' ');await page.clock.runFor(500);
  await observe("savedSource", ()=>savedSource(page));
  await observe.locator("#status");
  await page.clock.fastForward(9499);
  await observe.locator("#editor-error");
  await observe.locator(".tw-inline-error");
  await page.clock.fastForward(1);
  await expectMissingSemicolon(observe, page);
});
test('moving the caret or clicking away reveals errors without waiting for idle',async({observations, page})=>{
  const observe = observations("diagnostic_delay_caret", page);
  await observe.locator("#filename");
  await page.clock.install();
  await edit(observe, page,missingSemicolon);await observe.locator("#status");
  await page.clock.pauseAt(new Date(await page.evaluate(()=>Date.now()+1000)));
  await observe.locator("#editor-error");
  await observe.locator("#position");
  await page.keyboard.press('ArrowLeft');
  await observe.locator("#position");
  await expectMissingSemicolon(observe, page);
  await page.locator('#editor-error').click();
  await observe.locator("#position");
  await page.clock.resume();
  await page.keyboard.insertText(';');
  await observe("savedSource", ()=>savedSource(page));
  await observe.locator("#execution-output");
  await observe.locator(".tw-inline-error");
  await edit(observe, page,wrongType);
  await observe.locator("#execution-status");
  await page.clock.pauseAt(new Date(await page.evaluate(()=>Date.now()+1000)));
  await observe.locator("#editor-error");
  await observe.locator("#execution-error");
  await page.getByRole('tab',{name:'Active grammar'}).click();
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-inline-error-heading");
  await observe.locator(".tw-error-range");
  await observe.locator("#execution-error");
});
test('corrected input and document switches discard pending diagnostics',async({observations, page},info)=>{
  const observe = observations("diagnostic_delay_correction", page);
  await observe.locator("#filename");
  await edit(observe, page,missingSemicolon);await observe.locator("#status");
  await observe.locator(".tw-inline-error");
  // Hold one real parse reply across the correction. Inspect the UI after the
  // obsolete reply is consumed, before the next animation frame can parse again.
  await page.evaluate(source=>{
    const send = Worker.prototype.postMessage;
    Worker.prototype.postMessage = function(request,...rest) {
      if (request.method === 'analyze' && request.source === source) {
        Worker.prototype.postMessage = send;
        const receive = this.onmessage;
        this.onmessage = event=>{
          this.onmessage = receive;
          window.releaseParse = () => {
            receive.call(this,event);
            return event.data.result.end;
          };
        };
      }
      return send.call(this,request,...rest);
    };
  },missingSemicolon+' ');
  await page.keyboard.insertText(' ');
  await observe("releaseParse", ()=>page.evaluate(()=>typeof window.releaseParse));
  await page.keyboard.insertText(';');
  await page.keyboard.press('ArrowLeft');
  await observe.locator("#status");
  const stale = await page.evaluate(async()=>{
    const end = window.releaseParse();
    await Promise.resolve();
    return {end,status:document.querySelector('#status').textContent,
      visible:!!document.querySelector('.tw-inline-error')};
  });
  await info.attach('superseded-parse',{body:JSON.stringify(stale),contentType:'application/json'});
  await observe("stale.end.error", stale.end.error);
  await observe("stale.end.errorOffset", stale.end.errorOffset, {reference:missingSemicolon.length});
  await observe("stale.status", stale.status);
  await observe("stale.visible", stale.visible);
  await observe("savedSource", ()=>savedSource(page));
  await observe.locator("#status");
  await observe.locator("#execution-output");
  await observe.locator(".tw-inline-error");

  await page.clock.install();
  await edit(observe, page,wrongType);await observe.locator("#execution-status");
  await observe.locator("#editor-error");
  await observe.locator("#execution-error");
  await page.locator('#file-tree button[data-path=".tower/bedrock.tower"]').click();
  await observe.locator("#filename");
  await page.clock.fastForward(10000);
  await observe.locator("#status");
  await observe.locator("#editor-error");
  await observe.locator(".tw-inline-error");
  await observe.locator("#execution-error");
});
