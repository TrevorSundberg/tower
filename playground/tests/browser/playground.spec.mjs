import {selectDocument, downloadedProject, revealDiagnostics, savedSource} from './project-helpers.mjs';
import { test, expect } from './tower_checks.mjs';
import { readFile } from 'node:fs/promises';
const numberToken = "[number] token Number = /[0-9]+/;\n";
const base = numberToken + "parse Variable = Identifier;\nparse Expression = Identifier | Number;\nparse Statement = Expression ';';\n";
const loop = "parse ForEach = 'for' '(' $Variable 'in' $Expression ')' '{' $Statement* '}';\nparse Statement |= ForEach;\n";
async function setSource(page, text) {
  const editor = page.getByRole('textbox', { name: 'Tower source' });
  await editor.click();
  // Use editor key bindings: Android CodeMirror defers DOM-only selections,
  // which makes contenteditable.fill an unreliable way to replace its model.
  await editor.press('ControlOrMeta+a');
  await page.keyboard.insertText(text);
  await revealDiagnostics(page);
}

async function checkLessonNumber(observe, page, filename, source, declaration) {
  await observe.locator("#filename", {reference:filename});
  await observe("savedSource", () => savedSource(page), {reference:source});
  const offset = source.indexOf(declaration);
  await observe("offset", offset);
  const start = Buffer.byteLength(source.slice(0, offset));
  const end = start + Buffer.byteLength(declaration);
  const roots = page.locator('.document-children > li');
  await observe(":scope > details > summary", roots.first().locator(':scope > details > summary'));
  const token = roots.nth(1).locator(':scope > details > summary');
  await observe("token", token, {reference:`GrammarTokenDeclaration | bytes [${start}, ${end})`});
  await token.click();
  await observe.locator("#editor .tw-selected", {reference:declaration.split('\n')});
}

test.beforeEach(async ({ page }) => {
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
});

test('slow parsing has no deadline and can be cancelled or superseded', async ({observations, page}) => {
  test.setTimeout(45000);
  const observe = observations("playground_slow_parser", page);
  await page.locator('#auto-execute').uncheck();
  const parser = () => page.workers().find(worker => new URL(worker.url()).pathname.endsWith('/worker.js'));
  async function delayMarkedRequests(worker) {
    await worker.evaluate(() => {
      const analyze = self.onmessage;
      self.onmessage = async event => {
        if (event.data.source?.startsWith('// slow-parser-fixture')) {
          self.lastSlowSource = event.data.source;
          await new Promise(resolve => setTimeout(resolve, 11500));
        }
        return analyze(event);
      };
    });
  }
  const first = parser();
  await delayMarkedRequests(first);
  const program = value => `import foundation;\nprint(${value});`;
  const slow = value => `// slow-parser-fixture\n${program(value)}`;
  await setSource(page, slow(1));
  await observe.locator("#status");
  await observe.locator("#status", {timeout:20000});

  await setSource(page, slow(2));
  await observe.locator("#status");
  await observe("lastSlowSource", () => first.evaluate(() => self.lastSlowSource), {reference:slow(2)});
  const closed = first.waitForEvent('close');
  await page.locator('#cancel-execution').click();
  await observe.locator("#status");
  await closed;
  await setSource(page, program(0));
  await observe.locator("#status");
  const next = parser();
  await delayMarkedRequests(next);
  await setSource(page, slow(3));
  await observe.locator("#status");
  await observe("lastSlowSource", () => next.evaluate(() => self.lastSlowSource), {reference:slow(3)});
  await setSource(page, program(4));
  // The old reply is discarded, then the latest edit uses the same warm worker.
  await observe.locator("#status", {timeout:20000});
  await observe.locator("#tree .node-preview");
  await observe("parser", parser(), {reference:next});
  await observe("savedSource", () => savedSource(page), {reference:program(4)});
});

