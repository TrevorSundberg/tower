import {readFileSync} from 'node:fs';
import {guestString} from './guest_text.mjs';
import {moduleText} from './module_case_host.mjs';

export const engineSession = {path:'session_test.tower',
  text:readFileSync(new URL('./engine_cases/session_test.tower', import.meta.url), 'utf8')};

export function resultImports(current) {
  return {
    engine_field:(ctx, field) => moduleText(ctx, current()[guestString(ctx, field)]),
    engine_truncated:() => current().outputTruncated,
  };
}
