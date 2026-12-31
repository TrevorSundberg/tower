import {test} from 'node:test';
import {readFileSync, readdirSync} from 'node:fs';
import path from 'node:path';
import {homedir} from 'node:os';
import {refreshCompilerSources} from '../src/projects.mjs';
import {selectedCases, bedrockModuleHost, moduleHost, moduleText as copyText} from './module_case_host.mjs';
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

// With TOWER_WEBIDL_DESCRIBE, a WebIDL project prints the name of its entry and builds nothing.
// Run the projects in the interpreter, which has the C functions that they need for that.
async function webidlEntries(files) {
  let written, status;
  const host = await moduleHost({project:{library:'.'}, imports:{
    getenv: (ctx, name) => guestString(ctx, name) === 'TOWER_WEBIDL_DESCRIBE' ? copyText(ctx, '1') : 0,
    strlen: (ctx, text) => Buffer.byteLength(guestString(ctx, text)),
    strcmp: (ctx, left, right) => Buffer.compare(Buffer.from(guestString(ctx, left)), Buffer.from(guestString(ctx, right))),
    write(ctx, _file, text, length) {
      written += Buffer.from(ctx.memory().subarray(Number(text), Number(text) + Number(length)));
      return length;
    },
    exit(_ctx, code) { status = code; throw new Error('exit'); },
  }});
  try {
    host.mountFiles([...files].map(([path, text]) => ({path, text})));
    for (const [name, text] of files) {
      if (path.posix.basename(name) !== 'webidl_project.tower') continue;
      written = ''; status = undefined;
      host.configureModules({entry:name});
      const project = host.compile(text), result = host.execute(project, 100_000);
      host.destroyExecution(project);
      if (status !== 0) throw new Error(name + ' did not name its entry: ' + (status ?? result.error));
      const directory = path.posix.dirname(name) + '/', entry = written.trim();
      if (!/^[A-Za-z_][A-Za-z0-9_]*\.tower$/.test(entry)) throw new Error(name + ' must name one sibling Tower entry');
      if (providerByEntry.has(directory + entry)) throw new Error('Duplicate provider binding for ' + directory + entry);
      providerByEntry.set(directory + entry, 'webgpu_browser');
    }
  } finally { host.close(); }
}

let paths, available, source, offsets, project, recipe, parser, contexts;
const resolved = new Set();
// CLI and CMake entries with build-scoped provider bindings.
const providerByEntry = new Map([
  ['examples/playground_vertex_color/linked.tower', 'webgpu_browser'],
  ['examples/playground_vertex_color/offscreen.tower', 'vulkan'],
  ['examples/shader_package/perspective_entry.tower', 'webgpu_browser'],
  ['examples/shader_package/flat_browser.tower', 'webgpu_browser'],
  ['examples/shader_compute/grid/webidl_entry.tower', 'webgpu_browser'],
  ['examples/shader_compute/indexed/browser/linked.tower', 'webgpu_browser'],
  ['examples/shader_compute/tile/webidl_entry.tower', 'webgpu_browser'],
  ['examples/shader_compute/static_metal/host.tower', 'metal'],
  // host/targets.tower binds this module to one of host/target_*.tower.
  ['library/program.tower', 'target_linux'],
]);
const providerParsers = new Map();
// The build makes these modules: beside the copied entry, or as embedded.NAME with --embed-text.
const generatedByEntry = new Map([
  ['examples/compiled_object/package_anywhere.tower', ['embedded/transformed.tower']],
  ['examples/shader_package/history/vulkan_check.tower', ['products.tower']],
  ['examples/shader_package/static/app.tower', ['vertex_input.tower', 'original_input.tower', 'edited_input.tower']],
]);

async function openProvider(provider) {
  const directory = provider.startsWith('target_') ? 'host/' : 'library/graphics/providers/';
  const moduleAliases = {selected_provider:directory + provider + '.tower'};
  return bedrockModuleHost({project:{library:'.'}, moduleAliases});
}

// Import each entry in a fresh Bedrock session on its provider host.
// Keep every binding under which a shared file was actually reached.
function providerContexts(loaders, entries, files) {
  const contexts = new Map();
  for (const [provider, loader] of loaders) {
    loader.mountFiles(files);
    for (const [entry, binding] of entries) {
      if (provider !== binding) continue;
      const handle = loader.createBedrock('import "./' + entry + '";');
      try {
        const step = loader.step(handle);
        if (step.nodes?.[0]?.label !== 'ImportDeclaration' || step.error) {
          throw new Error(entry + ' (' + provider + '): ' + (step.error || 'Expected an import declaration'));
        }
        for (const file of loader.dependencies()) {
          if (!contexts.has(file)) contexts.set(file, new Set());
          contexts.get(file).add(provider);
        }
      } finally { loader.destroy(handle); }
    }
    loader.mountFiles([]);
  }
  return contexts;
}

