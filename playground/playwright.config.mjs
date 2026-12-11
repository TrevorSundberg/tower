import { defineConfig, devices } from '@playwright/test';
import { existsSync, readFileSync } from 'node:fs';
import { availableParallelism, totalmem } from 'node:os';
import { dirname, join, resolve } from 'node:path';
const baseURL = process.env.TOWER_TEST_URL ?? 'http://127.0.0.1:4173';

// A local Linux release owns its server. Explicit URLs and interactive runs
// continue to use Playwright's ordinary server selection.
const ownServer = process.platform === 'linux' && process.env.TOWER_REQUIRE_BACKENDS === '1' &&
  process.env.TOWER_TEST_URL === undefined;

function releaseWorkers() {
  const memoryFloor = 16 * 1024 ** 3;
  if (process.platform !== 'linux' || process.env.TOWER_REQUIRE_BACKENDS !== '1' ||
      Number(process.env.TOWER_BUILD_JOBS ?? 4) < 4 ||
      Math.min(totalmem(), process.constrainedMemory() || Infinity) < memoryFloor) return 2;

  // Account for quotas shared by the runner and its Chromium children. In a
  // container the cgroup mount can start at the process's group itself.
  const read = file => readFileSync(file, 'utf8').trim();
  // Node rounds a fractional quota down. Check affinity separately so that
  // a 12-CPU mask with 11.5 CPUs of quota qualifies for four workers.
  const allowed = read('/proc/self/status').match(/^Cpus_allowed_list:\s*([\d,-]+)$/m);
  if (!allowed) return 2;
  const affinity = allowed[1].split(',').reduce((total, range) => {
    const [first, last = first] = range.split('-').map(Number);
    return total + last - first + 1;
  }, 0);
  let cpuLimit = affinity;
  let memoryLimit = Math.min(totalmem(), process.constrainedMemory() || Infinity);
  if (affinity < 8) return 2;
  const groups = read('/proc/self/cgroup').split('\n').map(line => line.match(/^\d+:([^:]*):(.*)$/));
  const unified = existsSync('/sys/fs/cgroup/cgroup.controllers');
  for (const controller of ['cpu', 'memory']) {
    const mount = unified ? '/sys/fs/cgroup' : '/sys/fs/cgroup/' + controller;
    const entry = groups.find(row => row && row[1].split(',').includes(unified ? '' : controller));
    if (!entry || !existsSync(join(mount, 'cgroup.procs'))) return 2;
    let group = resolve(mount, '.' + entry[2]);
    if (!group.startsWith(mount + '/') || !existsSync(join(group, 'cgroup.procs'))) group = mount;
    if (!read(join(group, 'cgroup.procs')).split('\n').includes(String(process.pid))) return 2;
    for (;;) {
      if (controller === 'cpu') {
        const limit = join(group, unified ? 'cpu.max' : 'cpu.cfs_quota_us');
        if (existsSync(limit)) {
          const [quota, period] = unified ? read(limit).split(/\s+/) :
            [read(limit), read(join(group, 'cpu.cfs_period_us'))];
          if (quota !== 'max' && quota !== '-1') cpuLimit = Math.min(cpuLimit, Number(quota) / Number(period));
        }
      } else {
        const limit = join(group, unified ? 'memory.max' : 'memory.limit_in_bytes');
        if (existsSync(limit)) {
          const value = read(limit);
          if (value !== 'max') memoryLimit = Math.min(memoryLimit, Number(value));
          if (memoryLimit < memoryFloor) return 2;
        }
      }
      if (group === mount) break;
      group = dirname(group);
    }
  }
  // A fractional eight-core grant runs the measured four-worker release
  // suite. Keep the lower worker count for smaller grants and memory limits.
  if (cpuLimit < 9) return cpuLimit >= 7.5 && memoryLimit >= 2 * memoryFloor &&
    Number(process.env.TOWER_BUILD_JOBS) >= 8 ? 4 : 2;
  if (affinity < 12 || cpuLimit < 11.5) {
    if (Number(process.env.TOWER_BUILD_JOBS) < 8 || memoryLimit < 2 * memoryFloor) return 3;
    return memoryLimit >= 40 * 1024 ** 3 ? 5 : 4;
  }
  return Number(process.env.TOWER_BUILD_JOBS) >= 8 && availableParallelism() >= 12 ? 6 : 4;
}

export default defineConfig({
  testDir: './tests/browser',
  outputDir: '../build/playground-browser-tests',
  timeout: 30000,
  expect: { timeout: 10000 },
  workers: releaseWorkers(),
  use: { baseURL, trace: process.env.TOWER_REQUIRE_BACKENDS === '1'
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
  globalSetup: ownServer ? './scripts/serve.mjs' : undefined,
  webServer: ownServer ? undefined : { command: 'node scripts/serve.mjs', url: baseURL, reuseExistingServer: true },
});
