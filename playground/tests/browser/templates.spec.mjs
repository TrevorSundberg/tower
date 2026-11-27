import {outputText} from './output-text.mjs';
import {selectDocument} from './project-helpers.mjs';
import {test} from './tower_checks.mjs';

test('Templates run in both workers and show concrete shared foundation output', async ({scenario, page}, info) => {
  const errors = [];
  await scenario('templates_specializations', {
    'record page errors': () => page.on('pageerror', error => errors.push(error.message)),
    'select document': name => selectDocument(page, name),
    'core-instructions': () => () => outputText(page, 'core-instructions'),
    screenshot: name => page.screenshot({path:`../build/${name}-${info.project.name}.png`}),
    errors: () => errors,
  });
});

test('Tower match and collection examples execute and expose imported libraries', async ({scenario, page}) => {
  let dependencies;
  await scenario('templates_libraries', {
    'select document': name => selectDocument(page, name),
    'read file order': async selector => {
      dependencies = await page.locator(selector).evaluateAll(items => items.map(item => item.dataset.path));
    },
    'file index': path => dependencies.indexOf(path),
  });
});
