import {test} from 'node:test';
import {openInference} from './inference_observations.mjs';

const check = await openInference('semantic_types_test');

test('initializer inference supports literals, calls, comparisons and raw locations', () =>
  check('bindings'));
test('typed operands constrain literal peers without silently widening typed values', () =>
  check('peers'));
test('module inference follows forward dependencies without changing effect order or storage order', () =>
  check('dependencies'));
test('inference works through replacements and preserves local lexical scope', () =>
  check('replacements'));
test('inferred address and storage widths follow the selected target', () =>
  check('width'));
test('unresolved inference, incompatible types and literal range errors prevent every effect', () =>
  check('diagnostics'));
test('source formatting preserves inference while canonical output spells the checked types', () =>
  check('format'));
