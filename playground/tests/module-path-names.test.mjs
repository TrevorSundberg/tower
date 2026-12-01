import {test} from 'node:test';
import {readFileSync, readdirSync} from 'node:fs';
import path from 'node:path';
import {homedir} from 'node:os';
import {refreshCompilerSources} from '../src/projects.mjs';
import {selectedCases, moduleHost, moduleText as copyText} from './module_case_host.mjs';
import {runToEnd} from '../src/tower-host.mjs';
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

let paths, available, source, matches, project, recipe, parser;
const resolved = new Set();
const check = selectedCases('module_path_names_cases', {
  path_count: () => paths.length,
  path_source_count: () => available.size,
  path_name: (ctx, index) => copyText(ctx, paths[index]),
  path_import_resolves(ctx, importer, text) {
    const file = guestString(ctx, importer), declaration = guestString(ctx, text);
    const key = path.posix.dirname(file) + '\0' + declaration;
    if (resolved.has(key)) return true;
    parser.configureModules({entry:file});
    const handle = parser.createBedrock(declaration);
    try {
      const {events, end} = runToEnd(parser, handle);
      if (end.status !== 'done' || !parser.dependencies().every(input => available.has(input))) return false;
      const name = events.flatMap(event => event.nodes ?? []).find(node => node.role === 'name');
      if (!name || name.production === null) return false; // Project-owned code uses unquoted imports.
      resolved.add(key);
      return true;
    } finally { parser.destroy(handle); }
  },
  path_read(ctx, file) { source = readFileSync(available.get(guestString(ctx, file)), 'utf8'); },
  // Run the supplied ECMAScript multiline expression on the actual file.
  path_scan(ctx, expression) {
    matches = Array.from(source.matchAll(new RegExp(guestString(ctx, expression), 'gm')));
    return matches.length;
  },
  path_capture: (ctx, index, group) => copyText(ctx, matches[index][group]),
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
  parser = await moduleHost({project:{library:'.', files:files.concat(registry).map(path => ({path, text:''}))}});
  try { await check('owned_paths', 2000); }
  finally { parser.close(); resolved.clear(); parser = paths = available = source = matches = undefined; }
});

test('compiler project upgrades retire unchanged old names and preserve edits', async () => {
  try { await check('upgrade'); }
  finally { project = recipe = undefined; }
});
