import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {editorOperations} from './editor_scenario.mjs';
import {renameBedrockKeyword, savedSource} from './project-helpers.mjs';

async function point(locator,text,last=true) {
  return locator.evaluate((editor,{text,last})=>{
    const nodes=[],walker=document.createTreeWalker(editor,NodeFilter.SHOW_TEXT);
    while(walker.nextNode())nodes.push(walker.currentNode);
    if(last)nodes.reverse();
    for(const node of nodes) {
      const at=last?node.textContent.lastIndexOf(text):node.textContent.indexOf(text);
      if(at<0)continue;
      const range=document.createRange();range.setStart(node,at);range.setEnd(node,at+text.length);
      const box=range.getBoundingClientRect();return {x:box.x+box.width/2,y:box.y+box.height/2};
    }
    throw Error('Token not rendered: '+text);
  },{text,last});
}

async function ready(page,text) {
  await page.waitForFunction(text=>window.documentQueries.some(query=>query.source===text&&query.done),text);
}

test.beforeEach(async({page})=>{
  await page.addInitScript(()=>{
    window.documentQueries=[];
    const post=Worker.prototype.postMessage;
    Worker.prototype.postMessage=function(data,...rest) {
      if(data.method==='document') {
        const query={source:data.source};window.documentQueries.push(query);
        const receive=event=>{
          if(event.data.id!==data.id)return;
          if(data.editingModule==='foundation' && data.activePath==='.tower/foundation.tower') {
            query.bedrock=data.bedrock;
            query.inspection=event.data.result ?? event.data.error;
          }
          query.done=true;this.removeEventListener('message',receive);
        };
        this.addEventListener('message',receive);
      }
      return post.call(this,data,...rest);
    };
  });
  await page.goto(process.env.TOWER_HOVER_TEST_URL || '/');await waitForPlaygroundReady(page);
  await page.locator('#auto-execute').uncheck();
});

async function scrollFrames(page) {
  await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
}

async function virtualLine(page, lineText) {
  const scroller=page.locator('#editor .cm-scroller');
  await scroller.evaluate(el=>el.scrollTop=0);
  // Let CodeMirror replace the previous viewport before testing line presence.
  await scrollFrames(page);
  const line=page.locator('#editor .cm-line').filter({hasText:lineText});
  for(let i=0;i<50&&!await line.count();i++) {
    await scroller.evaluate(el=>el.scrollTop+=el.clientHeight/2);
    await scrollFrames(page);
  }
  await line.scrollIntoViewIfNeeded();

  return line;
}

async function linePoint(line, token, firstCharacter = false) {
  return line.evaluate((line,{token, firstCharacter})=>{
    let offset=line.textContent.indexOf(token);const walker=document.createTreeWalker(line,NodeFilter.SHOW_TEXT);
    while(walker.nextNode()) {
      const node=walker.currentNode;
      if(offset>=node.length){offset-=node.length;continue;}
      const range=document.createRange();range.setStart(node,offset);range.setEnd(node,offset+(firstCharacter ? 1 : token.length));
      const box=range.getBoundingClientRect();return {x:box.x+box.width/2,y:box.y+box.height/2};
    }
  }, {token, firstCharacter});
}

