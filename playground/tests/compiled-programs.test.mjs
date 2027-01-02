import {test} from 'node:test';
import assert from 'node:assert/strict';
import {existsSync} from 'node:fs';
import {readFile} from 'node:fs/promises';
import {executeWasm} from '../src/llvm-host.mjs';
import {llvmWasm, programsWasm} from './build_files.mjs';

// The programs of the rows "execution/every form of ..." of the check, in their order. Those rows show that the
// forms of a program agree. Here it runs as WebAssembly, in the memory of a page. The complete check makes one
// program of all with the compiler for this computer, which is faster. A page's compiler takes one group at a time.
const groups = [
  `language_control language_collections language_enums compiler_batch backend_popcount backend_stack
   backend_import_constants operators null_operators byte_literals implicit_conversions text_equality method_calls
   number_literals array_copies integer_shifts shift_counts condition_branches local_values asked_types
   comptime_operands type_functions_in_blocks`,
  'computed_type_arguments function_values narrow_integers named_initialization body_continuation struct_values',
  'statement_forms', 'entity_storage_matrix work_schedule_matrix entity_views generic_registry', 'entities',
].map(text => text.split(/\s+/));

async function programs() {
  const signatures = {abort:[], platform_write:['u32', 'u8*', 'usize']};
  try { return [{names:groups.flat(), compiled:{signatures, wasm:await readFile(programsWasm)}}]; }
  catch (error) { if (error.code !== 'ENOENT' || process.env.TOWER_TEST_PROGRAMS_WASM) throw error; }
  const {builtins, loadLLVM} = await import('./compiler-fixtures.mjs');
  const compiler = await loadLLVM(await readFile(llvmWasm), undefined, builtins.foundation);
  return groups.map(names => {
    const compiled = compiler.compile(names.map(name => `import tests.${name};`).join(' '));
    assert.equal(compiled.status, 'compiled', compiled.error);
    return {names, compiled};
  });
}

test('programs print the same as WebAssembly', async () => {
  for (const {names, compiled} of await programs()) {
    const wanted = await Promise.all(names.map(name => {
      const file = new URL(`../../scaffolding/tests/${name}.expected`, import.meta.url);
      return existsSync(file) ? readFile(file, 'utf8') : '0\n';
    }));
    const result = await executeWasm(compiled);
    assert.equal(result.status, 'done', result.error);
    assert.ok(!result.outputTruncated, 'Truncated output');
    assert.equal(result.output, wanted.join('').replaceAll('\r\n', '\n'));
  }
});
