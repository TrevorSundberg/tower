// Marshal actual Node API fields into the separate, selected assertion VM.
import {moduleText, selectedCases} from './module_case_host.mjs';
import {guestString} from './guest_text.mjs';

export function observationImports(current) {
  function field(ctx, path) {
    return guestString(ctx, path).split('.').reduce((value, key) => value[key], current());
  }
  return {
    observed_text:(ctx, key) => moduleText(ctx, field(ctx, key)),
    observed_number(ctx, key) {
      const value = field(ctx, key);
      if (!Number.isInteger(value) || value < -0x80000000 || value > 0x7fffffff)
        throw new TypeError('Expected i32 at ' + guestString(ctx, key));
      return value;
    },
    observed_bool(ctx, key) {
      const value = field(ctx, key);
      if (typeof value !== 'boolean') throw new TypeError('Expected boolean at ' + guestString(ctx, key));
      return value;
    },
    observed_null:(ctx, key) => field(ctx, key) === null,
    observed_missing:(ctx, key) => field(ctx, key) === undefined,
  };
}

export function observationSuite(bindings = () => ({}), support = [], settle) {
  let current;
  const check = selectedCases('node_cases', {
    ...observationImports(() => current),
    ...bindings(value => { current = value; }),
  }, settle, ['observations.tower', 'text_patterns.tower', ...support]);
  return async (name, value) => {
    current = value;
    try { await check(name, 500); }
    finally { try { await settle?.(); } finally { current = undefined; } }
  };
}
