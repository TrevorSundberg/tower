// Transport the actual project uploads and copy each terminal observation to the selected Tower test.
import {registerBrowserCases} from './module_case_host.mjs';
import {readFile} from 'node:fs/promises';
import {files} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openTower} from './compiler_test_host.mjs';
import {openObservations} from './browser_observations.mjs';
import {copyText} from './guest_text.mjs';

const root = '.tower/tests/';
await registerBrowserCases('../../scaffolding/tests/fixture_selection/browser_cases.tower', async (entry, chunks, suffix, _context, ...goldens) => {
  const results = new Map();
  const handles = new Set();
  const encoder = new TextEncoder();
  const tower = await openTower({imports:{
    fixture_result_number(context, name, field) {
      const value = results.get(guestString(context, name))[guestString(context, field)];
      if (typeof value !== 'boolean' && !Number.isSafeInteger(value)) throw new Error('Missing numeric fixture observation');
      return Number(value);
    },
    fixture_result_text(context, name, field, data, capacity) {
      const row = results.get(guestString(context, name));
      const key = guestString(context, field);
      const value = key === 'errorFile' ? row.errorFile ?? '' : row[key];
      if (typeof value !== 'string') throw new Error('Missing fixture text: ' + key);
      const bytes = encoder.encode(value);
      if (bytes.length <= Number(capacity)) context.memory().set(bytes, Number(data));
      return bytes.length;
    },
  }});

  const project = new Map(files.map(file => [file.path, file]));
  const expected = new Map();
  for (const name of goldens) {
    expected.set(name, await readFile(new URL('../../scaffolding/tests/' + name, import.meta.url), 'utf8'));
  }
  const release = handle => {
    tower.destroyExecution(handle);
    handles.delete(handle);
  };
  const run = await openObservations({
    fixture_read(context, name) {
      const path = guestString(context, name);
      return copyText(context, expected.get(path) ?? fixtureSource(root + path));
    },
    fixture_upload(context, name, value) {
      const path = root + guestString(context, name);
      if (value) project.set(path, {path, text:guestString(context, value)});
      else project.delete(path);
    },
    fixture_mount() { tower.mountFiles([...project.values()]); },
    fixture_select(context, entry, pointerBytes) {
      tower.configureModules({entry:root + guestString(context, entry), files:[...project.values()]});
      const handle = tower.compileTests({pointerBytes});
      handles.add(handle);
      return handle;
    },
    fixture_release(_, handle) { release(handle); },
  }, {
    fixture_observe(context, name, handle, budget) {
      const row = {count:tower.testCount(handle), ...tower.execute(handle, budget)};
      results.set(guestString(context, name), row);
      return [row];
    },
  });
  try { await run(entry, undefined, chunks, suffix); }
  finally { for (const handle of handles) release(handle); }
});
