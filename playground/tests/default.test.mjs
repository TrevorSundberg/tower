import {test} from 'node:test';
import {engineSuite} from './engine_case_host.mjs';

const check = await engineSuite();
test('default uses exact contextual and explicit scalar types',
  () => check('default_scalars'));
test('aggregate defaults initialize complete target storage including padding and nested arrays',
  () => check('default_aggregate'));
test('reset evaluates a destination once and preserves surrounding effects and deferred cleanup',
  () => check('default_reset'));
test('generic inference and ordinary compile-time execution share default semantics',
  () => check('default_generics'));
test('default values support ordinary struct copies and staged scalar results',
  () => check('default_struct_values'));
test('default diagnoses missing types and incompatible conversions',
  () => check('default_errors'));
test('formatting preserves default syntax and Foundation keeps its ordinary identifier',
  () => check('default_format'));
