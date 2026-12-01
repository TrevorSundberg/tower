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

for (const name of ['language_control', 'language_collections', 'language_enums', 'work_graph', 'work_access',
  'work_resume', 'work_observe', 'compiler_work', 'compiler_batch', 'backend_popcount', 'backend_stack',
  'backend_import_constants']) testMatrixSubject(name);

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
