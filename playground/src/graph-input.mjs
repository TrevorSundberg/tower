import {locateOutputChanges, removedBytePreview} from './offsets.mjs';

function writeIndex(writes, offset) {
  let low = 0, high = writes.length;
  while (low < high) {
    const mid = low + Math.floor((high-low)/2);
    if (writes[mid].offset + writes[mid].length <= offset) low = mid+1;
    else high = mid;
  }
  return low;
}

function otherStreamPrefixes(writes) {
  const bytes = [0,0];
  return Uint32Array.from(writes, write => {
    const stream = write.stream === 2 ? 1 : 0;
    bytes[stream] += write.length;
    return bytes[1-stream];
  });
}

// Keep the last displayed bytes for removal previews. All write comparisons,
// stdin observations and instruction counts come from the checked Graph run.
export function graphInputDisplay(receipt, trace, output, previous, previousRevision, text) {
  const reusable = previous && previous.writes === receipt.writes;
  const stdout = reusable ? previous.stdout : receipt.writes.filter(write => write.stream === 1);
  // The receipt addresses the interleaved display. Index the opposite
  // stream's prefix once per write table for previous-stream removals.
  const mixed = stdout.length !== receipt.writes.length && stdout.length !== 0;
  const otherPrefixes = reusable ? previous.otherPrefixes : mixed ? otherStreamPrefixes(receipt.writes) : null;
  const calls = new Map();
  for (const call of trace.calls) {
    if (call.outputEnd > call.outputStart) calls.set(call.outputStart,call);
  }
  const outputCalls = [];
  for (const call of calls.values()) {
    const effect = stdout[writeIndex(stdout,call.outputStart)];
    if (effect?.offset === call.outputStart && effect.offset+effect.length === call.outputEnd) outputCalls.push(call);
  }
  outputCalls.sort((a,b) => a.outputStart-b.outputStart);
  const outputChanges = [];
  for (let i = 0; i < receipt.stdoutEdges.length; i += 2) {
    const first = receipt.stdoutEdges[i], end = receipt.stdoutEdges[i+1];
    const effect = stdout[writeIndex(stdout,first)];
    const call = calls.get(effect.offset);
    outputChanges.push({outputStart:first, outputEnd:end, site:effect.span, id:call?.id, occurrence:effect.occurrence});
  }
  const removals = [];
  let stderrChanged = false;
  for (const change of receipt.changes) {
    const next = change.after && receipt.writes[change.ordinal];
    const edges = change.stderrEdges;
    for (let i = 0; i < (edges?.length ?? 0); i += 2) {
      outputChanges.push({outputStart:edges[i],outputEnd:edges[i+1],stream:2,site:next.span,occurrence:next.occurrence});
      stderrChanged = true;
    }
    if (!change.before) continue;
    const retained = next?.stream === change.previousStream ? next.length : 0;
    if (retained >= change.previousLength) continue;
    const displayStart = change.previousOffset + retained, displayEnd = change.previousOffset + change.previousLength;
    const other = previous.otherPrefixes?.[writeIndex(previous.writes,displayStart)] ?? 0;
    const start = displayStart-other, end = displayEnd-other;
    // An output edit is a splice. Its seam in the new output follows the bytes
    // a shortened write keeps, or is where the write now at a removed write's
    // ordinal starts.
    const seam = next ? next.offset+retained : receipt.writes[change.ordinal]?.offset ?? output.length;
    const outputPosition = seam <= output.length ? seam : undefined;
    let removal = removals.at(-1);
    if (removal?.displayEnd === displayStart && removal.stream === change.previousStream &&
        removal.outputPosition === outputPosition) {
      removal.end = end;
      removal.displayEnd = displayEnd;
    } else { removal = {start,end,displayStart,displayEnd,outputPosition,stream:change.previousStream}; removals.push(removal); }
    (removal.effects ??= []).push({start,end,ordinal:change.ordinal,occurrence:change.previousOccurrence,
      stream:change.previousStream,site:change.previousSpan});
  }
  if (stderrChanged) outputChanges.sort((a,b) => a.outputStart-b.outputStart);
  if (text !== undefined) locateOutputChanges(output,text,outputChanges);
  const stdoutRemovals = removals.filter(removal => removal.stream === 1);
  for (const removal of removals) {
    const {displayStart,displayEnd} = removal;
    Object.assign(removal,removedBytePreview(previous.bytes.subarray(displayStart,displayEnd)));
  }
  const bytes = reusable ? previous.stdoutBytes : stdout.reduce((sum,w) => sum+w.length,0);
  return {
    display:{bytes:output,stdoutBytes:bytes,writes:receipt.writes,stdout,otherPrefixes},
    stream:{mode:'wholeProgramTemporal', backend:receipt.backend, version:receipt.version, executionMode:receipt.mode, revision:receipt.input,
      recorderRowsChecked:receipt.recorderRowsChecked, recorderDispatches:receipt.recorderDispatches,
      changedInputBytes:receipt.changedInputBytes, consumerEdgesChecked:receipt.consumerEdgesChecked,
      sourceRevision:receipt.revision, previousRevision, retained:receipt.mode !== 'fresh',
      newSteps:receipt.reexecuted, reusedSteps:receipt.reused, reads:receipt.reads, reusedReads:receipt.reusedReads,
      rewindInputOffset:receipt.rewindInputOffset, rewindSource:receipt.rewindSource, cursor:receipt.cursor,
      writes:stdout.length, effects:receipt.writes, effectChanges:receipt.changes,
      bytes, previousBytes:previous?.stdoutBytes ?? 0, displayBytes:output.length, stdoutEdges:receipt.stdoutEdges,
      outputCalls, outputChanges, outputRemovals:removals, stdoutRemovals, stdoutRemoval:stdoutRemovals[0]}
  };
}
