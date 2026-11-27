import {readSource} from './read_source.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {selectDocument} from './project-helpers.mjs';

async function source(verify, page, text) {
  const editor = page.locator('#editor .cm-content');
  await editor.press('Escape');
  await editor.click(); await editor.press('ControlOrMeta+a');
  // Use the editor's plain-text paste path. Chromium's insertText over a
  // multiline selection can leave a final newline after the inserted text.
  await editor.evaluate((element, text) => {
    const clipboardData = new DataTransfer();
    clipboardData.setData('text/plain', text);
    element.dispatchEvent(new ClipboardEvent('paste', {clipboardData, bubbles:true, cancelable:true}));
  }, text);
  await verify('pasted', {lines:editor.locator('.cm-line'), source:text});
  // Installing a fixture can itself start completion; each test triggers its
  // own query after this replacement, with the caret at the document end.
  await editor.press('ControlOrMeta+End');
  await editor.press('Escape');
  return editor;
}

// Match the actual foreground query at the document end. Capture the reply at
// the application's onmessage callback, which the worker already has at post time.
async function nextCompletion(page, source, hold = false) {
  return page.evaluateHandle(({source, hold}) => {
    const state = {answer:null};
    const post = Worker.prototype.postMessage;
    Worker.prototype.postMessage = function(request, ...args) {
      if (request.method === 'complete' && request.source === source &&
          request.cursor === new TextEncoder().encode(source).length) {
        Worker.prototype.postMessage = post;
        const receive = this.onmessage;
        this.onmessage = event => {
          if (event.data.id !== request.id) return receive.call(this, event);
          this.onmessage = receive;
          state.answer = event.data.error ?? event.data.result.options.map(option => option.label);
          if (hold) state.release = () => receive.call(this, event);
          else receive.call(this, event);
        };
      }
      return post.call(this, request, ...args);
    };
    return state;
  }, {source, hold});
}

async function openEditor(page) {
  await page.goto('/'); await waitForPlaygroundReady(page);
  await page.locator('#auto-execute').uncheck();
}
test('typing opens suggestions; Tab/Enter accept; Escape dismisses; undo restores input', async({checks, page}) => {
  const verify = checks('completion_keyboard');
  await openEditor(page);
  const editor = await source(verify, page, readSource('../../../scaffolding/tests/struct_cases/browser/tower_import.tower'));
  await page.keyboard.type('pri');
  await verify('typed', {options:page.getByRole('option')});
  await page.keyboard.press('Tab'); await verify('tab', {lines:editor.locator('.cm-line')});
  await page.keyboard.press('ControlOrMeta+z'); await verify('undo', {lines:editor.locator('.cm-line')});
  await page.keyboard.press('Control+Space');
  await verify('manual', {options:page.getByRole('option')});
  await page.keyboard.press('Escape'); await verify('escape', {listbox:page.getByRole('listbox')});
  await page.keyboard.press('Control+Space');
  await verify('reopened', {options:page.getByRole('option')});
  await page.keyboard.press('Enter'); await verify('enter', {lines:editor.locator('.cm-line')});
});
test('locals, types and members complete on unfinished code, including a touch selection', async({checks, page,hasTouch}) => {
  const verify = checks('completion_types');
  await openEditor(page);
  const prefix = readSource('inputs/completion/locals.tower');
  const editor = await source(verify, page, prefix);
  await page.keyboard.type('loc');
  await verify('locals', {options:page.getByRole('option')});
  const local = page.getByRole('option').filter({hasText:'local'});
  if (hasTouch) await local.tap();
  else await local.click();
  await verify('accepted', {editor});
  await page.keyboard.type(readSource('inputs/completion/finish_local_edit.tower'));
  await verify('program', {lines:editor.locator('.cm-line')});
  await source(verify, page, readSource('inputs/completion/point_member.tower'));
  await page.keyboard.type('.');
  await verify('fields', {options:page.getByRole('option'), items:page.locator('.cm-tooltip-autocomplete [role=option]')});
  await source(verify, page, readSource('inputs/completion/count_type.tower')); await page.keyboard.type('u');
  await verify('type', {options:page.getByRole('option')});
  await source(verify, page, readSource('inputs/completion/nested_scopes.tower'));
  await page.keyboard.type('loc');
  await verify('nested', {options:page.getByRole('option')});
  await source(verify, page, readSource('inputs/completion/parameter_type.tower'));
  await page.keyboard.type('i');
  await verify('parameter', {options:page.getByRole('option')});
});
test('comments suppress completion and switching documents rejects old results', async({checks, page}) => {
  const verify = checks('completion_documents');
  await openEditor(page);
  await selectDocument(page, 'memory.tower');
  await verify('memory', {foundation:page.locator('[data-path=".tower/foundation.tower"]'), file:page.locator('#filename')});
  await source(verify, page, readSource('inputs/completion/comment.tower'));
  const comment = await nextCompletion(page, readSource('inputs/completion/comment_pri.tower'));
  await page.keyboard.type('pri'); await page.keyboard.press('Control+Space');
  await verify('comment', {reply:()=>comment.evaluate(state=>JSON.stringify(state.answer)), listbox:page.getByRole('listbox')});
  await source(verify, page, readSource('../../../scaffolding/tests/struct_cases/browser/tower_import.tower')); await page.keyboard.type('pri');
  await verify('print', {options:page.getByRole('option')});
  await selectDocument(page, 'foundation.tower');
  await verify('foundation', {file:page.locator('#filename'), listbox:page.getByRole('listbox')});
  await source(verify, page, readSource('inputs/completion/rule_operand.tower'));
  const wrapper = await nextCompletion(page, readSource('inputs/completion/rule_operand.tower'));
  await page.keyboard.press('Control+Space');
  await verify('wrapper', {reply:()=>wrapper.evaluate(state=>JSON.stringify(state.answer)), listbox:page.getByRole('listbox')});
  await source(verify, page, readSource('inputs/completion/rule_identifier.tower')); await page.keyboard.press('Control+Space');
  await verify('identifier', {options:page.getByRole('option')});
});

