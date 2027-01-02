// Optional distribution transport. The compiler owns the read receipts and
// decides which edits spare a unit. The deployment manifest authenticates bytes.
import {sha256} from './fetch-bytes.mjs';

export const receiptIndex = 'compiler/first-edit/index.json';
// The shipped compiler objects totaled 4,311,348 bytes before Tower's own optimizer
// joined them. The plan for the own compiler raises the limit once, to 5 MiB.
export const maxObjectBytes = 5 * 1024 * 1024;
export const maxReadSize = 64 * 1024;
const digest = /^[0-9a-f]{64}$/;

export function objectsFitTransferBudget(objects, producing) {
  // Transferring a typed array transfers its entire backing buffer.
  const total = objects.reduce((sum, bytes) => sum + bytes.buffer.byteLength, 0);
  if (total <= maxObjectBytes) return true;
  if (producing) throw new Error('Shipped object size exceeds package contract: ' +
    `objects=${objects.length}, bytes=${total}, limit=${maxObjectBytes}, excess=${total - maxObjectBytes}`);
  return false;
}

// Objects are used only with the same worker, compiler and sources. `sources` is a digest of these.
export async function objectKey(host, generator, sources) {
  return sha256(new TextEncoder().encode(JSON.stringify([
    'tower-first-edit-v1', host, generator, 'wasm32-unknown-unknown', 3, sources,
  ])));
}

// What the shipped objects were made from: the units, and every file that one of them read or that an
// import looked for in vain. Another file of the project can change without them, for example a test.
// package_first_edit.tower does the same.
export async function unitSources(units, lists, texts) {
  const words = [], seen = new Set();
  for (const [i, {entry, object, small}] of units.entries()) {
    words.push(entry, object, small ? 'small' : '');
    for (const name of new TextDecoder().decode(lists[i]).split('\0').slice(0, -1)) {
      if (seen.has(name)) continue;
      seen.add(name);
      words.push(name, texts.has(name) ? 'file' : '', texts.get(name) ?? '');
    }
  }
  return sha256(new TextEncoder().encode(words.join('\0') + '\0'));
}

async function boundedAsset(name, expected, limit) {
  if (!digest.test(expected)) throw new Error('Missing digest for ' + name);
  const response = await fetch('./' + name);
  if (!response.ok) throw new Error(name + ' HTTP ' + response.status);
  const reader = response.body.getReader();
  const chunks = [];
  let length = 0;
  for (;;) {
    const {value, done} = await reader.read();
    if (done) break;
    length += value.length;
    if (length > limit) {
      await reader.cancel();
      throw new Error('Oversized ' + name);
    }
    chunks.push(value);
  }
  const bytes = new Uint8Array(await new Blob(chunks).arrayBuffer());
  if (await sha256(bytes) !== expected) throw new Error('SHA-256 mismatch for ' + name);
  return bytes;
}

export async function downloadSparedObjects({assets, host, generator, units, texts, compiler, paths}) {
  const bytes = await boundedAsset(receiptIndex, assets[receiptIndex], units.length * (2 * maxReadSize + 512));
  const index = JSON.parse(new TextDecoder().decode(bytes));
  if (index.rows?.length !== units.length) throw new Error('Incompatible shipped object index');
  let total = 0;
  const lists = [];
  for (const [i, row] of index.rows.entries()) {
    if (row.name !== units[i].object || !digest.test(row.hash) || !digest.test(row.text) ||
        !Number.isSafeInteger(row.size) || row.size < 1 || (total += row.size) > maxObjectBytes ||
        row.lookupVersion !== 1 || !Number.isSafeInteger(row.readSize) || row.readSize < 1 || row.readSize > maxReadSize ||
        typeof row.reads !== 'string' || row.reads.length !== 4 * Math.ceil(row.readSize / 3)) {
      throw new Error('Invalid shipped object receipt at unit ' + i);
    }
    const reads = Uint8Array.from(atob(row.reads), c => c.charCodeAt(0));
    if (reads.length !== row.readSize || reads.at(-1) !== 0) throw new Error('Incomplete shipped read receipt at unit ' + i);
    lists.push(reads);
  }
  if (index.key !== await objectKey(host, generator, await unitSources(units, lists, texts)))
    throw new Error('Incompatible shipped object index');
  const inputs = new Map();
  for (const [i, row] of index.rows.entries()) {
    if (!compiler.sparesObject({reads:lists[i], readSize:row.readSize, lookupVersion:1}, paths, true)) continue;
    const path = 'compiler/first-edit/' + row.hash + '.o';
    if (assets[path] !== row.hash) throw new Error('Missing shipped object ' + row.name);
    const object = await boundedAsset(path, row.hash, row.size);
    if (object.length !== row.size) throw new Error('Incomplete shipped object ' + row.name);
    inputs.set(row.name, {object, text:row.text});
  }
  return inputs;
}
