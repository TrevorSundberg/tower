import {expect} from '@playwright/test';
import {readFile} from 'node:fs/promises';
import {exportProject, importProject} from '../../src/project-archive.mjs';
import {newProject} from '../../src/projects.mjs';

export function observeTemporalGraph() {
  window.Worker = class extends Worker {
    constructor(...args) {
      super(...args);
      this.addEventListener('message', ({data}) => {
        if (data.backend === 'interpreter' && data.stream?.mode === 'wholeProgramTemporal' &&
            data.result?.status === 'done') window.temporalGraphTrace = data.trace;
      });
    }
  };
}

// Whole-program history belongs to Graph. The other two backends execute the
// same input independently and expose their ordinary output and artifacts.
export function expectGraphWork(receipt, mode) {
  expect(receipt).toMatchObject({mode:'wholeProgramTemporal',executionMode:mode,retained:mode !== 'fresh'});
  if (mode === 'noop') {
    expect(receipt).toMatchObject({newSteps:0,outputCalls:[],outputChanges:[],stdoutEdges:[]});
  } else expect(receipt.newSteps).toBeGreaterThan(0);
  if (mode === 'fresh') expect(receipt.reusedSteps).toBe(0);
  else expect(receipt.reusedSteps).toBeGreaterThan(0);
}

export async function expectPlainBackends(page) {
  for (const id of ['fast-output','llvm-output']) {
    const pane = page.locator('#'+id);
    await expect(pane).toHaveAttribute('title','Full run · temporal receipts are supplied by Graph');
    expect(await pane.getAttribute('data-stream')).toBeNull();
    await expect(pane.locator('mark')).toHaveCount(0);
  }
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
// Start a fresh project store in the bundled Increment example. Remove the
// startup preference before any reload so the editor owns subsequent selection.
export async function openIncrement(page) {
  const preference = await page.addInitScript(() => localStorage.setItem('tower-project-selected-v1', 'example:increment'));
  await page.goto('/');
  await preference.dispose();
  await expect(page.locator('#filename')).toHaveText('increment.tower');
  await expect(page.locator('#file-tree button[data-path=".tower/foundation.tower"]')).toBeVisible();
  await expect(page.locator('#status')).toContainText('Complete');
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
export async function savedProject(page) {
  return page.evaluate(() => new Promise((resolve,reject) => {
    const open = indexedDB.open('tower-projects',1);
    open.onerror = () => reject(open.error);
    open.onsuccess = () => {
      const db = open.result, request = db.transaction('projects').objectStore('projects').get(localStorage.getItem('tower-project-selected-v1'));
      request.onsuccess = () => {resolve(request.result); db.close();}; request.onerror = () => reject(request.error);
    };
  }));
}
export async function importLegacyScript(page) {
  const fixture = new URL('../../../scaffolding/tests/script_project_legacy/', import.meta.url);
  const guest = new URL('../../../scaffolding/examples/script_import/', import.meta.url);
  const files = [{path:'browser_host.tower', text:await readFile(new URL('browser_host.tower', fixture), 'utf8')}];
  for (const path of ['scripts/score.tower', 'scripts/offset.tower']) {
    files.push({path, text:await readFile(new URL(path, guest), 'utf8')});
  }
  const bedrock = await readFile(new URL('bedrock.tower', fixture), 'utf8');
  const project = newProject('Saved script host', {...(await savedProject(page)).builtins, bedrock}, files);
  project.stdin = 'P0';
  await page.locator('#file').setInputFiles({name:'saved.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  await expect(page.locator('#project-kind option:checked')).toHaveText('Saved script host');
}

// Open an archive with the legacy descriptor before observing worker startup.
// A fresh page in the same context subsequently reads this saved project.
export async function saveLegacyScript(context) {
  const page = await context.newPage();
  try {
    await page.goto('/');
    await expect(page.locator('#status')).toContainText('Complete');
    await importLegacyScript(page);
    await expect(page.locator('#execution-output')).toHaveText('Host started\n', {timeout:45000});
  } finally { await page.close(); }
}

export async function savedSource(page) { return (await savedProject(page))?.files[0].text; }
export async function downloadedProject(download) { return importProject(new Blob([await readFile(await download.path())])); }

export function renameBedrockKeyword(bedrock) {
  // The seed still reads the first GrammarDeclaration. Its replacement takes
  // effect for the following declarations, including its precedence extension.
  const boundary = bedrock.indexOf('parse GrammarDeclaration =');
  if (boundary < 0) throw new Error('Missing Bedrock GrammarDeclaration definition');
  return bedrock.slice(0, boundary) + bedrock.slice(boundary)
    .replaceAll("'parse'", "'rule'").replaceAll('\nparse ', '\nrule ');
}
