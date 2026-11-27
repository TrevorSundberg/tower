import {openDeploymentChecks} from './deployment_observations.mjs';
import {readFile, mkdir, writeFile} from 'node:fs/promises';
import {newProject} from '../src/projects.mjs';
import {exportProject} from '../src/project-archive.mjs';
import {targets} from '../src/targets.mjs';
import {selectDocument, savedProject, downloadedProject, revealDiagnostics} from '../tests/browser/project-helpers.mjs';
import {outputText} from '../tests/browser/output-text.mjs';
import {createHash} from 'node:crypto';
import {chromium, devices, expect} from '@playwright/test';

const base = new URL(process.argv[2] || 'http://127.0.0.1:4173/');
if (!base.pathname.endsWith('/')) throw new Error('Deployment URL must end in /');
const output = new URL('../../build/deployment-verification/', import.meta.url);
await mkdir(output, {recursive:true});
const digest = bytes => createHash('sha256').update(bytes).digest('hex');
// A fresh blob URL is installed in the same browser task as the completed pane.
async function waitForDownload(link, previous) {
  if (previous) await expect(link).not.toHaveAttribute('href',previous,compilerResponseDeadline);
  await eventually('output_ui', async () => ({phase:'blob', href:await link.getAttribute('href',compilerResponseDeadline) ?? ''}),
    compilerResponseDeadline.timeout);
}
const checkedTargets = page => page.locator('#target-options input:checked').evaluateAll(inputs => inputs.map(input => input.id));

