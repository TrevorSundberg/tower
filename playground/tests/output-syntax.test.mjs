import {after} from 'node:test';
import {readFile} from 'node:fs/promises';
import {StringStream} from '@codemirror/language';
import {outputParser} from '../src/output-syntax.mjs';
import {loadTower} from '../src/tower-host.mjs';
import {copyText, guestString} from './guest_text.mjs';
import {caseRoster, runSelectedTest} from './selected_test.mjs';

const root = new URL('../../', import.meta.url);
const directory = 'playground/src/output_syntax_cases/';
const source = path => readFile(new URL(path, root), 'utf8');
const modules = ['bedrock', 'foundation_syntax', 'types', 'foundation', 'tower',
  'library/testing', 'backend/text', 'library/vector'];
const builtins = Object.fromEntries(await Promise.all(modules.map(async name =>
  [name, await source('scaffolding/' + name + '.tower')])));
const roster = caseRoster('../src/output_syntax_cases/browser_cases.tower');
let tokens = [];
const tower = await loadTower(await readFile(process.env.TOWER_TEST_WASM ||
  new URL('build/browser-wasi/tower.wasm', root)), undefined, builtins.foundation, undefined,
  builtins.bedrock, {builtins, tower:builtins.tower, threads:{capacity:1}, imports:{
    ...roster.imports,
    output_tokenize(context, syntax, input) {
      tokens = [];
      let parser;
      try { parser = outputParser(guestString(context, syntax)); }
      catch (error) { return copyText(context, error.message); }
      const state = parser.startState();
      for (const line of guestString(context, input).split('\n')) {
        const stream = new StringStream(line, 4, 2);
        while (!stream.eol()) {
          stream.start = stream.pos;
          const tag = parser.token(stream, state);
          if (stream.pos <= stream.start) return copyText(context, 'Lexer stopped advancing');
          tokens.push([stream.current(), tag]);
        }
      }
      return copyText(context, '');
    },
    output_token_count: () => tokens.length,
    output_token_text: (context, index) => copyText(context, tokens[index][0]),
    output_token_tag: (context, index) => {
      const tag = tokens[index][1];
      return tag === null ? 0 : copyText(context, tag);
    },
    output_token_join: context => copyText(context, tokens.map(([text]) => text).join('')),
  }});
after(() => tower.close());

const helper = {path:directory + 'tokens.tower', text:await source(directory + 'tokens.tower')};
roster.register(tower, 'cases', async (entry, chunks, suffix) => {
  const path = directory + entry + suffix;
  runSelectedTest(tower, helper.path, chunks, {suffix, files:[helper, {path, text:await source(path)}]});
});
