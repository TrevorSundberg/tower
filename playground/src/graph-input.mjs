import {removedBytePreview} from './offsets.mjs';

// Keep the last displayed bytes for removal previews. All write comparisons,
// stdin observations and instruction counts come from this interpreter's execution.
export function graphInputDisplay(receipt, trace, output, previous, previousRevision) {
  const stdout = receipt.writes.filter(write => write.stream === 1);
  const calls = new Map();
  for (const call of trace.calls) {
    if (call.outputEnd > call.outputStart) calls.set(call.outputStart,call);
  }
  const outputCalls = [];
  for (const effect of stdout) {
    const call = calls.get(effect.offset);
    if (call && call.outputEnd === effect.offset + effect.length) outputCalls.push(call);
  }
  const outputChanges = [];
  let write = 0;
  for (let i = 0; i < receipt.stdoutEdges.length; i += 2) {
    const first = receipt.stdoutEdges[i], end = receipt.stdoutEdges[i+1];
    while (write < stdout.length && stdout[write].offset + stdout[write].length <= first) write++;
    const effect = stdout[write];
    const call = calls.get(effect.offset);
    outputChanges.push({outputStart:first, outputEnd:end, site:effect.span, id:call?.id, occurrence:effect.occurrence});
  }
  const removals = [];
  for (const change of receipt.changes) {
    if (!change.before || change.previousStream !== 1) continue;
    const next = change.after && receipt.writes[change.ordinal];
    const retained = next?.stream === 1 ? next.length : 0;
    if (retained >= change.previousLength) continue;
    const start = change.previousOffset + retained, end = change.previousOffset + change.previousLength;
    let removal = removals.at(-1);
    if (removal?.end === start) removal.end = end;
    else { removal = {start,end}; removals.push(removal); }
    (removal.effects ??= []).push({start,end,ordinal:change.ordinal,occurrence:change.previousOccurrence,
      stream:change.previousStream,site:change.previousSpan});
  }
  for (const removal of removals) {
    const {start,end} = removal;
    Object.assign(removal,removedBytePreview(previous.bytes.subarray(start,end)));
  }
  const bytes = stdout.reduce((sum,w) => sum+w.length,0);
  return {
    display:{bytes:output,stdoutBytes:bytes},
    stream:{mode:'wholeProgramTemporal', backend:receipt.backend, version:receipt.version, executionMode:receipt.mode, revision:receipt.input,
      recorderRowsChecked:receipt.recorderRowsChecked, recorderDispatches:receipt.recorderDispatches,
      changedInputBytes:receipt.changedInputBytes, consumerEdgesChecked:receipt.consumerEdgesChecked,
      sourceRevision:receipt.revision, previousRevision, retained:receipt.mode !== 'fresh',
      newSteps:receipt.reexecuted, reusedSteps:receipt.reused, reads:receipt.reads, reusedReads:receipt.reusedReads,
      rewindInputOffset:receipt.rewindInputOffset, rewindSource:receipt.rewindSource, cursor:receipt.cursor,
      writes:stdout.length, effects:receipt.writes, effectChanges:receipt.changes,
      bytes, previousBytes:previous?.stdoutBytes ?? 0, displayBytes:output.length, stdoutEdges:receipt.stdoutEdges,
      outputCalls, outputChanges, stdoutRemovals:removals, stdoutRemoval:removals[0]}
  };
}
