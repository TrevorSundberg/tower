import {test} from 'node:test';
import {cpSync, mkdirSync, readFileSync, readdirSync, rmSync, symlinkSync, writeFileSync} from 'node:fs';
import {mkdtemp, readFile, rm} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {execFileSync, spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {gunzipSync} from 'node:zlib';
import {targets} from '../src/targets.mjs';
import {fetchBytes} from '../src/fetch-bytes.mjs';

import {openTower} from './compiler_test_host.mjs';
import {selectedTestSteps} from './selected_test.mjs';
import {copyText, guestString} from './guest_text.mjs';

const repository = fileURLToPath(new URL('../../', import.meta.url));
const packager = process.env.TOWER_PLAYGROUND_ASSET_PACKAGER || path.join(execFileSync('bash',
  [path.join(repository, 'playground/scripts/build-bootstrap.sh'), '--tools', 'package_playground_assets'],
  {encoding:'utf8', stdio:['ignore','pipe','inherit']}).trim(), 'package_playground_assets');
test('deployment bundles remove stale backends, require complete packs and checksum all assets', async () => {
  const fixture = await mkdtemp(path.join(tmpdir(), 'tower-package-'));
  try {
    const profiles = Object.values(targets);
    const dist = path.join(fixture, 'playground/dist');
    const installed = name => path.join(dist, name);
    let processResult, assets;
    const build = (backends, threads) => {
      assets = undefined;
      processResult = spawnSync(process.execPath, [path.join(fixture, 'playground/scripts/build.mjs')], {
        encoding:'utf8', env:{...process.env, TOWER_PLAYGROUND_ASSET_PACKAGER:packager,
          TOWER_REQUIRE_BACKENDS:backends ? '1' : '0', TOWER_REQUIRE_THREADS:threads ? '1' : '0'},
      });
      if (processResult.error) throw processResult.error;
      if (processResult.signal) throw new Error(processResult.signal + ': ' + processResult.stderr);
      if (process.env.TOWER_TEST_PHASES === '1') {
        const {status, stdout, stderr} = processResult;
        console.error(JSON.stringify({phase:'package build', backends, threads, status, stdout, stderr}));
      }
      return processResult.status;
    };
    const entries = () => assets ??= Object.entries(JSON.parse(readFileSync(installed('deployment-manifest.json'))).assets);
    const capabilities = () => JSON.parse(readFileSync(installed('capabilities.json')));
    const fetched = new Map();
    let pendingFetch;
    const text = (field, name, index) => {
      switch (field) {
        case 'file': return readFileSync(installed(name), 'utf8');
        case 'read error':
          try { readFileSync(installed(name)); return ''; } catch (error) { return error.code; }
        case 'deployed cname': return readFileSync(installed('CNAME'), 'utf8');
        case 'source cname': return readFileSync(path.join(repository, 'playground/CNAME'), 'utf8');
        case 'capability': return JSON.stringify(capabilities()[name]) ?? 'undefined';
        case 'file hash': return createHash('sha256').update(readFileSync(installed(entries()[index][0]))).digest('hex');
        case 'manifest hash': return entries()[index][1];
        case 'gunzip': return gunzipSync(readFileSync(installed(name))).toString();
        case 'fetchBytes': return fetched.get(name);
        case 'stderr': return processResult.stderr;
        default: throw new Error('Unknown packaging observation ' + field);
      }
    };
    const host = await openTower({imports:{
      package_copy(ctx, source, destination) {
        cpSync(path.join(repository, guestString(ctx, source)), path.join(fixture, guestString(ctx, destination)), {recursive:true});
      },
      package_link_directory(ctx, pathName) {
        const name = guestString(ctx, pathName);
        symlinkSync(path.join(repository, name), path.join(fixture, name), 'junction');
      },
      package_target_width: (_, i) => profiles[i].pointerBytes,
      package_target_triple: (ctx, i) => copyText(ctx, profiles[i].triple),
      package_target_input_count: (_, i) => profiles[i].inputs.length,
      package_target_input: (ctx, i, j) => copyText(ctx, profiles[i].inputs[j]),
      package_fetch(ctx, name) { pendingFetch = guestString(ctx, name); },
      package_fetch_ready: () => pendingFetch === undefined,
      package_status: () => processResult.status,
      package_build: (_, backends, threads) => build(backends, threads),
      package_remove(ctx, name) { rmSync(path.join(fixture, guestString(ctx, name)), {recursive:true}); },
      package_write(ctx, name, content) {
        const file = path.join(fixture, guestString(ctx, name));
        mkdirSync(path.dirname(file), {recursive:true});
        writeFileSync(file, guestString(ctx, content));
      },
      package_count(ctx, field) {
        switch (guestString(ctx, field)) {
          case 'targets': return profiles.length;
          case 'capabilities': return Object.keys(capabilities()).length;
          case 'files': return readdirSync(dist, {recursive:true, withFileTypes:true}).filter(entry => entry.isFile()).length;
          case 'assets': {
            const count = entries().length;
            if (process.env.TOWER_TEST_PHASES === '1') console.error(JSON.stringify({phase:'manifest assets', count}));
            return count;
          }
          default: throw new Error('Unknown packaging count');
        }
      },
      package_text(ctx, field, name, index, length) {
        const value = text(guestString(ctx, field), guestString(ctx, name), index);
        const result = copyText(ctx, value);
        const memory = ctx.memory();
        new DataView(memory.buffer, memory.byteOffset, memory.byteLength).setUint32(Number(length), Buffer.byteLength(value), true);
        return result;
      },
    }});
    const entry = '.tower/tools/package_playground_assets_test.tower';
    for (const _ of selectedTestSteps(host, entry, 10000, {pointerBytes:4}, 1000)) {
      if (pendingFetch !== undefined) {
        const compressed = await readFile(installed(pendingFetch));
        const bytes = await fetchBytes('data:application/gzip;base64,' + compressed.toString('base64'));
        fetched.set(pendingFetch, new TextDecoder().decode(bytes));
        pendingFetch = undefined;
      }
    }
  } finally {
    await rm(fixture, {recursive:true, force:true});
  }
});
