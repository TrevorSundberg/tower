import {test} from 'node:test';
import {generatedSource} from './compiler-fixtures.mjs';
import {check, checkInvalid, executable, portable, subject, testMatrixSubject, tower} from './semantic_port_fixture.mjs';

test('Tower semantic compiler preserves layouts, bindings, templates, and Foundation round trips', async () => {
  const source = subject('semantics'), runs = {};
  for (const width of [4, 8]) {
    const graph = portable(source, width, false, true);
    runs[width] = {graph, 'graph replay':portable(graph.foundation, width, false, true)};
  }
  runs[4]['source wasm'] = await executable(source);
  runs[4]['canonical wasm'] = await executable(runs[4].graph.foundation);
  check('layouts', runs);
});

// The compiler for this computer runs more programs in all these forms, and faster: see
// scaffolding/tests/program_agreement.tower.
testMatrixSubject('language_control');

test('Tower semantic diagnostics agree between interpreter and LLVM entry points',
  () => checkInvalid('diagnostics', 'semantic_invalid'));

test('Tower-generated deep layout dependencies compile without recursive traversal', async () => {
  const entry = 'layout_depth_source';
  subject(entry);
  const source = await generatedSource(tower, new URL('../../scaffolding/tests/' + entry + '.tower', import.meta.url));
  const runs = {};
  for (const width of [4, 8]) runs[width] = {graph:portable(source, width, false, false)};
  runs[4]['source wasm'] = await executable(source);
  check('deep', runs);
});

test('Tower control-flow parser rejects incomplete and unbraced bodies',
  () => checkInvalid('syntax', 'syntax_invalid'));
