import { outputText } from './output-text.mjs';
import {selectDocument} from './project-helpers.mjs';
import {test} from './tower_checks.mjs';

test('Templates run in both workers and show concrete shared foundation output',async({observations, page},info)=>{
  const observe = observations("templates_specializations", page);
 const errors=[];page.on('pageerror',e=>errors.push(e.message));
 await page.goto('/');
 await selectDocument(page, 'templates.tower');
 await observe.locator("#filename");
 await observe.locator("#execution-output");
 await observe.locator("#llvm-output", {timeout:25000});
 await observe("core-instructions", ()=>outputText(page,'core-instructions'));
 await observe("core-instructions", ()=>outputText(page,'core-instructions'));
 await observe("core-instructions", ()=>outputText(page,'core-instructions'));
 await observe.locator("#execution-status");
 await page.screenshot({path:`../build/templates-${info.project.name}.png`});
 await observe("errors", errors);
});

test('Tower match and collection examples execute and expose imported libraries',async({observations, page})=>{
  const observe = observations("templates_libraries", page);
 await page.goto('/');
 for(const name of ['match','collections']) {
  await selectDocument(page,name+'.tower');
  await observe.locator("#filename");
  for(const pane of ['execution-output','fast-output','llvm-output'])
   await observe("runner output", page.locator('#'+pane), {timeout:25000});
  await observe.locator("#execution-status");
 }
 await observe.locator("#file-tree button[data-path=\".tower/library/queue.tower\"]");
 const dependencies = await page.locator('#file-tree > button.file-entry').evaluateAll(items=>items.map(item=>item.dataset.path));
 await observe("dependencies", dependencies.indexOf('.tower/bedrock.tower'), {reference:dependencies.indexOf('.tower/foundation.tower')});
 await observe("dependencies", dependencies.indexOf('.tower/foundation.tower'), {reference:dependencies.indexOf('.tower/tower.tower')});
 await observe("dependencies", dependencies.indexOf('.tower/library/vector.tower'), {reference:dependencies.indexOf('.tower/library/stack.tower')});
 await selectDocument(page,'library/queue.tower');
 await observe.locator(".cm-content");
 await selectDocument(page,'match.tower');
 await observe.locator("#file-tree button[data-path=\".tower/library/queue.tower\"]");
});
