import {test} from 'node:test';
import {engineSuite} from './engine_case_host.mjs';

const check = await engineSuite({entry:'.tower/tests/foreach_inputs/input.tower'});
test('foreach copies scalar values, borrows aggregates and evaluates its source once',
  () => check('foreach_vector_values'));
test('foreach preserves ring FIFO order and aliases inherit nominal iteration',
  () => check('foreach_ring_order'));
test('nominal protocols in one module clean up exactly once on break return and nesting',
  () => check('foreach_protocol_cleanup'));
test('foreach inside for and deferred blocks keeps continue targets and cleanup order',
  () => check('foreach_loop_targets'));
test('foreach diagnoses unsupported sources invalid protocols and escaping names',
  () => check('foreach_errors'));
test('foreach formatting is stable and Foundation retains ordinary identifiers',
  () => check('foreach_format'));
test('the shared iteration worker fixture retains its runtime behavior',
  () => check('foreach_worker_checksum'));
test('Tests discovers the borrowed foreach companion from the worker unit',
  () => check('foreach_discover'));
