import {caseRoster} from './selected_test.mjs';
import {Text} from '@codemirror/state';
import {documentLocation, sourceLocation} from '../src/source-location.mjs';
import {sourceDiagnostic} from '../src/diagnostics.mjs';
import {byteOffsets} from '../src/offsets.mjs';
import {files, runToEnd} from './compiler-fixtures.mjs';
import {fixtureSource, guestString, openTower, runSelectedTest} from './compiler_test_host.mjs';
import {copyText, diagnosticFields, numberField} from './parser_observations.mjs';

const cases = '.tower/compiler/format_diagnostic_cases/';
const encoder = new TextEncoder();

const editorCases = '.tower/compiler/syntax_source_cases/';
let parser, source, end, points;
const roster = caseRoster();
const compiler = await openTower({imports:{
  ...roster.imports,
  observe_editor(context, text, file, cursorOffset, errorOffset) {
    const source = guestString(context, text), path = guestString(context, file);
    const doc = Text.of(source.split('\n'));
    points = {
      cursor: documentLocation(doc, cursorOffset, path),
      diagnostic: sourceDiagnostic(doc, byteOffsets(source), {errorOffset, error:'Unexpected ?'}, [], path),
    };
  },
  editor_number: (context, point, field) => numberField(points[guestString(context, point)][guestString(context, field)]),
  editor_text(context, point, field) {
    const location = points[guestString(context, point)], key = guestString(context, field);
    return copyText(context, key === 'label' ? sourceLocation(location.file, location.line, location.column) : location[key]);
  },
  editor_display_label: (context, file, line, column) => copyText(context,
    sourceLocation(guestString(context, file), line, column)),
  editor_default_label: (context, line) => copyText(context, sourceLocation(undefined, line)),
  diagnostic_read(context, file, edit) {
    source = fixtureSource(cases + 'inputs/' + guestString(context, file) + '.tower');
    // Compilation saved the assertion handle's source map. Give the parser
    // its own entry path before opening this case's first subject handle.
    if (!parser) compiler.configureModules({entry:'input.tower'});
    if (edit) compiler.reset(parser, source);
    else {
      if (parser) compiler.destroy(parser);
      parser = undefined;
      parser = compiler.create(source);
    }
    end = runToEnd(compiler, parser).end;
    return end.status === 'done';
  },
  ...diagnosticFields(() => end),
  diagnostic_cache_hits: () => numberField(compiler.inspect(parser).grammarCacheHits),
  diagnostic_source_size: () => encoder.encode(source).length,
  diagnostic_foundation_syntax: context => copyText(context, fixtureSource('.tower/foundation_syntax.tower')),
}});

compiler.configureModules({files:files.filter(({path}) => path.startsWith(cases) || path.startsWith(editorCases) ||
  path === '.tower/backend/text.tower' || path.startsWith('.tower/library/'))});

function check(entry, chunks, suffix) {
  try { runSelectedTest(compiler, '.tower/compiler/' + entry, chunks, {suffix}); }
  finally {
    if (parser) compiler.destroy(parser);
    parser = source = end = points = undefined;
  }
}

roster.register(compiler, 'diagnostics', check);
