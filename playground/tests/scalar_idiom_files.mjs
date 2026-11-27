import {readFileSync} from 'node:fs';
import {fixtureSource} from './compiler_test_host.mjs';

export function scalarIdiomSource(stem) {
  return fixtureSource('.tower/tests/scalar_idioms/' + stem + '.tower');
}

export function scalarIdiomExpected(stem) {
  return readFileSync(new URL('../../scaffolding/tests/scalar_idioms/' + stem + '.expected', import.meta.url));
}
