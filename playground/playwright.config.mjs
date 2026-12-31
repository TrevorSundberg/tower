import { defineConfig, devices } from '@playwright/test';
import { availableParallelism, totalmem } from 'node:os';
import { browserOptions } from './tests/browser/gpu-browser.mjs';
const baseURL = process.env.TOWER_TEST_URL ?? 'http://127.0.0.1:4173';
const release = process.env.TOWER_REQUIRE_BACKENDS === '1';

// Compiler edits can occupy several GiB per browser. Both numbers respect the
// limits of a container.
function releaseWorkers() {
  const cpus = availableParallelism(), jobs = Number(process.env.TOWER_BUILD_JOBS ?? 4);
  const memory = Math.min(totalmem(), process.constrainedMemory() || Infinity) / 1024 ** 3;
  if (!release || jobs < 4 || cpus < 9 || memory < 15) return 2;
  if (memory < 32) return 3;
  if (cpus < 12) return jobs < 8 ? 3 : memory >= 40 ? 5 : 4;
  // Windows runs the site alone after Docker finishes. Leave explicit job
  // limits and smaller hosts on their normal schedule.
  if (process.platform === 'win32' && process.env.TOWER_RECIPE_OUTPUT === '1' &&
      process.env.TOWER_BUILD_JOBS === undefined && cpus >= 24 && memory >= 64) return 8;
  return jobs >= 8 ? 6 : 4;
}

export default defineConfig({
  testDir: './tests/browser',
  outputDir: '../build/playground-browser-tests',
  // No test has a time limit. failure-diagnostics.mjs ends one whose browser does nothing any more.
  timeout: 0,
  expect: { timeout: 0 },
  maxFailures: release ? 3 : 0,
  workers: releaseWorkers(),
  use: { baseURL, ...browserOptions(), trace: release
      ? {mode:'retain-on-failure', screenshots:false, snapshots:false}
      : 'retain-on-failure', screenshot: 'only-on-failure',
    // Language tests retain their original Wasm-only selection. Detection tests
    // explicitly start with empty storage instead of depending on the test host.
    storageState: { cookies: [], origins: [{ origin: new URL(baseURL).origin, localStorage: [
      { name: 'tower-build-targets-v3', value: '{"wasm":true,"x86":false,"arm":false}' },
    ] }] },
  },
  projects: [
    { name: 'desktop', grepInvert: /@mobile-only\b/, use: { ...devices['Desktop Chrome'], viewport: { width: 1440, height: 1000 } } },
    {
      name: 'mobile',
      use: { ...devices['Pixel 7'], viewport: { width: 393, height: 851 } },
      // Pixel 7 exercises the semantic first edit and the real mobile editor controls.
      testIgnore: [
        '**/bedrock.spec.mjs',
        '**/module-input-errors.spec.mjs',
        '**/templates.spec.mjs',
        '**/temporal_receipt.spec.mjs',
        '**/test-project.spec.mjs',
      ],
      grepInvert: [/@module-resolution\b/, /@desktop-only\b/],
    },
  ],
  globalSetup: './tests/browser/setup.mjs',
  webServer: release ? undefined : { command: 'node scripts/serve.mjs', url: baseURL, reuseExistingServer: true },
});