function hoverBindings(page, info) {
  const editor = page.getByRole('textbox', {name:'Tower source'});
  const tip = page.locator('.tw-language-hover'), panel = page.locator('.tw-hover-panel');
  const lines = page.locator('#editor .cm-line');
  const points = new Map();
  let position, line, box, queryCount;
  const move = p => page.mouse.move(p.x, p.y);
  const remember = async (token, last) => {
    position = await point(page.locator('#editor .cm-content'), token, last);
    points.set(token, position);
  };
  const hover = async (token, last) => { await remember(token, last); await move(position); };
  return {
    actions: {
      ...editorOperations(page, info),
      'editor attribute': text => page.locator('#editor .tw-attribute').filter({hasText:text}),
      'source textbox': () => editor,
      'click source': () => editor.click(),
      'leave hover': () => page.mouse.move(0, 0),
      'wait for document': text => ready(page, text),
      'saved text': () => savedSource(page),
      'record query count': async () => { queryCount = await page.evaluate(() => window.documentQueries.length); },
      'hover last': token => hover(token, true),
      'hover first': token => hover(token, false),
      'remember last': token => remember(token, true),
      'use point': token => { position = points.get(token); },
      'move from point': argument => {
        const [dx, dy] = JSON.parse(argument);
        return page.mouse.move(position.x + dx, position.y + dy);
      },
      'scroll to line': async text => {
        line = lines.filter({hasText:text});
        await line.scrollIntoViewIfNeeded();
        await scrollFrames(page);
      },
      'find virtual line': async text => { line = await virtualLine(page, text); },
      'hover first on line': async text => move(await point(line, text, false)),
      'hover line token': async text => move(await linePoint(line, text)),
      'hover line character': async text => {
        const p = await linePoint(line, text, true);
        await page.mouse.move(0, 0); await move(p);
      },
      'install clock at': time => page.clock.install({time:new Date(time)}),
      'pause clock at': time => page.clock.pauseAt(new Date(time)),
      'capture panel box': async () => { box = await panel.boundingBox(); },
      'panel center': () => page.mouse.move(box.x + box.width/2, box.y + box.height/2),
      'below panel edge': pixels => page.mouse.move(box.x + box.width - 8, box.y + box.height + Number(pixels)),
      'along panel margin': dx => page.mouse.move(position.x + Number(dx), box.y + box.height + 3),
      'double click signature': () => panel.locator('.tw-hover-signature').dblclick(),
      'scroll event': () => page.locator('#editor .cm-scroller').dispatchEvent('scroll'),
      'blank editor edge': async () => {
        const bounds = await page.locator('#editor .cm-content').boundingBox();
        await page.mouse.move(bounds.x + bounds.width - 2, position.y);
      },
      'tooltip screenshot': name => tip.screenshot({path:`../build/${name}-${info.project.name}.png`}),
    },
    snapshots: {
      tooltip: () => ({tip, signature:tip.locator('code'), definition:tip.locator('.tw-hover-definition')}),
      'hover signature': () => ({tip, signature:page.locator('.tw-hover-signature')}),
      'custom signature': () => ({tip, signature:tip.locator('.tw-hover-signature')}),
      documentation: () => ({tip, signature:tip.locator('code'), kind:tip.getByText('function', {exact:true}), markup:tip.locator('b')}),
      panel: () => ({panel, signature:panel.locator('code')}),
      cache: async () => ({before:queryCount, queries:await page.evaluate(() => window.documentQueries.length)}),
      'viewport width': () => page.evaluate(() => ({width:document.documentElement.scrollWidth, viewport:innerWidth})),
      'panel hit': async () => ({hit:await panel.evaluate(dom => {
        const rect = dom.getBoundingClientRect();
        return dom.contains(document.elementFromPoint(rect.x + rect.width/2, rect.y + rect.height/2));
      })}),
      'panel movement': async () => ({firstX:box.x, firstWidth:box.width, movedX:(await panel.boundingBox()).x,
        viewport:await page.evaluate(() => innerWidth)}),
      'panel position': async () => ({first:JSON.stringify(box), current:JSON.stringify(await panel.boundingBox())}),
      'panel geometry': () => ({...box, pointerX:position.x, pointerY:position.y}),
      'margin distance': () => ({y:box.y + box.height + 3, targetY:position.y}),
      'selection length': async () => ({size:await page.evaluate(() => getSelection().toString().length)}),
    },
  };
}

test('Foundation completion and declaration range follow the Bedrock keyword through undo', async ({scenario, page, request}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  let start, inspected, inspection;
  await scenario('hover_bedrock_undo', {...actions,
    'fetch text': async url => (await request.get(url)).text(),
    'rename keyword': renameBedrockKeyword,
    'mark document queries': async () => { start = await page.evaluate(() => window.documentQueries.length); },
    'inspection source': text => { inspected = text; },
    'foundation inspection': async grammar => {
      const result = await page.waitForFunction(({start,text,grammar}) => {
        const query = window.documentQueries.slice(start).find(q => q.source === text && q.bedrock === grammar && q.done);
        return query?.inspection;
      }, {start, text:inspected, grammar});
      inspection = await result.evaluate(doc => ({
        complete:doc.complete,
        ranges:JSON.stringify(doc.entries.filter(e => e.kind === 'parse rule' && e.signature === 'ReviewEdge' &&
          e.definition === 'Identifier').map(e => [e.from, e.to])),
      }));
    },
  }, {...snapshots,
    'grammar keywords': () => ({...inspection, keywords:page.locator('.cm-tooltip-autocomplete .cm-completionLabel').filter({hasText:/^(parse|rule)$/})}),
  });
});

test('cached mouse hover shows resolved types and declaration locations without debug metadata or a worker round trip', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_value', actions, snapshots);
});

test('template hover explains symbolic types, compile-time parameters and docs from the cached tree', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_template', actions, snapshots);
});

test('type constructor calls and grammar attributes show the hovered part', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_constructor', actions, snapshots);
});

test('bundled Templates hovers survive an unrelated document error', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_template_error', actions, snapshots);
});

test('Templates pop body exposes field, operator and dependent element types from the cached query', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_template_fields', actions, snapshots);
});

test('Templates call type arguments display their own type from the cached query', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_type_argument', actions, snapshots);
});

test('grammar hover follows each parsed part and shows referenced types without a hover-time worker query', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_grammar', actions, snapshots);
});

test('member hover uses the resolved field and comments have no tooltip', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_member', actions, snapshots);
});

test('keywords, operators and function braces use Tower services and one location spelling', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_keywords', actions, snapshots);
});

