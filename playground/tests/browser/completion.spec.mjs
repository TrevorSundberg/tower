import {test} from './tower_checks.mjs';
import {editorOperations} from './editor_scenario.mjs';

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

function completionBindings(page, info) {
  const editor = page.locator('#editor .cm-content');
  const options = page.getByRole('option');
  const items = page.locator('.cm-tooltip-autocomplete [role=option]');
  const listbox = page.getByRole('listbox');
  let reply;
  return {
    actions: {
      ...editorOperations(page, info),
      'editor key': key => editor.press(key),
      'paste plain text': text => editor.evaluate((element, text) => {
        const clipboardData = new DataTransfer();
        clipboardData.setData('text/plain', text);
        element.dispatchEvent(new ClipboardEvent('paste', {clipboardData, bubbles:true, cancelable:true}));
      }, text),
      'watch completion': async text => { reply = await nextCompletion(page, text); },
      'hold completion': async text => { reply = await nextCompletion(page, text, true); },
      'release completion': () => reply.evaluate(state => state.release()),
    },
    snapshots: {
      'completion UI': () => ({editor, options, items, listbox, lines:editor.locator('.cm-line')}),
      'completion reply': () => ({reply:() => reply.evaluate(state => JSON.stringify(state.answer)), listbox}),
      'held reply': () => ({reply:() => reply.evaluate(state => state.answer), listbox}),
    },
  };
}

test('typing opens suggestions; Tab/Enter accept; Escape dismisses; undo restores input', async ({scenario, page}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  await scenario('completion_keyboard', actions, snapshots);
});

test('locals, types and members complete on unfinished code, including a touch selection', async ({scenario, page, hasTouch}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  await scenario('completion_types', {...actions,
    'choose option': label => {
      const option = page.getByRole('option').filter({hasText:label});
      return hasTouch ? option.tap() : option.click();
    },
  }, snapshots);
});

test('comments suppress completion and switching documents rejects old results', async ({scenario, page}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  await scenario('completion_documents', actions, {...snapshots,
    'document selection': () => ({foundation:page.locator('[data-path=".tower/foundation.tower"]'),
      file:page.locator('#filename'), listbox:page.getByRole('listbox')}),
  });
});

test('call suggestions follow parser state and the resolved parameter type', async ({scenario, page}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  await scenario('completion_calls', actions, snapshots);
});

test('member suggestions use inferred types and field-path resolution', async ({scenario, page}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  await scenario('completion_field', actions, snapshots);
});

test('late completion replies cannot replace suggestions for newer input', async ({scenario, page}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  await scenario('completion_late', actions, snapshots);
});

test('dot uses an exact prepared compiler answer, including changed types and a Unicode prefix', async ({scenario, page}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  await scenario('completion_prediction', {...actions,
    'record complete requests': () => page.evaluate(()=>{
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
    }),
    'query count': () => page.evaluate(() => window.queries.length),
  }, {...snapshots,
    'query history': () => page.evaluate(() => ({queries:window.queries})),
    'prepared replies': () => ({prepared:() => page.evaluate(() => window.prepared)}),
    'completion labels': () => ({labels:page.locator('.cm-completionLabel')}),
  });
});

test('a slow first worker load does not let speculation discard the visible completion request', async ({scenario, page}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  let loads = 0, release;
  const gate = new Promise(resolve => { release = resolve; });
  try {
    await scenario('completion_slow_load', {...actions,
      'gate worker load': pattern => page.context().route(pattern, async route => {
        loads++;
        await gate;
        await route.continue();
      }),
      'release load': release,
    }, {...snapshots,
      'pending loads': () => ({loads:() => loads}),
      'matching option': label => ({option:page.getByRole('option').filter({hasText:label})}),
    });
  } finally {
    release();
  }
});

test('returning to a file reuses the idle language worker with the edited project inputs', async ({scenario, page}, info) => {
  const {actions, snapshots} = completionBindings(page, info);
  let entryPath, first, edited;
  await scenario('completion_worker', {...actions,
    'record documents': () => page.addInitScript(() => {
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
    }),
    'filename': async () => { entryPath = await page.locator('#filename').innerText(); return entryPath; },
    'await document path': path => page.waitForFunction(path => window.documentReplies.some(r => r.path === path), path),
    'save first reply': async () => { first = await page.evaluate(() => window.documentReplies.at(-1)); },
    'accept next dialog': name => page.once('dialog', dialog => dialog.accept(name)),
    'await document source': text => {
      edited = text;
      return page.waitForFunction(text => window.documentReplies.some(r => r.source === text), text);
    },
    'await project edit': file => page.waitForFunction(({entry, file, text}) => window.documentReplies.some(r =>
      r.path === entry && r.files.some(f => f.path === file && f.text === text)), {
      entry:entryPath, file, text:edited,
    }),
  }, {...snapshots,
    'returned document': async () => {
      const last = await page.evaluate(() => window.documentReplies.at(-1));
      return {firstWorker:first.worker, lastWorker:last.worker, firstSource:first.source, lastSource:last.source};
    },
  });
});
