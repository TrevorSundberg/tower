import {readFileSync} from 'node:fs';

export function readSource(path) {
  return readFileSync(new URL(path, import.meta.url), 'utf8');
}
