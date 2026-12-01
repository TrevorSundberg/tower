import {StateEffect, StateField} from '@codemirror/state';
import {EditorView, Decoration} from '@codemirror/view';
import {byteOffsets} from './offsets.mjs';

export const paintTrace = StateEffect.define();
export const executionMarks = StateField.define({
  create:() => Decoration.none,
  update(marks, tr) {
    if (tr.docChanged) marks = Decoration.none;
    for (const effect of tr.effects) if (effect.is(paintTrace)) marks = effect.value;
    return marks;
  }, provide:field => EditorView.decorations.from(field),
});

// A single source interval can represent several lowered operations. Keep
// value, address and branch counts distinct when presenting that interval.
export function traceMarks(trace, invocation, path, source) {
  const offsets = byteOffsets(source), spans = new Map();
  const add = (span, label, mode, count) => {
    if (span?.file !== path || span.start >= span.end || span.end >= offsets.length) return;
    const key = span.start + '/' + span.end;
    if (!spans.has(key)) spans.set(key, {span, counts:new Map()});
    const {counts} = spans.get(key);
    if (!counts.has(label)) counts.set(label, {full:0,replay:0});
    counts.get(label)[mode] += count;
  };
  for (const row of trace.rows) {
    if (invocation && row.invocation !== invocation) continue;
    const mode = trace.calls[row.invocation - 1].mode;
    if (['statement','address'].includes(row.event)) continue;
    add(row.span, row.event, mode, row.count);
    if (row.body) add(row.body, row.event + ' body', mode, row.count);
  }
  return Decoration.set([...spans.values()].map(({span, counts}) => {
    const title = [...counts].map(([event, n]) => event + ' · full ' + n.full + ' · replay ' + n.replay).join('\n');
    return Decoration.mark({class:'tw-executed', attributes:{title,'data-trace-start':String(span.start),
      'data-trace-end':String(span.end)}}).range(offsets[span.start],offsets[span.end]);
  }), true);
}
