import {readFile} from 'node:fs/promises';
import {waitForPlaygroundReady} from './tower_checks.mjs';
import {outputText} from './output-text.mjs';
import {downloadedProject, savedSource, selectDocument, setSource} from './project-helpers.mjs';
import {readSource} from './read_source.mjs';

export function editorOperations(page, info) {
  const screenshotPath = name => `../build/${name}-${info.project.name}.png`;
  return {
    'wait for playground': () => waitForPlaygroundReady(page),
    'fetch text': async url => (await page.request.get(url, {failOnStatusCode:true})).text(),
    'mobile project': () => info.project.name === 'mobile',
    'viewport': size => page.setViewportSize(JSON.parse(size)),
    'click editor at': point => page.locator('#editor').click({position:JSON.parse(point)}),
    'click source': () => page.getByRole('textbox', {name:'Tower source'}).click(),
    'press key': key => page.keyboard.press(key),
    'press in source': key => page.getByRole('textbox', {name:'Tower source'}).press(key),
    'insert text': text => page.keyboard.insertText(text),
    'type text': text => page.keyboard.type(text),
    'wait milliseconds': time => page.waitForTimeout(Number(time)),
    'run clock': time => page.clock.runFor(Number(time)),
    'advance clock': time => page.clock.fastForward(Number(time)),
    'open tab': name => page.getByRole('tab', {name}).click(),
    'saved source': () => () => savedSource(page),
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
    'downloaded project': () => downloadedProject(artifact),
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
