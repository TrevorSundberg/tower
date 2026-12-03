// Keep the last displayed bytes for removal previews. All write comparisons,
// stdin observations and instruction counts come from the checked Graph run.
export function graphInputDisplay(receipt, trace, output, previous, previousRevision) {
  const stdout = receipt.writes.filter(write => write.stream === 1);
  const calls = new Map();
  for (const call of trace.calls) {
    if (call.name === 'platform_write' && call.outputEnd > call.outputStart) calls.set(call.outputStart,call);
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
    const change = {outputStart:first, outputEnd:end, site:effect.span, id:call?.id};
    if (receipt.version === 2) change.occurrence = effect.occurrence;
    outputChanges.push(change);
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
    if (receipt.version === 2) {
      (removal.effects ??= []).push({start,end,ordinal:change.ordinal,occurrence:change.previousOccurrence,
        stream:change.previousStream,site:change.previousSpan});
    }
  }
  for (const removal of removals) {
    const {start,end} = removal;
    removal.preview = new TextDecoder().decode(previous.bytes.subarray(start,Math.min(end,start+32)));
    removal.clipped = end-start > 32;
  }
  const bytes = stdout.reduce((sum,w) => sum+w.length,0);
  return {
    display:{bytes:output,stdoutBytes:bytes},
    stream:{mode:'wholeProgramTemporal', executionMode:receipt.mode, revision:receipt.input,
      sourceRevision:receipt.revision, previousRevision, retained:receipt.mode !== 'fresh',
      newSteps:receipt.reexecuted, reusedSteps:receipt.reused, reads:receipt.reads, reusedReads:receipt.reusedReads,
      rewindInputOffset:receipt.rewindInputOffset, rewindSource:receipt.rewindSource, cursor:receipt.cursor,
      writes:stdout.length, effects:receipt.writes, effectChanges:receipt.changes,
      bytes, previousBytes:previous?.stdoutBytes ?? 0, displayBytes:output.length, stdoutEdges:receipt.stdoutEdges,
      outputCalls, outputChanges, stdoutRemovals:removals, stdoutRemoval:removals[0]}
  };
}
