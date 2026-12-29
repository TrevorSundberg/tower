// The checks of await_checks.tower and mixed_checks.tower, for Node
// (await_run.mjs) and browsers (page.mjs). Each async function is compared with
// the same function in JavaScript.
import {instantiate} from '../../library/js/bridge.mjs';
import {instantiate as instantiateWithFibers} from '../../library/js/fibers.mjs';
import {awaits} from '../../library/js/await.mjs';

const wait = (value, turns = 2) => turns ? Promise.resolve().then(() => wait(value, turns - 1)) : value;
const reject = (message, turns = 2) => wait(0, turns).then(() => { throw new Error(message); });
const settle = promise => promise.then(value => ({value}), error => ({error: `${error.name}: ${error.message}`}));
const text = value => value === undefined ? 'undefined' : JSON.stringify(value, (key, item) => item === undefined ? 'undefined' : item);
function equal(actual, expected, what) {
  if (text(actual) !== text(expected)) throw new Error(`${what}: got ${text(actual)}, expected ${text(expected)}`);
}

const model = {
  async sum(values, limit) {
    let total = 0;
    for (const value of values) {
      const item = await value;
      if (item < 0) continue;
      if (item > limit) break;
      total += item;
    }
    return total;
  },
  async cleanup(log, value) {
    try {
      let result;
      try { log.push('wait'); result = await value; log.push('resumed'); } finally { log.push('inner'); }
      await null;
      return result;
    } finally { log.push('outer'); }
  },
  async storage(value) { return 16 + 0.5 + await value + 6 + 1 + 2 + 30 + 4; },
  async operands(log, a, b) {
    let first = 1;
    first += await a * 10 + await b;
    const chosen = first > 20 ? await b : 0;
    if (chosen === 0) log.push('zero');
    else if (chosen === 3) { log.push('three'); await a; log.push('waited'); } else return undefined;
    while (first > 20) first -= await b;
    return first;
  },
  async functions(value) {
    let number = 5, left = 2;
    for (let i = 0; i < 2; ++i) {
      if (await value > 1) { number *= 3; if (number > 10) number += left++; }
    }
    return number * 100 + left;
  },
  async fields(list, value) { await value; await value; return list.length + 0.5 + 3; },
  async nothing() { return 'at once'; },
  async nested(values) { return await model.sum(values, 100); },
};

// `exhaust` takes all memory that the module can get, up to 4 GiB of addresses.
async function awaitChecks(bytes, {exhaust = false} = {}) {
  const bridge = await instantiate(bytes, {extensions: [awaits]});
  let checks = 0;
  async function check(name, make) {
    const expected = make(), actual = make();
    const [a, b] = await Promise.all([settle(model[name](...expected)), settle(bridge.call('await_' + name, ...actual))]);
    equal(b, a, name);
    const logs = list => list.filter(Array.isArray).map(items => items.filter(item => typeof item === 'string'));
    equal(logs(actual), logs(expected), name + ' log');
    ++checks;
  }
  async function all() {
    await check('sum', () => [[wait(1), 2, wait(-5), wait(3, 5)], 50]);
    await check('sum', () => [[wait(1), 99, wait(3)], 50]);
    await check('sum', () => [[], 50]);
    await check('sum', () => { const bad = reject('bad'); bad.catch(() => {}); return [[wait(1, 9), bad, 4], 50]; });
    await check('cleanup', () => [[], wait('value')]);
    await check('cleanup', () => [[], reject('no')]);
    await check('storage', () => [wait(0.25)]);
    await check('operands', () => [[], wait(2), wait(3)]);
    await check('operands', () => [[], 1, 4]);
    await check('operands', () => [[], wait(3), wait(9)]);
    await check('functions', () => [wait(2)]);
    await check('functions', () => [wait(1)]);
    await check('fields', () => [[1, 2, 3, 4], wait(1)]);
    await check('nothing', () => []);
    await check('nested', () => [[wait(4), wait(5)]]);
  }
  await all();
  const live = bridge.live, heap = bridge.exports.await_heap();
  for (let i = 0; i < 200; ++i) await Promise.all([all(), all(), all()]);
  equal(bridge.live, live, 'live handles');
  equal(bridge.exports.await_heap(), heap, 'heap');
  // A thenable sees the handles held at each wait of a long loop.
  let most = 0;
  const thenable = {then(resolve) { most = Math.max(most, bridge.live); resolve(2); }};
  equal(await bridge.call('await_scoped', thenable, 500), 1000, 'scoped');
  if (most > live + 8) throw new Error(`A loop with scopes held ${most - live} handles`);
  // A trap rejects the promise and loses the frame, but no handle.
  equal(await settle(bridge.call('await_trapped', wait(1))), {error: 'RuntimeError: Expected trap'}, 'trap');
  equal(bridge.live, live, 'live handles after a trap');
  if (exhaust) {
    // Without memory for the frame, the promise rejects and nothing runs.
    const refused = settle(bridge.call('await_no_frame', [1]));
    equal(bridge.exports.await_had_no_frame(), 1, 'all memory was taken');
    equal(await refused, {error: 'RangeError: No memory for a Tower async call'}, 'no frame');
    equal(bridge.live, live, 'live handles without a frame');
    await all();
  }
  return `await checks passed (${checks})`;
}

// Fibers and async functions in one module.
async function mixedChecks(bytes) {
  const bridge = await instantiateWithFibers(bytes, {extensions: [awaits]});
  const live = bridge.live;
  const results = await Promise.all([1, 2, 3, 4, 5].map(id => bridge.call('mixed_both', id, wait(id, id))));
  equal(results, [1, 2, 3, 4, 5].map(id => 4 * id + 6), 'fibers and async functions');
  equal(await settle(bridge.call('mixed_wrong')), {error: 'TypeError: js_await works only in a Tower fiber (js_async)'}, 'js_await in an async function');
  equal(bridge.live, live, 'live handles of the mixed checks');
  return 'mixed fiber and await checks passed';
}

export {awaitChecks, mixedChecks};
