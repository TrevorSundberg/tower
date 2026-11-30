import {test, expect} from '@playwright/test';
import png from 'pngjs';
import {outputText} from './output-text.mjs';
import {revealDiagnostics} from './project-helpers.mjs';

// Linux CI needs both a WebGPU adapter and a compositor that can present its
// canvas texture. Allow hardware qualification runs to supply their own args.
if (process.platform === 'linux') {
  test.use({launchOptions: async ({launchOptions}, use) => {
    await use({args:['--enable-unsafe-webgpu', '--use-angle=swiftshader',
      '--use-vulkan=swiftshader', '--enable-features=Vulkan'], ...launchOptions});
  }});
}

async function select(page, id) {
  await page.locator('#project-kind').selectOption('example:' + id);
  await expect(page.locator('#filename')).toHaveText('main.tower');
  await expect(page.getByRole('textbox', {name:'Tower source'})).toContainText(
    id === 'shader_indirect' ? 'draw_triangle' : 'swap_colors');
  await expect(page.locator('#graphics-canvas')).toBeVisible();
}

async function changeSource(page, before, after) {
  const text = await outputText(page, 'editor');
  expect(text).toContain(before);
  await page.locator('#editor').click({position:{x:50,y:15}});
  await page.keyboard.press('ControlOrMeta+a');
  await page.keyboard.insertText(text.replace(before, after));
  await revealDiagnostics(page);
}

async function checkPixels(canvas, points, colors) {
  const page = canvas.page();
  await expect(page.locator('#execution-panel')).toHaveAttribute('aria-busy', 'false', {timeout:45000});
  expect(await page.locator('#project-output').innerText()).toMatch(/^\d+ vertices · /);
  await expect.poll(async () => {
    const {width, height, data} = png.PNG.sync.read(await canvas.screenshot({scale:'css'}));
    return points.map(([x,y]) => {
      const offset = 4 * (Math.floor(y * height) * width + Math.floor(x * width));
      return data.subarray(offset, offset + 4).toString('hex');
    });
  }, {timeout:45000}).toEqual(colors);
}

test('graphics projects diagnose an unavailable WebGPU adapter in the playground', async ({page}) => {
  test.setTimeout(120000);
  await page.addInitScript(() => Object.defineProperty(navigator, 'gpu', {value:undefined}));
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  for (const id of ['shader_indirect', 'shader_vertex_color']) {
    await select(page, id);
    await page.locator('#execute').click();
    await expect(page.locator('#project-output')).toHaveText('WebGPU adapter unavailable', {timeout:45000});
    await expect(page.locator('#execution-status')).toHaveText('Failed');
    await expect(page.locator('#project-kind')).toBeEnabled();
    await expect(page).toHaveURL(new URL('/', page.url()).href);
  }
});

test('edited Tower draws appear on the shared canvas', async ({page}, info) => {
  test.setTimeout(240000);
  await page.goto('/');
  await expect(page.locator('#status')).toContainText('Complete');
  await page.locator('#auto-execute').uncheck();
  const canvas = page.locator('#graphics-canvas');
  const execute = page.locator('#execute');
  const clear = '112233ff';
  await select(page, 'shader_indirect');
  await execute.click();
  const triangle = [[0.25,0.25],[0.75,0.75]];
  await checkPixels(canvas, triangle, ['f59136ff', clear]);
  await changeSource(page, 'first_vertex: u32 = 0', 'first_vertex: u32 = 4');
  await execute.click();
  await checkPixels(canvas, triangle, ['c1f6c6ff', clear]);
  await changeSource(page, 'flat_color = true', 'flat_color = false');
  await execute.click();
  await checkPixels(canvas, [[0.25,0.25],[0.1,0.4],[0.75,0.75]], ['e15428ff', '1464b4ff', clear]);
  await changeSource(page, 'draw_triangle = true', 'draw_triangle = false');
  await execute.click();
  await checkPixels(canvas, triangle, [clear, clear]);
  await changeSource(page, 'test_missing_indirect = false', 'test_missing_indirect = true');
  await execute.click();
  await expect(page.locator('#project-output')).toContainText(/indirect.*usage|usage.*indirect/i, {timeout:45000});

  await select(page, 'shader_vertex_color');
  await execute.click();
  const vertices = [[0.20,0.25],[0.80,0.75],[0.5,0.5]];
  const red = 'c50b39ff', blue = '119bf5ff';
  await checkPixels(canvas, vertices, [red, blue, clear]);
  await changeSource(page, 'swap_colors = false', 'swap_colors = true');
  await execute.click();
  await checkPixels(canvas, vertices, [blue, red, clear]);
  await canvas.screenshot({path:info.outputPath('bound-colors-swapped.png')});
  await page.locator('#file-tree button[data-path="draw.wgsl"]').click();
  await changeSource(page, 'unpack4x8unorm(0xff000000u | (word * 2365747u + 5942056u))',
    'vec4<f32>(1.0, 0.0, 1.0, 1.0)');
  await execute.click();
  await checkPixels(canvas, vertices, ['ff00ffff', 'ff00ffff', clear]);
});
