import {readSource} from './read_source.mjs';
import { outputText } from './output-text.mjs';
import {selectDocument, setSource, savedProject} from './project-helpers.mjs';
import { test } from './tower_checks.mjs';
const withEmit = foundation => foundation + readSource('inputs/foundation/emit_rule_edit.tower');
async function openIncrement(observe, page) {
  await page.goto('/');
  await observe.locator("#status");
  await page.locator('#project-kind').selectOption('example:increment');
  await observe.locator("#filename");
  await observe.locator("#file-tree button[data-path=\".tower/foundation.tower\"]");
}
async function openFoundation(observe, page) {
  await page.locator('#file-tree button[data-path=".tower/foundation.tower"]').click();
  await observe.locator("#filename");
}
async function expectOutput(observe, page) {
  await observe.locator("#execution-status");
  for (const id of ['execution-output', 'fast-output', 'llvm-output'])
    await observe("runner output", page.locator('#' + id));
}
test('editing the shared foundation changes parsing, highlights and both runners, and persists', async ({observations, page, request }, info) => {
  test.setTimeout(60000);
  const observe = observations("foundation_edit", page); // Several cold compiler loads plus a page reload.
  const foundation = await (await request.get('/foundation.tower')).text();
  await openIncrement(observe, page);
  await openFoundation(observe, page);
  await observe("editor", () => outputText(page, 'editor'), {reference:foundation});
  await observe.locator("#rules");
  await observe.locator("#execute");
  const edited = withEmit(foundation + readSource('inputs/foundation/identifier_edit.tower'));
  await setSource(page, edited);
  await observe.locator("#status");
  await page.getByRole('tab', { name: 'Active grammar' }).click();
  await observe.locator("#rules");
  await page.screenshot({ path: `../build/playground-foundation-${info.project.name}.png` });
  await selectDocument(page, 'increment.tower');
  await setSource(page, readSource('inputs/foundation/emit_player.tower'));
  await expectOutput(observe, page);
  await observe("#editor .tw-keyword", page.locator('#editor .tw-keyword').filter({ hasText: /^emit$/ }));
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("savedProject.builtins.foundation", async () => (await savedProject(page)).builtins.foundation, {reference:edited});
  await page.reload();
  await expectOutput(observe, page);
  await openFoundation(observe, page);
  await observe.locator("#rules");
  await observe("editor", () => outputText(page, 'editor'), {reference:edited});
  await page.locator('#restore').click();
  await observe("editor", () => outputText(page, 'editor'), {reference:foundation});
  await observe.locator("#status");
  await selectDocument(page, 'increment.tower');
  await observe.locator("#status");
  await setSource(page, readSource('../../../scaffolding/tests/bedrock_cases/inputs/keyword_pinned.tower'));
  await expectOutput(observe, page);
});

test('source and foundation keep independent undo histories', async ({observations, page, request }) => {
  const observe = observations("foundation_undo", page);
  const foundation = await (await request.get('/foundation.tower')).text();
  await openIncrement(observe, page);
  await setSource(page, readSource('../../../scaffolding/tests/forward_inputs/pinned.tower'));
  await openFoundation(observe, page);
  await setSource(page, withEmit(foundation));
  await observe.locator("#status");
  await selectDocument(page, 'increment.tower');
  await setSource(page, readSource('inputs/foundation/emit_43.tower'));
  await expectOutput(observe, page);
  await page.getByRole('textbox', { name: 'Tower source' }).press('ControlOrMeta+z');
  await observe("editor", () => outputText(page, 'editor'), {reference:readSource('../../../scaffolding/tests/forward_inputs/pinned.tower')});
  await openFoundation(observe, page);
  await observe.locator("#rules");
  await page.locator('#editor').click({ position: { x: 80, y: 20 } });
  await page.getByRole('textbox', { name: 'Tower source' }).press('ControlOrMeta+z');
  await observe("editor", () => outputText(page, 'editor'), {reference:foundation});
  await observe.locator("#rules");
  await observe.locator("#rules");
  await selectDocument(page, 'increment.tower');
  await expectOutput(observe, page);
});

test('invalid foundation stays editable and cannot silently run with stale definitions', async ({observations, page, request }) => {
  const observe = observations("foundation_invalid", page);
  const foundation = await (await request.get('/foundation.tower')).text();
  await openIncrement(observe, page);
  await setSource(page, readSource('inputs/foundation/print_9.tower'));
  await expectOutput(observe, page);
  await openFoundation(observe, page);
  const broken = foundation + readSource('inputs/foundation/broken_token_edit.tower');
  await setSource(page, broken);
  await observe.locator(".tw-inline-error-message");
  await selectDocument(page, 'increment.tower');
  await observe.locator("#diagnostic");
  for (const id of ['execution-output', 'fast-output', 'llvm-output'])
    await observe("runner output", page.locator('#' + id));
  await openFoundation(observe, page);
  await observe("editor", () => outputText(page, 'editor'), {reference:broken});
  await page.locator('#restore').click();
  await observe("editor", () => outputText(page, 'editor'), {reference:foundation});
  await observe.locator("#status");
  await selectDocument(page, 'increment.tower');
  await expectOutput(observe, page);
});

test('a backend mismatch is reported automatically and does not survive an edit', async ({observations, page }) => {
  const observe = observations("foundation_mismatch", page);
  // The isolation service worker can fetch this script on the page's behalf.
  await page.context().route('**/execution-worker.js', async route => {
    const response = await route.fetch();
    const script = await response.text();
    await route.fulfill({ response, body: script + `\nconst send = self.postMessage.bind(self); self.restoreTestOutput = () => { self.postMessage = send; }; self.postMessage = data => { if (data.backend === 'llvm' && data.result?.status === 'done') data.result.output += 'mismatch'; send(data); };` });
  });
  await page.goto('/'); await observe.locator("#status");
  await setSource(page, readSource('../../../scaffolding/tests/forward_inputs/pinned.tower'));
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await page.context().unroute('**/execution-worker.js');
  for (const worker of page.workers()) if (worker.url().includes('execution-worker')) await worker.evaluate(() => self.restoreTestOutput());
  await setSource(page, readSource('inputs/shared/foundation_print_43.tower'));
  await expectOutput(observe, page);
});
