import {test} from './tower_checks.mjs';
import {downloadOperations, editorOperations} from './editor_scenario.mjs';

test('three default runners compare and either interpreter can run independently', async ({scenario, page}) => {
  await scenario('fast_interpreter_independent', {
    ...editorOperations(page),
    ...downloadOperations(page),
    'menu top': selector => () => page.locator(selector).evaluate(menu => menu.getBoundingClientRect().top),
  });
});
