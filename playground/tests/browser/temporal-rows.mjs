import {outputText} from './output-text.mjs';
import {expect} from '@playwright/test';
import {readFile} from 'node:fs/promises';
import {newProject} from '../../src/projects.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {savedProject} from './project-helpers.mjs';

export async function openTemporalFixture(page, folder, paths, stdin) {
  await expect(page.locator('#status')).toContainText('Complete');
  const sources = await Promise.all(paths.map(async path => ({
    path, text:await readFile(new URL('../../../scaffolding/examples/' + folder + '/' + path, import.meta.url), 'utf8'),
  })));
  const project = newProject(folder, (await savedProject(page)).builtins, sources);
  Object.assign(project, {runtime:'temporal', stdin});
  await page.locator('#file').setInputFiles({name:folder + '.zip', mimeType:'application/zip',
    buffer:Buffer.from(await exportProject(project).arrayBuffer())});
  const picker = page.locator('#project-kind');
  await expect(picker.locator('option:checked')).toHaveText(folder);
  return picker.inputValue();
}

export async function expectRows(page, mode, rows) {
  const output = page.locator('#project-output');
  const total = rows.reduce((sum, [, , entries]) => sum + entries, 0);
  await expect(output.locator('strong')).toHaveText(mode + ' input · ' + total + (total === 1 ? ' callback entry' : ' callback entries'),
    {timeout:60000});
  await expect(output.locator('[data-temporal-row]')).toHaveText(rows.map(([label, value, entries]) =>
    label + ' = ' + value + ' · ' + entries + (entries === 1 ? ' entry' : ' entries')));
  await expect.poll(()=>outputText(page,'core-instructions'), {timeout:60000}).toContain('project_apply');
  const stdout = output.locator('.guest-stdout');
  if (total) {
    const writes = rows.filter(([, , entries]) => entries).map(([label, value, , printed = value]) =>
      label + ' = ' + printed + '\n');
    await expect(stdout).toHaveJSProperty('textContent', writes.join(''));
  } else {
    await expect(stdout).toHaveCount(0);
  }
}
