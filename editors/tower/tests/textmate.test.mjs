import {readFile} from 'node:fs/promises';
import {fileURLToPath} from 'node:url';
import {test} from 'node:test';
import {createRegistry, loadConfiguration} from 'vscode-tmgrammar-test/dist/common/index.js';
import {parseGrammarTestCase} from 'vscode-tmgrammar-test/dist/unit/parsing.js';
import {files} from '../../../playground/tests/compiler-fixtures.mjs';
import {openTower, runStandaloneTest} from '../../../playground/tests/compiler_test_host.mjs';
import {copyText} from '../../../playground/tests/guest_text.mjs';

const config = fileURLToPath(new URL('../package.json', import.meta.url));
const registry = createRegistry(loadConfiguration(config).grammars);
const read = name => readFile(new URL(name + '.tower', import.meta.url), 'utf8');
const support = {path:'scope_checks.tower', text:await read('scope_checks')};

for (const suite of ['grammar', 'highlighting']) {
  test(suite, async () => {
    const {metadata, source} = parseGrammarTestCase(await read(suite));
    const grammar = await registry.loadGrammar(metadata.scope);
    if (!grammar) throw new Error(`Missing TextMate grammar ${metadata.scope} for ${suite}`);
    let state = null;
    const lines = source.map(line => {
      const result = grammar.tokenizeLine(line, state);
      state = result.ruleStack;
      return result.tokens;
    });

    const tokens = line => lines[line - 1];
    const host = await openTower({threads:{capacity:1}, imports:{
      token_count: (_, line) => tokens(line).length,
      token_start: (_, line, i) => tokens(line)[i].startIndex,
      token_end: (_, line, i) => tokens(line)[i].endIndex,
      scope_count: (_, line, i) => tokens(line)[i].scopes.length,
      scope_name: (context, line, i, j) => copyText(context, tokens(line)[i].scopes[j]),
    }});
    const entry = suite + '_test';
    const companion = {path:entry + '.tower', text:await read(entry)};
    runStandaloneTest(host, companion.path, 50, {files:[...files, support, companion]});
  });
}
