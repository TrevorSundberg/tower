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

// The site packs what a page needs at once into few files, such as the whole library. A page uses few
// of their parts, and it says which: names of modules, or ids of examples. So a test of the site can
// depend on these parts alone (scripts/serve.mjs). On the web nobody listens.
const told = new Set();
function tell(...message) {
  const channel = new BroadcastChannel('tower-used-parts');
  channel.postMessage(message);
  channel.close();
}
export function fetchPackage(file, options) {
  tell(file);
  return fetch('./' + file, options);
}
export function usedParts(file, names) {
  const fresh = names.filter(name => !told.has(file + '/' + name));
  if (!fresh.length) return;
  for (const name of fresh) told.add(file + '/' + name);
  tell(file, ...fresh);
}
