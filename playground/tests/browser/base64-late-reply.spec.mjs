import {test, expect} from './worker-lifecycle.mjs';
import {expectGraphWork} from './project-helpers.mjs';

// Capture the request's real handler. A delayed terminal must still reach it
// even if a subsequent edit has reassigned the worker or retired it entirely.
function observeTerminals() {
  const probe = window.base64Replies = {order:[], terminals:[], edits:[]};
  const input = document.querySelector('#program-input');
  for (const type of ['keydown','beforeinput','input']) {
    input.addEventListener(type, event => probe.edits.push({
      type, key:event.key, inputType:event.inputType, trusted:event.isTrusted,
      start:input.selectionStart, end:input.selectionEnd, value:input.value,
    }));
  }
  const owners = new WeakMap();
  let nextOwner = 0;
  const post = Worker.prototype.postMessage;
  Worker.prototype.postMessage = function(request, ...args) {
    if (request.command === 'cancel' && owners.has(this))
      probe.order.push({action:'cancel',worker:owners.get(this),id:request.id});
    if (request.streamKey) {
      const {id,backend} = request;
      // Identify the keystroke being delayed even when the worker receives only a byte splice.
      const stdin = request.stdin ?? input.value;
      const receive = this.onmessage;
      if (!owners.has(this)) {
        const worker = ++nextOwner;
        owners.set(this,worker);
        // A warm compiler group already owns its terminate method.
        const terminate = this.terminate;
        this.terminate = function (...args) {
          const result = terminate.apply(this,args);
          probe.order.push({action:'terminate',worker});
          return result;
        };
      }
      const worker = owners.get(this);
      const record = action => probe.order.push({action,id,backend,worker});
      const intercept = event => {
        if (event.data.id !== id) return receive.call(this,event);
        if (event.data.error || event.data.result?.status === 'error') {
          probe.terminals.push({worker,stdin,...event.data});
          return receive.call(this,event);
        }
        if (event.data.result?.status !== 'done') return receive.call(this,event);
        probe.terminals.push({worker,stdin,...event.data});
        const deliver = () => {
          record('deliver');
          return receive.call(this,event);
        };
        if (backend !== 'interpreter' || stdin !== 'catdoge' || !probe.hold) return deliver();
        record('hold');
        probe.hold = false;
        probe.release = () => {
          delete probe.release;
          return deliver();
        };
      };
      this.onmessage = intercept;
    }
    return post.call(this,request,...args);
  };
}

function editorState() {
  const el = id => document.getElementById(id);
  const view = el('editor').querySelector('.cm-content').cmView.rootView.view;
  const source = view.state.doc.toString(), marks = [];
  // Include branch widgets and source lines outside the CodeMirror viewport.
  for (const field of view.state.facet(view.constructor.decorations)) {
    if (typeof field === 'function') continue;
    for (const mark = field.iter(); mark.value; mark.next()) {
      const {class:cls,attributes,widget} = mark.value.spec;
      if (cls === 'tw-executed' || widget?.span) marks.push({
        from:mark.from,to:mark.to,source:source.slice(mark.from,mark.to),attrs:attributes ?? widget,
      });
    }
  }
  const panels = {};
  for (const id of ['execution-output','fast-output','llvm-output']) {
    const pane = el(id);
    panels[id] = {text:pane.textContent,stream:JSON.parse(pane.getAttribute('data-stream')),
      removals:[...pane.parentElement.querySelectorAll('.stdout-removal')].map(node => [node.title,node.textContent]),
      marks:[...pane.querySelectorAll('mark')].map(mark => ({text:mark.textContent,...mark.dataset}))};
  }
  return {source,marks,panels,input:el('program-input').value,auto:el('auto-execute').checked,
    traceSelector:el('trace-source').checked,traceHidden:el('source-trace').hidden,
    busy:el('execution-panel').getAttribute('aria-busy'),execution:el('execution-status').textContent};
}

