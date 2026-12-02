// Static hosts need no Content-Encoding configuration for bundled gzip assets.
export async function sha256(bytes) {
  const digest = new Uint8Array(await crypto.subtle.digest('SHA-256', bytes));
  return Array.from(digest, byte => byte.toString(16).padStart(2, '0')).join('');
}

export async function fetchBytes(url, expectedHash) {
  const response = await fetch(url);
  if (!response.ok) throw new Error('Unable to load ' + url);
  const bytes = new Uint8Array(await response.arrayBuffer());
  if (expectedHash && await sha256(bytes) !== expectedHash)
    throw new Error('SHA-256 mismatch loading ' + url);
  if (bytes[0] !== 31 || bytes[1] !== 139) return bytes;
  const compressed = new ReadableStream({
    start(controller) { controller.enqueue(bytes); controller.close(); },
  });
  return new Uint8Array(await new Response(compressed
    .pipeThrough(new DecompressionStream('gzip'))).arrayBuffer());
}