let entryConfigured, generatedPaths, providers, provider, loader;
const check = selectedCases('module_path_names_cases', {
  path_count: () => paths.length,
  path_source_count: () => available.size,
  path_name: (ctx, index) => copyText(ctx, paths[index]),
  path_read_imports(ctx, name) {
    const file = guestString(ctx, name);
    source = available.get(file);
    generatedPaths = generatedByEntry.get(file)?.map(name => path.posix.join(path.posix.dirname(file), name));
    providers = [...(contexts.get(file) ?? [undefined])];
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
  path_context_count: () => providers.length,
  path_select_context(_ctx, index) {
    provider = providers[index];
    loader = provider === undefined ? parser : providerParsers.get(provider);
    entryConfigured = false;
  },
  path_import_resolves(ctx, importer, index) {
    const file = guestString(ctx, importer), suffix = source.slice(offsets[index]);
    const newline = suffix.indexOf('\n'), line = newline < 0 ? suffix : suffix.slice(0, newline);
    const key = (provider ?? '') + '\0' + path.posix.dirname(file) + '\0' + line;
    const cacheable = !generatedPaths;
    if (cacheable && resolved.has(key)) return true;
    if (!entryConfigured) {
      const files = (generatedPaths ?? []).map(path => ({path, text:''}));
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
          console.error('selected_provider for this entry: ' + (provider ?? 'unconfigured'));
        }
        return false;
      }
      const name = step.nodes.find(node => node.role === 'name');
      if (!name) return false;
      if (name.production === null) {
        // Dynamic imports one directory up require an exact quoted filename.
        const mode = step.nodes.find(node => node.role === 'mode');
        if (!mode || !step.nodes.some(node => node.label === 'dynamic' &&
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
  available = new Map(files.map(name => [name, readFileSync(new URL(name, scaffolding), 'utf8')]));
  await webidlEntries(available);
  for (const file of providerByEntry.keys()) {
    if (!available.has(file)) throw new Error('Missing configured provider entry ' + file);
  }
  // The Linux backend imports this module from the native build's import root.
  const registry = 'tower_backend_native_targets.tower';
  const native = process.env.TOWER_NATIVE_BUILD || path.join(homedir(), '.cache', 'tower', 'native');
  available.set(registry, readFileSync(path.join(native, registry), 'utf8'));
  // The compiler in WebAssembly imports this one. A build writes it, with the runtime for its programs as text.
  available.set('tower_runtime.tower', 'import tower;\n');
  paths = [...available.keys(), ...towerFiles(fixtures).map(name => 'playground/tests/fixtures/' + name)];
  parser = await bedrockModuleHost({project:{library:'.'}});
  try {
    for (const provider of new Set(providerByEntry.values())) {
      providerParsers.set(provider, await openProvider(provider));
    }
    contexts = providerContexts(providerParsers, providerByEntry, [...available].map(([path, text]) => ({path, text})));
    // Empty module bodies isolate each declaration's ordinary path resolution.
    const stubs = [...available.keys()].map(path => ({path, text:''}));
    for (const host of [parser, ...providerParsers.values()]) host.mountFiles(stubs);
    await check('owned_paths', 2000);
  } finally {
    for (const loader of providerParsers.values()) loader.close();
    providerParsers.clear();
    parser.close();
    resolved.clear();
    parser = loader = contexts = generatedPaths = paths = available = source = offsets = undefined;
  }
});

test('compiler project upgrades retire unchanged old names and preserve edits', async () => {
  try { await check('upgrade'); }
  finally { project = recipe = undefined; }
});

test('indirect imports retain their entry providers across edits', async () => {
  const files = new Map(), entries = new Map(), loaders = new Map();
  let found;
  const run = selectedCases('module_path_names_cases', {
    context_source(ctx, file, source) { files.set(guestString(ctx, file), guestString(ctx, source)); },
    context_entry(ctx, file, provider) { entries.set(guestString(ctx, file), guestString(ctx, provider)); },
    context_scan() {
      found = providerContexts(loaders, entries, [...files].map(([path, text]) => ({path, text})));
    },
    context_has(ctx, file, provider) { return found.get(guestString(ctx, file))?.has(guestString(ctx, provider)) ?? false; },
  });
  try {
    for (const provider of ['webgpu_browser', 'vulkan']) loaders.set(provider, await openProvider(provider));
    await run('provider_contexts');
  } finally { for (const loader of loaders.values()) loader.close(); }
});
