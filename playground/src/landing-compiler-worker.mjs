// Compiler for the landing page's editors. The Tower reactor checks the edited
// project and formats its mapped Foundation, which landing-worker.js runs. It
// warms up in the background so the first edit does not pay grammar setup.
// Highlights follow each compile in a separate message: after a compile the
// first highlighted document parses its imports again, which takes several
// times as long as the compile itself. The syntax listing further down the
// page compiles and runs here as well.
import {loadTower, runToEnd} from './tower-host.mjs';
import {fetchPackage, sha256} from './fetch-bytes.mjs';

const ListingPath = 'increment.tower';
// Interpreter steps per slice, and the slices the listing may take before it stops.
const StepSlice = 1 << 20, StepSlices = 64;
let compiler;

async function fetchOk(url, load = fetch) {
  const response = await load(url);
  if (!response.ok) throw new Error(`${url} returned HTTP ${response.status}`);
  return response;
}

async function open({engineHash, entry, files}) {
  const [bytes, builtins] = await Promise.all([
    fetchOk('./tower.wasm').then(response => response.arrayBuffer()),
    fetchOk('builtin-sources.json', fetchPackage).then(response => response.json()),
  ]);
  // The runner executes this compiler's Foundation and execution ranges.
  if (await sha256(bytes) !== engineHash) throw new Error('tower.wasm changed after the page opened. Reload to edit.');
  const module = await WebAssembly.compile(bytes);
  const tower = await loadTower(module, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, project:{entry, files, library:'.tower', builtins, replaceBuiltins:true}});
  const state = {tower, builtins, highlighted:new Map(), files, listing:undefined};
  compile(state, entry, files);
  highlightFiles(state, files);
  return state;
}

// The demo's files and the listing form one module set. Changing the entry
// between them uploads no module sources again.
function useProject(state, entry, files = state.files) {
  state.files = files;
  const all = state.listing ? [...files, state.listing] : files;
  state.tower.configureModules({entry, files:all, library:'.tower', builtins:state.builtins});
  state.tower.mountFiles(all);
}

function highlights(tower, text) {
  const handle = tower.create(text);
  try {
    runToEnd(tower, handle);
    return tower.inspect(handle).highlights.map(({start, end, kind}) => [start, end, kind]);
  } finally { tower.destroy(handle); }
}

function compile(state, entry, files) {
  const {tower} = state;
  useProject(state, entry, files);
  const handle = tower.compile(files.find(file => file.path === entry).text, {pointerBytes:4});
  try {
    const checked = tower.execute(handle, 0);
    if (checked.status === 'error') return {ok:false, error:checked.error, file:checked.errorFile, offset:checked.errorOffset};
    const image = tower.foundation(handle, true);
    if (!image.executionRanges?.length) throw new Error('The compiler returned no execution ranges');
    return {ok:true, image:{foundation:image.source, executionRanges:image.executionRanges, sourceMap:image.sourceMap}};
  } finally { tower.destroyExecution(handle); }
}

// Compile the listing and run it to the end on Tower's interpreter.
function runListing(state, text) {
  const {tower} = state;
  state.listing = {path:ListingPath, text};
  useProject(state, ListingPath);
  const handle = tower.compile(text, {pointerBytes:4});
  try {
    let output = '';
    for (let slice = 0; slice < StepSlices; slice++) {
      const result = tower.execute(handle, StepSlice);
      output += result.output;
      if (result.status === 'error') return {ok:false, output, error:result.error, file:result.errorFile, offset:result.errorOffset};
      if (result.status !== 'executing') return {ok:true, output};
    }
    return {ok:false, output, error:`The program ran for more than ${StepSlice * StepSlices} steps without finishing`};
  } finally { tower.destroyExecution(handle); }
}

// A file whose text has not changed keeps its last highlights.
function highlightFiles(state, files) {
  return Object.fromEntries(files.map(file => {
    const known = state.highlighted.get(file.path);
    if (known?.text === file.text) return [file.path, known.highlights];
    const result = highlights(state.tower, file.text);
    state.highlighted.set(file.path, {text:file.text, highlights:result});
    return [file.path, result];
  }));
}

self.onmessage = async ({data}) => {
  try {
    if (data.type === 'open') {
      const started = performance.now();
      compiler ??= open(data);
      await compiler;
      postMessage({type:'ready', ms:performance.now() - started});
      return;
    }
    if (!compiler) throw new Error('The compiler was not opened');
    const state = await compiler;
    const started = performance.now();
    if (data.type === 'listing') {
      const result = runListing(state, data.text);
      postMessage({type:'listing', id:data.id, ms:performance.now() - started, ...result});
      if (result.ok) postMessage({type:'listing-highlighted', id:data.id, highlights:highlightFiles(state, [state.listing])[ListingPath]});
      return;
    }
    // In LLVM mode the page compiles elsewhere and asks only for highlights.
    if (data.type === 'highlight') {
      useProject(state, data.entry, data.files);
      postMessage({type:'highlighted', id:data.id, revision:data.revision, highlights:highlightFiles(state, data.files)});
      return;
    }
    const result = compile(state, data.entry, data.files);
    postMessage({type:'compiled', id:data.id, revision:data.revision, ms:performance.now() - started, ...result});
    if (result.ok) postMessage({type:'highlighted', id:data.id, revision:data.revision, highlights:highlightFiles(state, data.files)});
  } catch (error) {
    postMessage({type:'error', request:data.type, id:data.id, message:error.message || String(error)});
  }
};
