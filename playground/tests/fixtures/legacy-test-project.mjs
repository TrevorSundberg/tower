// The retired picker seed used these four source files in this order.
import {readFile} from 'node:fs/promises';

export function legacyTestFiles() {
  return Promise.all(['main.tower', 'score.tower', 'score_test.tower', 'test_points.tower'].map(async path => ({
    path, text:await readFile(new URL('../../../scaffolding/examples/tests/' + path, import.meta.url), 'utf8'),
  })));
}
