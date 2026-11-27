import {test,expect} from './tower_checks.mjs';
import {readFile} from 'node:fs/promises';
import {renameBedrockKeyword,savedSource,selectDocument} from './project-helpers.mjs';

async function source(page,text) {
  const editor=page.getByRole('textbox',{name:'Tower source'});
  await editor.click();await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(text);await editor.press('Escape');
  await page.mouse.move(0,0);
  return editor;
}

async function point(page,text,last=true) {
  return page.locator('#editor .cm-content').evaluate((editor,{text,last})=>{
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
  await page.goto(process.env.TOWER_HOVER_TEST_URL || '/');await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
});

test('Foundation completion and declaration range follow the Bedrock keyword through undo',async({checks, page,request})=>{
  const verify = checks('hover_bedrock_undo');
  const bedrock=await (await request.get('/bedrock.tower')).text();
  const renamed=renameBedrockKeyword(bedrock);
  const text='import bedrock;\nrule ReviewEdge = Identifier;';
  await page.locator('#project-kind').selectOption('example:increment');
  await page.locator('#file-tree button[data-path=".tower/foundation.tower"]').click();
  const editor=await source(page,text);

  async function checkFoundation(grammar,phase) {
    const start=await page.evaluate(()=>window.documentQueries.length);
    await selectDocument(page,'foundation.tower');
    const result = await page.waitForFunction(({start,text,grammar}) => {
      const query=window.documentQueries.slice(start).find(q => q.source===text && q.bedrock===grammar && q.done);
      return query?.inspection;
    }, {start,text,grammar});
    const {complete, ranges} = await result.evaluate(doc => ({
      complete:doc.complete, ranges:doc.entries.filter(e => e.kind==='parse rule' && e.signature==='ReviewEdge' && e.definition==='Identifier')
        .map(e => [e.from,e.to]),
    }));

    // Request completion at byte 16, immediately after the import, in both states.
    await editor.press('ControlOrMeta+Home');
    await editor.press('ArrowDown');
    await editor.press('Home');
    await editor.press('Control+Space');
    const keywords=page.locator('.cm-tooltip-autocomplete .cm-completionLabel').filter({hasText:/^(parse|rule)$/});
    await verify(phase, {complete, ranges:JSON.stringify(ranges), keywords});
    await editor.press('Escape');
  }

  await selectDocument(page,'bedrock.tower');
  await source(page,renamed);
  await checkFoundation(renamed,'renamed');
  await selectDocument(page,'bedrock.tower');
  await editor.press('ControlOrMeta+z');
  await checkFoundation(bedrock,'restored');
});

test('cached mouse hover shows resolved types and declaration locations without debug metadata or a worker round trip',async({checks, page},info)=>{
  const verify = checks('hover_value');
  const text='import tower;\nvar value = 42;\nprint(value);';await source(page,text);await ready(page,text);
  const count=await page.evaluate(()=>window.documentQueries.length);
  const position=await point(page,'value');await page.mouse.move(position.x,position.y);
  const tip=page.locator('.tw-language-hover');await verify('value', {tip, signature:tip.locator('code')});
  await verify('layout', {before:count, queries:await page.evaluate(()=>window.documentQueries.length),
    width:await page.evaluate(()=>document.documentElement.scrollWidth), viewport:await page.evaluate(()=>innerWidth)});
  await page.screenshot({path:'../build/hover-'+info.project.name+'.png'});
  await page.mouse.move(0,0);await verify('dismissed', {tip});
});

test('template hover explains symbolic types, compile-time parameters and docs from the cached tree',async({checks, page},info)=>{
  const verify = checks('hover_template');
  const text='import tower;\n// Builds fixed-size arrays.\nfn buffer(T:type, size:usize):type {\n  struct Result {\n    // The stored elements.\n    data:T[size];\n  }\n  return Result;\n}';
  await source(page,text);await ready(page,text);
  const count=await page.evaluate(()=>window.documentQueries.length),tip=page.locator('.tw-language-hover');
  for(const [token,last] of [['buffer',false],['T',true],['size',true],['data',false],['Result',true]]) {
    await page.mouse.move(0,0);const position=await point(page,token,last);await page.mouse.move(position.x,position.y);
    await verify(token, {tip});
    if(token==='data')await page.screenshot({path:'../build/generic-template-hover-'+info.project.name+'.png'});
  }
  await verify('cache', {before:count, queries:await page.evaluate(()=>window.documentQueries.length)});
});

test('type constructor calls and grammar attributes show the hovered part',async({checks, page},info)=>{
  const verify = checks('hover_constructor');
  const text='import foundation;\n// 雪🚀\nfn unsigned_integer(width: address_type()): type {\n  return integer_type(width, 0);\n}';
  await source(page,text);await ready(page,text);
  const tip=page.locator('.tw-language-hover');
  for(const token of ['integer_type','0','width']) {
    await page.mouse.move(0,0);const position=await point(page,token);await page.mouse.move(position.x,position.y);
    await verify(token, {tip, signature:tip.locator('code')});
  }
  await page.screenshot({path:'../build/constructor-hover-'+info.project.name+'.png'});
  const grammar='[comment] skip Remark = /#[^\\n]*/;\n[precedence(10, left)] parse Choice = \'x\';';
  await source(page,grammar);await ready(page,grammar);
  await verify('highlight', {attribute:page.locator('#editor .tw-attribute').filter({hasText:'comment'})});
  const position=await point(page,'comment');await page.mouse.move(position.x,position.y);
  await verify('attribute', {tip});
  await page.screenshot({path:'../build/attribute-hover-'+info.project.name+'.png'});
});

test('bundled Templates hovers survive an unrelated document error',async({checks, page},info)=>{
  const verify = checks('hover_template_error');
  await selectDocument(page,'templates.tower');
  await verify('file', {file:page.locator('#filename')});
  const original=await savedSource(page),tip=page.locator('.tw-language-hover');
  for(const text of [original,original+'\nmissing();']) {
    const editor=await source(page,text);await editor.press('ControlOrMeta+Home');await ready(page,text);
    const count=await page.evaluate(()=>window.documentQueries.length);
    for(const token of ['buffer','data']) {
      await page.mouse.move(0,0);const position=await point(page,token,false);await page.mouse.move(position.x,position.y);
      await verify(token, {tip});
      if(token==='buffer' && text!==original)
        await page.screenshot({path:'../build/template-error-hover-'+info.project.name+'.png'});
    }
    await verify('cache', {before:count, queries:await page.evaluate(()=>window.documentQueries.length)});
  }
});

test('Templates pop body exposes field, operator and dependent element types from the cached query',async({checks, page},info)=>{
  const verify = checks('hover_template_fields');
  await selectDocument(page,'templates.tower');
  // Keep explicit binary/assignment coverage while the example teaches --.
  const original=(await savedSource(page)).replace('values.count--;','values.count = values.count - 1;'),tip=page.locator('.tw-language-hover');
  async function token(lineText,text) {
    const scroller=page.locator('#editor .cm-scroller');
    await scroller.evaluate(el=>el.scrollTop=0);
    // Let CodeMirror replace the previous viewport before testing line presence.
    await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
    const line=page.locator('#editor .cm-line').filter({hasText:lineText});
    for(let i=0;i<50&&!await line.count();i++) {
      await scroller.evaluate(el=>el.scrollTop+=el.clientHeight/2);
      await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
    }
    await line.scrollIntoViewIfNeeded();
    const position=await line.evaluate((line,text)=>{
      let offset=line.textContent.indexOf(text);const walker=document.createTreeWalker(line,NodeFilter.SHOW_TEXT);
      while(walker.nextNode()) {
        const node=walker.currentNode;if(offset>=node.length){offset-=node.length;continue;}
        const range=document.createRange();range.setStart(node,offset);range.setEnd(node,offset+1);
        const rect=range.getBoundingClientRect();return {x:rect.x+rect.width/2,y:rect.y+rect.height/2};
      }
    },text);
    await page.mouse.move(0,0);await page.mouse.move(position.x,position.y);
  }
  for(const text of [original,original+'\nmissing();']) {
    await source(page,text);await ready(page,text);
    const count=await page.evaluate(()=>window.documentQueries.length);
    for(const [line,tokenText] of [
      ['values.count = values.count - 1;','count'], ['values.count = values.count - 1;','-'],
      ['return values.storage.data[values.count];','data'], ['return values.storage.data[values.count];','['],
    ]) {
      await token(line,tokenText);await verify(tokenText, {tip, signature:tip.locator('code')});
      if(tokenText==='count'||tokenText==='-')await page.screenshot({path:'../build/template-path-'+(tokenText==='-'?'operator':'field')+'-'+info.project.name+'.png'});
    }
    await verify('cache', {before:count, queries:await page.evaluate(()=>window.documentQueries.length)});
  }
});

test('Templates call type arguments display their own type from the cached query',async({checks, page},info)=>{
  const verify = checks('hover_type_argument');
  await selectDocument(page,'templates.tower');
  // The example now infers T; this fixture still exercises a written type argument.
  const original=(await savedSource(page)).replaceAll('pop(&values)','pop(i32, &values)'),tip=page.locator('.tw-language-hover');
  for(const text of [original,original+'\nmissing();']) {
    const editor=await source(page,text);await editor.press('ControlOrMeta+End');await ready(page,text);
    const count=await page.evaluate(()=>window.documentQueries.length);
    const position=await point(page,'i32');await page.mouse.move(position.x,position.y);
    await verify('argument', {tip, signature:tip.locator('code')});
    await verify('cache', {before:count, queries:await page.evaluate(()=>window.documentQueries.length)});
    await page.screenshot({path:'../build/type-argument-hover-'+info.project.name+'.png'});
  }
});

test('grammar hover follows each parsed part and shows referenced types without a hover-time worker query',async({checks, page},info)=>{
  const verify = checks('hover_grammar');
  const text='import foundation;\n// Increment a location.\nfn increment(p:i32*):i32 { var result = *p; return result; }\n// Match an assignable location.\nparse CoreCall |= $target:CoreLocation \'++\'\n    => replace { increment(&$target) };\nvar value:i32 = 2;\nprint(value++);';
  await source(page,text);await ready(page,text);
  const count=await page.evaluate(()=>window.documentQueries.length),tip=page.locator('.tw-language-hover');
  for(const [part,name,last] of [
    ['binding','target',false], ['reference','CoreLocation',true], ['literal','++',false],
    ['function','increment',true], ['substitution','target',true],
  ]) {
    await page.mouse.move(0,0);const position=await point(page,name,last);await page.mouse.move(position.x,position.y);
    await verify(part, {tip, definition:tip.locator('.tw-hover-definition')});
    if(part==='reference') {
      await page.screenshot({path:'../build/grammar-hover-'+info.project.name+'.png'});
    }
  }
  await verify('cache', {before:count, queries:await page.evaluate(()=>window.documentQueries.length)});
  await verify('width', await page.evaluate(()=>({width:document.documentElement.scrollWidth, viewport:innerWidth})));
});

test('member hover uses the resolved field and comments have no tooltip',async({checks, page})=>{
  const verify = checks('hover_member');
  const text='import tower;\nstruct P { x:i32; ready:bool; }\nvar p:P;\np.ready = true;\n// comment';
  await source(page,text);await ready(page,text);
  let position=await point(page,'ready');await page.mouse.move(position.x,position.y);
  const tip=page.locator('.tw-language-hover');await verify('field', {tip, signature:tip.locator('code')});
  position=await point(page,'comment');await page.mouse.move(position.x,position.y);
  await verify('comment', {tip});
});

test('keywords, operators and function braces use Tower services and one location spelling',async({checks, page})=>{
  const verify = checks('hover_keywords');
  const text='import foundation;\nfn increment(p:i32*):i32 {\n  var old:i32 = *p;\n  *p = old + 1;\n  return old;\n}';
  await source(page,text);await ready(page,text);
  await verify('cursor', {position:page.locator('#position')});
  const tip=page.locator('.tw-language-hover');
  for(const [lineText,token] of [
    ['fn increment','fn'], ['var old','var'], ['var old','='], ['var old','*'],
    ['*p =','*'], ['*p =','='], ['*p =','+'], ['return old','return'], ['}','}'],
  ]) {
    const line=page.locator('#editor .cm-line').filter({hasText:lineText});
    await line.scrollIntoViewIfNeeded();
    await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
    const position=await line.evaluate((line,token)=>{
      let offset=line.textContent.indexOf(token);const walker=document.createTreeWalker(line,NodeFilter.SHOW_TEXT);
      while(walker.nextNode()) {
        const node=walker.currentNode;
        if(offset>=node.length){offset-=node.length;continue;}
        const range=document.createRange();range.setStart(node,offset);range.setEnd(node,offset+token.length);
        const box=range.getBoundingClientRect();return {x:box.x+box.width/2,y:box.y+box.height/2};
      }
    },token);
    await page.mouse.move(position.x,position.y);await verify(lineText+' '+token, {tip});
    await page.mouse.move(0,0);await verify('dismissed', {tip});
  }
});

test('custom surface keywords and punctuation use the same component presenters',async({checks, page})=>{
  const verify = checks('hover_custom_keywords');
  const text=`import foundation;\nparse CoreDeclare = 'let' $name:Identifier ':' $type:CoreType ':=' $value:CoreValue '!';
parse CoreReturn = 'give' $value:CoreOperand? '!';
fn answer():i32 {
  let result:i32 := 42!
  give result!
}`;
  await source(page,text);await ready(page,text);
  const requests=await page.evaluate(()=>window.documentQueries.length),tip=page.locator('.tw-language-hover');
  for(const [token,line] of [['let','let result'],[':=','let result'],['give','give result']]) {
    await page.locator('#editor .cm-line').filter({hasText:line}).scrollIntoViewIfNeeded();
    await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
    const position=await point(page,token);await page.mouse.move(position.x,position.y);
    await verify(token, {tip, signature:tip.locator('.tw-hover-signature')});
    await page.mouse.move(0,0);await verify('dismissed', {tip});
  }
  await verify('cache', {before:requests, queries:await page.evaluate(()=>window.documentQueries.length)});
});

test('foreach imports, compact alternatives and syntax-only loop tokens have useful cached hovers',async({checks, page},info)=>{
  const verify = checks('hover_foreach');
  const text=await readFile(new URL('../../../scaffolding/examples/foreach.tower',import.meta.url),'utf8');
  const editor=await source(page,text);await ready(page,text);
  const count=await page.evaluate(()=>window.documentQueries.length),tip=page.locator('.tw-language-hover');
  for(const [token,last] of [
    ['bedrock',false], ['Expression',false], ['for',false], ['item',false],
    ['items',true], ['child',false], ['children',true],
  ]) {
    await page.mouse.move(0,0);
    await editor.press(token==='bedrock'||token==='Expression'?'ControlOrMeta+Home':'ControlOrMeta+End');
    const lineText=token==='bedrock'?'import bedrock':token==='Expression'?'parse Expression':
      token==='child'||token==='children'?'for (child in children)':'for (item in items)';
    await page.locator('#editor .cm-line').filter({hasText:lineText}).scrollIntoViewIfNeeded();
    // Scroll events deliberately dismiss hover. Let the programmatic scroll
    // finish before sending the mouse movement that this assertion exercises.
    await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
    // Select source-use tokens without matching a grammar literal or a substring.
    const position=token==='for'||token==='item'||token==='child'
      ?await page.locator('#editor .cm-line').filter({hasText:token==='for'?'for (item in items)':`for (${token} in`}).evaluate((line,token)=>{
        const walker=document.createTreeWalker(line,NodeFilter.SHOW_TEXT);
        while(walker.nextNode()) {const node=walker.currentNode,at=node.textContent.indexOf(token);if(at<0)continue;
          const range=document.createRange();range.setStart(node,at);range.setEnd(node,at+token.length);
          const box=range.getBoundingClientRect();return {x:box.x+box.width/2,y:box.y+box.height/2};}
        throw Error('Token not rendered: '+token);
      },token):await point(page,token,last);
    await page.mouse.move(position.x,position.y);await verify(token, {tip, definition:tip.locator('.tw-hover-definition')});
    if(token==='items')await page.screenshot({path:`../build/foreach-hover-${info.project.name}.png`});
  }
  await verify('cache', {before:count, queries:await page.evaluate(()=>window.documentQueries.length)});
});

test('editing dismisses hover and the next snapshot contains the new type',async({checks, page})=>{
  const verify = checks('hover_edit');
  let text='import tower;\nvar value:i32 = 42;\nprint(value);';await source(page,text);await ready(page,text);
  let position=await point(page,'value');await page.mouse.move(position.x,position.y);
  await verify('original', {signature:page.locator('.tw-hover-signature')});
  text='import tower;\nvar value:bool = true;\nprint(value);';await source(page,text);
  await verify('edit', {tip:page.locator('.tw-language-hover')});await ready(page,text);
  position=await point(page,'value');await page.mouse.move(position.x,position.y);
  await verify('new type', {signature:page.locator('.tw-hover-signature')});
});

test('capture details combine aliases and retain a different nested matched rule',async({checks, page})=>{
  const verify = checks('hover_nested_rule');
  const text="parse Inner = Identifier; parse Outer = Inner; parse Statement = 'use' $value:Outer ';'; use example;";
  await source(page,text);await ready(page,text);
  const position=await point(page,'example'),tip=page.locator('.tw-language-hover');
  await page.mouse.move(position.x,position.y);
  await verify('capture', {tip});
});

test('saved foreach copies lose the retired explanation while preserving edits',async({checks, page})=>{
  const verify = checks('hover_saved_copy');
  const text="// My own explanation.\n// This feature is defined here, not in the C++ parser.\nparse Kept = 'custom';\n";
  await source(page,text);await verify('saved', {source:()=>savedSource(page)});
  await page.reload();await expect(page.locator('#status')).toContainText('Complete');
  await verify('reload', {source:()=>savedSource(page), editor:page.getByRole('textbox',{name:'Tower source'})});
});

test('late document replies cannot show a tooltip from the previous source',async({checks, page})=>{
  const verify = checks('hover_late_reply');
  await page.route('**/language-worker.js',async route=>{
    const response=await route.fetch();
    await route.fulfill({response,body:await response.text()+'\nconst post=self.postMessage.bind(self);self.postMessage=data=>setTimeout(()=>post(data),500);'});
  });
  // Reload so the route also delays the first language worker.
  await page.reload();await expect(page.locator('#status')).toContainText('Complete');
  const old='import tower;\nvar previous:i32 = 42;\nprint(previous);';await source(page,old);
  await page.waitForFunction(text=>window.documentQueries.some(query=>query.source===text),old);
  let position=await point(page,'previous');await page.mouse.move(position.x,position.y);
  const text='import tower;\nvar current:bool = true;\nprint(current);';await source(page,text);await ready(page,text);
  position=await point(page,'current');await page.mouse.move(position.x,position.y);
  await verify('current', {signature:page.locator('.tw-hover-signature'), tip:page.locator('.tw-language-hover')});
});

test('a slow background inspection yields the worker when typing needs completion',async({checks, page})=>{
  const verify = checks('hover_worker_yield');
  await page.addInitScript(()=>{
    window.retiredWorkers=0;const terminate=Worker.prototype.terminate;
    Worker.prototype.terminate=function(){window.retiredWorkers++;return terminate.call(this);};
  });
  await page.route('**/language-worker.js',async route=>{
    const response=await route.fetch();
    await route.fulfill({response,body:await response.text()+'\nconst receive=self.onmessage;self.onmessage=event=>{if(event.data.method===\'document\')setTimeout(()=>receive(event),2500);else receive(event);};'});
  });
  await page.reload();await expect(page.locator('#status')).toContainText('Complete');
  const text='import tower;\nvar value:i32 = 42;';await source(page,text);
  await page.waitForFunction(text=>window.documentQueries.some(query=>query.source===text&&!query.done),text);
  const retired=await page.evaluate(()=>window.retiredWorkers);
  await source(page,'import tower; pri');await page.keyboard.press('Control+Space');
  await verify('completion', {option:page.getByRole('option').filter({hasText:'print'})});
  await verify('retirement', {before:retired, after:await page.evaluate(()=>window.retiredWorkers)});
});

test('preview follows the mouse and becomes opaque after dwelling on a moving symbol',async({checks, page},info)=>{
  const verify = checks('hover_dwell');
  const text='import tower;\n\n\n\nvar movingSymbol:i32 = 42;\nprint(movingSymbol);';
  await source(page,text);await ready(page,text);
  await page.clock.install({time:new Date('2030-01-01T00:00:00Z')});
  await page.clock.pauseAt(new Date('2030-01-01T00:01:00Z'));
  const position=await point(page,'movingSymbol'),panel=page.locator('.tw-hover-panel');
  await page.mouse.move(position.x-10,position.y);await page.clock.runFor(32);
  await verify('preview', {panel});
  await page.screenshot({path:`../build/hover-dwell-preview-${info.project.name}.png`});
  const first=await panel.boundingBox();
  await verify('hit test', {hit:await panel.evaluate(dom=>{
    const box=dom.getBoundingClientRect();return dom.contains(document.elementFromPoint(box.x+box.width/2,box.y+box.height/2));
  })});
  await page.clock.runFor(368);
  await page.mouse.move(position.x+10,position.y);await page.clock.runFor(32);
  const moved=await panel.boundingBox();
  // Horizontal viewport clamping can keep a wide mobile tooltip at the edge.
  await verify('movement', {firstX:first.x, firstWidth:first.width, movedX:moved.x, viewport:await page.evaluate(()=>innerWidth)});
  await page.clock.runFor(367);await verify('before dwell', {panel});
  await page.clock.runFor(1);await verify('pinned', {panel});
  await page.screenshot({path:`../build/hover-dwell-pinned-${info.project.name}.png`});
  const pinned=await panel.boundingBox();
  await page.mouse.move(position.x-8,position.y);await page.clock.runFor(32);
  await verify('pinned position', {first:JSON.stringify(pinned), current:JSON.stringify(await panel.boundingBox())});
});

test('a pinned panel allows interaction and exactly a five pixel dismissal margin',async({checks, page})=>{
  const verify = checks('hover_margin');
  const text='import tower;\n\n\n\nvar stickySymbol:i32 = 42;\nprint(stickySymbol);';
  await source(page,text);await ready(page,text);
  const position=await point(page,'stickySymbol'),panel=page.locator('.tw-hover-panel');
  await page.mouse.move(position.x,position.y);await verify('pinned', {panel});
  const box=await panel.boundingBox();
  await page.mouse.move(box.x+box.width/2,box.y+box.height/2);await verify('center', {panel});
  await verify('hit test', {hit:await panel.evaluate(dom=>{
    const box=dom.getBoundingClientRect();return dom.contains(document.elementFromPoint(box.x+box.width/2,box.y+box.height/2));
  })});
  await panel.locator('.tw-hover-signature').dblclick();await verify('double click', {panel});
  await verify('selection', {size:await page.evaluate(()=>getSelection().toString().length)});
  // Keep this boundary probe away from the original token, which also holds
  // the tooltip independently of the panel's margin on narrow screens.
  await page.mouse.move(box.x+box.width-8,box.y+box.height+4);await verify('four pixels', {panel});
  await page.mouse.move(box.x+box.width-8,box.y+box.height+6);await verify('six pixels', {panel});
});

test('above and below bubbles keep at least two pixels of grace around the pointer',async({checks, page})=>{
  const verify = checks('hover_placement');
  for(const above of [true,false]) {
    const text=above?'import tower;\n\n\n\nvar borderSymbol:i32 = 42;\nprint(borderSymbol);':
      'import tower; print(borderSymbol());\n'+'// Documentation for this function.\n'.repeat(10)+'fn borderSymbol():i32 { return 42; }';
    await source(page,text);await ready(page,text);
    await page.locator('#editor .cm-line').filter({hasText:above?'print(borderSymbol);':'print(borderSymbol());'}).scrollIntoViewIfNeeded();
    await page.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))));
    const position=await point(page,'borderSymbol',above),panel=page.locator('.tw-hover-panel');
    await page.mouse.move(position.x,position.y);await verify('pinned', {panel});
    const box=await panel.boundingBox();
    await verify('geometry', {...box, pointerX:position.x, pointerY:position.y});
    for(const [x,y] of [[-2,-2],[0,-2],[2,-2],[2,0],[2,2],[0,2],[-2,2],[-2,0]]) {
      await page.mouse.move(position.x+x,position.y+y);await verify('pointer moved', {panel});
    }
    await verify('stable', {first:JSON.stringify(box), current:JSON.stringify(await panel.boundingBox())});
    await page.mouse.move(0,0);await verify('dismissed', {panel});
  }
});

