import {test} from './tower_checks.mjs';
import {editorOperations} from './editor_scenario.mjs';
import {savedProject} from './project-helpers.mjs';

function foundationOperations(page, request, info) {
  return {
    ...editorOperations(page, info),
    'fetch text': async url => (await request.get(url)).text(),
    'open tab': name => page.getByRole('tab', {name}).click(),
    'editor keyword': word => page.locator('#editor .tw-keyword').filter({hasText:new RegExp(word)}),
    'saved foundation': () => async () => (await savedProject(page)).builtins.foundation,
    'click in editor': () => page.locator('#editor').click({position:{x:80, y:20}}),
    'press in source': key => page.getByRole('textbox', {name:'Tower source'}).press(key),
  };
}

test('editing the shared foundation changes parsing, highlights and both runners, and persists', async ({scenario, page, request}, info) => {
  test.setTimeout(60000);
  await scenario('foundation_edit', foundationOperations(page, request, info));
});

test('source and foundation keep independent undo histories', async ({scenario, page, request}) => {
  await scenario('foundation_undo', foundationOperations(page, request));
});

test('invalid foundation stays editable and cannot silently run with stale definitions', async ({scenario, page, request}) => {
  await scenario('foundation_invalid', foundationOperations(page, request));
});

test('a backend mismatch is reported automatically and does not survive an edit', async ({scenario, page}) => {
  // The isolation service worker can fetch the execution script on the page's behalf.
  await scenario('foundation_mismatch', {
    ...editorOperations(page),
    'intercept execution worker': pattern => page.context().route(pattern, async route => {
      const response = await route.fetch();
      const script = await response.text();
      await route.fulfill({response, body:script + `
const send = self.postMessage.bind(self);
self.restoreTestOutput = () => { self.postMessage = send; };
self.postMessage = data => {
  if (data.backend === 'llvm' && data.result?.status === 'done') data.result.output += 'mismatch';
  send(data);
};`});
    }),
    'remove worker route': pattern => page.context().unroute(pattern),
    'restore live workers': async name => {
      for (const worker of page.workers()) {
        if (worker.url().includes(name)) await worker.evaluate(() => self.restoreTestOutput());
      }
    },
  });
});
