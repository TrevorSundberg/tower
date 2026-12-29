// Runs once before the browser checks.
import {selectAdapter} from './gpu-browser.mjs';
import startReleaseServer from '../../scripts/serve.mjs';

export default async function setup(config) {
  await selectAdapter();
  // A release run owns its server. Explicit URLs and interactive runs use Playwright's ordinary server selection.
  if (!config.webServer && process.env.TOWER_TEST_URL === undefined) return startReleaseServer(config);
}
