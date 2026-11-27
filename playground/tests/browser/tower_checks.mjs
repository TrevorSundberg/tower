// Playwright owns asynchronous locators and retries. The selected Tower test
// requests a named snapshot at each interaction and checks its observations.
import {test as base, expect} from '@playwright/test';
import {readFile} from 'node:fs/promises';
import {builtins, loadTowerBytes} from '../compiler-fixtures.mjs';
import {selectedTestSteps} from '../selected_test.mjs';
import {copyText, guestString} from '../guest_text.mjs';

export function waitForPlaygroundReady(page) {
  return expect(page.locator('#status'), 'Waiting for the playground to finish parsing')
    .toContainText('Complete');
}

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

// The guest supplies the matcher and expected literal. Live references such as
// Worker handles stay in the browser host. A poll always receives a callback.
async function compare({actual, reference, message, timeout}, {method, format, argument, property}) {
  const parts = method.split('.');
  const matcher = parts.pop();
  const poll = parts.includes('poll');
  let assertion = poll ? expect.poll(actual, {message, timeout}) :
    parts.includes('soft') ? expect.soft(actual, message) : expect(actual, message);
  if (parts.includes('not')) assertion = assertion.not;
  const args = property ? [property] : [];
  switch (format) {
    case 'none': break;
    case 'text': args.push(argument); break;
    case 'json': args.push(JSON.parse(argument)); break;
    case 'number': args.push(argument); break;
    case 'reference': args.push(reference); break;
    default:
      if (!format.startsWith('regex:')) throw new Error('Unknown expectation format ' + format);
      args.push(new RegExp(argument, format.slice(6)));
  }
  if (!poll && timeout !== undefined) args.push({timeout});
  await assertion[matcher](...args);
}

export const test = base.extend({
  scenario: async ({checks, page}, use) => {
    await use((entry, bindings = {}, snapshots = {}) => {
      const operations = {
        goto: url => page.goto(url),
        reload: () => page.reload(),
        click: selector => page.locator(selector).click(),
        check: selector => page.locator(selector).check(),
        uncheck: selector => page.locator(selector).uncheck(),
        ...bindings,
      };
      return checks(entry, ({phase, argument}) => {
        if (Object.hasOwn(operations, phase)) return operations[phase](argument);
        if (argument !== undefined) throw new Error('Unknown browser interaction ' + phase);
        return page.locator(phase);
      }, snapshots);
    });
  },
  observations: async ({checks}, use) => {
    await use((entry, page) => {
      const verify = checks(entry);
      const observe = (name, actual, options) => verify(name, {actual, ...options});
      observe.locator = (selector, options) => observe(selector, page.locator(selector), options);
      return observe;
    });
  },
  checks: async ({request}, use, testInfo) => {
    // Only the synchronously executing guest owns the host imports. A fixture
    // may be suspended at a phase while the case runs on the same reactor.
    let active;
    const selections = new Set();
    const get = (ctx, key) => {
      const name = guestString(ctx, key);
      if (!Object.hasOwn(active.values, name)) throw new Error('Missing browser observation ' + name);
      return active.values[name];
    };
    const bytes = process.env.TOWER_TEST_WASM ? await readFile(process.env.TOWER_TEST_WASM) :
      await (await request.get('/tower.wasm', {failOnStatusCode:true})).body();
    const host = await loadTowerBytes(bytes, undefined, builtins.foundation, undefined, undefined, {
      threads:{capacity:1}, imports:{
        ui_phase_options(ctx, argument, timeout) {
          active.phaseOptions = {argument:argument ? guestString(ctx, argument) : undefined, timeout:timeout || undefined};
        },
        ui_phase(ctx, name) {
          active.pending = {phase:guestString(ctx, name), ...active.phaseOptions};
          active.phaseOptions = undefined;
        },
        ui_peek(ctx, name) { active.pending = {peek:guestString(ctx, name)}; },
        ui_agrees: () => active.agrees,
        ui_expect(ctx, method, format, argument, property) {
          active.pending = {method:guestString(ctx, method), format:guestString(ctx, format),
            argument:guestString(ctx, argument), property:guestString(ctx, property)};
        },
        ui_expect_number(ctx, method, argument) {
          active.pending = {method:guestString(ctx, method), format:'number', argument};
        },
        ui_boolean(ctx, key) {
          const value = get(ctx, key);
          if (typeof value !== 'boolean') throw new Error('Expected a boolean browser observation');
          return value;
        },
        ui_match(ctx, key, kind, value) {
          active.pending = {locator:get(ctx, key), operation:guestString(ctx, kind), value:guestString(ctx, value)};
        },
        ui_ready: () => !active.pending,
        ui_matched: () => active.matched,
        ui_number: (ctx, key) => get(ctx, key),
        ui_coordinate(ctx, key) {
          const value = get(ctx, key);
          if (typeof value !== 'number') throw new Error('Expected a numeric browser observation');
          return value;
        },
        ui_string: (ctx, key) => copyText(ctx, get(ctx, key)),
        ui_string_bytes: (ctx, key) => Buffer.byteLength(get(ctx, key)),
      },
    });
    const advance = selection => {
      active = selection;
      while (!selection.steps.next().done) {
        if (selection.pending) return;
      }
      selections.delete(selection);
    };
    const supplyPhase = (selection, name) => {
      while (selection.pending?.peek !== undefined) {
        selection.agrees = selection.pending.peek === name;
        selection.pending = undefined;
        advance(selection);
      }
    };
    try {
      await use((entry, resolve, snapshots = {}) => {
        const selection = {};
        selection.steps = selectedTestSteps(host, '.tower/tests/editor_browser/' + entry + '_test.tower',
          100000, {suffix:'_browser_test.tower'}, 256);
        selections.add(selection);
        advance(selection);
        const verify = async (phase, observations) => {
          supplyPhase(selection, phase);
          expect(selection.pending?.phase, entry).toBe(phase);
          selection.values = observations;
          selection.pending = undefined;
          advance(selection);
          while (selection.pending && !selection.pending.phase && selection.pending.peek === undefined) {
            const pending = selection.pending;
            let failure;
            try {
              if (pending.method) await compare(observations, pending);
              else await match(pending.locator, pending.operation, pending.value);
              selection.matched = true;
            }
            catch (error) { failure = error; selection.matched = false; }
            selection.pending = undefined;
            try { advance(selection); }
            catch (error) {
              if (failure) throw new AggregateError([error, failure], error.message + '\n' + failure.message);
              throw error;
            }
          }
          selection.values = undefined;
        };
        if (!resolve) return verify;
        return (async () => {
          while (selections.has(selection)) {
            const step = selection.pending;
            if (step.phase === undefined) throw new Error(entry + ' expected a browser phase');
            // Sample related values together, keeping live handles on this page.
            const values = Object.hasOwn(snapshots, step.phase) ? await snapshots[step.phase](step.argument) :
              {actual:await resolve(step)};
            await verify(step.phase, {...values, timeout:step.timeout});
          }
        })();
      });
      if (testInfo.status === 'passed') {
        for (const selection of selections) {
          supplyPhase(selection, undefined);
          if (selections.has(selection)) throw new Error('Missing browser phase ' + selection.pending?.phase);
        }
      }
    } finally {
      for (const selection of selections) selection.steps.return();
      host.close();
    }
  },
});
export {expect};
