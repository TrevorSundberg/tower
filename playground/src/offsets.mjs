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
export function removedBytePreview(bytes) {
  const prefix = bytes.subarray(0,32);
  const clipped = prefix.length < bytes.length;
  try {
    const preview = new TextDecoder('utf-8',{fatal:true,ignoreBOM:true}).decode(prefix,{stream:clipped});
    return {preview,clipped};
  } catch (error) {
    if (!(error instanceof TypeError)) throw error;
    const previewHex = Array.from(prefix, byte => byte.toString(16).padStart(2,'0')).join(' ');
    return {previewHex,clipped};
  }
}
