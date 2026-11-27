import {readSource} from './read_source.mjs';
import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {outputText} from './output-text.mjs';
import {newProject} from '../../src/projects.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {savedProject, downloadedProject} from './project-helpers.mjs';
async function edit(page,text) {
  const editor = page.getByRole('textbox',{name:'Tower source'});
  await editor.click(); await editor.press('ControlOrMeta+a'); await page.keyboard.insertText(text);
}
async function prompt(page,button,text) { page.once('dialog', d => d.accept(text)); await page.locator(button).click(); }
test.beforeEach(async({page}) => {
  await page.goto('/'); await waitForPlaygroundReady(page);
  await page.locator('#auto-execute').uncheck();
});
async function expectSavedFiles(observe, page, active, files) {
  await observe.locator("#filename", {reference:active});
  await observe.locator("#project-storage");
  const project = await savedProject(page);
  await observe("editor", await outputText(page, 'editor'), {reference:files.find(file => file.path === active).text});
  await observe("project.active", project.active, {reference:active});
  await observe("project.files", project.files, {reference:files});
  return project;
}
async function observeLibraries(observe, page) {
  const badges = page.locator('#file-tree .builtin-badge');
  await observe("library badges", badges);
  const entries = page.locator('#file-tree button').filter({has:page.locator('.builtin-badge')});
  await observe("library paths", () => entries.evaluateAll(buttons => buttons.map(button => button.dataset.path)));
}
async function executeProject(observe, page) {
  await page.locator('#execute').click();
  await observe.locator("#execution-status");
  for (const id of ['execution-output', 'fast-output', 'llvm-output'])
    await observe("runner output", page.locator('#' + id));
}
test('projects own folders, built-ins, undo, links and execution state',async({observations, page,request},info) => {
  const observe = observations("projects_switching", page);
  await observe.locator("#example-kind");
  await observe.locator("#project-kind option");
  await observe.locator("#project-kind option[value=\"example:match\"]");
  await observe.locator("#project-kind option[value=\"example:collections\"]");
  const lesson = {path:'foreach.tower', text:await (await request.get('/foreach.tower')).text()};
  await expectSavedFiles(observe, page, lesson.path, [lesson]);
  await observeLibraries(observe, page);
  const editedLesson = {...lesson, text:readSource('inputs/projects/edited_lesson.tower')};
  await edit(page, editedLesson.text);
  await expectSavedFiles(observe, page, lesson.path, [editedLesson]);
  await observeLibraries(observe, page);
  const movedLesson = {...editedLesson, path:'lessons/foreach.tower'};
  await prompt(page, '#rename-file', movedLesson.path);
  await expectSavedFiles(observe, page, movedLesson.path, [movedLesson]);
  await observeLibraries(observe, page);
  await executeProject(observe, page);
  const editor = page.getByRole('textbox', {name:'Tower source'});
  await editor.press('ControlOrMeta+z');
  await expectSavedFiles(observe, page, movedLesson.path, [{...lesson, path:movedLesson.path}]);
  await prompt(page, '#rename-file', lesson.path);
  await expectSavedFiles(observe, page, lesson.path, [lesson]);
  await observeLibraries(observe, page);

  const main = {path:'main.tower', text:readSource('inputs/projects/ocean/main.tower')};
  const math = {path:'src/math.tower', text:readSource('inputs/projects/ocean/src/math.tower')};
  await prompt(page,'#new-project','Ocean');
  await edit(page,main.text);
  await prompt(page,'#new-file',math.path);
  await edit(page,math.text);
  await expectSavedFiles(observe, page, math.path, [main, math]);
  await executeProject(observe, page);

  const bedrock = await (await request.get('/bedrock.tower')).text();
  const customBedrock = '// Ocean built-in\n' + bedrock;
  await edit(page, readSource('inputs/projects/ocean/src/edited_math.tower'));
  await page.locator('[data-path=".tower/bedrock.tower"]').click();
  await edit(page, customBedrock);
  await page.locator('[data-path="src/math.tower"]').click();
  await editor.press('ControlOrMeta+z');
  const ocean = await expectSavedFiles(observe, page, math.path, [main, math]);
  await observe("ocean.builtins.bedrock", ocean.builtins.bedrock, {reference:customBedrock});
  await page.locator('[data-path=".tower/bedrock.tower"]').click();

  // A valid empty archive lets the same link input accompany a real guest run.
  const archive = Buffer.from('!<arch>\n');
  await page.locator('#link-input').setInputFiles({name:'ocean.a',mimeType:'application/octet-stream',buffer:archive});
  await observe.locator("#link-files");
  await page.locator('#project-kind').selectOption('example:execution');
  await page.locator('[data-path=".tower/bedrock.tower"]').click();
  await observe.locator("#project-storage");
  const execution = await savedProject(page);
  await observe("editor", await outputText(page, 'editor'), {reference:bedrock});
  await observe("execution.builtins.bedrock", execution.builtins.bedrock, {reference:bedrock});
  await observe("execution.links", execution.links);
  await observe.locator("#execution-output");
  await page.locator('#project-kind').selectOption(ocean.id);
  await observe.locator("#filename");
  await observe("editor", await outputText(page, 'editor'), {reference:customBedrock});
  await page.locator('[data-path="src/math.tower"]').click();
  await expectSavedFiles(observe, page, math.path, [main, math]);
  await page.reload();
  await observe.locator("#project-kind", {reference:ocean.id});
  const restored = await expectSavedFiles(observe, page, math.path, [main, math]);
  await observe("restored.builtins.bedrock", restored.builtins.bedrock, {reference:customBedrock});
  await observe("restored.links", restored.links, {reference:{'ocean.a':new Uint8Array(archive)}});
  await observe.locator("#link-files");
  await observe.locator("#file-tree details[data-path=\"src\"] button[aria-current=\"true\"]", {reference:math.path});
  await executeProject(observe, page);
  await page.screenshot({path:`../build/projects-${info.project.name}.png`});
  await observe("document.documentElement.scrollWidth", await page.evaluate(()=>document.documentElement.scrollWidth <= innerWidth));
});
test('whole project ZIP imports large files and exports every file and link input',async({observations, page}) => {
  const observe = observations("projects_archive", page);
  const builtins = {bedrock:await (await page.request.get('/bedrock.tower')).text(), foundation:await (await page.request.get('/foundation.tower')).text()};
  const project = newProject('Large',builtins,[{path:'main.tower',text:readSource('inputs/projects/large/main.tower')},{path:'assets/large.txt',text:'snow 雪\n'.repeat(900000)}]);
  project.links['sample.o'] = Uint8Array.of(1,2,255);
  await page.locator('#file').setInputFiles({name:'Large.zip',mimeType:'application/zip',buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await observe.locator("#project-kind option:checked");
  await observe.locator("#project-storage");
  await observe("1 in savedProject.files.text.length", (await savedProject(page)).files[1].text.length, {reference:project.files[1].text.length});
  await page.reload(); await observe.locator("#file-tree");
  const pending = page.waitForEvent('download'); await page.locator('#save').click();
  const download = await pending; await observe("suggestedFilename", download.suggestedFilename());
  const exported = await downloadedProject(download);
  await observe("exported.files", exported.files, {reference:project.files}); await observe("exported.links", exported.links, {reference:project.links});
});
test('switching projects cancels an infinite loop and discards stale output',async({observations, page}) => {
  const observe = observations("projects_cancel", page);
  await edit(page,readSource('inputs/projects/infinite_loop.tower')); await page.locator('#execute').click();
  await observe.locator("#execution-output");
  await page.locator('#project-kind').selectOption('example:execution');
  await observe.locator("#execution-output");
  await page.locator('#execute').click(); await observe.locator("#execution-output");
});
test('errors in another project file are named without marking the active source',async({observations, page}) => {
  const observe = observations("projects_cross_file_error", page);
  await prompt(page,'#new-project','Errors');
  await prompt(page,'#new-file','lib/bad.tower'); await edit(page,readSource('inputs/projects/diagnostics/lib/bad.tower'));
  await page.locator('[data-path="main.tower"]').click(); await edit(page,readSource('inputs/projects/diagnostics/main.tower')); await page.locator('#execute').click();
  await observe.locator("#error-message");
  await observe.locator(".tw-inline-error");
});
test('file moves, rename and delete persist, and invalid paths keep the project intact',async({observations, page}) => {
  const observe = observations("projects_file_operations", page);
  const main = {path:'main.tower', text:readSource('inputs/projects/rename/main.tower')};
  const second = {path:'src/second.tower', text:readSource('inputs/projects/rename/src/second.tower')};
  const renamed = {...second, path:'lib/second.tower'};
  await prompt(page,'#new-project','Files');
  await edit(page,main.text);
  await prompt(page,'#new-file',second.path);
  await edit(page,second.text);
  const files = await expectSavedFiles(observe, page, second.path, [main, second]);
  await executeProject(observe, page);
  await page.locator('#move-file-up').click();
  await expectSavedFiles(observe, page, second.path, [second, main]);
  await executeProject(observe, page);

  await prompt(page,'#rename-file',renamed.path);
  await expectSavedFiles(observe, page, renamed.path, [renamed, main]);
  await observe.locator("#status");
  await prompt(page,'#new-file','../escape.tower');
  await observe.locator("#error-message");
  await expectSavedFiles(observe, page, renamed.path, [renamed, main]);
  await page.reload();
  await observe.locator("#project-kind", {reference:files.id});
  await expectSavedFiles(observe, page, renamed.path, [renamed, main]);
  await executeProject(observe, page);

  await page.locator('[data-path="main.tower"]').click();
  await page.locator('#move-file-up').click();
  await expectSavedFiles(observe, page, main.path, [main, renamed]);
  await page.locator('#execute').click();
  await observe.locator("#execution-status");
  await observe.locator("#execution-error");
  await observe.locator("#execution-output");
  const repaired = {...main, text:readSource('inputs/projects/rename/repaired_main.tower')};
  await edit(page,repaired.text);
  await expectSavedFiles(observe, page, main.path, [repaired, renamed]);
  await executeProject(observe, page);

  const standalone = {...main, text:readSource('inputs/projects/rename/standalone.tower')};
  await edit(page,standalone.text);
  await page.locator('[data-path="lib/second.tower"]').click();
  page.once('dialog',d=>d.accept()); await page.locator('#delete-file').click();
  await expectSavedFiles(observe, page, main.path, [standalone]);
  await page.reload();
  await observe.locator("#project-kind", {reference:files.id});
  await expectSavedFiles(observe, page, main.path, [standalone]);
  await executeProject(observe, page);
});
test('pending link-file reads cannot leak into a different project',async({observations, page}) => {
  const observe = observations("projects_link_read", page);
  await page.evaluate(() => {
    const original = File.prototype.arrayBuffer;
    File.prototype.arrayBuffer = async function() { await new Promise(resolve=>window.releaseLink=resolve); return original.call(this); };
  });
  await page.locator('#link-input').setInputFiles({name:'sample.o',mimeType:'application/octet-stream',buffer:Buffer.from([1,2,3])});
  await page.locator('#project-kind').selectOption('example:execution');
  await page.evaluate(()=>window.releaseLink());
  await observe.locator("#link-files");
  await observe("savedProject.links", (await savedProject(page)).links);
});
test('storage errors are visible and project download remains available',async({observations, page}) => {
  const observe = observations("projects_storage_failure", page);
  await page.evaluate(() => { IDBObjectStore.prototype.put = function() { throw new DOMException('Storage full','QuotaExceededError'); }; });
  await edit(page,readSource('inputs/projects/storage_failure.tower'));
  await observe.locator("#project-storage");
  const pending = page.waitForEvent('download'); await page.locator('#save').click();
  await observe("0 in downloadedProject.files.text", (await downloadedProject(await pending)).files[0].text);
});

test('import-only entry executes its closure and updates after a dependency edit',async({observations, page}) => {
  const observe = observations("projects_import_closure", page);
  await prompt(page,'#new-project','Imports');
  await edit(page,readSource('inputs/projects/effects/main.tower'));
  await prompt(page,'#new-file','lib/effects.tower');
  await edit(page,readSource('inputs/projects/effects/lib/effects.tower'));
  await page.locator('#auto-execute').check();
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await edit(page,readSource('../module_resolution_cases/inputs/print_answer.tower'));
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await page.locator('[data-path="main.tower"]').click();
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
});

test('dotted imports share file identity and import names look different from keywords',async({observations, page}) => {
  const observe = observations("projects_dotted_import", page);
  await prompt(page,'#new-project','Dotted imports');
  await edit(page,readSource('inputs/projects/dotted/main.tower'));
  await prompt(page,'#new-file','math/answer.tower');
  await edit(page,readSource('inputs/projects/dotted/math/answer.tower'));
  await page.locator('#auto-execute').check();
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await page.locator('[data-path="main.tower"]').click();
  const source = page.locator('#editor .cm-content');
  await observe(".tw-identifier", source.locator('.tw-identifier').filter({hasText:/^tower$/}));
  // Both written imports retain highlighting even though the module runs once.
  await observe(".tw-identifier", source.locator('.tw-identifier').filter({hasText:/^math$/}));
  await observe(".tw-keyword", source.locator('.tw-keyword').filter({hasText:/^import$/}));
  await observe(".tw-keyword,.tw-rule", source.locator('.tw-keyword,.tw-rule').filter({hasText:/^(tower|math|answer)$/}));
  const colors = await source.evaluate(root => {
    const find = (selector,text) => [...root.querySelectorAll(selector)].find(el=>el.textContent===text);
    return [getComputedStyle(find('.tw-keyword','import')).color,getComputedStyle(find('.tw-identifier','tower')).color];
  });
  await observe("0 in colors", colors[0], {reference:colors[1]});
  await page.locator('[data-path="math/answer.tower"]').click();
  await edit(page,readSource('inputs/projects/dotted/math/edited_answer.tower'));
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
});

test('module aliases isolate names and dependency edits update both backends',async({observations, page}) => {
  const observe = observations("projects_aliases", page);
  await prompt(page,'#new-project','Module scopes');
  await edit(page,readSource('inputs/projects/aliases/main.tower'));
  await prompt(page,'#new-file','left/tools.tower');
  await edit(page,readSource('inputs/projects/aliases/left/tools.tower'));
  await prompt(page,'#new-file','right/tools.tower');
  await edit(page,readSource('inputs/projects/aliases/right/tools.tower'));
  await page.locator('#auto-execute').check();
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await page.locator('[data-path="main.tower"]').click();
  await observe("#editor .tw-keyword", page.locator('#editor .tw-keyword').filter({hasText:/^as$/}));
  await observe("#editor .tw-keyword,.tw-rule", page.locator('#editor .tw-keyword,.tw-rule').filter({hasText:/^(left|right)$/}));
  await page.locator('[data-path="left/tools.tower"]').click();
  await edit(page,readSource('inputs/projects/aliases/left/edited_tools.tower'));
  await observe.locator("#execution-output");
  await observe.locator("#llvm-output");
  await page.locator('[data-path="main.tower"]').click();
  await edit(page,readSource('inputs/projects/aliases/unqualified_main.tower'));
  await observe.locator("#execution-status");
  await observe.locator("#execution-error");
  await observe.locator("#execution-output");
});