test('whole-document tree selects roots, nested nodes and replacements', async ({observations, page }, info) => {
  const observe = observations("playground_document_tree", page);
  const errors = []; page.on('pageerror', error => errors.push(error.message));
  const lesson = await readFile(new URL('../../../scaffolding/examples/foreach.tower', import.meta.url), 'utf8');
  await observe.locator(".document-children > li");
  await checkLessonNumber(observe, page, 'foreach.tower', lesson, '[number]\ntoken Number = /[0-9]+/;');
  await observe.locator(".document-root");
  await observe.locator("#timeline, #run, #step, #reset");
  const variable = page.locator('#tree button').filter({ hasText: '$Variable' }).first();
  await variable.click();
  await observe.locator(".tw-selected");
  await page.getByRole('tab', { name: 'Active grammar' }).click();
  await observe.locator("#keywords");
  await page.getByRole('tab', { name: 'Parse tree' }).click();
  const last = page.locator('.document-children > li').last().locator(':scope > details > summary');
  await last.click();
  await observe.locator(".tw-selected");
  await selectDocument(page, 'replacements.tower');
  await observe.locator(".document-children > li");
  const replacements = await readFile(new URL('../../../scaffolding/examples/replacements.tower', import.meta.url), 'utf8');
  await checkLessonNumber(observe, page, 'replacements.tower', replacements, numberToken.trimEnd());
  // Open lazy subtrees to expose previews at their actual replacement roots.
  const expand = async () => { for (let i = 0; i < 12; ++i) { await page.locator('#tree details').evaluateAll(items => items.forEach(item => item.open = true)); await page.waitForTimeout(10); } };
  await expand();
  await observe.locator(".expanded-code");
  await observe(".expanded-code", page.locator('.expanded-code').nth(0));
  await observe(".expanded-code", page.locator('.expanded-code').nth(1));
  await observe(".expanded-code", page.locator('.expanded-code').nth(3));
  await observe(".expanded-code", page.locator('.expanded-code').nth(6));
  await observe(".expanded-code", page.locator('.expanded-code').nth(7));
  const foreach = page.locator('.document-children > li').filter({has:page.locator('.node-preview', {hasText:'foreach (item in items)'})});
  const replacement = foreach.locator('button.replacement').first();
  await replacement.click();
  const template = ' loop ($item in $collection) $body ';
  const definition = Buffer.from(replacements).indexOf(template);
  await observe("definition", definition);
  await observe.locator("#node-info", {reference:`definition bytes [${definition}, ${definition + Buffer.byteLength(template)})`});
  await observe(".tw-selected", page.locator('.tw-selected').first());
  await page.locator('#tokens').check(); await expand();
  await observe.locator(".expanded-code");
  await page.locator('#tree-pane').evaluate(element => { element.scrollTop = 0; });
  await page.screenshot({ path: `../build/playground-document-${info.project.name}.png` });
  await observe("document.documentElement.scrollWidth", await page.evaluate(() => document.documentElement.scrollWidth > innerWidth));
  await observe("errors", errors);
  await setSource(page, base + "parse Expression |= 'bad' => replace { $missing };\nbad;");
  await observe.locator(".tw-inline-error-message");
  await observe.locator("#node-info");
  await observe.locator("#revision");
  await observe.locator(".expanded-code");
});

test('shared prefixes parse live and ambiguous boundaries show inline conflicts', async ({observations, page, request }, info) => {
  const observe = observations("playground_conflict", page);
  const example = await (await request.get('/foreach.tower')).text();
  const edited = example.replace('parse Statement |= ForEach;', "parse Statement |= ForEach | 'for';");
  await setSource(page, edited);
  await observe.locator("#status");
  await observe.locator(".document-children > li");
  await checkLessonNumber(observe, page, 'foreach.tower', edited, '[number]\ntoken Number = /[0-9]+/;');
  await observe.locator(".tw-inline-error");
  await observe.locator("#tree");
  await observe("Define the syntax. Then use it.", page.getByText('Define the syntax. Then use it.', { exact: true }));
  await observe("button", page.getByRole('button', { name: 'How to explore' }));
  await setSource(page, "parse Statement = 'x';\nparse Statement |= 'x' 'x';");
  await observe.locator(".tw-inline-error-message");
  await observe.locator("#revision");
  await page.locator('#editor-error').click();
  await page.locator('#editor').screenshot({ path: `../build/playground-conflict-${info.project.name}.png` });
});

