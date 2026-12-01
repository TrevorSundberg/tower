// Canonical text is the inter-module program format. This sidecar only maps
// diagnostics back to original source; it is not executable program metadata.
import {moduleDiagnostic} from './module-inputs.mjs';
export function originalDiagnostic(result, spans, sourceMap) {
  if (result.status !== 'error') return result;
  const offset = result.errorOffset;
  let best;
  for (const span of spans) {
    if (span.begin <= offset && offset < span.end &&
        (!best || span.end - span.begin < best.end - best.begin)) best = span;
  }
  return moduleDiagnostic({ ...result, errorOffset: best?.source ?? offset }, sourceMap);
}

// Match only an operation the formatter mapped. Generated replay machinery
// can sit inside a user statement and has no user source of its own.
export function projectExecutionTrace(trace, stages) {
  const maps = stages.map(({executionRanges,sourceMap,source}) => {
    const bytes = new TextEncoder().encode(source);
    const starts = new Map();
    for (const [begin,end,first,limit,kind] of executionRanges) {
      const file = sourceMap.files.find(f => f.base <= first && limit <= f.base + f.length);
      if (!file) continue;
      let ranges = starts.get(begin);
      if (!ranges) starts.set(begin,ranges=[]);
      ranges.push({end,kind,file:file.path,start:first-file.base,limit:limit-file.base});
    }
    return (span,kind) => {
      if (span?.file !== 'input.tower') return null;
      const row = starts.get(span.start)?.find(r => r.kind === kind && (r.end === span.end ||
        (r.end === span.end + 1 && bytes[span.end] === 59)));
      return row && {file:row.file,start:row.start,end:row.limit,origin:span.origin};
    };
  });
  const project = (span,kind) => maps.reduce((s,map) => s && map(s,kind),span) ?? null;
  for (const call of trace.calls) call.site = project(call.site,0);
  for (const row of trace.rows) {
    row.span = project(row.span,row.event === 'statement' ? 1 : 0);
    if (row.body) row.body = project(row.body,2);
  }
  trace.rows = trace.rows.filter(row => row.span || row.body);
  trace.mapped = true;
  return trace;
}
