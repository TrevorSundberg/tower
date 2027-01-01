import {expect} from '@playwright/test';
import {readFile} from 'node:fs/promises';
import {importProject} from '../../src/project-archive.mjs';

export function observeTemporalGraph() {
  window.Worker = class extends Worker {
    constructor(...args) {
      super(...args);
      this.addEventListener('message', ({data}) => {
        if (data.backend === 'fast' && data.optimizedFoundation) window.packedFoundation = data.optimizedFoundation;
        if (data.backend === 'interpreter' && data.stream?.mode === 'wholeProgramTemporal' &&
            data.result?.status === 'done') window.temporalGraphTrace = data.trace;
      });
    }
  };
}

export function expectGraphWork(receipt, mode) {
  expect(receipt).toMatchObject({mode:'wholeProgramTemporal',executionMode:mode,retained:mode !== 'fresh'});
  if (mode === 'noop') {
    expect(receipt).toMatchObject({newSteps:0,outputCalls:[],outputChanges:[],stdoutEdges:[]});
  } else expect(receipt.newSteps).toBeGreaterThan(0);
  if (mode === 'fresh') expect(receipt.reusedSteps).toBe(0);
  else expect(receipt.reusedSteps).toBeGreaterThan(0);
}

export async function expectBackendReceipts(page) {
  const graph = JSON.parse(await page.locator('#execution-output').getAttribute('data-stream'));
  const receipts = {'#execution-output':graph};
  for (const backend of ['fast','llvm']) {
    const pane = page.locator('#'+backend+'-output');
    await expect(pane).toHaveAttribute('title', /^Whole-program temporal/);
    const receipt = JSON.parse(await pane.getAttribute('data-stream'));
    expect(receipt).toMatchObject({mode:'wholeProgramTemporal',backend,version:2,revision:graph.revision});
    receipts['#'+backend+'-output'] = receipt;
    const seen = await pane.locator('mark.stdout-change').evaluateAll(marks => marks.map(mark => Number(mark.dataset.occurrence)));
    const writes = backend === 'fast' ? receipt.effects : receipt.outputChanges;
    const known = new Set(writes.filter(write => write.stream === 1).map(write => write.occurrence));
    expect(seen.filter(occurrence => !known.has(occurrence))).toEqual([]);
  }
  return receipts;
}

// The narrow layout stacks panes vertically. A user must be able to scroll
// the bottom of the workspace into view without scrolling sideways.
export async function expectWorkspaceViewport(page) {
  const bounds = await page.evaluate(() => ({
    narrow: matchMedia('(max-width: 680px)').matches,
    width: innerWidth, height: innerHeight,
    pageWidth: document.documentElement.scrollWidth, pageHeight: document.documentElement.scrollHeight,
  }));
  expect(bounds.pageWidth).toBeLessThanOrEqual(bounds.width);
  if (bounds.narrow) {
    const footer = page.locator('.statusbar');
    await footer.scrollIntoViewIfNeeded();
    await expect(footer).toBeInViewport();
  } else {
    expect(bounds.pageHeight).toBeLessThanOrEqual(bounds.height);
  }
  return bounds;
}

export async function revealDiagnostics(page) {
  // Fixture installation is finished. Move the caret to request diagnostics
  // without waiting for the user's ten-second typing grace period.
  await page.keyboard.press('Escape');
  await page.keyboard.press('ArrowLeft'); await page.keyboard.press('ArrowRight');
}
// The page resets execution status synchronously and publishes a match
// after all three backends finish. Read their exact text at that
// point, including the final newline. No per-pane polling backoff.
export async function expectMatchedOutput(page, output, status) {
  const result = await page.waitForFunction(status => {
    if (document.getElementById('execution-status').textContent !== status) return false;
    return ['execution-output','fast-output','llvm-output'].map(id => document.getElementById(id).textContent);
  }, status);
  try { expect(await result.jsonValue()).toEqual([output,output,output]); }
  finally { await result.dispose(); }
}

export async function waitForAnalysis(page) {
  const ready = await page.waitForFunction(() => document.getElementById('status')?.textContent.includes('Complete'));
  await ready.dispose();
}

// Stops the page's clock, after page.clock.install(). A slow computer can pass the requested time
// before the request arrives. The clock stands still then, too, and the second request succeeds.
export async function pauseClock(page) {
  const pause = async () => page.clock.pauseAt(new Date(await page.evaluate(() => Date.now() + 1000)));
  await pause().catch(pause);
}
// Expects something while the page's clock stands still. Each look moves the clock by one frame,
// so that the page can go on. Ten minutes of looking are less than ten seconds for the page.
export function expectPaused(page, read) {
  return expect.poll(async () => { await page.clock.runFor(16); return read(); });
}