test('live edit installs new keywords; comments and quoted strings keep their classification', async ({observations, page }) => {
  const observe = observations("playground_keyword_edit", page);
  const source = base + 'for;\n' + loop + 'for(item in items){}\n' +
    "parse ForEach = 'walk' '(' $Variable 'in' $Expression ')' '{' $Statement* '}';\n" + 'for;forest;walk(entry in entries){}';
  await setSource(page, source);
  await observe.locator("#status");
  await observe(".cm-content .tw-keyword", page.locator('.cm-content .tw-keyword').filter({ hasText: /^walk$/ }));
  await observe(".cm-content .tw-keyword", page.locator('.cm-content .tw-keyword').filter({ hasText: /^for$/ }));
  await observe(".cm-content .tw-identifier", page.locator('.cm-content .tw-identifier').filter({ hasText: /^for$/ }));
  await observe(".cm-content .tw-identifier", page.locator('.cm-content .tw-identifier').filter({ hasText: /^forest$/ }));
  await page.getByRole('tab', { name: 'Active grammar' }).click();
  await observe("#keywords code", page.locator('#keywords code').filter({ hasText: /^walk$/ }));
  await observe("#keywords code", page.locator('#keywords code').filter({ hasText: /^for$/ }));
  await setSource(page, '// 🚀 café\nparse Statement = String \';\';\n"雪🚀 ; // }";');
  await observe.locator("#status");
  await observe.locator(".tw-comment");
  await observe(".tw-string", page.locator('.tw-string').filter({ hasText: '雪' }));
});
test('diagnostics, corrected input, local persistence and source download work', async ({observations, page }, info) => {
  const observe = observations("playground_archive", page);
  await setSource(page, "// 雪🚀\nparse Statement = '';\n");
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-error-range");
  await observe.locator(".tw-inline-error-heading");
  await page.getByRole('button', {name:'Go to error at foreach.tower:2:19'}).click();
  await observe.locator(".tw-inline-error");
  await page.screenshot({path:`../build/playground-empty-literal-${info.project.name}.png`});
  await setSource(page, base + "parse Statement |= Expression ';';");
  await observe("alert", page.getByRole('alert'));
  await observe.locator("#revision");
  await page.locator('#editor-error').click();
  await observe.locator(".tw-inline-error");
  await observe("el.scrollWidth", await page.locator('.tw-inline-error-card').evaluate(el => el.scrollWidth <= el.clientWidth));
  await page.locator('#editor').screenshot({ path: `../build/playground-error-conflict-${info.project.name}.png` });
  await setSource(page, base + '123;');
  await observe.locator("#status");
  await observe("alert", page.getByRole('alert'));
  const downloadPromise = page.waitForEvent('download');
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  const download = await downloadPromise;
  await observe("suggestedFilename", download.suggestedFilename());
  await page.reload();
  await observe.locator("#status");
  await observe("button", page.getByRole('button', { name: 'Example', exact: true }));
  await page.getByRole('button', { name: 'Restore', exact: true }).click();
  await observe.locator("#status");
});