// Completion runs asynchronous compiler work, like execution below.
// Its language-service deadline already exceeds Playwright's default five seconds.
const compilerResponseDeadline = {timeout:60000};
const report = {url:base.href, assets:[], browsers:[]};
const manifest = JSON.parse(await readFile(new URL('../dist/deployment-manifest.json', import.meta.url), 'utf8'));
// .nojekyll is a hosting marker; GitHub Pages does not serve dotfiles.
const assets = ['deployment-manifest.json', ...Object.keys(manifest.assets).filter(name => name !== '.nojekyll')];
const observations = [];
for (const name of assets) {
  const response = await fetch(new URL(name, base));
  const remote = Buffer.from(await response.arrayBuffer());
  const local = await readFile(new URL('../dist/' + name, import.meta.url));
  const served = digest(remote);
  observations.push({name,status:response.status,mime:response.headers.get('content-type'),
    local:digest(local), manifest:manifest.assets[name], served});
  report.assets.push({name,bytes:remote.length,sha256:served});
}
const checks = await openDeploymentChecks();
async function eventually(group, observe, timeout = 5000) {
  let snapshot;
  await expect(async () => {
    snapshot = await observe();
    checks.run(group, snapshot);
  }).toPass({timeout});
  return snapshot;
}
// Snapshot strict locator text without adding a second locator timeout to the polling deadline.
async function textOf(locator) {
  const values = await locator.allTextContents();
  if (values.length !== 1) throw new Error('Expected one '+locator+', found '+values.length);
  return values[0];
}
function analysisComplete(page, timeout = 5000) {
  return eventually('status', async () => ({phase:'analysis-complete', status:await textOf(page.locator('#status'))}), timeout);
}
function runReady(page, phase = 'run-matched') {
  return eventually('status', async () => ({phase, status:await textOf(page.locator('#execution-status'))}), compilerResponseDeadline.timeout);
}
let browser;
try {
  checks.run('assets', {assets:observations});
  console.log(`All ${assets.length} deployed assets match the local build.`);
  const builtinNames = JSON.parse(await readFile(new URL('../dist/builtins.json', import.meta.url), 'utf8'));
  const builtins = Object.fromEntries(await Promise.all(builtinNames.map(async name =>
    [name, await readFile(new URL('../dist/' + name + '.tower', import.meta.url), 'utf8')])));
  const {foundation, bedrock} = builtins;
  const legacy = await readFile(new URL('../tests/fixtures/foundation_legacy.tower', import.meta.url), 'utf8');
  const fixture = path => readFile(new URL('../tests/fixtures/deployment/'+path, import.meta.url), 'utf8');
  const program = await fixture('forward_bindings.tower');
  browser = await chromium.launch();
  for (const [name, options] of [
    ['desktop',{...devices['Desktop Chrome'],viewport:{width:1440,height:1000}}],
    ['mobile',{...devices['Pixel 7'],viewport:{width:393,height:851}}],
  ]) {
    const context = await browser.newContext(options);
    const page = await context.newPage();
    const errors = [];
    page.on('pageerror', error => errors.push(error.message));
    await context.addInitScript(({foundation,legacy,program}) => {
      if (localStorage.getItem('deployment-check')) return;
      localStorage.setItem('tower-playground-foundation-v1', legacy);
      localStorage.setItem('tower-playground-foundation-base-v1', foundation);
      localStorage.setItem('tower-playground-source-v1', program);
      localStorage.setItem('tower-build-targets-v3', JSON.stringify({wasm:true}));
      localStorage.setItem('deployment-check', '1');
    }, {foundation,legacy,program});
    await page.goto(base.href);
    await runReady(page, 'run-finished');
    const guestOutput = () => page.locator('#execution-output').textContent();
    const example = async name => ({example:name, output:await guestOutput(), llvm:await page.locator('#llvm-output').textContent(),
      core:await outputText(page,'core-instructions')});
    const startup = await eventually('execution', async () => ({...await example('startup'), fast:await page.locator('#fast-output').textContent()}));
    await page.locator('#build-targets summary').click();
    const cSelected = await page.locator('#target-c').isChecked();
    await page.locator('#optimize').uncheck();
    await page.locator('#target-c').check();
    const cLink = page.locator('#c-download'), rokuLink = page.locator('#roku-download');
    await waitForDownload(cLink);
    const highlighted = pane => eventually('output_ui', async () => ({phase:'keyword', pane,
      visible:await page.locator('#'+pane+' .tw-keyword').first().isVisible()}));
    await highlighted('c-disassembly');
    const rawPane = await outputText(page,'c-disassembly');
    const rawURL = await cLink.getAttribute('href');
    const panes = await page.locator('.execution-column').evaluateAll(nodes=>nodes.map(node=>node.id));
    const cDownload=page.waitForEvent('download'); await page.locator('#c-download').click();
    const cArtifact = await cDownload, rawBytes = await readFile(await cArtifact.path());
    await writeFile(new URL(name+'-c-raw.c',output),rawBytes);
    const rawC = new TextDecoder('utf-8',{fatal:true,ignoreBOM:true}).decode(rawBytes);
    await page.screenshot({path:new URL(name+'-c-source.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await page.locator('#build-targets summary').click();
    await page.locator('#optimize').check();
    await waitForDownload(cLink, rawURL);
    const optimizedC = await cLink.evaluate(link=>fetch(link.href).then(response=>response.text()));
    const optimizedPane = await outputText(page,'c-disassembly');
    await writeFile(new URL(name+'-c-optimized.c',output),optimizedC);
    await page.locator('#target-roku').check();
    await waitForDownload(rokuLink);
    const rokuSource = await rokuLink.evaluate(link=>fetch(link.href).then(response=>response.text()));
    const previousC = await cLink.getAttribute('href'), previousRoku = await rokuLink.getAttribute('href');
    await writeFile(new URL(name+'-roku.brs',output),rokuSource);
    await page.locator('#preserve-comments').uncheck();
    await waitForDownload(cLink, previousC);
    await waitForDownload(rokuLink, previousRoku);
    const source = {cSelected, panes, cName:cArtifact.suggestedFilename(), rawC, rawPane, optimizedC,
      optimizedPane, rokuSource, strippedC:await outputText(page,'c-disassembly'),
      strippedRoku:await outputText(page,'roku-disassembly')};
    // The Foundation pane is published by an independent backend.
    await eventually('source', async () => ({...source, strippedFoundation:await outputText(page,'core-instructions')}));
    await page.locator('#preserve-comments').check();
    await page.locator('#target-c').uncheck();
    await page.locator('#target-roku').uncheck();
    await page.locator('#build-targets summary').click();
    await runReady(page, 'run-finished');
    const bytecodeDownload = page.waitForEvent('download'); await page.locator('#fast-download').click();
    const bytecodeArtifact = await bytecodeDownload;
    const bytes = await readFile(await bytecodeArtifact.path());
    await eventually('bytecode', async () => ({filename:bytecodeArtifact.suggestedFilename(), bytes,
      fast:await outputText(page,'fast-disassembly'), before:await outputText(page,'llvm-before'), after:await outputText(page,'llvm-after')}));
    await page.screenshot({path:new URL(name+'-execution.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    const documentView = (phase, read) => eventually('documents', async () => ({phase, ...await read()}));
    const analysisStatus = () => textOf(page.locator('#status'));
    const executionStatus = () => textOf(page.locator('#execution-status'));
    const panelVisible = () => page.locator('#execution-panel').isVisible();
    const filename = () => page.locator('#filename').innerText({timeout:5000});
    const grammarView = async () => ({status:await analysisStatus(), panelVisible:await panelVisible(),
      instructions:await outputText(page,'core-instructions')});
    await documentView('files', async () => ({exampleSelectors:await page.locator('#example-kind').count(),
      bedrockVisible:await page.locator('#file-tree button[data-path=".tower/bedrock.tower"]').isVisible(),
      foundationVisible:await page.locator('#file-tree button[data-path=".tower/foundation.tower"]').isVisible()}));
    await selectDocument(page, 'foundation.tower');
    await documentView('foundation', async () => ({...await grammarView(),
      source:await textOf(page.getByRole('textbox',{name:'Tower source'}))}));
    const downloadPromise = page.waitForEvent('download');
    await page.getByRole('button',{name:'Save',exact:true}).click();
    const saved = await downloadedProject(await downloadPromise);
    const storedLegacy = await page.evaluate(()=>localStorage.getItem('tower-playground-foundation-v1'));
    await page.screenshot({path:new URL(name+'-foundation.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await selectDocument(page, 'bedrock.tower');
    await documentView('bedrock', async () => ({...await grammarView(), tree:await textOf(page.locator('#tree'))}));
    const viewport = await page.evaluate(()=>({scrollWidth:document.documentElement.scrollWidth,
      scrollHeight:document.documentElement.scrollHeight, innerWidth, innerHeight}));
    await page.locator('#editor').click({position:{x:80,y:20}});
    await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+a');
    await page.keyboard.insertText(bedrock.replace('[A-Za-z_][A-Za-z0-9_]*', 'ffff[A-Za-z_][A-Za-z0-9_]*'));
    await revealDiagnostics(page);
    await eventually('status', async () => ({phase:'analysis-stopped', status:await analysisStatus()}));
    await page.locator('#editor-error').click();
    const diagnostic = async phase => ({phase, message:await page.locator('.tw-inline-error-message').textContent({timeout:5000})});
    await eventually('diagnostics', async () => ({...await diagnostic('bedrock'),
      outline:await page.locator('.has-bubble-outline').isVisible()}));
    const heading = async () => ({filename:await filename(), heading:await textOf(page.locator('.tw-inline-error-heading'))});
    await eventually('heading', async () => ({phase:'bedrock', bedrock, ...await heading()}));
    await page.screenshot({path:new URL(name+'-bedrock-identifier.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await page.getByRole('button',{name:'Restore',exact:true}).click();
    await analysisComplete(page);
    await page.reload();
    await documentView('bedrock-reload', async () => ({filename:await filename(), status:await analysisStatus(), panelVisible:await panelVisible()}));
    const reloadedFoundation = (await savedProject(page)).builtins.foundation;
    await selectDocument(page, 'foreach.tower');
    await analysisComplete(page, compilerResponseDeadline.timeout);
    await documentView('foreach', async () => ({exampleButtons:await page.getByRole('button',{name:'Example',exact:true}).count()}));
    await page.locator('#editor').click({position:{x:80,y:20}});
    await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+a');
    await page.keyboard.insertText("parse Statement = '';\n");
    await revealDiagnostics(page);
    const rangeDiagnostic = phase => eventually('diagnostics', async () => ({...await diagnostic(phase),
      range:await page.locator('.tw-error-range').textContent({timeout:5000})}));
    await rangeDiagnostic('empty');
    await page.screenshot({path:new URL(name+'-empty-literal.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await page.locator('#editor').click({position:{x:80,y:20}});
    await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+a');
    await page.keyboard.insertText('import foundation;\nprint(42)\nvar answer: i32;');
    await revealDiagnostics(page);
    await eventually('diagnostics', async () => ({...await diagnostic('missing'), points:await page.locator('.tw-error-point').count()}));
    await eventually('heading', async () => ({phase:'semicolon', ...await heading()}));
    await page.screenshot({path:new URL(name+'-missing-semicolon.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await page.getByRole('button',{name:'Restore',exact:true}).click();
    await documentView('foreach-restored', async () => ({status:await analysisStatus(), execution:await executionStatus(),
      messages:await page.locator('.tw-inline-error-message').count()}));
    await page.locator('#editor').click({position:{x:80,y:20}});
    await page.getByRole('textbox',{name:'Tower source'}).press('ControlOrMeta+a');
    await page.keyboard.insertText('import foundation; var alias: i32*;;');
    await revealDiagnostics(page);
    await rangeDiagnostic('extra');
    await page.screenshot({path:new URL(name+'-extra-semicolon.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await selectDocument(page, 'increment.tower');
    await runReady(page);
    const increment = await eventually('execution', async () => ({...await example('increment'), optimized:await outputText(page,'llvm-after'),
      errors:await page.locator('.tw-inline-error').count()}));
    await page.screenshot({path:new URL(name+'-increment.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await selectDocument(page, 'inference.tower');
    await runReady(page);
    await eventually('execution', () => example('inference'));
    await page.screenshot({path:new URL(name+'-inference.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await selectDocument(page, 'templates.tower');
    await runReady(page);
    await eventually('execution', () => example('templates'), compilerResponseDeadline.timeout);
    await page.screenshot({path:new URL(name+'-templates.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await selectDocument(page, 'execution.tower');
    await runReady(page);
    await page.reload();
    await documentView('execution-reload', async () => ({filename:await filename()}));
    await eventually('documents', async () => ({phase:'execution-output', output:await guestOutput(), status:await executionStatus()}),
      compilerResponseDeadline.timeout);
    await selectDocument(page, 'memory.tower');
    await runReady(page);
    await page.locator('#execute').click();
    await runReady(page);
    await eventually('cached_load', async () => ({
      tower:await textOf(page.locator('#timings [data-label="Tower load"]')),
      llvm:await textOf(page.locator('#timings [data-label="LLVM load"]')),
    }));
    const paths = ['main.tower', 'lib/answer.tower', 'other/answer.tower', 'assets/notes.txt'];
    const project = newProject('Deployment project', builtins, await Promise.all(paths.map(async path =>
      ({path, text:await fixture('project/'+path)}))));
    await page.locator('#file').setInputFiles({name:'deployment.zip',mimeType:'application/zip',buffer:Buffer.from(await exportProject(project).arrayBuffer())});
    // Import hydrates asynchronously; the previous project's completed status
    // can remain visible until the new project starts compiling.
    const projectSelected = timeout => eventually('project', async () => ({phase:'selected',
      selected:await textOf(page.locator('#project-kind option:checked'))}), timeout);
    await projectSelected(compilerResponseDeadline.timeout);
    await eventually('project', async () => ({phase:'imported', output:await guestOutput(), status:await executionStatus()}),
      compilerResponseDeadline.timeout);
    await eventually('project', async () => ({phase:'saved', storage:await textOf(page.locator('#project-storage'))}));
    await eventually('highlighting', async () => ({
      identifiers:await page.locator('#editor .tw-identifier').allTextContents(),
      keywords:await page.locator('#editor .tw-keyword').allTextContents(),
      reserved:await page.locator('#editor .tw-keyword,#editor .tw-rule').allTextContents(),
    }));
    await page.reload();
    await projectSelected();
    await runReady(page);
    const stored = (await savedProject(page)).files;
    const projectDownload = page.waitForEvent('download');
    await page.locator('#save').click();
    checks.run('persistence', {foundation, legacy, savedFoundation:saved.builtins.foundation, storedLegacy,
      reloadedFoundation, original:project.files, stored, downloaded:(await downloadedProject(await projectDownload)).files});
    await selectDocument(page,'memory.tower');
    await runReady(page);
    await page.locator('#auto-execute').uncheck();
    await page.locator('#build-targets summary').click();
    await page.locator('#target-wasm').uncheck();
    for (const key of Object.keys(targets).filter(key=>key!=='wasm')) await page.locator('#target-'+key).check();
    await page.locator('#build-targets summary').click();
    await page.locator('#auto-execute').check();
    await eventually('output_ui', async () => ({phase:'native-download', links:await page.locator('#mac-arm-downloads a').count()}), 120000);
    const nativeTargets = Object.entries(targets).filter(([key]) => key !== 'wasm');
    await eventually('native', async () => ({output:await guestOutput(), wasmVisible:await page.locator('#wasm-column').isVisible(),
      panes:await Promise.all(nativeTargets.map(async ([key, target]) => ({label:target.label,
        assembly:await outputText(page,key+'-disassembly'), heading:await page.locator('#'+key+'-column h2').textContent()})))}));
    const widths=await page.locator('.execution-column:visible').evaluateAll(items=>items.map(x=>x.getBoundingClientRect().width));
    for(const [key,target] of nativeTargets){
      await page.locator('#'+key+'-disassembly').scrollIntoViewIfNeeded();
      await highlighted(key+'-disassembly');
      const download=page.waitForEvent('download');await page.locator('#'+key+'-downloads').getByRole('link',{name:target.label,exact:true}).click();
      await(await download).saveAs(new URL(name+'-'+key+'.'+target.extension,output).pathname.replace(/^\/([A-Za-z]:)/,'$1'));
    }
    await page.screenshot({path:new URL(name+'-native-targets.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await eventually('output_ui', async () => ({phase:'foundation-highlight', identifiers:await page.locator('#core-instructions .tw-identifier').count()}));
    await page.locator('#auto-execute').uncheck();
    const editor = page.locator('#editor .cm-content');
    await editor.focus(); await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText('import tower; pri'); await page.keyboard.press('Control+Space');
    await eventually('edit_actions', async () => ({phase:'offer',
      options:await page.locator('.cm-tooltip-autocomplete [role=option]:visible').allTextContents()}), compilerResponseDeadline.timeout);
    await page.keyboard.press('Tab');
    await eventually('edit_actions', async () => ({phase:'tab', lines:await editor.locator('.cm-line').allTextContents()}));
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText('import tower; struct Point { x: i32; y: i32; } var point: Point; point.');
    await page.keyboard.press('Control+Space');
    const optionsList = page.locator('.cm-tooltip-autocomplete [role=option]');
    const complete = (phase, locator = optionsList) => eventually('editor', async () =>
      ({phase, options:await locator.allTextContents()}), compilerResponseDeadline.timeout);
    await complete('fields');
    await page.screenshot({path:new URL(name+'-completion.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await page.keyboard.press('Escape');
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText('import tower; var value: i32 = 1; print(va');
    await page.keyboard.press('Control+Space');
    await complete('contextual');
    await page.screenshot({path:new URL(name+'-context-completion.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    await page.keyboard.press('Escape');
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText('import tower; var value: i32 = 1; var valid: bool = true; fn check(flag: bool): void {} check(va');
    await page.keyboard.press('Control+Space');
    await complete('typed');
    await page.keyboard.press('Escape');await page.keyboard.press('ControlOrMeta+a');
    // Selecting all reveals the preceding fixture's pending error. Start from
    // valid source to distinguish a new hidden error from that retained one.
    await page.keyboard.insertText('import foundation; print(42);');
    const typingState = async () => ({status:await analysisStatus(), errorVisible:await page.locator('#editor-error').isVisible()});
    await eventually('edit_actions', async () => ({phase:'valid', ...await typingState()}));
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText('import foundation; print(42)');
    await eventually('edit_actions', async () => ({phase:'deferred', ...await typingState(), errors:await page.locator('.tw-inline-error').count()}));
    await page.keyboard.press('ArrowLeft');
    await eventually('edit_actions', async () => ({phase:'revealed', message:await textOf(page.locator('.tw-inline-error-message'))}));
    await page.keyboard.press('ControlOrMeta+a');
    await page.keyboard.insertText('import tower; struct Point { instant:i32; } var point:Point; point');
    await page.keyboard.press('Escape');await page.waitForTimeout(200);
    await page.keyboard.press('.');
    await complete('dot', page.locator('.cm-completionLabel'));
    await page.locator('#project-kind').selectOption('tower:compiler');
    await eventually('project', async () => ({phase:'controls', controlsVisible:await page.locator('#compiler-controls').isVisible()}));
    await analysisComplete(page, 65000);
    await eventually('project', async () => ({phase:'compiler', source:await textOf(editor),
      projectTowerVisible:await page.locator('button[data-path="tower.tower"]').isVisible(),
      builtinTowerCount:await page.locator('button[data-path=".tower/tower.tower"]').count()}));
    checks.run('geometry', {...viewport, widths, treeHeight:await page.locator('#file-tree').evaluate(el=>el.clientHeight)});
    await page.locator('#rebuild-compiler').click();
    // Playwright waits for the real Cancel button to be enabled before clicking.
    await page.locator('#cancel-compiler-build').click({timeout:5000});
    await eventually('project', async () => ({phase:'cancelled', build:await textOf(page.locator('#compiler-build-status')),
      active:await textOf(page.locator('#active-compiler'))}));
    await page.screenshot({path:new URL(name+'-compiler-project.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    checks.run('page_errors', {errors:[...errors]});
    report.browsers.push({name,output:startup.output,incrementOutput:increment.output,extraSemicolonDiagnostic:true,forwardModuleBindings:true,multiFileProject:true,projectArchive:true,migration:true,uniformExecutionUI:true,incrementalBedrock:true,emptyLiteralDiagnostic:true,restore:true,reload:true,nativeTargets:Object.entries(targets).filter(([key])=>key!=='wasm').map(([,target])=>target.label),equalColumns:true,errors});
    console.log(name + ': backends agree; forward module bindings, editable grammar, persistence, native builds/downloads and equal columns verified.');
    report.browsers.at(-1).completion = true;
    report.browsers.at(-1).contextualCompletion = true;
    report.browsers.at(-1).typedCompletion = true;
    report.browsers.at(-1).sharedTowerHighlighting = true;
    report.browsers.at(-1).deferredDiagnostics = true;
    report.browsers.at(-1).preparedDotCompletion = true;
    report.browsers.at(-1).compilerProject = true;

    report.browsers.at(-1).cSource = {optional:true,order:true,download:true,highlighting:true,optimization:true,commentStripping:true};
    console.log(name + ': Tower/Wasm parser/type completion, Tab acceptance, struct fields and compiler-based output highlighting verified.');
    await context.close();
    const detectionContext = await browser.newContext(options);
    await detectionContext.addInitScript(({mobile})=>{
      localStorage.setItem('tower-build-targets-v1',JSON.stringify({wasm:true,x86:true}));
      localStorage.setItem('tower-build-targets-v2',JSON.stringify({wasm:true,windows:true,linux:true,'linux-arm':true,mac:true,'mac-arm':true}));
      Object.defineProperty(navigator,'userAgentData',{value:{platform:mobile?'Android':'Windows',
        getHighEntropyValues:async()=>({architecture:mobile?'arm':'x86',bitness:'64'})}});
    },{mobile:name==='mobile'});
    const detectionPage=await detectionContext.newPage();
    detectionPage.on('pageerror',error=>errors.push(error.message));
    await detectionPage.goto(base.href);
    // This is a fresh browser context with a cold compiler download, like the
    // initial page above; it needs the same startup budget.
    await analysisComplete(detectionPage, compilerResponseDeadline.timeout);
    await detectionPage.locator('#build-targets summary').click();
    const detectedKey=name==='mobile'?'wasm':'windows';
    await eventually('targets', async () => ({platform:name, checked:await checkedTargets(detectionPage),
      wasmVisible:await detectionPage.locator('#wasm-column').isVisible(),
      defaultCount:await detectionPage.locator('#target-default').count(),
      options:await detectionPage.locator('#target-options').textContent(),
      windowsLabel:name === 'desktop' ? await detectionPage.locator('#target-label-windows').textContent() : undefined}));
    await detectionPage.screenshot({path:new URL(name+'-target-default.png',output).pathname.replace(/^\/([A-Za-z]:)/,'$1')});
    checks.run('page_errors', {errors:[...errors]});
    report.browsers.at(-1).defaultTargets=[...new Set(['interpreter','fast','wasm',detectedKey])];
    report.browsers.at(-1).legacySelectionsIgnored=true;
    await detectionContext.close();
    console.log(name+': legacy selections ignored; Wasm plus detected target defaults and detection marker verified.');
  }
  if (process.platform === 'linux' && ['x64','arm64'].includes(process.arch)) {
    // Use Chromium's real Linux signals as well as the emulated platform cases.
    const context = await browser.newContext();
    try {
      const page = await context.newPage();
      await page.goto(base.href);
      await analysisComplete(page, compilerResponseDeadline.timeout);
      const key = process.arch === 'arm64' ? 'linux-arm' : 'linux';
      await eventually('targets', async () => ({platform:process.platform, architecture:process.arch,
        checked:await checkedTargets(page)}));
      report.host = {platform:process.platform, architecture:process.arch, defaultTargets:['wasm',key]};
      console.log('Real Linux browser: Wasm and ' + targets[key].label + ' selected by default.');
    } finally { await context.close(); }
  }
} catch (error) {
  const failures=[];
  for (const context of browser?.contexts() ?? []) for (const page of context.pages()) {
    failures.push({url:page.url(),status:await page.locator('#execution-status').textContent().catch(()=>null),
      errors:await page.locator('.runner-error').allTextContents(),
      diagnostic:await page.locator('#error-message').textContent().catch(()=>null)});
  }
  await writeFile(new URL('failure.json',output),JSON.stringify(failures,null,2)+'\n');
  throw error;
} finally {
  try { await browser?.close(); } finally { checks.close(); }
}
await writeFile(new URL('report.json',output),JSON.stringify(report,null,2)+'\n');
