import {expect} from '@playwright/test';
import {readFile} from 'node:fs/promises';
import {importProject} from '../../src/project-archive.mjs';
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
