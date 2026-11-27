import {caseRoster} from '../selected_test.mjs';
import {readFile} from 'node:fs/promises';
import {openRokuTests, rokuOptions} from './test_host.mjs';

const read = path => readFile(new URL(path, import.meta.url), 'utf8');
// Decode the literal fragments of the shipped emitter for the simulator.
const emitter = await read('../../../scaffolding/compiler/roku_runtime.tower');
const runtime = [...emitter.matchAll(/re_text\(r, ("(?:\\.|[^"\\])*")\);/g)].map(m => JSON.parse(m[1])).join('');
const inputs = new Map([['runtime.brs', runtime]]);
for (const width of [32, 64]) inputs.set('i' + width + '.wast', await read('fixtures/i' + width + '.wast'));
const roster = caseRoster('roku/roku_cases.tower');
const {probe, check} = await openRokuTests('integers.tower', roster.imports, inputs);
roster.register(probe, 'integers', check, rokuOptions);
