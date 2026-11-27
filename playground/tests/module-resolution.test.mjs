import {test} from 'node:test';
import {readFileSync} from 'node:fs';
import {runToEnd} from '../src/tower-host.mjs';
import {builtins as grammar} from './compiler-fixtures.mjs';
import {moduleHost, selectedCases, truncationFlag, moduleText as copyText} from './module_case_host.mjs';
import {guestString} from './guest_text.mjs';
import {requireStatus} from './selected_test.mjs';

const inputs = new URL('./module_resolution_cases/inputs/', import.meta.url);
function fixture(name) {
  if (name === 'examples/functions.tower')
    return readFileSync(new URL('../../scaffolding/' + name, import.meta.url), 'utf8');
  if (!/^[a-z_]+\.(tower|expected)$/.test(name)) throw new Error('Invalid module fixture ' + name);
  return readFileSync(new URL(name, inputs), 'utf8');
}
const file = (path, text) => ({path, text});
let host, wrapper, files, result;
const check = selectedCases('module_resolution_cases', {
  module_fixture: (ctx, name) => copyText(ctx, fixture(guestString(ctx, name))),
  module_builtin: (ctx, name) => copyText(ctx, grammar[guestString(ctx, name)]),
  module_root_files() {
    // Reinstalling the root library also restores its original upload order.
    for (const name of Object.keys(grammar)) files.delete(name + '.tower');
    for (const [name, source] of Object.entries(grammar)) files.set(name + '.tower', source);
  },
  module_put: (ctx, path, text) => { files.set(guestString(ctx, path), guestString(ctx, text)); },
  module_remove: (ctx, path) => { files.delete(guestString(ctx, path)); },
  module_configure(ctx, entry) {
    host.configureModules({entry:guestString(ctx, entry), library:'.',
      files:Array.from(files, ([path, text]) => file(path, text))});
  },
  module_replace_library(ctx, entry) {
    const builtins = Object.fromEntries(Array.from(files, ([path, text]) => [path.slice(0, -'.tower'.length), text]));
    host.configureModules({entry:guestString(ctx, entry), files:[], builtins, replaceBuiltins:true});
  },
  module_install_with_suffix(ctx, suffix) {
    const source = wrapper + guestString(ctx, suffix);
    try { host.configure(source); }
    catch (error) { return copyText(ctx, error.message); }
    return copyText(ctx, '');
  },
  module_execute(ctx, source, dependencies) {
    const handle = host.compile(guestString(ctx, source));
    try {
      result = host.execute(handle, 10000) ?? {};
      if (dependencies) result.dependencies = host.dependencies();
      return truncationFlag(result);
    } finally { host.destroyExecution(handle); }
  },
  module_parse(ctx, source, format) {
    const handle = host.create(guestString(ctx, source));
    try {
      result = runToEnd(host, handle).end;
      if (format && result.status === 'done') {
        const formatted = host.format(handle);
        result.formatError = formatted.error;
        result.formatted = formatted.source;
      }
    } finally { host.destroy(handle); }
  },
  module_has_format_error: () => result.formatError !== undefined,
  module_field: (ctx, name) => copyText(ctx, result[guestString(ctx, name)]),
  module_dependency_count: () => result.dependencies.length,
  module_dependency: (ctx, index) => copyText(ctx, result.dependencies[index]),
});

const cases = [];
const roster = await moduleHost({threads:{capacity:1}, imports:{
  register_case(ctx, entry, name) {
    return cases.push({entry:guestString(ctx, entry), name:guestString(ctx, name)}) - 1;
  },
  initial_project(ctx, id, entry, library, suffix) {
    cases[id].project = {entry:guestString(ctx, entry), library:guestString(ctx, library), files:[]};
    cases[id].suffix = guestString(ctx, suffix);
  },
  initial_file(ctx, id, path, input) {
    cases[id].project.files.push({path:guestString(ctx, path), input:guestString(ctx, input)});
  },
}});
try {
  const source = readFileSync(new URL('./module_resolution_cases/roster.tower', import.meta.url), 'utf8');
  const handle = roster.compile(source);
  try { requireStatus(roster.execute(handle), 'done'); }
  finally { roster.destroyExecution(handle); }
} finally { roster.close(); }

for (const {entry, name, project, suffix} of cases) test(name, async () => {
  files = new Map();
  wrapper = grammar.foundation + (suffix ? fixture(suffix) : '');
  const initial = project && {...project, files:project.files.map(({path, input}) => file(path, fixture(input)))};
  host = await moduleHost({project:initial, builtins:grammar}, wrapper);
  try { await check(entry, 30); }
  finally { host.close(); host = files = result = undefined; }
});
