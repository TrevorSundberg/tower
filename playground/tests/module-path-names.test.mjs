import {test} from 'node:test';
import {readFileSync, readdirSync} from 'node:fs';
import path from 'node:path';
import {homedir} from 'node:os';
import {refreshCompilerSources} from '../src/projects.mjs';
import {selectedCases, moduleHost, moduleText as copyText} from './module_case_host.mjs';
import {guestString} from './guest_text.mjs';

const scaffolding = new URL('../../scaffolding/', import.meta.url);
const fixtures = new URL('./fixtures/', import.meta.url);
function towerFiles(root, dir = '') {
  const files = [];
  for (const entry of readdirSync(new URL(dir, root), {withFileTypes:true})) {
    const name = dir + entry.name;
    if (entry.isDirectory()) files.push(...towerFiles(root, name + '/'));
    else if (name.endsWith('.tower')) files.push(name);
  }
  return files;
}

let paths, available, source, offsets, project, recipe, parser, providerParser;
const resolved = new Set();
// These WebIDL entry points are compiled with the browser graphics provider catalog.
const providerEntries = new Set([
  'examples/shader_package/perspective_entry.tower',
  'examples/shader_package/flat_browser.tower',
  'examples/shader_compute/grid/webidl_entry.tower',
  'examples/shader_compute/tile/webidl_entry.tower',
]);
const check = selectedCases('module_path_names_cases', {
  path_count: () => paths.length,
  path_source_count: () => available.size,
  path_name: (ctx, index) => copyText(ctx, paths[index]),
  path_read_imports(ctx, name) {
    source = readFileSync(available.get(guestString(ctx, name)), 'utf8');
    offsets = [];
    let start = 0;
    for (const line of source.split('\n')) {
      // Project-owned imports begin at column zero. Bedrock reads the
      // complete declaration at that position, including multiline imports.
      if (line.startsWith('import') && !line.slice(6, 7).trim()) offsets.push(start);
      start += line.length + 1;
    }
    return offsets.length;
  },
  path_import_resolves(ctx, importer, index) {
    const file = guestString(ctx, importer), suffix = source.slice(offsets[index]);
    const newline = suffix.indexOf('\n'), line = newline < 0 ? suffix : suffix.slice(0, newline);
    const key = path.posix.dirname(file) + '\0' + line;
    const loader = providerEntries.has(file) ? providerParser : parser;
    if (loader === parser && resolved.has(key)) return true;
    loader.configureModules({entry:file});
    const handle = loader.createBedrock(suffix);
    try {
      const step = loader.step(handle), root = step.nodes?.[0];
      if (root?.label !== 'ImportDeclaration' || !loader.dependencies().every(input => available.has(input))) return false;
      const name = step.nodes.find(node => node.role === 'name');
      if (!name || name.production === null) return false; // Project-owned code uses unquoted imports.
      if (loader === parser && root.end <= Buffer.byteLength(line)) resolved.add(key);
      return true;
    } finally { loader.destroy(handle); }
  },
  upgrade_open(ctx, saved, update) {
    const read = pointer => {
      const name = guestString(ctx, pointer);
      if (!/^[a-z_]+\.json$/.test(name)) throw new Error('Invalid upgrade fixture ' + name);
      return JSON.parse(readFileSync(new URL('./module_path_names_cases/' + name, import.meta.url), 'utf8'));
    };
    project = read(saved);
    recipe = read(update);
  },
  upgrade_refresh() { refreshCompilerSources(project, recipe); },
  upgrade_count: () => project.files.length,
  upgrade_keys: (_ctx, index) => Object.keys(project.files[index]).length,
  upgrade_field: (ctx, index, key) => copyText(ctx, project.files[index][guestString(ctx, key)]),
  upgrade_active: ctx => copyText(ctx, project.active),
});

test('every owned Tower source path has an ordinary dotted import spelling', async () => {
  const files = towerFiles(scaffolding);
  available = new Map(files.map(name => [name, new URL(name, scaffolding)]));
  // The Linux backend imports this module from the native build's import root.
  const registry = 'tower_backend_native_targets.tower';
  const native = process.env.TOWER_NATIVE_BUILD || path.join(homedir(), '.cache', 'tower', 'native');
  available.set(registry, path.join(native, registry));
  paths = [...available.keys(), ...towerFiles(fixtures).map(name => 'playground/tests/fixtures/' + name)];
  // Empty module bodies isolate each declaration's ordinary path resolution.
  const project = {library:'.', files:[...available.keys()].map(path => ({path, text:''}))};
  parser = await moduleHost({project});
  try {
    providerParser = await moduleHost({project, moduleAliases:{selected_provider:'library/graphics/providers/webgpu_browser.tower'}});
    await check('owned_paths', 2000);
  } finally {
    providerParser?.close();
    parser.close();
    resolved.clear();
    providerParser = parser = paths = available = source = offsets = undefined;
  }
});

test('compiler project upgrades retire unchanged old names and preserve edits', async () => {
  try { await check('upgrade'); }
  finally { project = recipe = undefined; }
});
