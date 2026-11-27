import {test} from 'node:test';
import {mkdirSync, readFileSync, readdirSync, rmSync, writeFileSync} from 'node:fs';
import {mkdtemp, mkdir, cp, symlink, writeFile, readFile, rm} from 'node:fs/promises';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {execFileSync, spawnSync} from 'node:child_process';
import {createHash} from 'node:crypto';
import {gunzipSync} from 'node:zlib';
import {targets} from '../src/targets.mjs';
import {fetchBytes} from '../src/fetch-bytes.mjs';

import {openTower, runSelectedTest} from './compiler_test_host.mjs';
import {copyText, guestString} from './guest_text.mjs';

const repository = fileURLToPath(new URL('../../', import.meta.url));
const packager = process.env.TOWER_PLAYGROUND_ASSET_PACKAGER || path.join(execFileSync('bash',
  [path.join(repository, 'playground/scripts/build-bootstrap.sh'), '--tools', 'package_playground_assets'],
  {encoding:'utf8', stdio:['ignore','pipe','inherit']}).trim(), 'package_playground_assets');
test('deployment bundles remove stale backends, require complete packs and checksum all assets', async () => {
  const fixture = await mkdtemp(path.join(tmpdir(), 'tower-package-'));
  try {
    for (const name of ['playground/scripts/build.mjs', 'playground/src', 'playground/index.html',
      'playground/style.css', 'playground/CNAME', 'playground/licenses', 'scaffolding/examples', 'scaffolding/bedrock.tower',
      'scaffolding/builtin_modules.txt', 'scaffolding/foundation.tower', 'scaffolding/foundation_syntax.tower', 'scaffolding/types.tower',
      'scaffolding/tower.tower', 'scaffolding/library', 'scaffolding/backend/foreign_grammar.tower']) {
      await mkdir(path.dirname(path.join(fixture, name)), {recursive:true});
      await cp(path.join(repository, name), path.join(fixture, name), {recursive:true});
    }
    await symlink(path.join(repository, 'playground/node_modules'), path.join(fixture, 'playground/node_modules'), 'junction');
    const put = async (name, bytes = 'fixture') => {
      await mkdir(path.dirname(path.join(fixture, name)), {recursive:true});
      await writeFile(path.join(fixture, name), bytes);
    };
    // Only exercise filesystem/packaging contracts: none of these synthetic
    // compiler, archive or notice bytes are runtime/deployment acceptance inputs.
    for (const name of ['llvm', 'libcxx'])
      await put(`third_party/llvm-project/${name}/LICENSE.TXT`, `synthetic ${name} notice\n`);
    await put('build/browser-wasi/tower.wasm');
    await put('build/browser-wasi-threads/tower.wasm');
    await put('build/browser-wasi-llvm/tower-llvm.wasm');
    await put('build/browser-wasi-llvm/tower-cross.wasm');
    await put('build/compiler-project/project.json', JSON.stringify({reactors:{tower:{support:['support-tower-0.a.gz']}}}));
    await put('build/compiler-project/support-tower-0.a.gz');
    await put('build/compiler-project/obsolete-support.o.gz');
    for (const target of Object.values(targets)) if (target.pointerBytes !== 4)
      for (const name of [target.triple + '-runtime.o', ...target.inputs]) await put('build/targets/' + name);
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
      return processResult.status;
    };
    const entries = () => assets ??= Object.entries(JSON.parse(readFileSync(installed('deployment-manifest.json'))).assets);
    const capabilities = () => JSON.parse(readFileSync(installed('capabilities.json')));
    const fetched = new Map();
    if (build(true, true) === 0) {
      for (const name of ['tower-llvm.wasm.gz', 'tower-cross.wasm.gz']) {
        const compressed = await readFile(installed(name));
        fetched.set(name, new TextDecoder().decode(await fetchBytes('data:application/gzip;base64,' + compressed.toString('base64'))));
      }
    }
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
          case 'capabilities': return Object.keys(capabilities()).length;
          case 'files': return readdirSync(dist, {recursive:true, withFileTypes:true}).filter(entry => entry.isFile()).length;
          case 'assets': return entries().length;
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
    runSelectedTest(host, '.tower/tools/package_playground_assets_test.tower', 100, {pointerBytes:4});
  } finally {
    await rm(fixture, {recursive:true, force:true});
  }
});