test('custom surface keywords and punctuation use the same component presenters', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_custom_keywords', actions, snapshots);
});

test('foreach imports, compact alternatives and syntax-only loop tokens have useful cached hovers', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_foreach', actions, snapshots);
});

test('editing dismisses hover and the next snapshot contains the new type', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_edit', actions, snapshots);
});

test('capture details combine aliases and retain a different nested matched rule', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_nested_rule', actions, snapshots);
});

test('saved foreach copies lose the retired explanation while preserving edits', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_saved_copy', actions, snapshots);
});

// Install before the application creates its workers. A reply must stop at
// the first message listener, ahead of both the application and its observers.
function installDocumentGate({source, direction}) {
  const gate = window.documentGate = {source, status:'armed', events:[]};
  let owner, id, pending;
  window.Worker = class extends Worker {
    #url;
    #record(action, id) {
      gate.events.push({action, id, url:this.#url, ms:performance.now()});
    }
    constructor(url, options) {
      super(url, options);
      this.#url = new URL(url, document.baseURI).href;
      this.addEventListener('message', event => {
        if (this !== owner || event.data.id !== id || gate.status !== 'waiting for reply') return;
        event.stopImmediatePropagation();
        gate.signatures = event.data.result?.entries?.map(entry => entry.signature) ?? [];
        gate.status = 'held reply';
        this.#record(gate.status, id);
        gate.release = () => {
          gate.status = 'released reply';
          // The event already arrived. After an edit, normal group listeners
          // decide whether this queued reply belongs to a retired generation.
          this.dispatchEvent(event);
          this.#record(gate.status, id);
          delete gate.release;
        };
      });
    }
    postMessage(request, ...args) {
      if (!owner && request.method === 'document' && request.source === source) {
        owner = this;
        id = request.id;
        if (direction === 'request') {
          pending = request;
          gate.status = 'held request';
          this.#record(gate.status, id);
          return;
        }
        gate.status = 'waiting for reply';
        this.#record(gate.status, id);
      } else if (owner && request.method === 'complete' && request.source === source &&
                 request.cursor === new TextEncoder().encode(source).length) {
        gate.completion = this === owner ? 'same worker' : 'replacement worker';
        this.#record('complete on ' + gate.completion, request.id);
      }
      return super.postMessage(request, ...args);
    }
    terminate() {
      if (this === owner) {
        this.#record('retire ' + gate.status, id);
        if (pending) {
          pending = null;
          gate.status = 'retired with request';
        } else if (gate.release) gate.status = 'retired with reply';
      }
      return super.terminate();
    }
  };
}

async function gatedHover(scenario, entry, page, info) {
  const {actions, snapshots} = hoverBindings(page, info);
  const install = (source, direction) => page.addInitScript(installDocumentGate, {source, direction});
  try {
    await scenario(entry, {...actions,
      'hold document request': text => install(text, 'request'),
      'hold document reply': text => install(text, 'reply'),
      'document transport': () => () => page.evaluate(() => window.documentGate?.status ?? 'uninstalled'),
      'reply queued': () => page.evaluate(() => typeof window.documentGate.release === 'function'),
      'held signatures': () => page.evaluate(() => window.documentGate.signatures),
      'release document reply': () => page.evaluate(() => window.documentGate.release()),
      'completion transport': () => () => page.evaluate(() => window.documentGate.completion),
    }, {...snapshots,
      'completion option': label => ({option:page.getByRole('option').filter({hasText:label})}),
    });
  } finally {
    const trace = await page.evaluate(() => JSON.stringify(window.documentGate ?? {status:'uninstalled'}));
    await info.attach('document-transport', {body:trace, contentType:'application/json'});
  }
}

test('late document replies cannot show a tooltip from the previous source', async ({scenario, page}, info) => {
  await gatedHover(scenario, 'hover_late_reply', page, info);
});

test('a slow background inspection yields the worker when typing needs completion', async ({scenario, page}, info) => {
  await gatedHover(scenario, 'hover_worker_yield', page, info);
});

test('preview follows the mouse and becomes opaque after dwelling on a moving symbol', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_dwell', actions, snapshots);
});

test('a pinned panel allows interaction and exactly a five pixel dismissal margin', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_margin', actions, snapshots);
});

test('above and below bubbles keep at least two pixels of grace around the pointer', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_placement', actions, snapshots);
});

test('another symbol inside the margin dims the border and replaces the pinned tooltip after continuous dwell', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_retarget', actions, snapshots);
});

test('hover shows attached documentation and typed signatures, suppressing name-only syntax', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_documentation', actions, snapshots);
});

test('changing symbols restarts dwell and blank space or Escape dismisses the preview', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_restart', actions, snapshots);
});

test('scrolling or editing closes a pinned panel and discards its dwell timer', async ({scenario, page}, info) => {
  const {actions, snapshots} = hoverBindings(page, info);
  await scenario('hover_scroll', actions, snapshots);
});
