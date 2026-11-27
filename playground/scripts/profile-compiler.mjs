// Run without concurrent builds/tests. CPU sampling is deliberately separate
// from timings. Use an unstripped reactor for readable Tower function names.
// node playground/scripts/profile-compiler.mjs reactor.wasm report.json [baseline.wasm]
import {openCompilerChecks} from './compiler_observations.mjs';
import assert from 'node:assert/strict';
import {readFile, writeFile} from 'node:fs/promises';
import {createHash} from 'node:crypto';
import {resolve, join} from 'node:path';
import {fileURLToPath} from 'node:url';
import {Session} from 'node:inspector';
import os from 'node:os';
import {loadLLVM} from '../src/llvm-host.mjs';

const [current, destination, baseline] = process.argv.slice(2);
assert(current && destination, 'Supply a reactor path and report path');
const assets = resolve(process.env.TOWER_PROFILE_ASSETS ?? fileURLToPath(new URL('../dist/',import.meta.url)));
const read = path => readFile(join(assets, path));
const hash = bytes => createHash('sha256').update(bytes).digest('hex');
const recipeBytes = await read('compiler/project.json');
const {files} = JSON.parse(recipeBytes);
const grammar = Object.fromEntries(files
  .filter(file => /^(?:[^/]+|types\/[^/]+)\.tower$/.test(file.path))
  .map(file => [file.path.slice(0, -'.tower'.length), file.text]));
const paths = baseline ? {baseline, current} : {current};
const compilers = {}, hashes = {}, startup = {};
for (const [name, path] of Object.entries(paths)) {
  const bytes = await readFile(path), start = performance.now();
  compilers[name] = await loadLLVM(bytes, undefined, grammar.foundation, undefined, grammar.bedrock, {tower:grammar.tower, builtins:grammar});
  startup[name] = performance.now() - start;
  hashes[name] = hash(bytes);
}
const checks = await openCompilerChecks();
const cases = [
  ['functions.tower', (await read('functions.tower')).toString(), false],
  ['collections.tower', (await read('collections.tower')).toString(), false],
  ...['compiler_host', 'compiler_entities', 'compiler_semantics'].map(name => {
    const entry = 'units/' + name + '.tower';
    return [entry, files.find(file => file.path === entry).text, true];
  }),
].filter(([entry]) => (!process.env.TOWER_PROFILE_CASE || entry.includes(process.env.TOWER_PROFILE_CASE)) &&
  (!process.env.TOWER_PROFILE_EXCLUDE || !entry.includes(process.env.TOWER_PROFILE_EXCLUDE)));
assert(cases.length, 'No workloads match the requested filter');
const warmups = Number(process.env.TOWER_PROFILE_WARMUPS ?? 6), pairs = Number(process.env.TOWER_PROFILE_PAIRS ?? 16);
const repeats = Number(process.env.TOWER_PROFILE_REPEATS ?? 8);
assert(Number.isInteger(warmups) && warmups >= 0);
assert(Number.isInteger(pairs) && pairs >= 1);
assert(Number.isInteger(repeats) && repeats >= 1);
const summary = values => {
  const sorted = [...values].sort((a, b) => a - b), middle = Math.floor(sorted.length / 2);
  return {median:sorted.length % 2 ? sorted[middle] : (sorted[middle - 1] + sorted[middle]) / 2,
    p95:sorted[Math.min(sorted.length - 1, Math.floor(sorted.length * .95))], samples:values};
};
const report = {node:process.version, cpu:os.cpus()[0].model, paths, hashes, assets,
  recipeHash:hash(recipeBytes), warmups, pairs, repeats, profileOnly:!!process.env.TOWER_PROFILE_ONLY,
  workloads:cases.map(([entry]) => entry), startupMs:startup, cases:{},
  method:'Alternating pairs, fresh compilation with warm grammar caches; configuration excluded, parse through object emission and output transport included. Sampling follows timing.'};
function compile(name, entry, source, library) {
  const compiler = compilers[name];
  compiler.configureModules({entry, files, builtins:grammar, library:'.'});
  const start = performance.now(), result = compiler.compile(source, {library, emit:'object'});
  const elapsed = performance.now() - start;
  return {result, elapsed};
}
for (const [entry, source, library] of process.env.TOWER_PROFILE_ONLY ? [] : cases) {
  console.log('Timing', entry);
  const samples = Object.fromEntries(Object.keys(compilers).map(name => [name, {}]));
  const observations = [];
  for (let i = 0; i < warmups + pairs; ++i) {
    const order = Object.keys(compilers);
    if (i % 2) order.reverse();
    for (const name of order) {
      const {result, elapsed} = compile(name, entry, source, library);
      observations.push({label:entry+' '+name+' sample '+i, status:result.status, error:result.error, object:result.object});
      if (i >= warmups) for (const [phase, value] of Object.entries({total:elapsed, ...result.timings}))
        (samples[name][phase] ??= []).push(value);
    }
  }
  checks.run('profile_compiler', observations);
  const expected = observations[0].object;
  report.cases[entry] = {sourceHash:hash(source), objectHash:hash(expected), objectBytes:expected.length,
    timings:Object.fromEntries(Object.entries(samples).map(([name, phases]) =>
      [name, Object.fromEntries(Object.entries(phases).map(([phase, values]) => [phase, summary(values)]))]))};
  const medians = Object.fromEntries(Object.entries(report.cases[entry].timings).map(([name, phases]) =>
    [name, Object.fromEntries(Object.entries(phases).map(([phase, data]) => [phase, data.median]))]));
  console.log(entry, JSON.stringify(medians));
}
const session = new Session();
session.connect();
const post = (method, params = {}) => new Promise((resolve, reject) =>
  session.post(method, params, (error, result) => error ? reject(error) : resolve(result)));
try {
  await post('Profiler.enable');
  await post('Profiler.setSamplingInterval', {interval:100});
  const compilations = [];
  await post('Profiler.start');
  for (let i = 0; i < repeats; ++i)
    for (const [entry, source, library] of cases) {
      console.log('Sampling', i + 1, entry);
      const {result, elapsed} = compile('current', entry, source, library);
      compilations.push({label:entry+' sample '+i, status:result.status, error:result.error});
      console.log('Sampled compile ms', elapsed);
    }
  const {profile} = await post('Profiler.stop');
  await writeFile(destination + '.cpuprofile', JSON.stringify(profile));
  checks.run('compiler_status', compilations);
} finally { session.disconnect(); checks.close(); }
await writeFile(destination, JSON.stringify(report, null, 2) + '\n');
