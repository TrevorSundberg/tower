import {readFile} from 'node:fs/promises';
import {waitForPlaygroundReady} from './tower_checks.mjs';
import {outputText} from './output-text.mjs';
import {downloadedProject, revealDiagnostics, savedProject, savedSource, selectDocument, setSource} from './project-helpers.mjs';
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
    'select file': path => page.locator('#file-tree button[data-path="'+path+'"]').click(),
    'select document': path => selectDocument(page, path),
    'select project': value => page.locator('#project-kind').selectOption(value),
    'read fixture': readSource,
    'set fixture': path => setSource(page, readSource(path)),
    'set source': source => setSource(page, source),
    'output text': id => outputText(page, id),
    'poll output': id => () => outputText(page, id),
    'first locator': selector => page.locator(selector).first(),
    textbox: () => page.getByRole('textbox', {name:'Tower source'}),
    'click button': name => page.getByRole('button', {name, exact:true}).click(),
    'reveal diagnostics': () => revealDiagnostics(page),
    'insert fixture': path => page.keyboard.insertText(readSource(path)),
    'inner text': selector => page.locator(selector).innerText(),
    'scroll into view': selector => page.locator(selector).scrollIntoViewIfNeeded(),
    'fits width': selector => page.locator(selector).evaluate(el => el.scrollWidth <= el.clientWidth),
    'fits viewport': () => page.evaluate(() => document.documentElement.scrollWidth <= innerWidth && document.documentElement.scrollHeight <= innerHeight),
    'horizontal overflow': () => page.evaluate(() => document.documentElement.scrollWidth > innerWidth),
    'full screenshot': name => page.screenshot({path:screenshotPath(name), fullPage:true}),
    screenshot: name => page.screenshot({path:screenshotPath(name)}),
    'editor screenshot': name => page.locator('#editor').screenshot({path:screenshotPath(name)}),
  };
}

export function downloadOperations(page) {
  let artifact, bytes;
  const download = async locator => {
    [artifact] = await Promise.all([page.waitForEvent('download'), locator.click()]);
  };
  return {
    download: selector => download(page.locator(selector)),
    'download link': download,
    'downloaded project': () => downloadedProject(artifact),
    suggestedFilename: () => artifact.suggestedFilename(),
    'read download': async () => { bytes = await readFile(await artifact.path()); },
    'valid wasm': () => WebAssembly.validate(bytes),
    'download magic': () => bytes.subarray(0, 4).toString('hex'),
    'save download': path => artifact.saveAs(path),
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

export function pageObservations(page) {
  const errors = [], requests = [];
  const record = request => requests.push(request.url());
  return {
    'record page errors': () => page.on('pageerror', error => errors.push(error.message)),
    errors: () => errors,
    'record requests': () => page.on('request', record),
    'clear requests': () => { requests.length = 0; },
    'stop recording requests': () => page.off('request', record),
    'request filenames': () => requests.map(url => new URL(url).href.split('/').at(-1)),
    'matching requests': pattern => requests.filter(url => new RegExp(pattern).test(url)),
    'workers ending with': suffix => page.workers().filter(worker => worker.url().endsWith(suffix)),
    'poll worker count': suffix => () => page.workers().filter(worker => worker.url().endsWith(suffix)).length,
  };
}

export function projectStorageOperations(page, downloads) {
  let project, expectedPath;
  return {
    bindings: {
      'read saved project': async () => { project = await savedProject(page); },
      'saved name': () => project.name,
      'saved builtin': name => project.builtins[name],
      'expected file path': path => { expectedPath = path; },
      'downloaded builtin': async name => (await downloads['downloaded project']()).builtins[name],
    },
    snapshots: {
      'saved files': text => ({actual:project.files, reference:[{path:expectedPath, text}]}),
    },
  };
}
