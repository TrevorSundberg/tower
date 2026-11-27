import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {editorOperations, downloadOperations, projectStorageOperations} from './editor_scenario.mjs';
import {renameBedrockKeyword, savedProject} from './project-helpers.mjs';

async function runBedrock(entry, scenario, page, info) {
  const downloads = downloadOperations(page);
  const storage = projectStorageOperations(page, downloads);
  let source, offset;
  await scenario(entry, {
    ...editorOperations(page, info), ...downloads, ...storage.bindings,
    'rename keyword': renameBedrockKeyword,
    foundation: text => text,
    code: () => page.locator('#rules .rule').filter({has:page.getByText('GrammarDeclaration', {exact:true})}).locator('code'),
    '#file-tree button': () => page.locator('#file-tree button').filter({has:page.locator('.builtin-badge')}),
    'poll text content': selector => () => page.locator(selector).textContent(),
    'savedProject.active': () => async () => (await savedProject(page)).active,
    'reload at commit': () => page.reload({waitUntil:'commit'}),
    'locate in source': text => { source = text; },
    'last marker offset': marker => { offset = source.lastIndexOf(marker); return offset; },
    'marker line and column': prefix => {
      const lines = source.slice(0, offset + prefix.length).split('\n');
      return ':' + lines.length + ':' + (lines.at(-1).length+1);
    },
  }, storage.snapshots);
}

test.beforeEach(async ({page}) => {
  await page.goto('/'); await waitForPlaygroundReady(page);
});

test('Bedrock and Foundation show their own source and distinguish syntax from execution', async ({scenario, page}, info) => {
  await runBedrock("bedrock_source", scenario, page, info);
});

test('editing bedrock updates its next declarations and downstream modules while undo histories remain independent', async ({scenario, page}, info) => {
  test.setTimeout(60000);
  await runBedrock("bedrock_downstream_undo", scenario, page, info);
});

test('one bedrock whitespace and identifier definition drives foundation and both execution workers', async ({scenario, page}, info) => {
  await runBedrock("bedrock_whitespace", scenario, page, info);
});

test('invalid bedrock stays editable, persists and restores without damaging foundation', async ({scenario, page}, info) => {
  await runBedrock("bedrock_recovery", scenario, page, info);
});

test('Identifier edits immediately affect following declarations in every document', async ({scenario, page}, info) => {
  await runBedrock("bedrock_identifier", scenario, page, info);
});
