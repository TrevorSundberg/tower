import {readSource} from './read_source.mjs';
import { outputText } from './output-text.mjs';
import {selectDocument, downloadedProject, setSource, savedProject, renameBedrockKeyword} from './project-helpers.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';
async function downloadSource(page, filename) {
  const pending = page.waitForEvent('download');
  await page.getByRole('button', {name:'Save',exact:true}).click();
  const download = await pending;
  return (await downloadedProject(download)).builtins[filename.replace('.tower','')];
}
test.beforeEach(async ({page}) => {
  await page.goto('/'); await waitForPlaygroundReady(page);
});
test('Bedrock and Foundation show their own source and distinguish syntax from execution', async ({observations, page,request}, info) => {
  const observe = observations("bedrock_source", page);
  const bedrock = await (await request.get('/bedrock.tower')).text();
  const foundation = await (await request.get('/foundation.tower')).text();
  await observe("#file-tree button", page.locator('#file-tree button').filter({has:page.locator('.builtin-badge')}));
  await selectDocument(page, 'bedrock.tower');
  await observe.locator("#filename");
  await observe.locator("#status");
  await observe.locator("#execution-status");
  await observe.locator("#execution-panel");
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe.locator("#tree");
  await observe.locator("#execute");
  await observe("downloadSource", await downloadSource(page, 'bedrock.tower'), {reference:bedrock});
  await page.screenshot({path:'../build/playground-bedrock-'+info.project.name+'.png'});
  await observe("document.documentElement.scrollWidth", await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth && document.documentElement.scrollHeight <= innerHeight));
  await selectDocument(page, 'foreach.tower');
  await setSource(page, readSource('../../../scaffolding/tests/forward_inputs/pinned.tower'));
  const foundationFile = page.locator('#file-tree button[data-path=".tower/foundation.tower"]');
  await foundationFile.click();
  await observe.locator("#filename");
  await observe.locator("#status");
  await observe.locator("#execution-panel");
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe("downloadSource", await downloadSource(page, 'foundation.tower'), {reference:foundation});
  await observe.locator("#tree");
  await observe.locator("#tree");
  await page.locator('#execute').click();
  await observe.locator("#execution-status");
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await selectDocument(page, 'foreach.tower');
  await observe.locator("#execution-panel");
  await observe.locator("#execution-status");
  await observe("core-instructions", ()=>outputText(page,'core-instructions'));
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await selectDocument(page, 'bedrock.tower');
  await observe.locator("#execution-panel");
  for (const id of ['core-instructions','llvm-before','llvm-after','execution-output','llvm-output'])
    await observe("syntax-only pane", ()=>['core-instructions','llvm-before','llvm-after'].includes(id) ? outputText(page,id) : page.locator('#'+id).textContent());
});
async function openIncrement(observe, page) {
  await page.locator('#project-kind').selectOption('example:increment');
  await observe.locator("#filename");
  await observe.locator("#file-tree [data-path=\".tower/foundation.tower\"]");
}
async function openFile(observe, page, path) {
  await page.locator(`#file-tree button[data-path="${path}"]`).click();
  await observe.locator("#filename", {reference:path.replace(/^\.tower\//, '')});
}
async function expectOutput(observe, page) {
  await observe.locator("#execution-status");
  for (const id of ['execution-output','fast-output','llvm-output'])
    await observe("runner output", page.locator('#' + id));
}
test('editing bedrock updates its next declarations and downstream modules while undo histories remain independent', async ({observations, page,request}) => {
  test.setTimeout(60000);
  const observe = observations("bedrock_downstream_undo", page); // Exercise the complete edit and undo sequence, including compiler loads.
  const bedrock = await (await request.get('/bedrock.tower')).text();
  const foundation = await (await request.get('/foundation.tower')).text();
  const syntax = await (await request.get('/foundation_syntax.tower')).text();
  await openIncrement(observe, page);
  await setSource(page, readSource('../../../scaffolding/tests/bedrock_cases/inputs/keyword_pinned.tower'));
  await expectOutput(observe, page);
  await openFile(observe, page, '.tower/bedrock.tower');
  const edited = renameBedrockKeyword(bedrock);
  await setSource(page, edited);
  await observe.locator("#status");
  await observe("downloadSource", await downloadSource(page, 'bedrock.tower'), {reference:edited});
  const declaration = page.locator('#rules .rule').filter({has:page.getByText('GrammarDeclaration', {exact:true})});
  await observe("code", declaration.locator('code'));

  await openFile(observe, page, '.tower/foundation.tower');
  await observe("editor", () => outputText(page, 'editor'), {reference:foundation});
  await observe.locator("#status");
  await observe.locator(".tw-inline-error-message");
  await openFile(observe, page, '.tower/foundation_syntax.tower');
  const adapted = syntax.replace(/^parse /gm, 'rule ');
  await setSource(page, adapted);
  await observe.locator("#status");
  await openFile(observe, page, '.tower/foundation.tower');
  await observe.locator("#status");
  await openFile(observe, page, 'increment.tower');
  await setSource(page,readSource('inputs/bedrock/show_statement.tower'));
  await observe.locator("#status");
  await expectOutput(observe, page);

  await openFile(observe, page, '.tower/bedrock.tower');
  await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+z');
  await observe("downloadSource", await downloadSource(page, 'bedrock.tower'), {reference:bedrock});
  await openFile(observe, page, '.tower/foundation.tower');
  await observe.locator("#status");
  await observe.locator(".tw-inline-error-message");
  await openFile(observe, page, '.tower/foundation_syntax.tower');
  await observe("editor", () => outputText(page, 'editor'), {reference:adapted});
  await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+z');
  await observe("editor", () => outputText(page, 'editor'), {reference:syntax});
  await openFile(observe, page, '.tower/foundation.tower');
  await observe.locator("#status");
  await openFile(observe, page, 'increment.tower');
  await observe.locator("#status");
  await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+z');
  await expectOutput(observe, page);
});

test('one bedrock whitespace and identifier definition drives foundation and both execution workers', async ({observations, page,request}, info) => {
  const observe = observations("bedrock_whitespace", page);
  const bedrock = await (await request.get('/bedrock.tower')).text();
  const foundation = await (await request.get('/foundation.tower')).text();
  await observe("foundation", foundation);
  await openIncrement(observe, page);
  await openFile(observe, page, '.tower/bedrock.tower');
  const edited = bedrock.replace('[ \\t\\r\\n]+', '[ ~\\t\\r\\n]+').replace('[A-Za-z0-9_]*', '[A-Za-z0-9_-]*');
  await setSource(page, edited);
  await observe.locator("#status");
  await openFile(observe, page, 'increment.tower');
  await setSource(page, readSource('inputs/bedrock/tilde_whitespace.tower'));
  await expectOutput(observe, page);
  await openFile(observe, page, '.tower/foundation.tower');
  await observe.locator("#status");
  await observe("downloadSource", await downloadSource(page, 'foundation.tower'), {reference:foundation});
  await page.getByRole('tab', { name: 'Active grammar' }).click();
  await observe.locator("#rules");
  await observe.locator("#token-rules");
  await observe.locator("#token-rules");
  await page.screenshot({path:'../build/playground-shared-foundation-'+info.project.name+'.png'});
});

test('invalid bedrock stays editable, persists and restores without damaging foundation', async ({observations, page,request}) => {
  const observe = observations("bedrock_recovery", page);
  const bedrock = await (await request.get('/bedrock.tower')).text();
  const foundation = await (await request.get('/foundation.tower')).text();
  const guest = readSource('inputs/bedrock/print_29.tower');
  const broken = bedrock.replace("parse Attribute = '[' $name:", "parse Attribute = '[' $wrong:");
  const diagnostic = "Malformed bedrock tree: missing capture 'name'";
  await openIncrement(observe, page);
  await setSource(page, guest);
  await expectOutput(observe, page);
  await openFile(observe, page, '.tower/bedrock.tower');
  await setSource(page, broken);
  await page.locator('#editor-error').click();
  await observe.locator(".tw-inline-error-message");
  await openFile(observe, page, 'increment.tower');
  await observe.locator("#error-message", {reference:'bedrock.tower: ' + diagnostic});
  for (const id of ['execution-output','fast-output','llvm-output']) await observe("runner output", page.locator('#'+id));
  await observe("savedProject.active", async () => (await savedProject(page)).active);
  await page.reload({waitUntil:'commit'});
  await observe.locator("#error-message", {reference:'bedrock.tower: ' + diagnostic});
  for (const id of ['execution-output','fast-output','llvm-output']) await observe("runner output", page.locator('#'+id));
  const saved = await savedProject(page);
  await observe("saved.builtins.bedrock", saved.builtins.bedrock, {reference:broken});
  await observe("saved.builtins.foundation", saved.builtins.foundation, {reference:foundation});
  await observe("saved.files", saved.files, {reference:[{path:'increment.tower',text:guest}]});
  await openFile(observe, page, '.tower/bedrock.tower');
  await observe("editor", () => outputText(page, 'editor'), {reference:broken});
  await page.locator('#editor-error').click();
  await observe.locator(".tw-inline-error-message");
  await page.getByRole('button',{name:'Restore',exact:true}).click();
  await observe("editor", () => outputText(page, 'editor'), {reference:bedrock});
  await observe.locator("#status");
  await openFile(observe, page, '.tower/foundation.tower');
  await observe.locator("#status");
  await openFile(observe, page, 'increment.tower');
  await expectOutput(observe, page);
});

test('Identifier edits immediately affect following declarations in every document', async ({observations, page,request}, info) => {
  const observe = observations("bedrock_identifier", page);
  await openIncrement(observe, page);
  for (const path of ['.tower/bedrock.tower', '.tower/foundation.tower', 'increment.tower']) {
    await openFile(observe, page, path);
    const filename = path.replace(/^\.tower\//, '');
    const original = await (await request.get('/' + filename)).text();
    const isBedrock = filename === 'bedrock.tower';
    const source = isBedrock ? original.replace('[A-Za-z_][A-Za-z0-9_]*', 'ffff[A-Za-z_][A-Za-z0-9_]*')
      : filename === 'foundation.tower' ? original + readSource('inputs/bedrock/identifier_edit.tower')
      : readSource('inputs/bedrock/identifier_guest.tower');
    await setSource(page, source);
    await observe.locator("#status");
    await page.locator('#editor-error').click();
    await observe.locator(".tw-inline-error-message");
    // Bedrock's next declaration starts with the attribute [string]. The
    // other documents first use the changed Identifier for the name String.
    const marker = isBedrock ? '[string] token String' : 'token String =';
    const start = source.lastIndexOf(marker);
    await observe("start", start);
    const offset = start + (isBedrock ? '['.length : 'token '.length);
    const lines = source.slice(0, offset).split('\n');
    await observe.locator(".tw-inline-error-heading", {reference:`Error${filename}:${lines.length}:${lines.at(-1).length + 1}`});
    await observe.locator("#execution-panel");
    if (isBedrock) await page.screenshot({path:'../build/playground-bedrock-identifier-'+info.project.name+'.png'});
    await page.getByRole('button',{name:'Restore',exact:true}).click();
    await observe("editor", () => outputText(page, 'editor'), {reference:original});
    await observe.locator("#status");
  }
});