test('inline errors mark the source and preserve the saved document', async ({observations, page }, info) => {
  const observe = observations("playground_inline_diagnostic", page);
  const errors = []; page.on('pageerror', error => errors.push(error.message));
  const source = base + loop + '\nfor (item in items) {\n    item)\n}\n';
  await setSource(page, source);
  await observe.locator("#status");
  await observe.locator(".tw-error-line .tw-error-range");
  await observe.locator(".tw-inline-error-heading", {reference:`Error${await page.locator('#filename').innerText()}:9:9`});
  await observe.locator(".tw-inline-error-message");
  await observe.locator("#diagnostic");
  await observe("textbox", page.getByRole('textbox', { name: 'Tower source' }));
  await page.getByRole('button', { name: 'Go to error at foreach.tower:9:9' }).click();
  const marker = page.locator('#editor .tw-error-gutter .tw-error-marker:visible');
  await observe("marker", marker);
  // Go to error can scroll between browser calls. Read all three boxes in one layout.
  const { line, card, mark } = await marker.evaluate(element => {
    const editor = element.closest('#editor');
    return {
      line: editor.querySelector('.tw-error-line').getBoundingClientRect().toJSON(),
      card: editor.querySelector('.tw-inline-error').getBoundingClientRect().toJSON(),
      mark: element.getBoundingClientRect().toJSON(),
    };
  });
  await observe("card.top", card.top, {reference:line.bottom - 1});
  await observe("mark.top", mark.top, {reference:line.top});
  await observe("mark.bottom", mark.bottom, {reference:line.bottom});
  await observe("el.scrollWidth", await page.locator('.cm-scroller').evaluate(el => el.scrollWidth <= el.clientWidth));
  await observe("document.documentElement.scrollWidth", await page.evaluate(() => document.documentElement.scrollWidth > innerWidth));
  await page.screenshot({ path: `../build/playground-error-${info.project.name}.png`, fullPage: true });
  await page.locator('#editor').screenshot({ path: `../build/playground-error-editor-${info.project.name}.png` });
  const downloadPromise = page.waitForEvent('download');
  await page.getByRole('button', { name: 'Save', exact: true }).click();
  const download = await downloadPromise;
  await observe("0 in downloadedProject.files.text", (await downloadedProject(download)).files[0].text, {reference:source});
  await setSource(page, source.replace('item)', 'item;'));
  await observe.locator("#status");
  await observe("marker", marker);
  await observe.locator(".tw-inline-error");
  await observe.locator(".tw-error-range");
  await observe.locator("#editor-error");
  await observe("errors", errors);
});

test('inline Unicode and end-of-input locations stay visible until fresh diagnostics arrive', async ({observations, page }, info) => {
  const observe = observations("playground_unicode_diagnostic", page);
  const grammar = "// 雪🚀\n" + numberToken + "parse Statement = Number ';';\n";
  await setSource(page, grammar + '🚀;');
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-error-range");
  await observe.locator(".tw-inline-error-heading", {reference:`Error${await page.locator('#filename').innerText()}:4:1`});
  const incomplete = grammar + '42';
  await setSource(page, incomplete);
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-inline-error-heading", {reference:`Error${await page.locator('#filename').innerText()}:4:3`});
  await observe.locator(".tw-error-range");
  await observe.locator(".tw-error-point");
  await page.locator('#editor').screenshot({ path: `../build/playground-error-eof-${info.project.name}.png` });
  await page.workers().find(worker => new URL(worker.url()).pathname.endsWith('/worker.js')).evaluate(() => {
    const send = self.postMessage.bind(self);
    self.postMessage = (data, ...args) => setTimeout(() => send(data, ...args), 1000);
  });
  await page.keyboard.insertText(';');
  await observe.locator("#status");
  await observe.locator(".tw-inline-error");
  await observe.locator(".tw-error-point");
  await observe.locator("#editor-error");
  await observe.locator("#status");
  await observe.locator(".tw-inline-error");
  await observe.locator(".tw-error-point");
  await observe.locator("#editor-error");
  await setSource(page, incomplete + '\n');
  // The missing semicolon belongs after the last token, before trailing trivia.
  await observe.locator(".tw-inline-error-heading", {reference:`Error${await page.locator('#filename').innerText()}:4:3`});
  await observe.locator(".tw-error-point");

});

test('the error shortcut reveals errors outside the editor viewport', async ({observations, page }) => {
  const observe = observations("playground_error_shortcut", page);
  await setSource(page, "// A rejected declaration keeps its source location.\ntoken Identifier = /[a-z]*/;\n" + '// more source\n'.repeat(100));
  await observe.locator("#status");
  await observe.locator("#editor-error");
  await observe("el.scrollTop", await page.locator('.cm-scroller').evaluate(el => el.scrollTop));
  await page.locator('#editor-error').click();
  await observe.locator(".tw-inline-error-message");
  await observe.locator(".tw-error-range");
  await observe("textbox", page.getByRole('textbox', { name: 'Tower source' }));
  await observe.locator(".tw-inline-error");
  await observe.locator(".tw-error-range");
});


