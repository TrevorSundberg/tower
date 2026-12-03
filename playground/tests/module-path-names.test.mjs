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
    else if (root === scaffolding && entry.name === 'webgpu_browser.entry') {
      const source = readFileSync(new URL(name, root), 'utf8').trim();
      if (!/^[A-Za-z_][A-Za-z0-9_]*\.tower$/.test(source)) {
        throw new Error(name + ' must name one sibling Tower entry');
      }
      if (providerByEntry.has(dir + source)) throw new Error('Duplicate provider binding for ' + dir + source);
      providerByEntry.set(dir + source, 'webgpu_browser');
    }
  }
  return files;
}

let paths, available, source, offsets, project, recipe, parser, projectFiles;
const resolved = new Set();
// CLI, CMake and indirect entry modules with build-scoped provider bindings.
const providerByEntry = new Map([
  ['examples/playground_vertex_color/linked.tower', 'webgpu_browser'],
  ['examples/playground_vertex_color/offscreen.tower', 'vulkan'],
  ['examples/shader_package/perspective_entry.tower', 'webgpu_browser'],
  ['examples/shader_package/flat_browser.tower', 'webgpu_browser'],
  ['examples/shader_compute/grid/webidl_entry.tower', 'webgpu_browser'],
  ['examples/shader_compute/indexed/browser/linked.tower', 'webgpu_browser'],
  ['examples/shader_compute/temporal_halo/scene_planes/scene_package.tower', 'webgpu_browser'],
  ['examples/shader_compute/temporal_halo/scene_planes/scene_record.tower', 'webgpu_browser'],
  ['examples/shader_compute/temporal_halo/scene_planes/standalone_module.tower', 'webgpu_browser'],
  ['examples/shader_compute/tile/webidl_entry.tower', 'webgpu_browser'],
  ['examples/shader_compute/static_metal/host.tower', 'metal'],
]);
const providerParsers = new Map();
// The example Makefiles place these generated modules beside their copied entry.
const generatedByEntry = new Map([
  ['examples/shader_package/history/vulkan_check.tower', ['products.tower']],
  ['examples/shader_package/static/app.tower', ['vertex_input.tower', 'original_input.tower', 'edited_input.tower']],
]);
let entryConfigured, generatedPaths;
const check = selectedCases('module_path_names_cases', {
  path_count: () => paths.length,
  path_source_count: () => available.size,
  path_name: (ctx, index) => copyText(ctx, paths[index]),
  path_read_imports(ctx, name) {
    const file = guestString(ctx, name);
    source = readFileSync(available.get(file), 'utf8');
    generatedPaths = generatedByEntry.get(file)?.map(name => path.posix.join(path.posix.dirname(file), name));
    entryConfigured = false;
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
    const loader = providerParsers.get(providerByEntry.get(file)) ?? parser;
    const cacheable = loader === parser && !generatedPaths;
    if (cacheable && resolved.has(key)) return true;
    if (!entryConfigured) {
      const files = generatedPaths ? projectFiles.concat(generatedPaths.map(path => ({path, text:''}))) : projectFiles;
      loader.configureModules({entry:file, files});
      entryConfigured = true;
    }
    const handle = loader.createBedrock(suffix);
    try {
      const step = loader.step(handle), root = step.nodes?.[0];
      if (root?.label !== 'ImportDeclaration' ||
          !loader.dependencies().every(input => available.has(input) || generatedPaths?.includes(input))) {
        const detail = step.error || 'Import did not resolve to an owned or generated module';
        console.error(file + ': ' + line + '\n' + detail);
        if (line.includes('selected_provider')) {
          console.error('selected_provider for this entry: ' + (providerByEntry.get(file) ?? 'unconfigured'));
        }
        return false;
      }
      const name = step.nodes.find(node => node.role === 'name');
      if (!name) return false;
      if (name.production === null) {
        // A single dot after script names an ordinary module under script/.
        // Script imports one directory up require an exact quoted filename.
        const mode = step.nodes.find(node => node.role === 'mode');
        if (!mode || !step.nodes.some(node => node.label === 'script' &&
            node.start === mode.start && node.end === mode.end) ||
            !name.label.startsWith('"../') || name.label.startsWith('"../../')) return false;
      }
      if (cacheable && root.end <= Buffer.byteLength(line)) resolved.add(key);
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
  for (const file of providerByEntry.keys()) {
    if (!available.has(file)) throw new Error('Missing configured provider entry ' + file);
  }
  // The Linux backend imports this module from the native build's import root.
  const registry = 'tower_backend_native_targets.tower';
  const native = process.env.TOWER_NATIVE_BUILD || path.join(homedir(), '.cache', 'tower', 'native');
  available.set(registry, path.join(native, registry));
  paths = [...available.keys(), ...towerFiles(fixtures).map(name => 'playground/tests/fixtures/' + name)];
  // Empty module bodies isolate each declaration's ordinary path resolution.
  projectFiles = [...available.keys()].map(path => ({path, text:''}));
  const project = {library:'.', files:projectFiles};
  parser = await moduleHost({project});
  try {
    for (const provider of new Set(providerByEntry.values())) {
      const moduleAliases = {selected_provider:'library/graphics/providers/' + provider + '.tower'};
      providerParsers.set(provider, await moduleHost({project, moduleAliases}));
    }
    await check('owned_paths', 2000);
  } finally {
    for (const loader of providerParsers.values()) loader.close();
    providerParsers.clear();
    parser.close();
    resolved.clear();
    parser = projectFiles = generatedPaths = paths = available = source = offsets = undefined;
  }
});

test('compiler project upgrades retire unchanged old names and preserve edits', async () => {
  try { await check('upgrade'); }
  finally { project = recipe = undefined; }
});
