import {test} from 'node:test';
import {openObservations} from './browser_observations.mjs';
import {readFile} from 'node:fs/promises';
import {copyFormatBytes, formatterImports} from './formatter_host.mjs';
import {files} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openTower, runSelectedTest} from './compiler_test_host.mjs';

const owner = '.tower/compiler/syntax_session_format';
const inputs = 'compiler/syntax_session_format_inputs/';
const root = new URL('../../scaffolding/', import.meta.url);
const oracles = new Map();
for (const name of ['declarations', 'declarations_foundation', 'comments', 'refusal', 'increment', 'affixes']) {
  const path = inputs + name + '.expected';
  oracles.set(path, await readFile(new URL(path, root)));
}

const checks = await openTower({imports:{
  format_case_read(context, path, size) {
    const name = guestString(context, path);
    return copyFormatBytes(context, oracles.get(name) ?? fixtureSource('.tower/' + name), size);
  },
  ...formatterImports(() => {
    checks.configureModules({entry:'input.tower'});
    return checks;
  }),
}});

// The public API provides the compiler services to these same assertion bodies.
// Select their checked-in helper as the browser owner to avoid compiling a
// second copy of the production parser inside the assertion interpreter.
const cases = owner + '_cases';
const provider = cases + '_provider.tower';
const browserProvider = await readFile(new URL('./fixtures/formatter_port/browser_provider.tower', import.meta.url), 'utf8');
const libraries = ['library/testing', 'library/test_fixtures', 'library/vector', 'backend/text']
  .map(path => '.tower/' + path + '.tower');
const checkerFiles = files.filter(({path}) => (path.startsWith(cases) && path !== provider) || libraries.includes(path));
checks.configureModules({files:[...checkerFiles, {path:provider, text:browserProvider}]});
function check(name) {
  runSelectedTest(checks, cases + '.tower', undefined, {suffix:'_' + name + '_test.tower'});
}

const observe = await openObservations();

test('source and foundation formatting share declaration spacing and indentation', () => check('declarations'));
test('comments, strings and replacement invocations retain their original meaning', () => check('comments'));
test('formatting refuses a layout that changes custom lexical meaning', () => {
  const pending = checks.create(fixtureSource('.tower/' + inputs + 'declarations.tower'));
  let step;
  try { step = checks.step(pending); }
  finally { checks.destroy(pending); }
  observe('tests/formatter_pending', [{...step, inspection:checks.inspect(pending).error}]);
  check('refusal');
});
test('custom prefix and postfix operators attach to their operand, including increment', () => check('increment'));
test('affix spacing follows rule shape, keeps infix spacing and separates adjacent operators', () => check('affixes'));
