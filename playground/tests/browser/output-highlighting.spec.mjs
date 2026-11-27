import {selectDocument} from './project-helpers.mjs';
import { test } from './tower_checks.mjs';
import { build } from 'esbuild';
import { fileURLToPath } from 'node:url';
import { outputText } from './output-text.mjs';


test('source and Tower output use identical classes and colors for foundation tokens', async ({observations, page},info) => {
  const observe = observations("output_highlighting_colors", page);
  await page.goto('/'); await observe.locator("#status");
  await selectDocument(page, 'increment.tower');
  await observe.locator("#execution-status");
  const colors=[], evidence=[];
  for(const id of ['editor','core-instructions','fast-disassembly']) {
    const pane=page.locator('#'+id), text=await outputText(page,id);
    // Optimized Foundation can inline post_increment. Use a reconstructed
    // function declaration for the same three token roles in that pane.
    const pattern=id==='fast-disassembly' ? /^fn (\w+)\(\): (void) \{$/m : /^fn (post_increment)\(p: i32\*\): (i32) \{$/m;
    const header=text.match(pattern);
    await observe("header", header, {message:id+' function declaration'});
    await pane.scrollIntoViewIfNeeded();
    await pane.locator('.cm-content').evaluate((el,anchor)=>{
      el.cmView.rootView.view.dispatch({selection:{anchor},scrollIntoView:true});
    },header.index);
    const line=pane.locator('.cm-line').filter({hasText:header[0]});
    const samples=[];
    for (const token of ['fn', header[1], header[2]]) {
      // The return type is the final occurrence on the declaration line.
      const span=line.getByText(token,{exact:true}).last();
      await observe("token class", span);
      await observe("span", span);
      const sample=await span.evaluate(el=>{
        const view=el.closest('.cm-content').cmView.rootView.view;
        const from=view.posAtDOM(el,0),to=view.posAtDOM(el,el.childNodes.length);
        return {text:el.textContent,from,to,classes:el.className,color:getComputedStyle(el).color,
          visible:view.visibleRanges.some(range=>range.from<=from && to<=range.to)};
      });
      const from=header.index+header[0].lastIndexOf(token);
      await observe("token range", sample, {reference:{text:token, from, to:from+token.length}});
      await observe("token in visible range", sample.visible);
      samples.push(sample);
    }
    const [keyword,name,type]=samples;
    await observe("name.color", name.color, {reference:type.color});
    await observe("keyword.color", keyword.color, {reference:type.color});
    colors.push([keyword.color,name.color,type.color]);
    evidence.push({id,declaration:header[0],samples});
  }
  await observe("Foundation token colors", colors[1], {reference:colors[0]}); await observe("fast output token colors", colors[2], {reference:colors[0]});
  await info.attach('foundation-token-spans',{body:JSON.stringify(evidence),contentType:'application/json'});
});

test('multi-megabyte output virtualizes, stays read-only, and highlights after scrolling',async({observations, page},info)=>{
  const observe = observations("output_highlighting_virtualization", page);
  const bundle=await build({stdin:{contents:`import { CodeOutput } from './src/code-output.mjs'; window.output=new CodeOutput(document.getElementById('large'),'llvm');`,resolveDir:fileURLToPath(new URL('../../',import.meta.url))},bundle:true,format:'esm',write:false});
  await page.route('**/output-fixture.js',route=>route.fulfill({contentType:'text/javascript',body:bundle.outputFiles[0].text}));
  await page.route('**/highlight-fixture',route=>route.fulfill({contentType:'text/html',body:'<link rel="stylesheet" href="/style.css"><div id="large" aria-label="Large output" style="height:200px;flex:none"></div><script type="module" src="/output-fixture.js"></script>'}));
  await page.goto('/highlight-fixture');
  const result=await page.evaluate(()=>{
    const source='; <img src=x onerror=alert(1)>\n'+Array.from({length:50000},(_,i)=>`%v${i} = add i32 ${i}, 42 ; generated output\n`).join('');
    const start=performance.now();window.output.setText(source);
    return {ms:performance.now()-start,bytes:source.length};
  });
  await observe("result.bytes", result.bytes);
  await observe(".tw-comment", page.locator('.tw-comment').first());
  await observe(".cm-line", await page.locator('.cm-line').count());
  await observe.locator("img");
  await page.locator('.cm-content').focus();await page.keyboard.type('oops');
  await observe("output.view.state.doc", await page.evaluate(()=>window.output.view.state.doc.toString()));
  await page.evaluate(()=>window.output.view.dispatch({selection:{anchor:window.output.view.state.doc.length},scrollIntoView:true}));
  await observe(".cm-line", page.locator('.cm-line').filter({hasText:'%v49999'}));
  await observe(".tw-keyword", page.locator('.tw-keyword').filter({hasText:'add'}).last());
  await observe(".cm-line", await page.locator('.cm-line').count());
  // Native output can sit outside the horizontally scrolling result grid.
  // Replacing it there must not expand the DOM to the entire generated program.
  await page.evaluate(()=>{
    window.output.view.contentDOM.blur();
    window.output.parent.style.transform='translateX(200vw)';
    window.output.view.requestMeasure();
  });
  await observe("output.view.inView", ()=>page.evaluate(()=>window.output.view.inView));
  await page.evaluate(()=>window.output.setText(window.output.text.replace('%v0 = add i32 0, 42','%v0 = add i32 0, 200')));
  await observe("output.view.state.doc", await page.evaluate(()=>window.output.view.state.doc.toString()));
  await observe(".cm-line", await page.locator('.cm-line').count());
  await page.evaluate(()=>{window.output.parent.style.transform='';});
  await observe(".cm-line", page.locator('.cm-line').filter({hasText:'%v49999'}));
  await observe(".tw-keyword", page.locator('.tw-keyword').filter({hasText:'add'}).last());
  await info.attach('output-rendering',{body:JSON.stringify({...result,renderedLines:await page.locator('.cm-line').count()}),contentType:'application/json'});
});
