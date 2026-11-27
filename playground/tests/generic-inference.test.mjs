import {test} from 'node:test';
import {openInference} from './inference_observations.mjs';

const check = await openInference('semantic_call_inference_cases');

test('generic calls infer collection element types and reuse explicit specializations', () =>
  check('collections'));
test('typed peers constrain literals in either position without narrowing signed minima or u64', () =>
  check('typed_peers'));
test('deduction preserves argument effect order and exact pointer/array nominal constraints', () =>
  check('argument_order'));
test('nested specializations and straight-return aliases preserve nominal type identity', () =>
  check('aliases'));
test('unresolved or conflicting deductions diagnose and explicit calls remain supported', () =>
  check('diagnostics'));
test('inferred calls retain deterministic specializations and typed completion', () =>
  check('specialization'));
test('the shared inferred worker fixture preserves its scalar kernel behavior', () =>
  check('worker'));
