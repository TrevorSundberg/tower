import {copyText, guestString} from './guest_text.mjs';
import {runToEnd} from '../src/tower-host.mjs';

export function formatGuest(tower, source) {
  const handle = tower.create(source);
  try { return {...runToEnd(tower, handle).end, formatted:tower.format(handle)}; }
  finally { tower.destroy(handle); }
}

const encoder = new TextEncoder();
export function copyFormatBytes(context, value, size) {
  const data = typeof value === 'string' ? encoder.encode(value) : value;
  if (!(data instanceof Uint8Array)) throw new TypeError('Invalid formatter bytes');
  const pointer = context.allocate(data.length + 1);
  if (!pointer) throw new Error('Unable to allocate formatted text');
  const memory = context.memory();
  memory.set(data, pointer);
  memory[pointer + data.length] = 0;
  new DataView(memory.buffer, memory.byteOffset).setUint32(size, data.length, true);
  return pointer;
}

function field(context, result, refusal, size) {
  if (result.error !== undefined && typeof result.error !== 'string')
    throw new TypeError('Invalid formatter diagnostic');
  if (result.error !== undefined && result.source !== undefined)
    throw new TypeError('Ambiguous formatter response');
  if (result.source !== undefined && typeof result.source !== 'string')
    throw new TypeError('Invalid formatter source');
  const value = refusal ? result.error : result.source;
  return value === undefined ? 0 : copyFormatBytes(context, value, size);
}

// Each suite owns its most recent response, including the complete span table.
export function formatterImports(subject, observation = {}) {
  return {
    browser_format(context, input) {
      const parse = formatGuest(subject(), guestString(context, input));
      observation.parse = parse;
      observation.result = parse.formatted;
      return copyText(context, parse.status);
    },
    browser_parse_truncated: () => Boolean(observation.parse.outputTruncated),
    browser_parse_diagnostic: context => copyText(context, observation.parse.error ?? observation.parse.status),
    browser_format_field: (context, refusal, size) => field(context, observation.result, refusal, size),
    format_case_foundation(context, input, size) {
      const host = subject();
      const handle = host.compile(guestString(context, input));
      try {
        observation.result = host.foundation(handle);
        return field(context, observation.result, false, size);
      } finally { host.destroyExecution(handle); }
    },
  };
}
