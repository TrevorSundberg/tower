import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {editorOperations} from './editor_scenario.mjs';

test.beforeEach(async({page})=>{
  await page.addInitScript(()=>localStorage.setItem('tower-build-targets-v3',JSON.stringify({wasm:false,interpreter:true,fast:false})));
  await page.goto('/');await waitForPlaygroundReady(page);
});

function diagnosticOperations(page, info) {
  return {
    ...editorOperations(page, info),
    'focus source': () => page.getByRole('textbox', {name:'Tower source'}).focus(),
    'install clock': () => page.clock.install(),
    'pause from host time': ms => page.clock.pauseAt(new Date(Date.now() + Number(ms))),
    'pause from page time': async ms => page.clock.pauseAt(new Date(await page.evaluate(n => Date.now() + n, Number(ms)))),
    'resume clock': () => page.clock.resume(),
  };
}

test('new parse errors wait ten seconds from the last edit while analysis continues', async ({scenario, page}, info) => {
  await scenario('diagnostic_delay_idle', diagnosticOperations(page, info));
});

test('moving the caret or clicking away reveals errors without waiting for idle', async ({scenario, page}, info) => {
  await scenario('diagnostic_delay_caret', diagnosticOperations(page, info));
});

test('corrected input and document switches discard pending diagnostics', async ({scenario, page}, info) => {
  let stale;
  await scenario('diagnostic_delay_correction', {
    ...diagnosticOperations(page, info),
    'hold next parse after space': source => page.evaluate(source=>{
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
    }, source + ' '),
    releaseParse: () => () => page.evaluate(() => typeof window.releaseParse),
    'release and sample parse': async () => {
      stale = await page.evaluate(async()=>{
        const end = window.releaseParse();
        await Promise.resolve();
        return {end,status:document.querySelector('#status').textContent,
          visible:!!document.querySelector('.tw-inline-error')};
      });
      await info.attach('superseded-parse',{body:JSON.stringify(stale),contentType:'application/json'});
    },
    'stale.end.error': () => stale.end.error,
    'stale.end.errorOffset': () => stale.end.errorOffset,
    'stale.status': () => stale.status,
    'stale.visible': () => stale.visible,
  });
});
