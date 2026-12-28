// CommonJS host for bridge_checks.tower: loads the bridge with require() where
// Node supports requiring ES modules, and with import() on older Node (20.16).
const {readFileSync} = require('node:fs');
const {join} = require('node:path');
const {pathToFileURL} = require('node:url');

const bridgePath = join(__dirname, '../../library/js/bridge.mjs');
async function load() {
  try { return require(bridgePath); }
  catch (error) {
    if (error.code !== 'ERR_REQUIRE_ESM') throw error;
    return import(pathToFileURL(bridgePath).href);
  }
}

load().then(async ({instantiate}) => {
  const bridge = await instantiate(readFileSync(process.argv[2]));
  const worker = pathToFileURL(join(__dirname, '../../library/js/worker.mjs')).href;
  const result = await bridge.call('bridge_checks', {worker, node: true});
  const live = bridge.call('bridge_live');
  if (live !== 0 || bridge.live !== 0) throw new Error(`Bridge checks left ${live} live handles`);
  console.log(`${result} in Node ${process.versions.node} (CommonJS)`);
}).catch(error => { console.error(error); process.exitCode = 1; });
