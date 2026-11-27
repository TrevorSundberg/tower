import {readSource} from './read_source.mjs';
import { outputText } from './output-text.mjs';
import {selectDocument, setSource} from './project-helpers.mjs';
import { test } from './tower_checks.mjs';
test('struct milestone executes automatically in both workers and round-trips visibly', async ({observations, page }, info) => {
  const observe = observations("structs_roundtrip", page);
  const errors = []; page.on('pageerror', error => errors.push(error.message));
  await page.goto('/'); await observe.locator("#status");
  await selectDocument(page, 'structs.tower');
  await observe.locator("#filename");
  async function expectStructResult() {
    await observe.locator("#execution-status");
    for (const id of ['execution-output', 'fast-output', 'llvm-output']) {
      await observe("runner output", page.locator('#' + id));
    }
  }
  await expectStructResult();
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("llvm-before", ()=>outputText(page,'llvm-before'));
  await observe("llvm-after", ()=>outputText(page,'llvm-after'));
  await page.screenshot({ path: `../build/playground-structs-${info.project.name}.png` });
  await observe("document.documentElement.scrollHeight", await page.evaluate(() => document.documentElement.scrollHeight <= innerHeight && document.documentElement.scrollWidth <= innerWidth));
  const canonical = await outputText(page,'core-instructions');
  await setSource(page, canonical);
  await observe("editor", await outputText(page,'editor'), {reference:canonical});
  await expectStructResult();
  await observe("core-instructions", await outputText(page,'core-instructions'), {reference:canonical});
  await observe("errors", errors);
});

test('field and pointer type mistakes are inline, compared, and recover on edits', async ({observations, page }, info) => {
  const observe = observations("structs_diagnostics", page);
  await page.goto('/'); await observe.locator("#status");
  await setSource(page, readSource('inputs/structs/wrong_field_type.tower'));
  await observe.locator("#execution-status");
  await observe.locator(".tw-inline-error-message");
  await page.locator('#editor-error').click();
  await page.locator('#editor').screenshot({ path: `../build/playground-struct-error-${info.project.name}.png` });
  await setSource(page, readSource('inputs/structs/missing_field.tower'));
  await observe.locator(".tw-inline-error-message");
  await setSource(page, readSource('inputs/structs/wrong_pointer.tower'));
  await observe.locator("#execution-status");
  await observe.locator(".tw-inline-error-message");
  await setSource(page, readSource('inputs/structs/repaired_pair.tower'));
  await observe.locator("#execution-status");
  await observe.locator(".tw-inline-error");
  await observe.locator("#llvm-output");
});

test('an untouched saved baseline upgrades while a customized foundation stays in use', async ({observations, page, request }) => {
  const observe = observations("structs_saved_baseline", page);
  await page.addInitScript(source => {
    if (!localStorage.getItem('foundation-upgrade-test')) {
      localStorage.setItem('tower-playground-foundation-v1', 'old bundled module');
      localStorage.setItem('tower-playground-foundation-base-v1', 'old bundled module');
      localStorage.removeItem('tower-project-migrated-v1');localStorage.setItem('tower-playground-source-v1', source);
      localStorage.setItem('foundation-upgrade-test', 'set');
    }
  }, readSource('inputs/structs/saved_struct.tower'));
  await page.goto('/');
  await observe.locator("#execution-status");
  await observe.locator("#llvm-output");
  const bundled = await (await request.get('/foundation.tower')).text();
  await page.evaluate(({bundled, recordRule, source}) => {
    localStorage.setItem('tower-playground-foundation-base-v1', bundled);
    localStorage.setItem('tower-playground-foundation-v1', bundled + recordRule);
    localStorage.removeItem('tower-project-migrated-v1');localStorage.setItem('tower-playground-source-v1', source);
    localStorage.removeItem('tower-playground-document-v1'); // Exercise legacy source migration.
  }, {bundled, recordRule: readSource('inputs/structs/record_rule_edit.tower'), source: readSource('inputs/structs/saved_record.tower')});
  // A pagehide persist would correctly save the open buffers; close this page
  // without navigating and test the stored revision in a new page instead.
  const reopened = await page.context().newPage(); await reopened.goto('/');
  await observe("#execution-status", reopened.locator('#execution-status'));
  await observe("#llvm-output", reopened.locator('#llvm-output'));
  await reopened.close();
});