test('call suggestions follow parser state and the resolved parameter type', async({checks, page}) => {
  const verify = checks('completion_calls');
  await openEditor(page);
  await source(verify, page, readSource('inputs/completion/print_argument.tower'));
  await page.keyboard.type('va');
  const options = page.locator('.cm-tooltip-autocomplete [role=option]');
  await verify('print', {options});
  await source(verify, page, readSource('inputs/completion/boolean_argument.tower'));
  await page.keyboard.type('va');
  await verify('call', {options});
  await page.keyboard.press('Tab');
  await verify('accepted', {editor:page.locator('#editor .cm-content')});
});

test('member suggestions use inferred types and field-path resolution', async({checks, page}) => {
  const verify = checks('completion_field');
  await openEditor(page);
  await source(verify, page, readSource('inputs/completion/inferred_pointer_member.tower'));
  await page.keyboard.type('.');
  const options = page.locator('.cm-tooltip-autocomplete [role=option]');
  await verify('member', {options});
});

test('late completion replies cannot replace suggestions for newer input', async({checks, page}) => {
  const verify = checks('completion_late');
  await openEditor(page);
  const oldSource = readSource('inputs/shared/print_prefix.tower');
  await source(verify, page, oldSource);
  const held = await nextCompletion(page, oldSource, true);
  await page.keyboard.press('Control+Space');
  await verify('held', {reply:()=>held.evaluate(state=>state.answer), listbox:page.getByRole('listbox')});
  await source(verify, page, readSource('inputs/completion/unfinished_type.tower')); await page.keyboard.press('Control+Space');
  await held.evaluate(state => state.release());
  await verify('released', {options:page.locator('.cm-tooltip-autocomplete [role=option]')});
});

