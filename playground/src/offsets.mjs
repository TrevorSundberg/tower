// Convert a joined byte address within one compiler source-map interval.
export function sourceFileOffset(file, joined) { return joined - file.base + (file.first ?? 0); }

/** Tower uses UTF-8 bytes; browser/editor positions use UTF-16 code units. */
export function byteOffsets(source) {
  const offsets = [];
  let bytes = 0, units = 0;
  for (const char of source) {
    const point = char.codePointAt(0);
    const length = point < 0x80 ? 1 : point < 0x800 ? 2 : point < 0x10000 ? 3 : 4;
    for (let i = 0; i < length; i++) offsets[bytes++] = units;
    units += char.length;
  }
  offsets[bytes] = units;
  return offsets;
}

// A removed byte range can start inside a character. Preserve those bytes
// explicitly when the range cannot be displayed as UTF-8 text.
export function removedBytePreview(bytes, size = bytes.length) {
  const prefix = bytes.subarray(0,32);
  const clipped = prefix.length < size;
  try {
    const preview = new TextDecoder('utf-8',{fatal:true,ignoreBOM:true}).decode(prefix,{stream:clipped});
    return {preview,clipped};
  } catch (error) {
    if (!(error instanceof TypeError)) throw error;
    const previewHex = Array.from(prefix, byte => byte.toString(16).padStart(2,'0')).join(' ');
    return {previewHex,clipped};
  }
}

// A replacement character can represent one invalid byte, an incomplete
// sequence, or the three valid bytes encoding U+FFFD. Use the original
// bytes to recover the extent consumed by the browser's UTF-8 decoder.
function replacementWidth(bytes, start) {
  const lead = bytes[start];
  if (lead < 0xc2 || lead > 0xf4) return 1;
  const count = lead < 0xe0 ? 2 : lead < 0xf0 ? 3 : 4;
  const low = lead === 0xe0 ? 0xa0 : lead === 0xf0 ? 0x90 : 0x80;
  const high = lead === 0xed ? 0x9f : lead === 0xf4 ? 0x8f : 0xbf;
  if (start+1 === bytes.length || bytes[start+1] < low || bytes[start+1] > high) return 1;
  let width = 2;
  while (width < count && (bytes[start+width] & 0xc0) === 0x80) width++;
  return width;
}

// Changes arrive in display order and may split a character across writes.
// Annotate only those ranges. Single-byte output needs no traversal.
export function locateOutputChanges(bytes, text, changes) {
  if (bytes.length === text.length) return;
  let end = bytes[0] === 0xef && bytes[1] === 0xbb && bytes[2] === 0xbf ? 3 : 0;
  let units = 0, nextUnits = 0;
  function seek(byte) {
    while (end <= byte) {
      units = nextUnits;
      const point = text.codePointAt(units);
      if (point === undefined) throw Error('Output mark exceeds decoded bytes');
      nextUnits += point > 0xffff ? 2 : 1;
      end += point === 0xfffd ? replacementWidth(bytes,end) : point < 0x80 ? 1 : point < 0x800 ? 2 : point <= 0xffff ? 3 : 4;
    }
  }
  for (const change of changes) {
    seek(change.outputStart);
    change.textStart = units;
    seek(change.outputEnd-1);
    change.textEnd = nextUnits;
  }
}
