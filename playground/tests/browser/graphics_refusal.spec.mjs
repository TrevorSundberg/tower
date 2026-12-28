import {test, expect} from './failure-diagnostics.mjs';
import {outputText} from './output-text.mjs';
import {installArchivedCatalog} from './archived-graphics.mjs';

// Exercise the two platform API failures in ordinary execution workers.
// The injected API has no path to a physical adapter.
for (const {tag, problem, api, projects} of [
  {tag:'@desktop-only', problem:'missing WebGPU API', api:'undefined', projects:['gpu_indirect','gpu_vertex_color','gpu_perspective']},
  {tag:'@mobile-only', problem:'refused WebGPU adapter', api:'{requestAdapter:async () => null}', projects:['gpu_perspective']},
]) {
  test('graphics projects diagnose a '+problem, {tag}, async ({page}) => {
    test.setTimeout(120000);
    await installArchivedCatalog(page.context());
    await page.context().route(/\/(?:execution|graphics)-worker\.js$/, async route => {
      const response = await route.fetch({maxRetries:1});
      await route.fulfill({response,body:"Object.defineProperty(navigator,'gpu',{value:"+api+"});\n"+await response.text()});
    });
    await page.addInitScript(project => {
      localStorage.setItem('tower-project-selected-v1','example:'+project);
      localStorage.setItem('tower-auto-execute-v1','false');
    }, projects[0]);
    await page.goto('/playground/');
    await expect(page.locator('#auto-execute')).not.toBeChecked();
    for (const id of projects) {
      const selector = page.locator('#project-kind');
      await selector.selectOption('example:'+id);
      await expect(selector).toHaveValue('example:'+id);
      await expect(page.locator('#filename')).toHaveText(id === 'gpu_vertex_color' ? 'playground_vertex_color/webgpu.tower' : 'main.tower');
      await expect.poll(() => outputText(page,'editor')).toContain(
        {gpu_indirect:'draw_triangle',gpu_vertex_color:'swap_colors',gpu_perspective:'vertex_one_red'}[id]);
      await expect(page.locator('#graphics-canvas')).toBeVisible();
      await page.locator('#execute').click();
      await expect(page.locator('#execution-status')).toHaveText(/^Failed(?: · target build failed)?$/, {timeout:45000});
      await expect(page.locator('#project-output')).toHaveText('WebGPU adapter unavailable');
      await expect(selector).toBeEnabled();
      await expect(page).toHaveURL(new URL('/playground/',page.url()).href);
    }
  });
}
