// Web APIs such as TextDecoder reject SharedArrayBuffer views in browsers.
// Copy only at that host boundary, after Tower has published the owned result.
export function decodeBytes(decoder, bytes, options) {
  if (bytes && typeof SharedArrayBuffer !== 'undefined' && bytes.buffer instanceof SharedArrayBuffer) bytes = bytes.slice();
  return decoder.decode(bytes, options);
}

// A synchronous import borrows one range. Only a bounded string scan
// can accept fewer bytes at the end of the guest memory or worker stack.
export function guestBytes(context, pointer, length, prefix = false) {
  const start = Number(pointer), size = Number(length);
  if (!Number.isSafeInteger(start) || !Number.isSafeInteger(size) || start < 0 || size < 0) return null;
  const memory = context.memory();
  if (start <= memory.length && (prefix || size <= memory.length - start))
    return memory.subarray(start, start + size);
  return context.workerBuffer?.(start, size, prefix) ?? null;
}
