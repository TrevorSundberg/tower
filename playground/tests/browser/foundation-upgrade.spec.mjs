import {test} from './tower_checks.mjs';
import {editorOperations, downloadOperations, projectStorageOperations} from './editor_scenario.mjs';

async function seedLegacy(page, saved, baseline, source) {
  await page.addInitScript(({saved, baseline, source}) => {
    if (localStorage.getItem('legacy-upgrade-seeded')) return;
    localStorage.setItem('tower-playground-foundation-v1', saved);
    // Reproduce the old UI writing a new baseline beside the old document.
    localStorage.setItem('tower-playground-foundation-base-v1', baseline);
    localStorage.setItem('tower-playground-source-v1', source);
    localStorage.setItem('legacy-upgrade-seeded', '1');
  }, {saved, baseline, source});
}

async function runUpgrade(entry, scenario, page, info) {
  let saved, baseline;
  const downloads = downloadOperations(page);
  const storage = projectStorageOperations(page, downloads);
  await scenario(entry, {
    ...editorOperations(page, info), ...downloads, ...storage.bindings,
    'legacy document': source => { saved = source; },
    'legacy baseline': source => { baseline = source; },
    'seed legacy source': source => seedLegacy(page, saved, baseline, source),
    'storage item': key => page.evaluate(key => localStorage.getItem(key), key),
  }, storage.snapshots);
}

test('the screenshot-era saved Foundation upgrades in the editor, persists and executes', async ({scenario, page}, info) => {
  await runUpgrade("foundation_upgrade_migration", scenario, page, info);
});

test('migration preserves an unrecognized customized Foundation across reload', async ({scenario, page}, info) => {
  await runUpgrade("foundation_upgrade_custom", scenario, page, info);
});