for (const profile of ['bundled','standard']) test.describe(() => {
  test.use({ownContext:profile === 'standard'});   // the service worker of a shared one isolates every page
  test(profile+' late Graph reply after a Base64 deletion', {tag:profile === 'bundled' ? '@desktop-only' : '@mobile-only'}, async ({page}, info) => {
    const errors = [], trials = [];
    page.on('pageerror', error => errors.push(error.message));
    // Start the first analysis with the project under test so recording
    // doesn't have to wait for the default project's workers to shut down.
    await page.addInitScript(profile => {
      localStorage.setItem('tower-project-selected-v1','example:base64');
      if (profile === 'standard') sessionStorage.setItem('tower.compiler-isolation-attempt','1');
    },profile);
    await page.goto('/playground/');
    await expect(page.locator('#status')).toContainText('Complete');
    expect(await page.evaluate(() => crossOriginIsolated)).toBe(profile === 'bundled');
    await expect(page.locator('#project-kind')).toHaveValue('example:base64');
    const input = page.locator('#program-input');
    const finished = () => expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
    await expect(input).toHaveValue('catdogx');
    await expect(page.locator('#execution-output')).toHaveText('Y2F0ZG9neA==');
    await finished();
    await expect(page.locator('#auto-execute')).toBeChecked();
    await expect(page.locator('#trace-source')).not.toBeChecked();
    await page.evaluate(observeTerminals);
    try {
      for (const [mode,text] of [['repair','cat'],['noop','cat'],['fresh',''],['fresh','cat'],['repair','']]) {
        const fresh = mode === 'fresh';
        const displayed = JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
        const priorText = await page.locator('#execution-output').textContent();
        const auto = page.locator('#auto-execute');
        if (fresh) {
          // Start a session with no displayed Graph revision. Hold its first
          // terminal so the ordinary edit path must retire its executing worker.
          await auto.uncheck();
          const targets = page.locator('#build-targets summary'), temporal = page.locator('#whole-program-temporal');
          await targets.click();
          await temporal.uncheck();
          await temporal.check();
          await targets.click();
        }
        await page.evaluate(() => { window.base64Replies.hold = true; });
        await input.fill('catdoge');
        if (fresh) await auto.check();
        await page.waitForFunction(() => typeof window.base64Replies.release === 'function' &&
          window.base64Replies.terminals.filter(t => t.stdin === 'catdoge').length === 3);
        await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','true');
        const previousFast = (await page.evaluate(editorState)).panels['fast-output'];
        await input.evaluate((el,start) => el.setSelectionRange(start,el.value.length),text.length);
        await input.press('Backspace');
        const response = await page.waitForFunction(stdin => window.base64Replies.terminals.find(
          reply => reply.stdin === stdin && reply.backend === 'interpreter'),text);
        const error = await response.evaluate(reply => reply.error || reply.result?.error || '');
        expect(error,`Graph edit to ${JSON.stringify(text)} after holding catdoge`).toBe('');
        await finished();
        const before = await page.evaluate(editorState);
        await page.evaluate(() => window.base64Replies.release());
        const after = await page.evaluate(editorState);
        const log = await page.evaluate(() => {
          const {terminals,order,edits} = window.base64Replies;
          return {terminals:terminals.splice(0),order:order.splice(0),edits:edits.splice(0)};
        });
        trials.push({mode,text,before,after,...log});
        const old = log.terminals.find(t => t.stdin === 'catdoge' && t.backend === 'interpreter');
        expect(old.trace.revision).toBe(old.id);
        expect(old.result.output).toBe('Y2F0ZG9nZQ==');
        expectGraphWork(old.stream,fresh ? 'fresh' : 'repair');
        expect(old.stream.previousRevision).toBe(fresh ? undefined : displayed.revision);
        const oldWrites = old.stream.outputCalls;
        const lastByteEdit = !fresh && priorText === 'Y2F0ZG9neA==';
        const expectedCalls = fresh ? [[0,4],[4,8],[8,12]] : [[4,8],[8,12]];
        const oldEdges = lastByteEdit ? [8,10] : expectedCalls.flat();
        expect(old.stream.stdoutEdges).toEqual(oldEdges);
        expect(oldWrites.map(c => [c.outputStart,c.outputEnd])).toEqual(
          lastByteEdit ? [[8,12]] : expectedCalls);
        expect(old.stream.outputChanges.map(c => [c.id,c.outputStart,c.outputEnd])).toEqual(
          oldWrites.map((call,i) => [call.id,oldEdges[2*i],oldEdges[2*i+1]]));
        const current = log.terminals.filter(t => t.stdin === text);
        const graph = current.find(t => t.backend === 'interpreter');
        expect(graph.id).toBeGreaterThan(old.id);
        expect(graph.trace).toMatchObject({revision:graph.id,omitted:0});
        expect(current.map(t => t.backend).sort()).toEqual(['fast','interpreter','llvm']);
        const fast = current.find(t => t.backend === 'fast');
        expect(fast.timings.reusedGraphFrontend).toBe(true);
        expect(fast.stream).toMatchObject({backend:'fast',previousRevision:previousFast.stream.revision});
        expect(current.every(t => t.id === graph.id)).toBe(true);
        expect(graph.worker === old.worker).toBe(!fresh);
        const action = fresh ? {action:'terminate',worker:old.worker} : {action:'cancel',worker:old.worker,id:old.id};
        const heldAt = log.order.findIndex(e => e.action === 'hold' && e.id === old.id);
        expect(heldAt).toBeGreaterThanOrEqual(0);
        expect(log.order.slice(heldAt+1,-1)).toContainEqual(action);
        expect(log.order.slice(heldAt+1,-1).filter(e => e.action === 'deliver' && e.id === graph.id)
          .map(e => e.backend).sort()).toEqual(['fast','interpreter','llvm']);
        expect(log.order.at(-1)).toMatchObject({action:'deliver',backend:'interpreter',id:old.id});
        expect(log.edits.slice(-3)).toMatchObject([
          {type:'keydown',key:'Backspace',start:text.length,end:7,value:'catdoge',trusted:true},
          {type:'beforeinput',inputType:'deleteContentBackward',start:text.length,end:7,trusted:true},
          {type:'input',inputType:'deleteContentBackward',value:text,trusted:true},
        ]);
        expect(before).toMatchObject({input:text,auto:true,traceSelector:false,traceHidden:true,busy:'false',
          execution:'Finished · backends match'});
        const {calls,rows} = graph.trace;
        expectGraphWork(graph.stream,mode);
        expect(graph.stream.previousRevision).toBe(fresh ? undefined : displayed.revision);
        const spanText = span => before.source.slice(span.start,span.end);
        const reads = calls.filter(c => c.name === 'platform_read');
        const eof = rows.filter(r => ['true','false'].includes(r.event) && r.span && spanText(r.span) === 'n == 0');
        const encoded = fresh && !!text;
        if (mode === 'noop') {
          expect(rows).toEqual([]);
          expect(reads).toEqual([]);
        } else if (fresh || text) {
          expect(eof.map(r => [r.invocation,r.event,r.count])).toEqual(reads.map((c,i) =>
            [c.parent,encoded && i === 0 ? 'false' : 'true',1]));
          expect(reads).toHaveLength(encoded ? 2 : 1);
        } else {
          expect(graph.stream.bytes).toBe(0);
          expect(graph.stream.effects.filter(effect => effect.stream === 1)).toEqual([]);
        }
        const writes = calls.filter(c => c.name === 'platform_write');
        expect(writes.map(c => [c.outputStart,c.outputEnd])).toEqual(encoded ? [[0,4]] : []);
        expect(graph.stream.outputCalls).toEqual(writes);
        expect(graph.stream.stdoutEdges).toEqual(encoded ? [0,4] : []);
        const stdout = text ? 'Y2F0' : '';
        if (mode === 'repair') {
          const removed = displayed.effects.filter(w => w.stream === 1 && w.offset >= stdout.length);
          expect(graph.stream.stdoutRemovals).toMatchObject([{start:stdout.length,end:priorText.length,
            preview:priorText.slice(stdout.length),effects:removed.map(w => ({
              occurrence:w.occurrence,start:w.offset,end:w.offset+w.length,site:w.span,stream:1}))}]);
        } else expect(graph.stream.stdoutRemovals).toEqual([]);
        for (const call of [...reads,...writes]) {
          expect(call.site).toMatchObject({file:'main.tower',origin:'source'});
          expect(spanText(call.site)).toContain(call.name + '(');
        }
        expect(calls.filter(c => c.name === 'encode_group')).toHaveLength(Number(encoded));
        const spans = rows.map(row => row.span).filter(s => s?.file === 'main.tower' && s.start < s.end);
        const coordinates = s => [s.start,s.end].join('-');
        expect(new Set(before.marks.map(m => [m.from,m.to].join('-')))).toEqual(new Set(spans.map(coordinates)));
        for (const [backend,id] of [['interpreter','execution-output'],['fast','fast-output'],['llvm','llvm-output']]) {
          const reply = current.find(t => t.backend === backend);
          expect(reply.result.output).toBe(stdout);
          const pane = before.panels[id];
          expect(pane.text).toBe(stdout);
          expect(pane.stream).toEqual(reply.stream ?? null);
          const added = backend === 'fast' ? !!text && previousFast.text === '' : backend === 'interpreter' && encoded;
          expect(pane.marks.map(m => m.text)).toEqual(added ? [stdout] : []);
        }
        expect(after,'Releasing the old Graph terminal changed the published editor state').toEqual(before);
      }
      expect(errors).toEqual([]);
    } finally {
      const pending = await page.evaluate(() => {
        const {terminals,order,edits} = window.base64Replies;
        return {terminals,order,edits};
      });
      await info.attach('Base64 delayed Graph receipts',{contentType:'application/json',
        body:JSON.stringify({trials,errors,pending})});
    }
  });
});