test('another symbol inside the margin dims the border and replaces the pinned tooltip after continuous dwell',async({checks, page},info)=>{
  const verify = checks('hover_retarget');
  const text='import tower;\n\n\n\nvar original:i32 = 1;\nvar target:i32 = 2;\nvar third:i32 = 3;\noriginal = target + third;';
  await source(page,text);await ready(page,text);
  await page.clock.install({time:new Date('2030-01-01T00:00:00Z')});
  await page.clock.pauseAt(new Date('2030-01-01T00:01:00Z'));
  const original=await point(page,'original'),target=await point(page,'target'),third=await point(page,'third');
  const panel=page.locator('.tw-hover-panel');
  await page.mouse.move(original.x,original.y+5);await page.clock.runFor(800);
  await verify('pinned', {panel});
  const box=await panel.boundingBox(),y=box.y+box.height+3;
  await verify('distance', {y, targetY:target.y});
  await page.mouse.move(target.x-3,y);await page.clock.runFor(400);
  await verify('pending', {panel, signature:panel.locator('code')});
  await page.screenshot({path:`../build/hover-switch-pending-${info.project.name}.png`});
  // Another prospective symbol restarts the timer; returning to the panel cancels it.
  await page.mouse.move(third.x,y);await page.clock.runFor(400);
  await verify('third', {signature:panel.locator('code')});
  await page.mouse.move(box.x+box.width/2,box.y+box.height/2);await page.clock.runFor(800);
  await verify('returned', {panel});
  await page.mouse.move(target.x-3,y);await page.clock.runFor(400);
  await page.mouse.move(target.x+3,y);await page.clock.runFor(399);
  await verify('before dwell', {signature:panel.locator('code')});
  await page.clock.runFor(1);
  await verify('switched', {panel, signature:panel.locator('code')});
});

