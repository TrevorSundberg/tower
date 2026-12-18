// The Tower engine interleaves stdout and stderr in one output string. Split
// them by each write's stream, and move stdout change ranges from interleaved
// bytes to stdout text offsets. Used by the landing runner and by the build
// step that records the demo's first run.
import {byteOffsets} from './offsets.mjs';

const StandardError = 2;
const encoder = new TextEncoder(), decoder = new TextDecoder();

export function splitStreams(output, effects, outputChanges = []) {
  const bytes = encoder.encode(output);
  const stdout = [], stderr = [], placed = [];
  let length = 0;
  for (const write of effects) {
    const chunk = bytes.subarray(write.offset, write.offset + write.length);
    if (write.stream === StandardError) { stderr.push(chunk); continue; }
    placed.push({offset:write.offset, at:length, length:write.length});
    stdout.push(chunk);
    length += write.length;
  }
  const join = chunks => decoder.decode(Uint8Array.from(chunks.flatMap(chunk => [...chunk])));
  const text = join(stdout), units = byteOffsets(text);
  const local = offset => {
    const write = placed.find(entry => offset >= entry.offset && offset <= entry.offset + entry.length);
    return write ? units[write.at + offset - write.offset] : undefined;
  };
  const changes = [];
  for (const change of outputChanges) {
    if (change.stream === StandardError) continue;
    const start = local(change.outputStart), end = local(change.outputEnd);
    if (start !== undefined && end !== undefined) changes.push([start, end]);
  }
  return {stdout:text, stderr:join(stderr), changes};
}
