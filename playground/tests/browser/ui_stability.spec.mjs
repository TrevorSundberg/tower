import {test} from './tower_checks.mjs';
import {mkdir, writeFile} from 'node:fs/promises';
import {editorOperations} from './editor_scenario.mjs';

// Yield while the guest drives the edit/recompile and its live locator waits.
// Closing the iterator on failure still drains frame writes and protocol ACKs.
async function* captureFrames(page, directory) {
  const protocol = await page.context().newCDPSession(page);
  const frames = [], pending = [], captureErrors = [];
  function track(task) {
    pending.push(task.catch(error => captureErrors.push(error)));
  }
  const maxFrames = 180;
  const onFrame = event => {
    const index = frames.length;
    if (index < maxFrames) {
      frames.push(event.metadata);
      track(writeFile(`${directory}/frame_${String(index).padStart(3,'0')}.jpg`,Buffer.from(event.data,'base64')));
    }
    track(protocol.send('Page.screencastFrameAck',{sessionId:event.sessionId}));
  };
  protocol.on('Page.screencastFrame', onFrame);
  let samples;
  try {
    await protocol.send('Page.startScreencast',{format:'jpeg',quality:85,everyNthFrame:1});
    await page.evaluate(() => {
      const selectors = ['#editor','.workspace','#execution-panel','.statusbar','#timings',
        '#interpreter-column h2','#fast-column h2','#wasm-column h2',
        '#core-instructions .cm-scroller','#editor .cm-scroller'];
      const probe = window.uiStability = {start:performance.now(),samples:[],active:true};
      const sample = () => {
        const boxes = Object.fromEntries(selectors.map(selector => {
          const element = document.querySelector(selector), rect = element.getBoundingClientRect();
          return [selector,{x:rect.x,y:rect.y,width:rect.width,height:rect.height,
            scrollTop:element.scrollTop,scrollHeight:element.scrollHeight,clientHeight:element.clientHeight,
            scrollbar:element.scrollHeight>element.clientHeight}];
        }));
        const text = Object.fromEntries(['status','execution-status','project-storage','interpreter-phase','fast-phase','llvm-phase']
          .map(id => [id,document.getElementById(id)?.textContent]));
        probe.samples.push({ms:performance.now()-probe.start,boxes,text});
        if (probe.active) requestAnimationFrame(sample);
      };
      sample();
    });
    try { yield; }
    finally {
      samples = await page.evaluate(() => {window.uiStability.active=false; return window.uiStability.samples;});
    }
  } finally {
    // Freeze the pending list before stopping capture. Detach only after every ACK settles.
    protocol.off('Page.screencastFrame', onFrame);
    track(protocol.send('Page.stopScreencast'));
    await Promise.all(pending);
    await protocol.detach();
    if (captureErrors.length) throw new AggregateError(captureErrors, 'Screencast capture failed', {cause:captureErrors[0]});
    if (samples) await writeFile(`${directory}/frames.json`,JSON.stringify({frames,samples},null,2)+'\n');
  }
  return samples;
}

for (const action of ['edit', 'recompile']) {
  test(`a numeric ${action} keeps the editor and output viewport stable`, async ({scenario, page}, info) => {
    test.setTimeout(60000);
    let directory, capture, samples, selector, index;
    try {
      await scenario('ui_stability_' + action, {
        ...editorOperations(page, info),
        'desktop project': () => info.project.name === 'desktop',
        'capture directory': async suffix => {
          const name = process.env.TOWER_UI_CAPTURE ?? 'ui_stability';
          directory = `../build/${name}${suffix}_${info.project.name}`;
          await mkdir(directory, {recursive:true});
        },
        goto: url => page.goto(process.env.TOWER_UI_URL ?? url),
        'click line': text => page.locator('#editor .cm-line').filter({hasText:text}).click(),
        'scroll output': top => page.locator('#core-instructions .cm-scroller').evaluate((el, y) => { el.scrollTop = y; }, Number(top)),
        'capture screenshot': file => page.screenshot({path:`${directory}/${file}`}),
        'start capture': async () => { capture = captureFrames(page, directory); await capture.next(); },
        'finish capture': async () => { samples = (await capture.next()).value; },
        'sample count': () => samples.length,
        'sample boxes': name => { selector = name; index = 0; },
        'sample statuses': () => { index = 0; },
        'next status': key => samples[index++].text[key],
      }, {'next box': () => samples[index++].boxes[selector]});
    } finally { await capture?.return(); }
  });
}
