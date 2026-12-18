// Compiler for the landing page's editor. The Tower reactor checks the edited
// project and formats its mapped Foundation, which landing-worker.js runs. It
// warms up in the background so the first edit does not pay grammar setup.
import {loadTower, runToEnd} from './tower-host.mjs';
import {sha256} from './fetch-bytes.mjs';

let compiler;

async function fetchOk(url) {
  const response = await fetch(url);
  if (!response.ok) throw new Error(`${url} returned HTTP ${response.status}`);
  return response;
}

async function open({engineHash, entry, files}) {
  const [bytes, builtins] = await Promise.all([
    fetchOk('./tower.wasm').then(response => response.arrayBuffer()),
    fetchOk('./builtin-sources.json').then(response => response.json()),
  ]);
  // The runner executes this compiler's Foundation and execution ranges.
  if (await sha256(bytes) !== engineHash) throw new Error('tower.wasm changed after the page opened. Reload to edit.');
  const module = await WebAssembly.compile(bytes);
  const tower = await loadTower(module, undefined, builtins.foundation, undefined, builtins.bedrock,
    {tower:builtins.tower, builtins, project:{entry, files, library:'.tower', builtins, replaceBuiltins:true}});
  const state = {tower, builtins};
  compile(state, entry, files);
  return state;
}

function highlights(tower, text) {
  const handle = tower.create(text);
  try {
    runToEnd(tower, handle);
    return tower.inspect(handle).highlights.map(({start, end, kind}) => [start, end, kind]);
  } finally { tower.destroy(handle); }
}

function compile({tower, builtins}, entry, files) {
  tower.configureModules({entry, files, library:'.tower', builtins});
  tower.mountFiles(files);
  const handle = tower.compile(files.find(file => file.path === entry).text, {pointerBytes:4});
  try {
    const checked = tower.execute(handle, 0);
    if (checked.status === 'error') return {ok:false, error:checked.error, file:checked.errorFile, offset:checked.errorOffset};
    const image = tower.foundation(handle, true);
    if (!image.executionRanges?.length) throw new Error('The compiler returned no execution ranges');
    return {ok:true, image:{foundation:image.source, executionRanges:image.executionRanges, sourceMap:image.sourceMap},
      highlights:Object.fromEntries(files.map(file => [file.path, highlights(tower, file.text)]))};
  } finally { tower.destroyExecution(handle); }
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
    const result = compile(state, data.entry, data.files);
    postMessage({type:'compiled', id:data.id, revision:data.revision, ms:performance.now() - started, ...result});
  } catch (error) {
    postMessage({type:'error', id:data.id, message:error.message || String(error)});
  }
};
