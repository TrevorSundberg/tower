// The engine runner owns the compiler handles. The observation runner copies
// counted output and the original compiler result fields into the assertion VM.
import {engineSuite} from './engine_case_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {guestString, runLLVM} from './compiler_test_host.mjs';
import {foundationFields} from './language_engine_host.mjs';

export async function byteEngineCase(subject, llvm, expected, imports = {}, reflect) {
  let checker;
  const check = await engineSuite((_directory, engine) => {
    checker = openObservations({...engine, ...imports}, {
      byte_graph(context, handle, budget, canonical, type) {
        const result = subject.execute(handle, budget);
        const foundation = canonical && result.status === 'done' ? subject.foundation(handle) : undefined;
        const fields = type ? reflect(foundation, guestString(context, type)) : {};
        return [{...result, ...foundationFields(foundation), ...fields, expected}];
      },
      async byte_llvm(context, source) {
        return [{...await runLLVM(llvm, guestString(context, source)), expected}];
      },
    });
    return async ({entry, chunks, suffix}) => (await checker)(entry, undefined, chunks, suffix);
  }, {subject});
  await checker;
  return (entry, chunks, suffix) => check({entry, chunks, suffix});
}
