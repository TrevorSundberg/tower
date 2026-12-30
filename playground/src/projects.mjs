// Project files are plain source text. IndexedDB stores whole project snapshots
// atomically; localStorage is only used for the small last-project preference.
export function liveComputeProject(shaderPackage) {
  return shaderPackage?.profile === 'webidl-live-indexed-compute-v1' || !!shaderPackage?.scriptSelector;
}

export function filePath(path) {
  if (typeof path !== 'string' || !path || path.length > 1024 || /[\\\x00-\x1f:]/.test(path) || path.split('/').some(p => !p || p === '.' || p === '..') || path === '.tower' || path.startsWith('.tower/'))
    throw new Error('Use a relative file path, such as src/main.tower.');
  return path;
}
export function validateProject(project) {
  if (!project || project.version !== 1 || typeof project.name !== 'string' || !project.name.trim() || !Array.isArray(project.files) || !project.files.length)
    throw new Error('Invalid Tower project.');
  if (project.stdin !== undefined && typeof project.stdin !== 'string') throw new Error('Invalid project stdin.');
  if (project.temporalInput !== undefined && typeof project.temporalInput !== 'boolean') throw new Error('Invalid temporal input flag.');
  if (project.runtime !== undefined && !['program', 'temporal', 'graphics', 'script'].includes(project.runtime)) throw new Error('Unknown project runtime.');
  const paths = new Set();
  if (project.library !== undefined && !['.', '.tower'].includes(project.library)) throw new Error('Invalid project library root.');
  if (project.compilerProject !== undefined && typeof project.compilerProject !== 'boolean') throw new Error('Invalid compiler project flag.');
  for (const file of project.files) {
    filePath(file.path);
    if (typeof file.text !== 'string' || paths.has(file.path)) throw new Error('Invalid or duplicate file: ' + file.path);
    paths.add(file.path);
  }
  for (const path of paths) for (let at = path.indexOf('/'); at >= 0; at = path.indexOf('/', at + 1))
    if (paths.has(path.slice(0, at))) throw new Error('A file conflicts with a folder: ' + path);
  for (const [name, text] of Object.entries(project.builtins ?? {})) { filePath(name + '.tower'); if (typeof text !== 'string') throw new Error('Invalid builtin module: ' + name); }
  for (const key of ['bedrock', 'foundation']) if (typeof project.builtins?.[key] !== 'string') throw new Error('Missing built-in: ' + key);
  if (!paths.has(project.active) && !Object.keys(project.builtins).map(name => '.tower/' + name + '.tower').includes(project.active)) project.active = project.files[0].path;
  project.links ??= {};
  for (const [name, bytes] of Object.entries(project.links))
    if (!/^[a-zA-Z0-9._-]{1,128}$/.test(name) || name.startsWith('tower-') || !(bytes instanceof Uint8Array) || bytes.length > 64 * 1024 * 1024)
      throw new Error('Invalid link input: ' + name);
  if (Object.keys(project.links).length > 60) throw new Error('At most 60 link inputs');
  return project;
}
// Only omit exact stock snapshots. The database retains edited sources,
// grammar, links and inputs under their original IDs.
const retiredExamples = new Map([
  ['example:gpu_indirect',['Compute and indirect draw','7db9db12d2a939fc3d0811c5c8041a22dd235aad64e59d9d00c0f4651171fa78']],
  ['example:gpu_vertex_color',['Bound vertex colors','ee676bbc04944845733f8173a2a05234216e732bc00ec6622e0997f0d0bd6e7b']],
  ['example:gpu_perspective',['Perspective triangle','072c66fc6b04ba75df11364974df6ad8d117842bf9eecd1b3a83595c3da3ccbe']],
  ['example:script_import', ['Editable script','ab513b11a339f560f052ecc74ec975e66b3f7d892cdc8642cbb325fef8591dd8','P0']],
  ['example:fare',['Temporal fare meter','c52a8d04ea7e1a6a29db4a856cd7c7e7693dc153ac755766666f0c7937eea724','63']],
  ['example:byte_inspector',['Temporal byte inspector','41a65df98060a6cf7da68a5db43e69f77ba190e63065f60360af300cd6eacbff','A']],
  ['example:tests', ['Tests','ec6095670a35f751a1f209c9018b629d562825f8475953079074f7500f484285']],
  ['example:shader_indirect',['WebGPU indirect draw','dc46ad66a6686e9f6334d0cf55a7e98560463ed7b6a3926e4308a570e9d2a380']],
  ['example:shader_vertex_color',['WebGPU bound vertex colors','38560f4045fd8d170664732fd0253593807dc3b2fb28bfa6c8038b6f975de2c8']],
  ['example:shader_perspective',['WebGPU perspective triangle','988c4d8f0c10a3bebe3b34b55371cb58a83f4fb2e560d3a053c17a2e13ddc25c']],
]);
export async function isRetiredExample(project) {
  const retired = retiredExamples.get(project.id);
  if (!retired || project.name !== retired[0] || Object.keys(project.links ?? {}).length || (project.stdin ?? '') !== (retired[2] ?? '') ||
      Object.keys(project.builtins).length !== Object.keys(project.baseline ?? {}).length ||
      Object.entries(project.builtins).some(([key,text]) => text !== project.baseline?.[key])) return false;
  if (!globalThis.crypto?.subtle) return false;
  const original = retired[1];
  const digest = await sourceDigest(project.files);
  if (project.id === 'example:script_import') {
    if (project.runtime && project.runtime !== 'program') return false;
    if (digest === '756ad1d1ebfc0071011b16a73a7322c6dd7db9b209a133c35e1e3d120c85959a') return true;
  }
  return digest === original;
}
// Saved files can contain examples of the old syntax in comments, strings,
// quoted identifiers and grammar patterns. Leave those and ordinary imports
// like `import script as s;` and `import script .child;` intact.
const savedComment = /\/\/[^\r\n]*|\/\*(?:[^*]|\*(?!\/))*(?:\*\/|$)/;
const savedLiteral = /"(?:\\.|[^"\\\r\n])*"?|'(?:\\.|[^'\\\r\n])*'?|`(?:\\.|[^`\\\r\n])*`?|=\s*\/(?![*/])(?:\\.|[^/\\[\r\n]|\[(?:\\.|[^\\\]\r\n])*\])*\//;
const gap = `(?:\\s|${savedComment.source})`;
const scriptImport = new RegExp(
  `${savedComment.source}|${savedLiteral.source}|(?<![\\w.])(import${gap}+)script\\b(?=${gap}*(?!as\\b)(?:["'\`A-Za-z_]|\\.${gap}*\\.))`, 'g');
