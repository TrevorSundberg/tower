import {test} from 'node:test';
import {engineSuite} from './engine_case_host.mjs';

const check = await engineSuite();

test('increment example uses ordinary places and standalone calls', () => check('increment_example'));
test('the same increment rules compose in operands, calls, returns, conditions and indices', () => check('increment_composition'));
test('nested operands preserve left-to-right values and capture the assignment target first', () => check('increment_nested'));
test('address operands share checking and lowering for user and builtin calls', () => check('increment_address'));
test('increment and nested calls retain static errors before execution', () => check('increment_errors'));
test('an infinite nested call stays resumable with one-step budgets', () => check('increment_forever'));
