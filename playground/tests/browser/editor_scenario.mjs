import {readFile} from 'node:fs/promises';
import {outputText} from './output-text.mjs';
import {selectDocument, setSource} from './project-helpers.mjs';
import {readSource} from './read_source.mjs';

export function editorOperations(page, info) {
  const screenshotPath = name => `../build/${name}-${info.project.name}.png`;
  return {
    'select document': path => selectDocument(page, path),
    'select project': value => page.locator('#project-kind').selectOption(value),
    'read fixture': readSource,
    'set fixture': path => setSource(page, readSource(path)),
    'set source': source => setSource(page, source),
    'output text': id => outputText(page, id),
    'poll output': id => () => outputText(page, id),
    'first locator': selector => page.locator(selector).first(),
    screenshot: name => page.screenshot({path:screenshotPath(name)}),
    'editor screenshot': name => page.locator('#editor').screenshot({path:screenshotPath(name)}),
  };
}

export function downloadOperations(page) {
  let artifact, bytes;
  return {
    download: async selector => {
      [artifact] = await Promise.all([page.waitForEvent('download'), page.locator(selector).click()]);
    },
    suggestedFilename: () => artifact.suggestedFilename(),
    'read download': async () => { bytes = await readFile(await artifact.path()); },
    'download text': () => bytes.toString('utf8'),
    'download prefix': length => bytes.subarray(0, Number(length)).toString(),
    'download u32': offset => bytes.readUInt32LE(Number(offset)),
    // A single poll must see a changed document containing the expected code.
    'changed output': id => async () => {
      const current = await outputText(page, id);
      return current === bytes.toString('utf8') ? '' : current;
    },
  };
}