test('dot uses an exact prepared compiler answer, including changed types and a Unicode prefix',async({checks, page})=>{
  const verify = checks('completion_prediction');
  await openEditor(page);
  await page.evaluate(()=>{
    window.queries=[];window.prepared=[];
    const post=Worker.prototype.postMessage;
    Worker.prototype.postMessage=function(data,...args) {
      if(data.method==='complete') {
        window.queries.push(data.source);
        const receive=event=>{
          if(event.data.id!==data.id)return;
          this.removeEventListener('message',receive);
          window.prepared.push(data.source);
        };
        this.addEventListener('message',receive);
      }
      return post.call(this,data,...args);
    };
  });
  for (const text of [readSource('inputs/completion/point_first.tower'), readSource('inputs/completion/point_changed.tower')]) {
    await source(verify, page,text);await page.keyboard.press('ArrowLeft');await page.keyboard.press('ArrowLeft');
    const predicted=text.replace('print(point);','print(point.);');
    await verify('prediction', {prepared:()=>page.evaluate(()=>window.prepared), predicted});
    const before=await page.evaluate(()=>window.queries.length);
    await page.keyboard.press('.');
    await verify('prepared label', {labels:page.locator('.cm-completionLabel')});
    await verify('reuse', {before, after:await page.evaluate(()=>window.queries.length)});

    // Move back in front of the existing member separator. Give the prediction
    // timer a full turn, then check that only a real second dot makes the request.
    await page.keyboard.press('Escape');await page.keyboard.press('ArrowLeft');
    const doubled=predicted.replace('print(point.);','print(point..);');
    await page.waitForTimeout(200);
    await verify('before second dot', {queries:await page.evaluate(()=>window.queries), doubled});
    await page.keyboard.press('.');
    await verify('typed label', {labels:page.locator('.cm-completionLabel')});
    await verify('after second dot', {queries:await page.evaluate(()=>window.queries), doubled});
  }
});

test('a slow first worker load does not let speculation discard the visible completion request',async({checks, page})=>{
  const verify = checks('completion_slow_load');
  // The isolation service worker fetches the worker script. Route at the
  // context boundary before navigation so the first load is actually held.
  let loads = 0;
  let release;
  const gate = new Promise(resolve => { release = resolve; });
  await page.context().route('**/language-worker.js', async route => {
    loads++;
    await gate;
    await route.continue();
  });
  try {
    await openEditor(page);
    await source(verify, page, readSource('inputs/completion/print_prefix.tower'));
    await page.keyboard.press('Control+Space');
    await verify('worker load', {loads:()=>loads});
    // Keep the first load pending through the editor's speculative-dot timer.
    await page.waitForTimeout(400);
    await verify('blocked', {listbox:page.getByRole('listbox')});
  } finally {
    release();
  }
  const print = page.getByRole('option').filter({hasText:'print'});
  await verify('print', {print});
  await page.keyboard.press('Tab');
  await verify('tab', {lines:page.locator('#editor .cm-line')});
});

test('returning to a file reuses the idle language worker with the edited project inputs', async({checks, page}) => {
  const verify = checks('completion_worker');
  await page.addInitScript(() => {
    const workers = new Map(), post = Worker.prototype.postMessage;
    window.documentReplies = [];
    Worker.prototype.postMessage = function(request, ...args) {
      if (request?.method === 'document') {
        if (!workers.has(this)) workers.set(this, workers.size + 1);
        const receive = ({data}) => {
          if (data.id !== request.id) return;
          this.removeEventListener('message', receive);
          if (data.result) window.documentReplies.push({
            worker:workers.get(this), path:request.activePath, source:request.source, files:request.files,
          });
        };
        this.addEventListener('message', receive);
      }
      return post.call(this, request, ...args);
    };
  });
  await openEditor(page);
  const entry = await page.locator('#filename').innerText();
  await page.waitForFunction(path => window.documentReplies.some(r => r.path === path), entry);
  const first = await page.evaluate(() => window.documentReplies.at(-1));
  const other = 'independent.tower';
  page.once('dialog', dialog => dialog.accept(other));
  await page.locator('#new-file').click();
  await page.waitForFunction(path => window.documentReplies.some(r => r.path === path), other);
  const text = readSource('inputs/completion/worker_document.tower');
  await source(verify, page, text);
  await page.waitForFunction(text => window.documentReplies.some(r => r.source === text), text);
  await selectDocument(page, entry);
  await page.waitForFunction(({entry, other, text}) => window.documentReplies.some(r =>
    r.path === entry && r.files.some(file => file.path === other && file.text === text)), {entry, other, text});
  const last = await page.evaluate(() => window.documentReplies.at(-1));
  await verify('returned', {firstWorker:first.worker, lastWorker:last.worker, firstSource:first.source, lastSource:last.source});
});