test('hover shows attached documentation and typed signatures, suppressing name-only syntax',async({checks, page},info)=>{
  const verify = checks('hover_documentation');
  const text='import tower;\n// Doubles the input. <b>This is plain text.</b>\nfn twice(value:i32):i32 { var result = value + value; return result; }\nprint(twice(21));';
  await source(page,text);await ready(page,text);
  const position=await point(page,'twice'),tip=page.locator('.tw-language-hover');
  await page.mouse.move(position.x,position.y);
  await verify('function', {tip, signature:tip.locator('code'), kind:tip.getByText('function',{exact:true}), markup:tip.locator('b')});
  await tip.screenshot({path:`../build/ide-function-hover-${info.project.name}.png`});
  await page.keyboard.press('Escape');
  const keyword=await point(page,'return');await page.mouse.move(keyword.x,keyword.y);
  await verify('return', {tip});
  const broken='import tower; var unknown = missing;';await source(page,broken);await ready(page,broken);
  const missing=await point(page,'missing');await page.mouse.move(missing.x,missing.y);
  await verify('unresolved', {tip});
});

test('changing symbols restarts dwell and blank space or Escape dismisses the preview',async({checks, page})=>{
  const verify = checks('hover_restart');
  const text='import tower;\nvar first:i32 = 1;\nvar second:bool = true;\nprint(first);\nprint(second);';
  await source(page,text);await ready(page,text);
  await page.clock.install({time:new Date('2030-01-01T00:00:00Z')});
  await page.clock.pauseAt(new Date('2030-01-01T00:01:00Z'));
  const first=await point(page,'first'),second=await point(page,'second'),panel=page.locator('.tw-hover-panel');
  await page.mouse.move(first.x,first.y);await page.clock.runFor(600);
  await page.mouse.move(second.x,second.y);await page.clock.runFor(200);
  await verify('new symbol', {panel, signature:panel.locator('code')});
  await page.clock.runFor(599);await verify('before dwell', {panel});
  await page.clock.runFor(1);await verify('pinned', {panel});
  await page.keyboard.press('Escape');await verify('escape', {panel});
  await page.mouse.move(first.x,first.y);await page.clock.runFor(32);await verify('reopened', {panel});
  const editor=await page.locator('#editor .cm-content').boundingBox();
  await page.mouse.move(editor.x+editor.width-2,first.y);await verify('blank space', {panel});
});

test('scrolling or editing closes a pinned panel and discards its dwell timer',async({checks, page})=>{
  const verify = checks('hover_scroll');
  const text='import tower;\nvar pinned:i32 = 1;\nprint(pinned);';await source(page,text);await ready(page,text);
  const position=await point(page,'pinned'),panel=page.locator('.tw-hover-panel');
  await page.mouse.move(position.x,position.y);await verify('pinned', {panel});
  await page.locator('#editor .cm-scroller').dispatchEvent('scroll');await verify('scroll', {panel});
  await page.mouse.move(position.x+1,position.y);await verify('preview', {panel});
  await page.keyboard.press('ArrowLeft');await verify('edit', {panel});
  await page.waitForTimeout(850);await verify('timer expired', {panel});
});
