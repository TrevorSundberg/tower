import {readSource} from './read_source.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {editorOperations, pageObservations, downloadOperations} from './editor_scenario.mjs';

async function runPlayground(entry, scenario, page, info) {
  const parser = () => page.workers().find(w => new URL(w.url()).pathname.endsWith('/worker.js'));
  const marker = page.locator('#editor .tw-error-gutter .tw-error-marker:visible');
  const downloads = downloadOperations(page);
  const workers = [];
  let worker, closed, replies, boxes, bytes, offset, length, selector;
  const range = prefix => prefix+' ['+offset+', '+(offset+length)+')';
  await scenario(entry, {
    ...editorOperations(page, info), ...downloads, ...pageObservations(page),
    'remember parser': () => { worker = parser(); },
    'delay marked requests': prefix => worker.evaluate(prefix => {
      const analyze = self.onmessage;
      self.onmessage = async event => {
        if (event.data.source?.startsWith(prefix)) {
          self.lastSlowSource = event.data.source;
          await new Promise(resolve => setTimeout(resolve, 11500));
        }
        return analyze(event);
      };
    }, prefix),
    'last slow source': () => () => worker.evaluate(() => self.lastSlowSource),
    'arm parser close': () => { closed = worker.waitForEvent('close'); },
    'await parser close': () => closed,
    'record parser starts': () => page.on('worker', w => {
      if (new URL(w.url()).pathname.endsWith('/worker.js')) workers.push(w);
    }),
    workers: () => workers,
    'record grammar builds': () => worker.evaluate(() => {
      const send = self.postMessage.bind(self);
      self.__grammarBuilds = [];
      self.postMessage = (data, ...args) => {
        self.__grammarBuilds.push(data.result?.snapshot.grammarBuilds);
        return send(data, ...args);
      };
    }),
    __grammarBuilds: () => worker.evaluate(() => self.__grammarBuilds),
    'install clock': () => page.clock.install(),
    'pause from page time': async time => page.clock.pauseAt(new Date(await page.evaluate(ms => Date.now()+ms, Number(time)))),
    'last comment': () => page.getByRole('textbox', {name:'Tower source'}).locator('.cm-line').last().locator('.tw-comment'),
    'record delayed parse replies': time => worker.evaluate(ms => {
      const send = self.postMessage.bind(self);
      self.__editReplies = [];
      self.postMessage = (data, ...args) => {
        self.__editReplies.push({ offset: data.result?.snapshot.offset, builds: data.result?.snapshot.grammarBuilds });
        setTimeout(() => send(data, ...args), ms);
      };
    }, Number(time)),
    'read parse replies': async () => { replies = await worker.evaluate(() => self.__editReplies); },
    replies: () => replies,
    'reply offset delta': () => replies[1].offset - replies[0].offset,
    'all builds zero': () => replies.every(reply => reply.builds === 0),
    'delay parser replies': time => worker.evaluate(ms => {
      const send = self.postMessage.bind(self);
      self.postMessage = (data, ...args) => setTimeout(() => send(data, ...args), ms);
    }, Number(time)),
    'open all details': selector => page.locator(selector).evaluateAll(items => items.forEach(item => item.open = true)),
    'locate bytes in': text => { bytes = Buffer.from(text); },
    'byte offset': text => { length = Buffer.byteLength(text); offset = bytes.indexOf(text); return offset; },
    'trimmed fixture': path => readSource(path).trimEnd(),
    'click first tree button': text => page.locator('#tree button').filter({hasText:text}).first().click(),
    'click preview replacement': text => page.locator('.document-children > li')
      .filter({has:page.locator('.node-preview', {hasText:text})}).locator('button.replacement').first().click(),
    'expanded preview': index => page.locator('.expanded-code').nth(Number(index)),
    'scroll to top': selector => page.locator(selector).evaluate(el => { el.scrollTop = 0; }),
    'filter selector': name => { selector = name; },
    'filtered elements': pattern => page.locator(selector).filter({hasText:new RegExp(pattern)}),
    'exact text': text => page.getByText(text, {exact:true}),
    'named button': name => page.getByRole('button', {name}),
    'exact button': name => page.getByRole('button', {name, exact:true}),
    alert: () => page.getByRole('alert'),
    marker: () => marker,
    'sample error boxes': async () => { boxes = await marker.evaluate(element => {
    const editor = element.closest('#editor');
    return {
      line: editor.querySelector('.tw-error-line').getBoundingClientRect().toJSON(),
      card: editor.querySelector('.tw-inline-error').getBoundingClientRect().toJSON(),
      mark: element.getBoundingClientRect().toJSON(),
    };
  }); },
    'el.scrollTop': selector => page.locator(selector).evaluate(el => el.scrollTop),
    'downloaded first source': async () => (await downloads['downloaded project']()).files[0].text,
  }, {
    parser: () => ({actual:parser(), reference:worker}),
    'token range': prefix => ({actual:page.locator('.document-children > li:nth-child(2) > details > summary'), reference:range(prefix)}),
    'selected lines': declaration => ({actual:page.locator('#editor .tw-selected'), reference:declaration.split('\n')}),
    'definition range': prefix => ({actual:page.locator('#node-info'), reference:range(prefix)}),
    'card.top': () => ({actual:boxes.card.top, reference:boxes.line.bottom-1}),
    'mark.top': () => ({actual:boxes.mark.top, reference:boxes.line.top}),
    'mark.bottom': () => ({actual:boxes.mark.bottom, reference:boxes.line.bottom}),
  });
}

test.beforeEach(async ({ page }) => {
  await page.goto('/');
  await waitForPlaygroundReady(page);
});

test('slow parsing has no deadline and can be cancelled or superseded', async ({scenario, page}, info) => {
  test.setTimeout(45000);
  await runPlayground("playground_slow_parser", scenario, page, info);
});

test('whole-document tree selects roots, nested nodes and replacements', async ({scenario, page}, info) => {
  await runPlayground("playground_document_tree", scenario, page, info);
});

test('shared prefixes parse live and ambiguous boundaries show inline conflicts', async ({scenario, page}, info) => {
  await runPlayground("playground_conflict", scenario, page, info);
});

test('live edit installs new keywords; comments and quoted strings keep their classification', async ({scenario, page}, info) => {
  await runPlayground("playground_keyword_edit", scenario, page, info);
});

test('diagnostics, corrected input, local persistence and source download work', async ({scenario, page}, info) => {
  await runPlayground("playground_archive", scenario, page, info);
});

test('inline errors mark the source and preserve the saved document', async ({scenario, page}, info) => {
  await runPlayground("playground_inline_diagnostic", scenario, page, info);
});

test('inline Unicode and end-of-input locations stay visible until fresh diagnostics arrive', async ({scenario, page}, info) => {
  await runPlayground("playground_unicode_diagnostic", scenario, page, info);
});

test('the error shortcut reveals errors outside the editor viewport', async ({scenario, page}, info) => {
  await runPlayground("playground_error_shortcut", scenario, page, info);
});

test('continuous typing updates highlighting and reuses the WASM worker and grammar tables', async ({scenario, page}, info) => {
  await runPlayground("playground_continuous_typing", scenario, page, info);
});

test('edits during a slow response coalesce and cannot display an obsolete parse', async ({scenario, page}, info) => {
  await runPlayground("playground_coalesced_parse", scenario, page, info);
});

test('editable token rules update parsing, highlighting and the grammar inspector', async ({scenario, page}, info) => {
  await runPlayground("playground_token_edit", scenario, page, info);
});
