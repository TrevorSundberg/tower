import {readSource} from './read_source.mjs';
import {outputText} from './output-text.mjs';
import {selectDocument, savedProject, downloadedProject, revealDiagnostics} from './project-helpers.mjs';
import {test} from './tower_checks.mjs';
const legacy = readSource('../fixtures/foundation_legacy.tower');

async function seedLegacy(page, saved, baseline, source) {
  await page.addInitScript(({saved, baseline, source}) => {
    if (localStorage.getItem('legacy-upgrade-seeded')) return;
    localStorage.setItem('tower-playground-foundation-v1', saved);
    // Reproduce the old UI writing a new baseline beside the old document.
    localStorage.setItem('tower-playground-foundation-base-v1', baseline);
    localStorage.setItem('tower-playground-source-v1', source);
    localStorage.setItem('legacy-upgrade-seeded', '1');
  }, {saved, baseline, source});
}

test('the screenshot-era saved Foundation upgrades in the editor, persists and executes', async ({observations, page,request}, info) => {
  const observe = observations("foundation_upgrade_migration", page);
  const foundation = await (await request.get('/foundation.tower')).text();
  const source = readSource('../project_storage_cases/inputs/src/main.tower');
  await seedLegacy(page, legacy, foundation, source);
  await page.goto('/');
  await observe.locator("#filename");
  await observe.locator("#status");
  await observe("editor", () => outputText(page, 'editor'), {reference:source});
  const recovered = await savedProject(page);
  await observe("recovered.name", recovered.name);
  await observe("recovered.files", recovered.files, {reference:[{path:'scratch.tower', text:source}]});
  await observe("recovered.builtins.foundation", recovered.builtins.foundation, {reference:foundation});
  // Migration preserves the user's source. Import its executable grammar in the editor.
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await editor.press('ControlOrMeta+Home');
  await page.keyboard.insertText(readSource('../../../scaffolding/tests/struct_cases/browser/foundation_import.tower'));
  await revealDiagnostics(page);
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await selectDocument(page, 'foundation.tower');
  await observe.locator("#status");
  await observe.locator("#execution-panel");
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("editor", () => outputText(page, 'editor'), {reference:foundation});
  const downloadPromise = page.waitForEvent('download');
  await page.getByRole('button',{name:'Save',exact:true}).click();
  const saved = (await downloadedProject(await downloadPromise)).builtins.foundation;
  await observe("saved", saved, {reference:foundation});
  await observe("getItem", await page.evaluate(() => localStorage.getItem('tower-playground-foundation-v1')), {reference:legacy});
  await observe("savedProject.builtins.foundation", (await savedProject(page)).builtins.foundation, {reference:foundation});
  await page.screenshot({path:'../build/playground-foundation-upgraded-'+info.project.name+'.png'});
  await page.reload();
  await observe.locator("#filename");
  await observe.locator("#status");
  await observe("editor", () => outputText(page, 'editor'), {reference:foundation});
  await selectDocument(page, 'scratch.tower');
  await observe.locator("#execution-status");
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
});

test('migration preserves an unrecognized customized Foundation across reload', async ({observations, page, request}) => {
  const observe = observations("foundation_upgrade_custom", page);
  const foundation = await (await request.get('/foundation.tower')).text();
  const custom = '// My grammar\n' + foundation + readSource('inputs/foundation_upgrade/say_rule_edit.tower');
  await seedLegacy(page, custom, foundation, readSource('inputs/foundation_upgrade/say_17.tower'));
  await page.goto('/');
  for (const visit of ['initial', 'reload']) {
    if (visit === 'reload') await page.reload();
    await observe.locator("#execution-status");
    await observe.locator("#execution-output");
    await observe.locator("#llvm-output");
    await observe("savedProject.builtins.foundation", (await savedProject(page)).builtins.foundation, {reference:custom});
  }
  await selectDocument(page, 'foundation.tower');
  await observe("editor", () => outputText(page, 'editor'), {reference:custom});
});
