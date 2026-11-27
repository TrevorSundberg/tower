// Playwright owns asynchronous locators and retries. The selected Tower test
// requests a named snapshot at each interaction and checks its observations.
import {test as base, expect} from '@playwright/test';
import {readFile} from 'node:fs/promises';
import {builtins, loadTowerBytes} from '../compiler-fixtures.mjs';
import {selectedTestSteps} from '../selected_test.mjs';
import {copyText, guestString} from '../guest_text.mjs';

async function match(locator, operation, value) {
  switch (operation) {
    case 'polled text': return expect.poll(locator).toBe(value);
    case 'polled member': return expect.poll(locator).toContain(value);
    case 'visible containing': return expect(locator.filter({hasText:value})).toBeVisible();
    case 'visible pattern': return expect(locator.filter({hasText:new RegExp(value)})).toBeVisible();
    case 'none containing': return expect(locator.filter({hasText:value})).toHaveCount(0);
    case 'polled greater': return expect.poll(locator).toBeGreaterThan(Number(value));
    case 'member': return expect(locator).toContain(value);
    case 'no member': return expect(locator).not.toContain(value);
    case 'visible': return expect(locator).toBeVisible();
    case 'text': return expect(locator).toHaveText(value);
    case 'contains': return expect(locator).toContainText(value);
    case 'excludes': return expect(locator).not.toContainText(value);
    case 'excludes pattern': return expect(locator).not.toContainText(new RegExp(value));
    case 'count': return expect(locator).toHaveCount(Number(value));
    case 'class': return expect(locator).toHaveClass(new RegExp(value));
    case 'lacks class': return expect(locator).not.toHaveClass(new RegExp(value));
    case 'visible text': return expect(locator.getByText(value, {exact:true})).toBeVisible();
    case 'lines': return expect(locator).toHaveText(value.split('\n'));
    default:
      if (operation.startsWith('css ')) return expect(locator).toHaveCSS(operation.slice(4), value);
      if (operation.startsWith('attribute ')) return expect(locator).toHaveAttribute(operation.slice(10), value);
      throw new Error('Unknown Playwright observation ' + operation);
  }
}

export const test = base.extend({
  checks: async ({request}, use, testInfo) => {
    let pending, values, steps, matched, failure;
    const get = (ctx, key) => {
      const name = guestString(ctx, key);
      if (!Object.hasOwn(values, name)) throw new Error('Missing browser observation ' + name);
      return values[name];
    };
    const bytes = process.env.TOWER_TEST_WASM ? await readFile(process.env.TOWER_TEST_WASM) :
      await (await request.get('/tower.wasm', {failOnStatusCode:true})).body();
    const host = await loadTowerBytes(bytes, undefined, builtins.foundation, undefined, undefined, {
      threads:{capacity:1}, imports:{
        ui_phase(ctx, name) { pending = {phase:guestString(ctx, name)}; },
        ui_match(ctx, key, kind, value) {
          pending = {locator:get(ctx, key), operation:guestString(ctx, kind), value:guestString(ctx, value)};
        },
        ui_ready: () => !pending,
        ui_matched: () => matched,
        ui_number: (ctx, key) => get(ctx, key),
        ui_coordinate: (ctx, key) => get(ctx, key),
        ui_string: (ctx, key) => copyText(ctx, get(ctx, key)),
        ui_string_bytes: (ctx, key) => Buffer.byteLength(get(ctx, key)),
      },
    });
    const advance = () => {
      while (!steps.next().done) {
        if (pending) return;
      }
      steps = undefined;
    };
    try {
      await use(entry => {
        if (steps) throw new Error('Unfinished Tower selection');
        steps = selectedTestSteps(host, '.tower/tests/editor_browser/' + entry + '_test.tower',
          100000, {suffix:'_browser_test.tower'}, 256);
        advance();
        return async (phase, observations) => {
          expect(pending?.phase, entry).toBe(phase);
          values = observations;
          pending = undefined;
          advance();
          while (pending && !pending.phase) {
            const {locator, operation, value} = pending;
            try { await match(locator, operation, value); matched = true; }
            catch (error) { failure = error; matched = false; }
            pending = undefined;
            try { advance(); }
            catch (error) {
              if (failure) throw new AggregateError([error, failure], error.message + '\n' + failure.message);
              throw error;
            }
          }
          values = undefined;
        };
      });
      if (steps && testInfo.status === 'passed') throw new Error('Missing browser phase ' + pending?.phase);
    } finally {
      steps?.return();
      host.close();
    }
  },
});
export {expect};
