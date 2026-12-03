import {test, expect} from './worker-lifecycle.mjs';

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
    if (request.streamKey) {
      const {id,backend,stdin} = request;
      const receive = this.onmessage;
      if (!owners.has(this)) owners.set(this,++nextOwner);
      const worker = owners.get(this);
      const record = action => probe.order.push({action,id,backend,worker});
      const intercept = event => {
        if (event.data.id !== id || event.data.result?.status !== 'done') return receive.call(this,event);
        probe.terminals.push({worker,stdin,...event.data});
        const deliver = () => {
          record('deliver');
          return receive.call(this,event);
        };
        if (backend !== 'interpreter' || stdin !== 'catdoge' || !probe.hold) return deliver();
        record('hold');
        if (probe.hold === 'settle') {
          // Return the warm worker during the production one-task settlement
          // window. The original completion callback stays queued for release.
          input.addEventListener('input', () => {
            if (!this.onmessage || this.onmessage === intercept) throw Error('Expected the retirement handler');
            record('settle');
            this.onmessage(event);
          }, {once:true});
        }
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
    panels[id] = {text:pane.textContent,stream:JSON.parse(pane.dataset.stream),
      marks:[...pane.querySelectorAll('mark')].map(mark => ({text:mark.textContent,...mark.dataset}))};
  }
  return {source,marks,panels,input:el('program-input').value,auto:el('auto-execute').checked,
    traceSelector:el('trace-source').checked,traceHidden:el('source-trace').hidden,
    busy:el('execution-panel').getAttribute('aria-busy'),execution:el('execution-status').textContent};
}

for (const profile of ['bundled','standard']) test(profile+' late Graph reply after a Base64 deletion', async ({page}, info) => {
  test.setTimeout(90000);
  const errors = [], trials = [];
  page.on('pageerror', error => errors.push(error.message));
  if (profile === 'standard') await page.addInitScript(() => sessionStorage.setItem('tower.compiler-isolation-attempt','1'));
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  expect(await page.evaluate(() => crossOriginIsolated)).toBe(profile === 'bundled');
  await page.selectOption('#project-kind','example:base64');
  const input = page.locator('#program-input');
  const finished = () => expect(page.locator('#execution-status')).toHaveText('Finished · backends match');
  await expect(input).toHaveValue('catdogx');
  await expect(page.locator('#execution-output')).toHaveText('Y2F0ZG9neA==');
  await finished();
  await expect(page.locator('#auto-execute')).toBeChecked();
  await expect(page.locator('#trace-source')).not.toBeChecked();
  await page.evaluate(observeTerminals);
  try {
    for (const [hold,text] of [['settle','cat'],['retire','cat'],['retire','']]) {
      await page.evaluate(mode => { window.base64Replies.hold = mode; },hold);
      await input.fill('catdoge');
      await page.waitForFunction(() => typeof window.base64Replies.release === 'function' &&
        window.base64Replies.terminals.filter(t => t.stdin === 'catdoge').length === 3);
      await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy','true');
      await input.evaluate((el,start) => el.setSelectionRange(start,el.value.length),text.length);
      await input.press('Backspace');
      await finished();
      const before = await page.evaluate(editorState);
      await page.evaluate(() => window.base64Replies.release());
      const after = await page.evaluate(editorState);
      const log = await page.evaluate(() => {
        const {terminals,order,edits} = window.base64Replies;
        return {terminals:terminals.splice(0),order:order.splice(0),edits:edits.splice(0)};
      });
      trials.push({hold,text,before,after,...log});
      const old = log.terminals.find(t => t.stdin === 'catdoge' && t.backend === 'interpreter');
      expect(old.trace.revision).toBe(old.id);
      expect(old.result.output).toBe('Y2F0ZG9nZQ==');
      expect(old.stream.outputCalls.map(c => [c.outputStart,c.outputEnd])).toEqual([[0,4],[4,8],[8,12]]);
      // The held result carries marks that would be visible if it won publication.
      const warm = hold === 'settle';
      expect(old.stream.stdoutEdges).toEqual(warm ? [8,10] : [4,12]);
      const changed = old.stream.outputChanges.map(c => [c.id,c.outputStart,c.outputEnd]);
      const [,middle,last] = old.stream.outputCalls;
      expect(changed).toEqual(warm ? [[last.id,8,10]] : [[middle.id,4,8],[last.id,8,12]]);
      const current = log.terminals.filter(t => t.stdin === text);
      const graph = current.find(t => t.backend === 'interpreter');
      expect(graph.id).toBeGreaterThan(old.id);
      expect(graph.trace).toMatchObject({revision:graph.id,omitted:0});
      expect(current.map(t => t.backend).sort()).toEqual(['fast','interpreter','llvm']);
      // Only stdin changed. The Fast worker finished the preceding request
      // before Backspace and can run the same lowering with fresh input.
      expect(current.find(t => t.backend === 'fast').timings.reusedFastLowering).toBe(true);
      expect(current.every(t => t.id === graph.id)).toBe(true);
      expect(graph.worker === old.worker).toBe(hold === 'settle');
      const heldAt = log.order.findIndex(e => e.action === 'hold' && e.id === old.id);
      expect(heldAt).toBeGreaterThanOrEqual(0);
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
      const spanText = span => before.source.slice(span.start,span.end);
      const reads = calls.filter(c => c.name === 'platform_read');
      const eof = rows.filter(r => ['true','false'].includes(r.event) && r.span && spanText(r.span) === 'n == 0');
      expect(eof.map(r => [r.invocation,r.event,r.count])).toEqual(reads.map((c,i) =>
        [c.parent,text && i === 0 ? 'false' : 'true',1]));
      expect(reads).toHaveLength(text ? 2 : 1);
      const writes = calls.filter(c => c.name === 'platform_write');
      expect(writes.map(c => [c.outputStart,c.outputEnd])).toEqual(text ? [[0,4]] : []);
      expect(graph.stream.outputCalls).toEqual(writes);
      expect(graph.stream.outputChanges).toEqual([]);
      expect(graph.stream.retained).toBe(warm);
      expect(graph.stream.stdoutEdges).toEqual(warm ? [] : undefined);
      for (const call of [...reads,...writes]) {
        expect(call.site).toMatchObject({file:'main.tower',origin:'source'});
        expect(spanText(call.site)).toContain(call.name + '(');
      }
      const entered = !!text && !warm;
      expect(graph.stream).toMatchObject({entered:Number(entered),reused:Number(warm),replayedStores:warm ? 4 : 0});
      const encoders = calls.filter(c => c.name === 'encode_group');
      expect(encoders).toHaveLength(text ? 1 : 0);
      if (warm) {
        const encoderRows = rows.filter(row => row.invocation === encoders[0].id);
        const alphabet = '"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"';
        expect(encoderRows.map(row => spanText(row.span))).toEqual(['var alphabet: u8* = ' + alphabet + ';',alphabet]);
      }
      for (const [site,reached] of [['read_group(&input',true],['platform_read(0',true],
        ['write_group(&output',!!text],['platform_write(1',!!text],['var bits =',entered]]) {
        expect(before.marks.some(m => m.source.startsWith(site)),site).toBe(reached);
      }
      const stdout = text ? 'Y2F0' : '';
      for (const [backend,id] of [['interpreter','execution-output'],['fast','fast-output'],['llvm','llvm-output']]) {
        const reply = current.find(t => t.backend === backend);
        expect(reply.result.output).toBe(stdout);
        expect(before.panels[id]).toEqual({text:stdout,stream:reply.stream,marks:[]});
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
