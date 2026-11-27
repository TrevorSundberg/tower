import {test} from './tower_checks.mjs';
import {editorOperations} from './editor_scenario.mjs';
import {revealDiagnostics} from './project-helpers.mjs';

function editorColumns(page) {
  return page.locator('#editor .cm-line').first().evaluate(line=>{
    const style=getComputedStyle(line), canvas=document.createElement('canvas'), context=canvas.getContext('2d');
    context.font=style.font;
    return Math.floor((line.clientWidth-parseFloat(style.paddingLeft)-parseFloat(style.paddingRight))/context.measureText('M').width);
  });
}

// Sample the rendered SVG independently of its path command order.
function measureOutline(page) {
  return page.locator('.tw-inline-error').evaluate(box=>{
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
}

test('error bubble connects to the marked text at both corners, across wide and wrapped tokens', async ({scenario, page}, info) => {
  const errors = [];
  let columns, geometry, name;
  page.on('pageerror', error => errors.push(error.message));
  await scenario('error_bubble_geometry', {
    ...editorOperations(page, info),
    'editor columns': async () => { columns = await editorColumns(page); return columns; },
    'reveal diagnostics': () => revealDiagnostics(page),
    'selection text': () => page.evaluate(() => window.getSelection().toString()),
    'outline path': () => () => page.locator('.tw-error-bubble path').getAttribute('d'),
    'measure outline': async sample => { name = sample; geometry = await measureOutline(page); },
    'attach geometry': source => info.attach(name + '-geometry', {
      body:JSON.stringify({source, columns, ...geometry}), contentType:'application/json',
    }),
    'outline style': field => geometry[field],
    errors: () => errors,
  }, {geometry: () => geometry});
});