// Start a fresh project store in the requested example. Remove the
// startup preference before any reload so the editor owns subsequent selection.
export async function openExample(page, id, url = '/playground/') {
  const preference = await page.addInitScript(name => localStorage.setItem('tower-project-selected-v1', 'example:' + name), id);
  try { await page.goto(url); } finally { await preference.dispose(); }
  // The static page shows foreach.tower while the project catalog loads.
  // Check the selection in the initialized editor, including after isolation reloads.
  await waitForAnalysis(page);
  await expect(page.locator('#project-kind')).toHaveValue('example:' + id);
  await expect(page.locator('#filename')).toHaveText(id + '.tower');
}
// Start analysis in the user's manual mode. These fixtures either exercise
// the editor alone or supply their own program before requesting execution.
export async function openManualEditor(page) {
  const preference = await page.addInitScript(() => localStorage.setItem('tower-auto-execute-v1', 'false'));
  try { await page.goto('/playground/'); } finally { await preference.dispose(); }
  await waitForAnalysis(page);
  await expect(page.locator('#auto-execute')).not.toBeChecked();
}
// Replace the selection through CodeMirror's paste path. Unlike insertText
// this preserves the exact final newline and does not type a completion prefix.
export async function pasteEditorText(editor, text) {
  await editor.evaluate((element, text) => {
    const clipboardData = new DataTransfer();
    clipboardData.setData('text/plain', text);
    element.dispatchEvent(new ClipboardEvent('paste', {clipboardData, bubbles:true, cancelable:true}));
  }, text);
}
export async function openIncrement(page) {
  await openExample(page, 'increment');
  await expect(page.locator('#file-tree button[data-path=".tower/foundation.tower"]')).toBeVisible();
}
export async function openCompilerProject(page) {
  const preference = await page.addInitScript(() => localStorage.setItem('tower-project-selected-v1', 'tower:compiler'));
  await page.goto('/playground/');
  await preference.dispose();
  await expect(page.locator('#compiler-controls')).toBeVisible();
}
export async function selectDocument(page, name) {
  // Project hydration continues after navigation's load event. An empty tree
  // during startup does not mean this file belongs to another example project.
  await page.locator('#file-tree button').first().waitFor({state:'visible'});
  const builtin = page.locator('#file-tree button').and(page.locator(`[data-path=".tower/${name}"]`));
  const path = await builtin.count() ? '.tower/' + name : name;
  const entry = page.locator('#file-tree button').and(page.locator(`[data-path="${path}"]`));
  if (await entry.count()) await entry.click();
  else await page.locator('#project-kind').selectOption('example:' + name.replace(/\.tower$/,''));
}
export async function savedProject(page, id) {
  return readSavedProject(page, {id});
}
// Read the current IndexedDB record on every call. Only the requested file
// and its baseline need to cross the browser connection for a single edit.
export async function savedProjectFile(page, path) {
  return readSavedProject(page, {file:true, path});
}
// File operations check the saved order, active path, link inputs and Bedrock.
// Leave the remaining builtins and their baselines in the browser.
export function savedFileState(page) {
  return readSavedProject(page, {files:true});
}
function readSavedProject(page, options) {
  return page.evaluate(async ({id, file, files, path, firstSource}) => {
    const project = await new Promise((resolve,reject) => {
      const open = indexedDB.open('tower-projects',1);
      open.onerror = () => reject(open.error);
      open.onsuccess = () => {
        const db = open.result, request = db.transaction('projects').objectStore('projects').get(id ?? localStorage.getItem('tower-project-selected-v1'));
        request.onsuccess = () => resolve(request.result);
        request.onerror = () => reject(request.error);
        db.close();
      };
    });
    if (firstSource) return project?.files[0].text;
    if (files) return {id:project.id, active:project.active, files:project.files,
      links:project.links, bedrock:project.builtins.bedrock};
    if (!file) return project;
    const source = project.files.find(f => f.path === (path ?? project.active));
    return {text:source.text, baseline:project.sourceBaseline[source.path]};
  }, options);
}
export async function savedProjectIds(page) {
  return page.evaluate(() => new Promise((resolve,reject) => {
    const open = indexedDB.open('tower-projects',1);
    open.onerror = () => reject(open.error);
    open.onsuccess = () => {
      const db = open.result, request = db.transaction('projects').objectStore('projects').getAllKeys();
      request.onsuccess = () => {resolve(request.result); db.close();}; request.onerror = () => reject(request.error);
    };
  }));
}
// An example is saved once it was opened. Fixtures that replace a saved
// example open it first.
export async function saveExamples(page, ...ids) {
  for (const id of ids) {
    await page.locator('#project-kind').selectOption(id);
    await expect.poll(() => savedProjectIds(page)).toContain(id);
  }
}

export function savedSource(page) { return readSavedProject(page, {firstSource:true}); }
export async function downloadedProject(download) { return importProject(new Blob([await readFile(await download.path())])); }

export function renameBedrockKeyword(bedrock) {
  // The seed still reads the first GrammarDeclaration. Its replacement takes
  // effect for the following declarations, including its precedence extension.
  const boundary = bedrock.indexOf('parse GrammarDeclaration =');
  if (boundary < 0) throw new Error('Missing Bedrock GrammarDeclaration definition');
  return bedrock.slice(0, boundary) + bedrock.slice(boundary)
    .replaceAll("'parse'", "'rule'").replaceAll('\nparse ', '\nrule ');
}
