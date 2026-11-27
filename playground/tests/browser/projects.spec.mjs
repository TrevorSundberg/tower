import {test, waitForPlaygroundReady} from './tower_checks.mjs';
import {editorOperations, downloadOperations} from './editor_scenario.mjs';
import {readSource} from './read_source.mjs';
import {newProject} from '../../src/projects.mjs';
import {exportProject} from '../../src/project-archive.mjs';
import {savedProject} from './project-helpers.mjs';

test.beforeEach(async ({page}) => {
  await page.goto('/');
  await waitForPlaygroundReady(page);
  await page.locator('#auto-execute').uncheck();
});

async function archiveFromInputs(page, inputs) {
  const builtins = {};
  for (const [name, path] of Object.entries(inputs.builtins)) {
    builtins[name] = await (await page.request.get(path, {failOnStatusCode:true})).text();
  }
  const files = inputs.files.map(({path, fixture, text, repeat}) => ({
    path, text:fixture === undefined ? text.repeat(repeat) : readSource(fixture),
  }));
  const project = newProject(inputs.name, builtins, files);
  for (const [name, bytes] of Object.entries(inputs.links)) project.links[name] = Uint8Array.from(bytes);
  return project;
}

function holdFileRead(page) {
  return page.evaluate(() => {
    const original = File.prototype.arrayBuffer;
    File.prototype.arrayBuffer = async function() {
      File.prototype.arrayBuffer = original;
      let release;
      const gate = new Promise(resolve => { release = resolve; });
      const read = gate.then(() => original.call(this));
      window.heldRead = {name:this.name, release, read};
      return read;
    };
  });
}

async function runProject(entry, scenario, page, info) {
  const downloads = downloadOperations(page);
  let saved, exported, archive, expectedPath, expectedFiles, uploadedLinks;
  await scenario(entry, {
    ...editorOperations(page, info), ...downloads,
    'answer next prompt': answer => { page.once('dialog', dialog => dialog.accept(answer)); },
    'accept next dialog': () => { page.once('dialog', dialog => dialog.accept()); },
    'read saved project': async () => { saved = await savedProject(page); },
    'saved active': () => saved.active,
    'saved project id': () => saved.id,
    'saved builtin': key => saved.builtins[key],
    'saved links': () => saved.links,
    'clear expected files': () => { expectedFiles = []; },
    'expected path': path => { expectedPath = path; },
    'expected text': text => { expectedFiles.push({path:expectedPath, text}); },
    'library badges': () => page.locator('#file-tree .builtin-badge'),
    'library paths': () => () => page.locator('#file-tree button').filter({has:page.locator('.builtin-badge')})
      .evaluateAll(buttons => buttons.map(button => button.dataset.path)),
    'upload link': async input => {
      const {name, text, bytes} = JSON.parse(input);
      const buffer = Buffer.from(text ?? bytes);
      uploadedLinks = {[name]:new Uint8Array(buffer)};
      await page.locator('#link-input').setInputFiles({name, mimeType:'application/octet-stream', buffer});
    },
    'prepare archive': async input => { archive = await archiveFromInputs(page, JSON.parse(input)); },
    'upload archive': async name => page.locator('#file').setInputFiles({
      name, mimeType:'application/zip', buffer:Buffer.from(await exportProject(archive).arrayBuffer()),
    }),
    'decode download': async () => { exported = await downloads['downloaded project'](); },
    'downloaded file text': index => exported.files[index].text,
    'hold file read': () => holdFileRead(page),
    'held filename': async () => (await page.waitForFunction(() => window.heldRead?.name)).jsonValue(),
    'release file read': async () => {
      const receipt = await page.evaluate(async () => {
        const {release, read, name} = window.heldRead;
        release();
        return {name, bytes:(await read).byteLength};
      });
      await info.attach('released-file-read', {body:JSON.stringify(receipt), contentType:'application/json'});
      return receipt.bytes;
    },
    'reject storage writes': argument => page.evaluate(([message, name]) => {
      IDBObjectStore.prototype.put = () => { throw new DOMException(message, name); };
    }, JSON.parse(argument)),
    'matching tokens': argument => {
      const [selector, pattern] = JSON.parse(argument);
      return page.locator(selector).filter({hasText:new RegExp(pattern)});
    },
    'fits viewport': () => page.evaluate(() => document.documentElement.scrollWidth <= innerWidth),
  }, {
    'saved files': () => ({actual:saved.files, reference:expectedFiles}),
    'saved uploaded links': () => ({actual:saved.links, reference:uploadedLinks}),
    'archive file length': i => ({actual:saved.files[i].text.length, reference:archive.files[i].text.length}),
    'archive files': () => ({actual:exported.files, reference:archive.files}),
    'archive links': () => ({actual:exported.links, reference:archive.links}),
    'token colors': async argument => {
      const [actual, reference] = await page.locator('#editor .cm-content').evaluate((root, queries) =>
        queries.map(([selector, text]) => getComputedStyle([...root.querySelectorAll(selector)]
          .find(node => node.textContent === text)).color), JSON.parse(argument));
      return {actual, reference};
    },
  });
}

test('projects own folders, built-ins, undo, links and execution state', async ({scenario, page}, info) => {
  await runProject('projects_switching', scenario, page, info);
});

test('whole project ZIP imports large files and exports every file and link input', async ({scenario, page}, info) => {
  await runProject('projects_archive', scenario, page, info);
});

test('switching projects cancels an infinite loop and discards stale output', async ({scenario, page}, info) => {
  await runProject('projects_cancel', scenario, page, info);
});

test('errors in another project file are named without marking the active source', async ({scenario, page}, info) => {
  await runProject('projects_cross_file_error', scenario, page, info);
});

test('file moves, rename and delete persist, and invalid paths keep the project intact', async ({scenario, page}, info) => {
  await runProject('projects_file_operations', scenario, page, info);
});

test('pending link-file reads cannot leak into a different project', async ({scenario, page}, info) => {
  await runProject('projects_link_read', scenario, page, info);
});

test('storage errors are visible and project download remains available', async ({scenario, page}, info) => {
  await runProject('projects_storage_failure', scenario, page, info);
});

test('import-only entry executes its closure and updates after a dependency edit', async ({scenario, page}, info) => {
  await runProject('projects_import_closure', scenario, page, info);
});

test('dotted imports share file identity and import names look different from keywords', async ({scenario, page}, info) => {
  await runProject('projects_dotted_import', scenario, page, info);
});

test('module aliases isolate names and dependency edits update both backends', async ({scenario, page}, info) => {
  await runProject('projects_aliases', scenario, page, info);
});
