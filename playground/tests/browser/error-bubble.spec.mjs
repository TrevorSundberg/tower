import {savedSource, revealDiagnostics, openManualEditor} from './project-helpers.mjs';
import {test,expect} from './failure-diagnostics.mjs';

test('error bubble connects to the marked text at both corners, across wide and wrapped tokens',async({page},info)=>{
  const errors=[]; page.on('pageerror',error=>errors.push(error.message));
  if(info.project.name==='mobile')await page.setViewportSize({width:390,height:844});
  await openManualEditor(page);
  await expect(page.locator('#filename')).toHaveText('foreach.tower');
  // Measure the editor with the same grammar and gutter used by each fixture.
  const grammar = "import bedrock;\n[number] token Number = /[0-9]+/;\nparse Statement = Number ';';\n";
  await page.locator('#editor').click({position:{x:80,y:20}});
  await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+a');
  const initial=grammar+'1;';
  await page.keyboard.insertText(initial);
  await expect.poll(()=>savedSource(page)).toBe(initial);
  await expect(page.locator('#status')).toContainText('Complete');
  const measure=()=>page.locator('#editor .cm-line').first().evaluate(line=>{
    const style=getComputedStyle(line), canvas=document.createElement('canvas'), context=canvas.getContext('2d');
    context.font=style.font;
    const room=line.clientWidth-parseFloat(style.paddingLeft)-parseFloat(style.paddingRight), width=context.measureText('M').width;
    return {columns:Math.floor(room/width),rest:room%width};
  });
  // The last column ends anywhere within a letter's width of the edge, depending on the font. Narrow the page
  // until it ends close to the edge, because the bubble has another shape there.
  let {columns,rest}=await measure();
  while(rest>3){
    const {width,height}=page.viewportSize();
    await page.setViewportSize({width:width-Math.ceil(rest-3),height});
    ({columns,rest}=await measure());
  }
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
    await expect(page.locator('#status')).toContainText('Stopped');
    const token=text.trimStart();
    await expect(page.locator('.tw-inline-error-heading')).toHaveText(`Errorforeach.tower:4:${text.indexOf(token)+1}`);
    await expect(page.locator('.tw-inline-error-message')).toContainText('Expected a statement or grammar declaration.');
    await expect(page.locator('.tw-error-range')).toHaveText(token);
    await page.locator('#editor-error').click();
    expect(await page.evaluate(()=>window.getSelection().toString())).toBe(token);
    await expect(page.locator('.has-bubble-outline')).toBeVisible();
    await expect.poll(async()=>page.locator('.tw-error-bubble path').getAttribute('d')).toContain('Q');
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
    if(name==='wrapped')expect(geometry.rows).toBeGreaterThan(1);
    else expect(geometry.rows).toBe(1);
    expect(Math.abs(geometry.tipLeft-geometry.textLeft),name).toBeLessThan(1.5);
    expect(Math.abs(geometry.tipRight-geometry.textRight),name).toBeLessThan(1.5);
    expect(geometry.tipY).toBe(3.5); // A clear gap below the squiggle, including the half-pixel border.
    if(name==='left'){
      expect(geometry.textLeft).toBeLessThan(geometry.cardLeft+5);
      expect(Math.abs(geometry.tipLeft-geometry.midLeft)).toBeLessThan(.6);
    }
    if(name==='right'){
      expect(geometry.textRight).toBeGreaterThan(geometry.cardRight-5);
      expect(Math.abs(geometry.tipRight-geometry.midRight)).toBeLessThan(.6);
    }
    expect(geometry.fill).toBe('rgb(48, 35, 34)');
    expect(geometry.stroke).toBe('rgb(119, 80, 71)');
    expect(geometry.cardFill).toBe('rgba(0, 0, 0, 0)');
    await expect.poll(()=>savedSource(page)).toBe(source);
    await page.locator('#editor').screenshot({path:info.outputPath(`error-bubble-${name}.png`)});
  }
  expect(errors).toEqual([]);
});
