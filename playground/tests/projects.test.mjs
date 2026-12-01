import {test} from 'node:test';
import {readFileSync} from 'node:fs';
import {openTower} from './compiler_test_host.mjs';
import {builtins as grammar, files as compilerFiles} from './compiler-fixtures.mjs';
import {guestString} from './guest_text.mjs';
import {moduleText, selectedCases} from './module_case_host.mjs';
import {projectDiagnostic} from '../src/projects.mjs';
import {checkStorage} from './project_storage_host.mjs';
import {legacyTestFiles} from './fixtures/legacy-test-project.mjs';

const tower = await openTower();
let rootHost;
const inputs = new URL('./project_cases/inputs/', import.meta.url);
const read = name => readFileSync(new URL(name, inputs), 'utf8');
let files, result, foundation;

function execute(host, handle, format = false) {
  try {
    result = host.execute(handle, 10000);
    if (result.outputTruncated) throw new Error('Truncated project output');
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
    result = projectDiagnostic(result, files);
  },
  project_select(ctx, path, suffix) {
    tower.configureModules({entry:guestString(ctx, path), files});
    const handle = tower.compileTests({suffix:guestString(ctx, suffix)});
    const count = tower.testCount(handle);
    execute(tower, handle);
    return count;
  },
  project_rename(ctx, from, to) {
    files.find(file => file.path === guestString(ctx, from)).path = guestString(ctx, to);
  },
  project_edit(ctx, path, from, to) {
    const file = files.find(file => file.path === guestString(ctx, path));
    const before = guestString(ctx, from);
    if (!file.text.includes(before)) throw new Error('Missing fixture text in ' + file.path);
    file.text = file.text.replace(before, guestString(ctx, to));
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
  project_offset() {
    if (!Number.isSafeInteger(result.errorOffset) || result.errorOffset < 0)
      throw new Error('Invalid project diagnostic offset');
    return result.errorOffset;
  },
  project_field: (ctx, field) => moduleText(ctx, result[guestString(ctx, field)]),
  project_expected: (ctx, fixture) => moduleText(ctx, read(guestString(ctx, fixture))),
});
function checkFrontend(name) {
  files = [];
  return frontend(name);
}
test('project binds across files, preserves effect order and canonical round trips', () => checkFrontend('binding'));
test('imported project files have isolated grammars and byte-correct diagnostics', () => checkFrontend('grammar'));
test('cross-file semantic and specialized template diagnostics retain file coordinates', () => checkFrontend('template'));
test('ZIP round trips large Unicode files, builtins, order and link bytes', () => checkStorage('archive'));
test('ZIP migration preserves the application and custom shader files', () => checkStorage('shader_archive'));
test('project paths and damaged archives cannot corrupt a drive', () => checkStorage('rejection'));
test('mounting replaces the WASI drive, directories and open file descriptors', () => checkStorage('remount'));
test('compilation accepts source above the previous 128 KiB limit', () => checkFrontend('large'));
test('an explicit project-root library resolves sibling imports from nested build entries', async () => {
  rootHost = await openTower();
  await checkFrontend('root');
});

test('selected project tests follow owner, companion, edits and imports in a retained reactor', async () => {
  files = await legacyTestFiles();
  files.push(compilerFiles.find(file => file.path === '.tower/library/testing.tower'));
  await frontend('selection');
});

test('compiler sources support owner and direct companion selection', async () => {
  files = compilerFiles;
  await frontend('compiler_selection');
});
