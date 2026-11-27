import {readSource} from './read_source.mjs';
import {savedSource, revealDiagnostics} from './project-helpers.mjs';
import {test} from './tower_checks.mjs';

test('error bubble connects to the marked text at both corners, across wide and wrapped tokens',async({observations, page},info)=>{
  const observe = observations("error_bubble_geometry", page);
  const errors=[]; page.on('pageerror',error=>errors.push(error.message));
  if(info.project.name==='mobile')await page.setViewportSize({width:390,height:844});
  await page.goto('/'); await observe.locator("#status");
  await observe.locator("#filename");
  // Measure the editor with the same grammar and gutter used by each fixture.
  const grammar = readSource('inputs/error_bubble/number_grammar.tower');
  await page.locator('#editor').click({position:{x:80,y:20}});
  await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+a');
  const initial=readSource('inputs/error_bubble/initial.tower');
  await page.keyboard.insertText(initial);
  await observe("savedSource", ()=>savedSource(page), {reference:initial});
  await observe.locator("#status");
  const columns=await page.locator('#editor .cm-line').first().evaluate(line=>{
    const style=getComputedStyle(line), canvas=document.createElement('canvas'), context=canvas.getContext('2d');
    context.font=style.font;
    return Math.floor((line.clientWidth-parseFloat(style.paddingLeft)-parseFloat(style.paddingRight))/context.measureText('M').width);
  });
  for(const [name,text] of [
    ['left','bad'],
    ['right',' '.repeat(Math.max(0,columns-3))+'bad'],
    ['wide',' '.repeat(Math.max(0,Math.floor(columns/3)))+'invalid_name_wide'],
    ['wrapped','x'.repeat(columns+9)],
  ]){
    const source=grammar+text;
    await page.locator('#editor').click({position:{x:80,y:20}});
    await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+a');
    await page.keyboard.insertText(source); await revealDiagnostics(page);
    await observe.locator("#status");
    const token=text.trimStart();
    await observe.locator(".tw-inline-error-heading", {reference:`Errorforeach.tower:4:${text.indexOf(token)+1}`});
    await observe.locator(".tw-inline-error-message");
    await observe.locator(".tw-error-range", {reference:token});
    await page.locator('#editor-error').click();
    await observe("getSelection", await page.evaluate(()=>window.getSelection().toString()), {reference:token});
    await observe.locator(".has-bubble-outline");
    await observe(".tw-error-bubble path", async()=>page.locator('.tw-error-bubble path').getAttribute('d'));
    // Sample the actual rendered outline, independent of its path command order.
    const geometry=await page.locator('.tw-inline-error').evaluate(box=>{
      const svg=box.querySelector('svg'), path=svg.querySelector('path'), rect=svg.getBoundingClientRect();
      const card=box.querySelector('.tw-inline-error-card').getBoundingClientRect();
      const points=[],middle=[];
      const tipY=path.getBBox().y, midY=(card.top-rect.top+.5+tipY)/2;
      for(let distance=0;distance<path.getTotalLength();distance+=.5){
        const p=path.getPointAtLength(distance);
        if(p.y<tipY+.1)points.push(p.x+rect.left);
        if(Math.abs(p.y-midY)<.35)middle.push(p.x+rect.left);
      }
      const marks=[...document.querySelectorAll('.tw-error-range')].flatMap(mark=>[...mark.getClientRects()]);
      const lastTop=Math.max(...marks.map(mark=>mark.top)), row=marks.filter(mark=>Math.abs(mark.top-lastTop)<2);
      return {rows:new Set(marks.map(mark=>mark.top)).size,tipY,tipLeft:Math.min(...points),tipRight:Math.max(...points),midLeft:Math.min(...middle),midRight:Math.max(...middle),
        textLeft:Math.min(...row.map(mark=>mark.left)),textRight:Math.max(...row.map(mark=>mark.right)),
        cardLeft:card.left,cardRight:card.right,fill:getComputedStyle(svg).fill,stroke:getComputedStyle(svg).stroke,
        cardFill:getComputedStyle(box.querySelector('.tw-inline-error-card')).backgroundColor};
    });
    await info.attach(name+'-geometry',{body:JSON.stringify({source,columns,...geometry}),contentType:'application/json'});
    if(name==='wrapped')await observe("wrapped rows", geometry.rows);
    else await observe("single row", geometry.rows);
    await observe("abs", Math.abs(geometry.tipLeft-geometry.textLeft), {message:name});
    await observe("abs", Math.abs(geometry.tipRight-geometry.textRight), {message:name});
    await observe("geometry.tipY", geometry.tipY); // A clear gap below the squiggle, including the half-pixel border.
    if(name==='left'){
      await observe("geometry.textLeft", geometry.textLeft, {reference:geometry.cardLeft+5});
      await observe("abs", Math.abs(geometry.tipLeft-geometry.midLeft));
    }
    if(name==='right'){
      await observe("geometry.textRight", geometry.textRight, {reference:geometry.cardRight-5});
      await observe("abs", Math.abs(geometry.tipRight-geometry.midRight));
    }
    await observe("geometry.fill", geometry.fill);
    await observe("geometry.stroke", geometry.stroke);
    await observe("geometry.cardFill", geometry.cardFill);
    await observe("savedSource", ()=>savedSource(page), {reference:source});
    await page.locator('#editor').screenshot({path:`../build/error-bubble-${name}-${info.project.name}.png`});
  }
  await observe("errors", errors);
});
