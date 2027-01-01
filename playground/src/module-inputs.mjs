import { configureTower } from './bootstrap.mjs';
import { usedParts } from './fetch-bytes.mjs';
import { decodeBytes } from './host-bytes.mjs';
import { sourceFileOffset } from './offsets.mjs';
// Transport for Tower's module environment. Resolution and dependency discovery
// execute in Tower; this adapter supplies explicit project source capabilities.
// `builtins` is the saved project's library-file collection, not a resolver
// privilege: .tower/tower.tower follows the same lookup as any supplied file.
export function moduleInputs(exports, initial = {}, context = {}, aliases = {}) {
  const allocate = exports.tw_alloc || exports.malloc, free = exports.tw_free || exports.free;
  const environment = exports.frontend_modules_create();
  let state = {entry:'input.tower', files:[], library:'.tower', ...context, builtins:initial};
  let applied = false, accepted, uploads = 0, uploadedBytes = 0, reported = 0;
  const library = names => usedParts('builtin-sources.json', names);
  library(['bedrock', 'foundation', 'tower']);
  function text(value, action) {
    const bytes = new TextEncoder().encode(value), pointer = allocate(bytes.length + 1);
    if (!pointer) throw new Error('Unable to allocate module input');
    try {
      const memory = new Uint8Array(exports.memory.buffer);
      memory.set(bytes, pointer); memory[pointer + bytes.length] = 0;
      return action(pointer, bytes.length);
    } finally { free(pointer); }
  }
  function setEntry(path) {
    text(path, entry => text(state.library, library => exports.frontend_modules_configure(environment, entry, library)));
  }
  function configure(update = {}) {
    // A failed upload retains the requested state for the next partial update.
    // Only a completed upload establishes which inputs the environment accepted.
    applied = false;
    // A complete project request replaces its source capabilities, including
    // removed library files. Partial baseline configuration can still merge.
    state = {...state, ...update, builtins:update.replaceBuiltins ? {...update.builtins} : {...state.builtins, ...update.builtins}};
    const files = [...state.files.filter(file => typeof file.text === 'string'), ...Object.entries(state.builtins).filter(([,source]) => typeof source === 'string')
      .map(([name, source]) => ({path:'.tower/' + name + '.tower', text:source}))];
    // A project may list a builtin again with the same canonical path and text.
    // Aliases, conflicting duplicates and removals require Tower's ordered replacement.
    const next = new Map(files.map(file => [file.path, file.text]));
    const consistent = next.size === files.length || files.every(({path,text}) => next.get(path) === text);
    const reusable = consistent && files.every(({path}) =>
      /^[a-zA-Z0-9_. /-]+$/.test(path) && path.split('/').every(part => part && part !== '.' && part !== '..'));
    const retain = reusable && accepted && [...accepted.keys()].every(path => next.has(path));
    const previous = retain ? accepted : undefined;
    accepted = undefined;
    if (!retain) exports.frontend_modules_clear(environment);
    for (const file of files) {
      if (previous?.get(file.path) === file.text) continue;
      text(file.path, name => text(file.text, (source, length) => {
        if (!exports.frontend_modules_source(environment, name, source, length)) throw new Error('Invalid module input: ' + file.path);
        uploads++; uploadedBytes += length;
      }));
    }
    setEntry(state.entry);
    accepted = reusable ? next : undefined;
    applied = true;
  }
  // Like tower's --providers binding, these paths belong to this host
  // instance. They are never restored from an editable project or ZIP.
  for (const [name, path] of Object.entries(aliases)) {
    text(name, key => text(path, target => exports.frontend_modules_builtin(environment, key, target)));
  }
  configure();
  function string(pointer) {
    const memory = new Uint8Array(exports.memory.buffer);
    return decodeBytes(new TextDecoder(), memory.subarray(pointer, memory.indexOf(0, pointer)));
  }
  // Says which modules of the library its compiles have read.
  function report() {
    // A compiler that somebody saved earlier can't tell.
    if (!exports.frontend_modules_read_count) { library(Object.keys(state.builtins)); return; }
    const names = [];
    for (const count = exports.frontend_modules_read_count(environment); reported < count; reported++) {
      const path = string(exports.frontend_modules_read_name(environment, reported));
      if (path.startsWith('.tower/')) names.push(path.slice('.tower/'.length, -'.tower'.length));
    }
    library(names);
  }
  function scriptRoots() {
    const count = exports.frontend_modules_script_count?.(environment) ?? 0;
    return Array.from({length:count}, (_, i) => string(exports.frontend_modules_script_name(environment,i)));
  }
  return {
    environment, configure, report, scriptRoots, get entry() { return state.entry; }, inputReceipt: () => ({uploads, bytes:uploadedBytes}),
    withProject(project, action) {
      const previous = state;
      try {
        configure({...project,replaceBuiltins:true});
        return action();
      } finally { configure({...previous,replaceBuiltins:true}); }
    },
    createTests(suffix, width) {
      if (!exports.tw_exec_create_tests) throw new Error('This compiler has no playground test entry point');
      if (suffix?.includes('\0')) throw new Error('Invalid test suffix');
      return text(state.entry, entry => {
        const create = pointer => exports.tw_exec_create_tests(environment, entry, pointer, width);
        return suffix ? text(suffix, create) : create(0);
      });
    },
    // The wrapper's imports resolve from its own path, even when its
    // dependency is the active editor. The request keeps its entry on failure.
    installFoundation(source) {
      setEntry('.tower/foundation.tower');
      try { configureTower(exports, source, environment); }
      finally { setEntry(state.entry); }
    },
    hasAppliedBuiltins(builtins) {
      return applied && Object.entries(builtins).every(([name, source]) =>
        typeof source === 'string' && Object.hasOwn(state.builtins, name) && state.builtins[name] === source);
    },
    sourceMap() {
      const files = [], count = exports.frontend_modules_source_count(environment);
      for (let i = 0; i < count; ++i) {
        const first = exports.frontend_modules_source_first?.(environment, i) ?? 0;
        files.push({path:string(exports.frontend_modules_source_name(environment, i)),
          base:exports.frontend_modules_source_base(environment, i), length:exports.frontend_modules_source_length(environment, i),
          ...(first ? {first} : {})});
      }
      return {files, errorFile:string(exports.frontend_modules_error_file(environment)), errorOffset:exports.frontend_modules_error_offset(environment)};
    },
    // Once per successfully parsed project entry, while its graph is still live.
    finishScriptImports() {
      const count = exports.frontend_modules_script_count?.(environment) ?? 0;
      if (!count) return {roots:[], files:[]}; // Includes saved pre-script compilers.
      const module = exports.frontend_modules_root(environment);
      if (!module) throw new Error('The dynamic import graph has already closed');
      exports.frontend_module_finish(module);
      const error = string(exports.frontend_module_error(module));
      if (error) throw new Error(error);
      const roots = scriptRoots();
      const files = [];
      // The wasm32 SyntaxSource prefix is {usize references; vector(u8) name}.
      // Copy its counted name while the environment retains the immutable source.
      const memory = new DataView(exports.memory.buffer), decoder = new TextDecoder('utf-8', {fatal:true});
      const word = Uint32Array.BYTES_PER_ELEMENT;
      for (let i = 0, n = exports.frontend_modules_script_file_count(environment); i < n; i++) {
        const source = exports.frontend_modules_script_file(environment, i);
        const data = memory.getUint32(source + word, true), size = memory.getUint32(source + 2 * word, true);
        files.push(decodeBytes(decoder, new Uint8Array(memory.buffer, data, size)));
      }
      return {roots, files};
    },
    dependencies() {
      const result = [], count = exports.frontend_modules_used_count(environment);
      for (let i = 0; i < count; ++i) {
        const pointer = exports.frontend_modules_used_name(environment, i), memory = new Uint8Array(exports.memory.buffer);
        result.push(decodeBytes(new TextDecoder(), memory.subarray(pointer, memory.indexOf(0, pointer))));
      }
      return [...new Set(result)];
    },
  };
}

export function moduleDiagnostic(result, map) {
  if (result.status !== 'error' || !map) return result;
  if (map.errorFile) return {...result, errorFile:map.errorFile, errorOffset:map.errorOffset};
  const offset = result.errorOffset ?? 0;
  const file = map.files.find(file => offset >= file.base && offset <= file.base + file.length);
  return file ? {...result, errorFile:file.path, errorOffset:sourceFileOffset(file, offset)} : result;
}