export function upgradeDynamicImports(project) {
  let changed = false;
  for (const file of project.files) {
    if (!file.path.endsWith('.tower')) continue;
    const text = file.text.replace(scriptImport, (match, prefix) => prefix ? prefix + 'dynamic' : match);
    if (text !== file.text) { file.text = text; changed = true; }
  }
  return changed;
}
async function sourceDigest(files) {
  const bytes = new TextEncoder().encode(JSON.stringify(files.map(({path,text}) => [path,text])));
  const hash = new Uint8Array(await crypto.subtle.digest('SHA-256',bytes));
  return Array.from(hash,byte => byte.toString(16).padStart(2,'0')).join('');
}
// ZIP exports have fresh IDs. Match the complete published shader set, then
// check the replacement against the Tower stages qualified with that set.
const stockShaderReleases = new Map([
  ['8277922d0205e76fe32dfc7001dd6741ff8a2b9eb288ea9b979462ab484f358a', ['example:gpu_indirect', '407220b86c89ce3239e27d3d99d56aff189b8daa257714ca702a50c38a38bf17']],
  ['1b8278df162cf5d5e4ad7ac01ca2b453e387f168939e3a73509a0f1c044b83dd', ['example:gpu_vertex_color', 'ac05f1c8cd2996547ef34e7390954756206fbc8b014b1f1ca417d36ebf15cf00', 'legacy-bound-stages.json']],
  ['abeeeed8b5e1b4f85f9336737f78846405b55fa25f19ecc0d4a6f1169c0a01ee', ['example:gpu_perspective', '0436d236847c734ab1911d4a9dbdbff9cbe486395f7c61ad0562041d604ab777', 'legacy-perspective-stages.json']],
]);
const byPath = (a, b) => a.path < b.path ? -1 : a.path > b.path ? 1 : 0;
export async function migrateStockGpuShaders(project, exampleSources) {
  const shaders = project.files.filter(file => /\.wgsl$/i.test(file.path));
  if (!shaders.length || !globalThis.crypto?.subtle || !project.builtins['library/graphics/gpu']) return false;
  const release = stockShaderReleases.get(await sourceDigest(shaders.sort(byPath)));
  if (!release) return false;
  const [id, digest, archiveStages] = release;
  let catalog = exampleSources.get(id);
  if (archiveStages && catalog && !catalog.has(shaders[0].path.slice(0, -5) + '.shader.json')) {
    const response = await fetch('./' + archiveStages);
    if (!response.ok) throw Error('Cannot load archived stages for ' + id);
    catalog = new Map([['main.tower', ''], ...await response.json()]);
  }
  if (!catalog?.has('main.tower') || !catalog.has(shaders[0].path.slice(0, -5) + '.shader.json')) return false;
  const stages = Array.from(catalog, ([path, text]) => ({path, text})).filter(file => file.path !== 'main.tower');
  if (await sourceDigest([...stages].sort(byPath)) !== digest) return false;

  // Keep the first Tower source as the application entry. A conflicting user
  // file or directory leaves the whole project available to open and export.
  const files = project.files.filter(file => !file.path.endsWith('.wgsl'));
  if (!files.some(file => file.path.endsWith('.tower'))) return false;
  const next = {...project, files:[...files, ...stages]};
  if (shaders.some(file => file.path === project.active)) next.active = project.active.slice(0, -5) + '.shader.json';
  try { validateProject(next); } catch { return false; }
  project.files = next.files;
  project.active = next.active;
  delete project.shaderPackage;
  return true;
}
// Only upgrade the exact published file set. Leave ZIPs and edited projects
// with their own entry, stage bindings and library namespace.
const priorGraphicsSources = new Map([
  ['example:gpu_vertex_color', ['0b02d4fec6020ef1dfe717e1da7e0150588a1a7de27274bb73b44c7b1f86a4ed',
    'fff7bde9cd304531fedb64f6eb3ee617be9f93372c8b686983b4685862c709b1',
    'ea94503e785346b14537c99d885a87cf410c29175b3314c9abb724b937b82cf0']],
]);
export async function refreshStockSources(project, files, shaderPackage, builtins) {
  if (project.id === 'example:gpu_compute' && shaderPackage?.imports && !project.shaderPackage?.request &&
      !project.shaderPackage?.imports && project.files.length === 3 &&
      globalThis.crypto?.subtle && await sourceDigest(project.files) === 'e1f6edde0e8ddc4f70f2f2f99767db55a8d9060e7786c3e7e8642822baf7820d') {
    if (project.files.some(f => f.path === project.active) && !files.some(f => f.path === project.active))
      project.active = files[0].path;
    // The installed receipt includes the ordered library namespace. A previous
    // stock installation can predate the compiled compute library.
    if (builtins && Object.entries(project.builtins).every(([name,text]) =>
        Object.hasOwn(builtins,name) && project.baseline?.[name] === text))
      project.builtins = {...builtins};
    project.files = files;
    project.shaderPackage = structuredClone(shaderPackage);
    return true;
  }
  const prior = priorGraphicsSources.get(project.id);
  if (prior && shaderPackage?.profile === 'webidl-stage-artifacts-v1' && globalThis.crypto?.subtle &&
      prior.includes(await sourceDigest(project.files)) && (!builtins || Object.entries(project.builtins).every(([name,text]) =>
        Object.hasOwn(builtins,name) && project.baseline?.[name] === text))) {
    if (project.files.some(f => f.path === project.active)) {
      const previous = project.active.split('/').pop();
      const renamed = { 'flat_fragment.tower':'my_fragment_shader.tower', 'vertex.tower':'my_vertex_shader.tower' };
      project.active = files.find(f => f.path === project.active || f.path.endsWith('/' + (renamed[previous] ?? previous)))?.path ?? files[0].path;
    }
    if (builtins) { project.builtins = {...builtins}; project.baseline = {...builtins}; }
    project.files = files;
    project.shaderPackage = structuredClone(shaderPackage);
    return true;
  }
  if (project.id !== 'example:base64' || project.files.length !== 2 || files.length !== 1 || !globalThis.crypto?.subtle) return false;
  if (await sourceDigest(project.files) !== 'd53b37ce77e71adc7249415076c563a83c94ae57c807bcf398d62e8285b5b577') return false;
  if (project.active === 'stdin_groups.tower') project.active = files[0].path;
  project.files = files;
  return true;
}
export function newProject(name, builtins, files = [{path:'main.tower', text:'import tower;\n\nprint(42);\n'}]) {
  return validateProject({version:1, id:crypto.randomUUID(), name, files, active:files[0].path, builtins:{...builtins}, baseline:{...builtins}, links:{}});
}
export async function projectStore() {
  const db = await new Promise((resolve, reject) => {
    const request = indexedDB.open('tower-projects', 1);
    request.onupgradeneeded = () => request.result.createObjectStore('projects', {keyPath:'id'});
    request.onsuccess = () => resolve(request.result);
    request.onerror = () => reject(request.error);
  });
  function transaction(mode, action) {
    return new Promise((resolve, reject) => {
      const tx = db.transaction('projects', mode), request = action(tx.objectStore('projects'));
      tx.oncomplete = () => resolve(request.result);
      tx.onabort = () => reject(tx.error ?? new Error('Project storage transaction aborted.'));
    });
  }
  // A queued write can outlive the page even with an explicit commit. During
  // navigation, hand pending snapshots to the next document in this history
  // entry. Keep IndexedDB authoritative once its transaction completes.
  const key = 'towerPendingProjectWritesV1';
  const revisions = new Map(), pending = new Map();
  let checkpointed = !!history.state?.[key], dirty = checkpointed;
  function checkpoint() {
    if (!dirty) return;
    if (pending.size || checkpointed) {
      const state = {...history.state};
      if (pending.size) state[key] = Array.from(pending.values(), ({project, revision, predecessors}) =>
        ({snapshot:{...project, storageRevision:revision}, predecessors:[...predecessors]}));
      else delete state[key];
      history.replaceState(state, '');
    }
    checkpointed = pending.size > 0;
    dirty = false;
  }
  for (const {snapshot, predecessors} of history.state?.[key] ?? []) {
    validateProject(snapshot);
    // Reconcile against the durable revision atomically. Another tab's newer
    // snapshot must win over a stale navigation entry.
    await transaction('readwrite', store => {
      const request = store.get(snapshot.id);
      request.onsuccess = () => {
        if (predecessors.includes(request.result?.storageRevision)) store.put(snapshot);
        store.transaction.commit();
      };
      return request;
    });
  }
  checkpoint();

  async function list() {
    const projects = await transaction('readonly', store => store.getAll());
    for (const project of projects) {
      revisions.set(project.id, project.storageRevision);
      // IndexedDB preserves shared references. Separate the editable copy before migrations.
      if (project.baseline === project.builtins) project.builtins = {...project.builtins};
      delete project.storageRevision;
    }
    return projects;
  }
  // Until somebody edits a module, the library equals its baseline. IndexedDB
  // preserves shared references, so one copy of the text is enough then.
  function stored(project, revision) {
    const {builtins, baseline} = project;
    const pristine = baseline && Object.keys(baseline).length === Object.keys(builtins).length &&
      Object.keys(builtins).every(name => Object.hasOwn(baseline,name) && builtins[name] === baseline[name]);
    return {...project, baseline:pristine ? builtins : baseline, storageRevision:revision};
  }
  async function save(project) {
    const prior = pending.get(project.id);
    const predecessors = prior?.predecessors ?? new Set([revisions.get(project.id)]);
    if (prior) predecessors.add(prior.revision);
    const revision = crypto.randomUUID();
    // beforeunload precedes the browser's capture of history.state for a
    // reload. pagehide alone is too late. Listen only while writes are pending.
    if (!pending.size) window.addEventListener('beforeunload', checkpoint);
    pending.set(project.id, {project, revision, predecessors});
    dirty = true;
    try {
      await transaction('readwrite', store => {
        const request = store.put(stored(project, revision));
        store.transaction.commit();
        return request;
      });
      revisions.set(project.id, revision);
    } finally {
      if (pending.get(project.id)?.revision === revision) {
        pending.delete(project.id);
        dirty = true;
      }
      if (!pending.size) {
        window.removeEventListener('beforeunload', checkpoint);
        if (checkpointed) checkpoint();
      }
    }
  }
  async function upgradeScriptProject(replacement) {
    let recovered, current;
    await transaction('readwrite', store => {
      const request = store.get(replacement.id);
      request.onsuccess = () => {
        current = request.result;
        if (current && projectSources(current)[0]?.path === 'browser_host.tower') {
          recovered = {...current,id:crypto.randomUUID(),name:current.name+' (saved copy)'};
          store.add(recovered);
        } else if (current) return;
        current = {...replacement,storageRevision:crypto.randomUUID()};
        store.put(current);
      };
      return request;
    });
    for (const project of [recovered,current].filter(Boolean)) {
      revisions.set(project.id,project.storageRevision);
      delete project.storageRevision;
    }
    return [current,...(recovered ? [recovered] : [])];
  }
  return {list, save, checkpoint, upgradeScriptProject};
}

