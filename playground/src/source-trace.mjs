import {StateEffect, StateField} from '@codemirror/state';
import {EditorView, Decoration, WidgetType} from '@codemirror/view';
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

// The selected body's extent identifies the branch. Only its entry point
// belongs to the edge itself. Operations inside have their own trace rows.
class BranchEntry extends WidgetType {
  constructor(span, title) {
    super();
    this.span = span;
    this.title = title;
  }
  eq(other) {
    return this.span.start === other.span.start && this.span.end === other.span.end && this.title === other.title;
  }
  toDOM() {
    const marker = document.createElement('span');
    marker.className = 'tw-entered';
    marker.title = this.title;
    marker.setAttribute('role', 'img');
    marker.setAttribute('aria-label', this.title);
    marker.dataset.traceStart = this.span.start;
    marker.dataset.traceEnd = this.span.end;
    return marker;
  }
}

export function traceMarks(trace, invocation, path, source) {
  const offsets = byteOffsets(source), spans = new Map();
  const add = (span, label, mode, count, entry = false) => {
    if (span?.file !== path || span.start >= span.end || span.end >= offsets.length) return;
    const key = (entry ? 'entry/' : '') + span.start + '/' + span.end;
    if (!spans.has(key)) spans.set(key, {span, entry, counts:new Map()});
    const {counts} = spans.get(key);
    if (!counts.has(label)) counts.set(label, {full:0,replay:0});
    counts.get(label)[mode] += count;
  };
  let hasRows = false;
  for (const row of trace.rows) {
    if (invocation && row.invocation !== invocation) continue;
    hasRows = true;
    const mode = trace.calls[row.invocation - 1].mode;
    if (!trace.opcodeVersion && (row.event === 'address' || (row.event === 'statement' && !trace.mapped))) continue;
    add(row.span, row.event, mode, row.count);
    if (row.body && !trace.opcodeVersion) add(row.body, 'Entered ' + row.event + ' branch', mode, row.count, true);
  }
  // A foreign invocation has a recorded call site and no guest body to paint.
  if (trace.mapped && invocation && !hasRows) {
    const call = trace.calls[invocation - 1];
    if (call?.site) add(call.site, 'call', call.mode, 1);
  }
  return Decoration.set([...spans.values()].map(({span, entry, counts}) => {
    const title = [...counts].map(([event, n]) => trace.mapped ? event + ' · executed ' + (n.full + n.replay) : event + ' · full ' + n.full + ' · replay ' + n.replay).join('\n');
    if (entry) return Decoration.widget({widget:new BranchEntry(span, title), side:-1}).range(offsets[span.start]);
    return Decoration.mark({class:'tw-executed', attributes:{title,'data-trace-start':String(span.start),
      'data-trace-end':String(span.end)}}).range(offsets[span.start],offsets[span.end]);
  }), true);
}
