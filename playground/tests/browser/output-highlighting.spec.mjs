import {test} from './tower_checks.mjs';
import {build} from 'esbuild';
import {fileURLToPath} from 'node:url';
import {outputText} from './output-text.mjs';
import {editorOperations} from './editor_scenario.mjs';

test('source and Tower output use identical classes and colors for foundation tokens', async ({scenario, page}, info) => {
  const panes = new Map();
  let id, pane, header, line, span, sample, samples;
  await scenario('output_highlighting_colors', {
    ...editorOperations(page),
    'select pane': name => { id = name; pane = page.locator('#' + id); },
    'find declaration': async pattern => {
      header = (await outputText(page, id)).match(new RegExp(pattern, 'm'));
      return header;
    },
    'scroll to declaration': async () => {
      await pane.scrollIntoViewIfNeeded();
      await pane.locator('.cm-content').evaluate((el, anchor) => {
        el.cmView.rootView.view.dispatch({selection:{anchor}, scrollIntoView:true});
      }, header.index);
      line = pane.locator('.cm-line').filter({hasText:header[0]});
      samples = [];
      panes.set(id, {id, declaration:header[0], samples});
    },
    'capture group': index => header[index],
    'select token': token => { span = line.getByText(token, {exact:true}).last(); },
    span: () => span,
    'sample span': async () => {
      sample = await span.evaluate(el => {
        const view = el.closest('.cm-content').cmView.rootView.view;
        const from = view.posAtDOM(el, 0), to = view.posAtDOM(el, el.childNodes.length);
        return {text:el.textContent, from, to, classes:el.className, color:getComputedStyle(el).color,
          visible:view.visibleRanges.some(range => range.from <= from && to <= range.to)};
      });
      samples.push(sample);
    },
    sample: () => sample,
    'token in visible range': () => sample.visible,
    // CodeMirror positions and JS string indices both use UTF-16 code units.
    'declaration token range': text => {
      const from = header.index + header[0].lastIndexOf(text);
      return JSON.stringify({text, from, to:from + text.length});
    },
    'sample color': index => samples[index].color,
    'pane colors': name => JSON.stringify(panes.get(name).samples.map(token => token.color)),
    'attach samples': name => info.attach(name, {body:JSON.stringify([...panes.values()]), contentType:'application/json'}),
  });
});

async function installOutputFixture(page) {
  const bundle = await build({stdin:{contents:`import { CodeOutput } from './src/code-output.mjs'; window.output=new CodeOutput(document.getElementById('large'),'llvm');`,
    resolveDir:fileURLToPath(new URL('../../', import.meta.url))}, bundle:true, format:'esm', write:false});
  await page.route('**/output-fixture.js', route => route.fulfill({contentType:'text/javascript', body:bundle.outputFiles[0].text}));
  await page.route('**/highlight-fixture', route => route.fulfill({contentType:'text/html',
    body:'<link rel="stylesheet" href="/style.css"><div id="large" aria-label="Large output" style="height:200px;flex:none"></div><script type="module" src="/output-fixture.js"></script>'}));
}

test('multi-megabyte output virtualizes, stays read-only, and highlights after scrolling', async ({scenario, page}, info) => {
  let result;
  await scenario('output_highlighting_virtualization', {
    ...editorOperations(page),
    'install output fixture': () => installOutputFixture(page),
    'render output bytes': async count => {
      result = await page.evaluate(lines => {
        const source = '; <img src=x onerror=alert(1)>\n' +
          Array.from({length:lines}, (_, i) => `%v${i} = add i32 ${i}, 42 ; generated output\n`).join('');
        const start = performance.now();
        window.output.setText(source);
        return {ms:performance.now() - start, bytes:source.length};
      }, Number(count));
      return result.bytes;
    },
    'locator count': selector => page.locator(selector).count(),
    focus: selector => page.locator(selector).focus(),
    type: text => page.keyboard.type(text),
    'output document': () => page.evaluate(() => window.output.view.state.doc.toString()),
    'scroll to end': () => page.evaluate(() =>
      window.output.view.dispatch({selection:{anchor:window.output.view.state.doc.length}, scrollIntoView:true})),
    'rendered line': text => page.locator('.cm-line').filter({hasText:text}),
    'last keyword': text => page.locator('.tw-keyword').filter({hasText:text}).last(),
    'move output offscreen': () => page.evaluate(() => {
      window.output.view.contentDOM.blur();
      window.output.parent.style.transform = 'translateX(200vw)';
      window.output.view.requestMeasure();
    }),
    'output in view': () => () => page.evaluate(() => window.output.view.inView),
    'replace offscreen line': line => page.evaluate(line =>
      window.output.setText(window.output.text.replace('%v0 = add i32 0, 42', line)), line),
    'restore output position': () => page.evaluate(() => { window.output.parent.style.transform = ''; }),
    'attach rendering': async name => info.attach(name, {
      body:JSON.stringify({...result, renderedLines:await page.locator('.cm-line').count()}), contentType:'application/json',
    }),
  });
});