// The first Tower file is the project entry. Tower resolves its import closure.
export function projectSources(project) { return project.files.filter(file => file.path.endsWith('.tower')).slice(0, 1); }

// Retire unchanged bundled paths after a rename; keep edited/user files intact.
export function refreshCompilerSources(project, recipe) {
  const current = new Set(recipe.files.map(file => file.path));
  project.files = project.files.filter(file => current.has(file.path) ||
    file.text !== project.sourceBaseline?.[file.path]);
  for (const file of recipe.files) {
    const saved = project.files.find(saved => saved.path === file.path);
    if (!saved) project.files.push({...file});
    else if (saved.text === project.sourceBaseline?.[file.path]) saved.text = file.text;
  }
  if (!project.files.some(file => file.path === project.active)) project.active = recipe.entry;
  project.sourceBaseline = Object.fromEntries(recipe.files.map(file => [file.path, file.text]));
}
export function projectDiagnostic(result, files) {
  if (result.status !== 'error' || result.errorFile || !files?.length) return result;
  let offset = result.errorOffset ?? 0;
  for (const [index, file] of files.entries()) {
    const length = new TextEncoder().encode(file.text).length;
    if (offset <= length || index === files.length - 1) return {...result, errorFile:file.path, errorOffset:offset};
    offset -= length + 1;
  }
}