test('continuous typing updates highlighting and reuses the WASM worker and grammar tables', async ({observations, page }) => {
  const observe = observations("playground_continuous_typing", page);
  const workers = []; page.on('worker', worker => { if (new URL(worker.url()).pathname.endsWith('/worker.js')) workers.push(worker); });
  const worker = page.workers().find(worker => new URL(worker.url()).pathname.endsWith('/worker.js'));
  const editor = page.getByRole('textbox', { name: 'Tower source' });
  await editor.click(); await editor.press('ControlOrMeta+End');
  await page.keyboard.insertText('\n// typing ');
  await observe.locator("#status");
  await worker.evaluate(() => {
    const send = self.postMessage.bind(self);
    self.__grammarBuilds = [];
    self.postMessage = (data, ...args) => {
      self.__grammarBuilds.push(data.result?.snapshot.grammarBuilds);
      return send(data, ...args);
    };
  });
  // Give each batch one editor frame. A real worker reply can then paint that
  // revision before the next key invalidates it, even on a busy test host.
  await page.clock.install();
  await page.clock.pauseAt(new Date(await page.evaluate(() => Date.now() + 1000)));
  const comment = editor.locator('.cm-line').last().locator('.tw-comment');
  let expected = '// typing ';
  for (const keys of ['updates throughout', ' a continuous burst', ' of typing']) {
    await page.keyboard.type(keys);
    await page.clock.runFor(16);
    expected += keys;
    await observe("comment", comment, {reference:expected});
  }
  await observe.locator("#status");
  await observe("workers", workers);
  await observe("__grammarBuilds", await worker.evaluate(() => self.__grammarBuilds));
});

test('edits during a slow response coalesce and cannot display an obsolete parse', async ({observations, page }) => {
  const observe = observations("playground_coalesced_parse", page);
  const workers = []; page.on('worker', worker => { if (new URL(worker.url()).pathname.endsWith('/worker.js')) workers.push(worker); });
  const worker = page.workers().find(worker => new URL(worker.url()).pathname.endsWith('/worker.js'));
  await worker.evaluate(() => {
    const send = self.postMessage.bind(self);
    self.__editReplies = [];
    self.postMessage = (data, ...args) => {
      self.__editReplies.push({ offset: data.result?.snapshot.offset, builds: data.result?.snapshot.grammarBuilds });
      setTimeout(() => send(data, ...args), 300);
    };
  });
  const editor = page.getByRole('textbox', { name: 'Tower source' });
  await editor.click(); await editor.press('ControlOrMeta+End');
  await page.keyboard.insertText('\n// first');
  await observe.locator("#status");
  await page.keyboard.insertText(' second');
  await page.keyboard.insertText(' newest');
  await observe.locator("#status");
  await observe("workers", workers);
  const replies = await worker.evaluate(() => self.__editReplies);
  await observe("replies", replies);
  await observe("1 in replies.offset", replies[1].offset - replies[0].offset, {reference:' second newest'.length});
  await observe("replies", replies.every(reply => reply.builds === 0));

});

test('editable token rules update parsing, highlighting and the grammar inspector', async ({observations, page, request }, info) => {
  const observe = observations("playground_token_edit", page);
  await selectDocument(page, 'tokens.tower');
  await observe.locator("#status");
  await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+End');
  await observe(".tw-identifier", page.locator('.tw-identifier').filter({ hasText: /^player-name$/ }));
  await observe(".tw-number", page.locator('.tw-number').filter({ hasText: /^3\.14$/ }));
  await page.getByRole('tab', { name: 'Active grammar' }).click();
  await observe.locator("#token-rules");
  await observe.locator("#token-rules");
  const example = await (await request.get('/tokens.tower')).text();
  await setSource(page, example.replaceAll('0x', '0y'));
  await observe.locator("#status");
  await observe.locator("#token-rules");
  await setSource(page, 'token Identifier = /[a-z]*/;');
  await observe("alert", page.getByRole('alert'));
  await observe.locator("#revision");
  await page.getByRole('button', { name: 'Restore', exact: true }).click();
  await observe.locator("#status");
  await page.screenshot({ path: `../build/playground-tokens-${info.project.name}.png`, fullPage: true });
  await observe("document.documentElement.scrollWidth", await page.evaluate(() => document.documentElement.scrollWidth > innerWidth));
  await observe.locator("[data-path=\".tower/foundation.tower\"]");
  await selectDocument(page, 'bedrock.tower');
  await observe.locator("#status");
  await observe.locator("#filename");
  await observe.locator("#rules");
});
