// One reactor per suite. The roster runs before any simulated page or mock clock is installed.
import {after} from 'node:test';
import {readFile} from 'node:fs/promises';
import {loadTower} from '../src/tower-host.mjs';
import {caseRoster, selectedTestSteps} from './selected_test.mjs';
import {copyText, guestString} from './guest_text.mjs';

const source = path => readFile(new URL('../../' + path, import.meta.url), 'utf8');

function editorHost(folder, fixtureNames, imports, settle, helpers = []) {
  let host, needsTurn;
  const fixtures = new Map();
  const bindings = {
    ...imports,
    promise_turn() { needsTurn = true; },
    editor_fixture(context, file) {
      const name = guestString(context, file);
      if (!fixtures.has(name)) throw new Error('Unknown editor fixture ' + name);
      return copyText(context, fixtures.get(name));
    },
  };
  const root = 'playground/src/' + folder + '/';
  after(() => host?.close());
  async function open() {
    if (host) return host;
    for (const file of fixtureNames) fixtures.set(file, await source(root + file));
    const modules = ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower',
      'library/testing', 'backend/text', 'library/vector'];
    const builtins = Object.fromEntries(await Promise.all(modules.map(async module =>
      [module, await source('scaffolding/' + module + '.tower')])));
    const bytes = await readFile(process.env.TOWER_TEST_WASM ||
      new URL('../../build/browser-wasi/tower.wasm', import.meta.url));
    host = await loadTower(bytes, undefined, builtins.foundation, undefined, builtins.bedrock, {
      tower:builtins.tower, builtins, imports:bindings, threads:{capacity:1},
    });
    return host;
  }
  async function run(owner, chunks, suffix, setup) {
    needsTurn = false;
    setup();
    const entry = root + owner;
    const paths = [entry, entry.slice(0, -'.tower'.length) + suffix, ...helpers.map(file => root + file)];
    const files = await Promise.all(paths.map(async path => ({path, text:await source(path)})));
    // A foreign call is synchronous. Let native promise reactions run between
    // bounded interpreter steps. A suite awaiting a service event can supply
    // its pending promise here so Node also runs the service's timer.
    for (const _ of selectedTestSteps(host, entry, chunks, {files, suffix}, 256)) {
      if (needsTurn) {
        needsTurn = false;
        await settle?.();
      }
    }
  }
  return {open, run};
}

export function editorSuite(...args) {
  const host = editorHost(...args);
  return async (name, setup) => {
    const tower = await host.open();
    await host.run('suite.tower', 256, '_' + name + '_test.tower', setup);
    return tower;
  };
}

export async function registerEditorCases(folder, fixtures, imports, setup, cleanup, verify) {
  const roster = caseRoster('browser_case_roster.tower');
  const host = editorHost(folder, fixtures, {...imports, ...roster.imports});
  const tower = await host.open();
  roster.register(tower, folder, async (entry, chunks, suffix, t) => {
    try {
      await host.run(entry, chunks, suffix, () => setup(t));
      verify?.(tower);
    }
    finally { cleanup?.(); }
  });
}
