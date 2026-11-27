import {caseRoster} from './selected_test.mjs';
import {readFileSync} from 'node:fs';
import {openTower} from './compiler_test_host.mjs';
import {builtins as grammar} from './compiler-fixtures.mjs';
import {guestString} from './guest_text.mjs';
import {moduleText, selectedCases, truncationFlag} from './module_case_host.mjs';
import {projectDiagnostic} from '../src/projects.mjs';
import {checkStorage} from './project_storage_host.mjs';

const roster = caseRoster('browser_case_roster.tower');
const tower = await openTower({imports:roster.imports});
let rootHost;
const inputs = new URL('./project_cases/inputs/', import.meta.url);
const read = name => readFileSync(new URL(name, inputs), 'utf8');
let files, result, foundation, rawOffset;

function execute(host, handle, format = false) {
  try {
    result = host.execute(handle, 10000) ?? {};
    if (format) foundation = host.foundation(handle).source;
  } finally { host.destroyExecution(handle); }
}

const frontend = selectedCases('project_cases', {
  project_clear() { files = []; },
  project_add(ctx, path, fixture) {
    files.push({path:guestString(ctx, path), text:read(guestString(ctx, fixture))});
  },
  project_run() {
    execute(tower, tower.compileFiles(files), true);
    rawOffset = result.errorOffset;
    result = projectDiagnostic(result, files);
  },
  project_replay() { execute(tower, tower.compile(foundation)); },
  project_add_library() {
    for (const [name,text] of Object.entries(grammar)) files.push({path:name + '.tower', text});
  },
  project_run_entry(ctx, path, directory) {
    const entry = guestString(ctx, path);
    rootHost.configureModules({entry, library:guestString(ctx, directory), files});
    execute(rootHost, rootHost.compile(files.find(file => file.path === entry).text));
    result.dependencies = rootHost.dependencies().join('\n') + '\n';
  },
  project_file_bytes: (_ctx, i) => Buffer.byteLength(files[i].text),
  project_truncated: () => truncationFlag(result),
  // Localization can default or coerce its input. Preserve an invalid raw offset.
  project_offset: () => Number.isSafeInteger(rawOffset) && rawOffset >= 0 && typeof result.errorOffset === 'number'
    ? result.errorOffset : NaN,
  project_field: (ctx, field) => moduleText(ctx, result[guestString(ctx, field)]),
  project_expected: (ctx, fixture) => moduleText(ctx, read(guestString(ctx, fixture))),
});

roster.register(tower, 'projects', async (entry, chunks, suffix) => {
  const [directory, name] = entry.split('/');
  if (directory === 'project_storage_cases') return checkStorage(name, chunks, suffix);
  if (directory !== 'project_cases') throw new Error('Unknown project case directory ' + directory);
  if (name === 'root') rootHost = await openTower();
  files = [];
  await frontend(name, chunks, suffix);
});
