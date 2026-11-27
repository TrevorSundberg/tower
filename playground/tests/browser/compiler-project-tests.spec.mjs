import {test} from './worker-lifecycle.mjs';
import {editorOperations} from './editor_scenario.mjs';

function projectTestOperations(page, info) {
  const builds = [];
  return {
    ...editorOperations(page, info),
    'record worker starts': suffix => page.on('worker', worker => {
      if (worker.url().endsWith(suffix)) builds.push(worker.url());
    }),
    'open folder': async path => {
      const folder = page.locator('.file-folder[data-path="'+path+'"]');
      if (!await folder.evaluate(element => element.open)) await folder.locator(':scope > summary').click();
    },
    'click exact text': text => page.getByText(text, {exact:true}).click(),
    'test suffix': value => page.locator('#test-suffix').fill(value),
    // Keep the pending edit, cancellation and owner selection in one event turn.
    'edit run cancel and select': owner => page.evaluate(owner => {
      const view = document.querySelector('#editor .cm-content').cmView.rootView.view;
      view.dispatch({changes:{from:view.state.doc.length, insert:'\n'}});
      document.getElementById('run-tests').click();
      document.getElementById('cancel-execution').click();
      document.querySelector('#file-tree button[data-path="' + owner + '"]').click();
    }, owner),
    builds: () => builds,
  };
}

test('Run tests uses the selected compiler file and leaves Rebuild idle', async ({scenario, page}, info) => {
  test.setTimeout(90000);
  await scenario("compiler_project_tests_selected_file", projectTestOperations(page, info));
});
