// Optional distribution transport. The compiler owns the read receipts and
// decides which edits spare a unit. The deployment manifest authenticates bytes.
import {sha256} from './fetch-bytes.mjs';

export const receiptIndex = 'compiler/first-edit/index.json';
// The shipped compiler objects totaled 4,198,632 bytes when implicit
// conversions joined the checker; main had been within 3.4 KB of 4 MiB.
export const maxObjectBytes = 4 * 1024 * 1024 + 256 * 1024;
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

// What a build keeps of its units for the next one. Without its list of files a unit is compiled
// again after every edit, without its text only its object is written again. So the lists come
// first (at most 64 of maxReadSize each), and the texts share the rest of `limit`.
export function limitReceipts(receipts, limit) {
  let left = limit;
  for (const receipt of receipts) left -= receipt?.reads.byteLength ?? 0;
  for (const [i, receipt] of receipts.entries()) {
    if (!receipt?.raw) continue;
    if (receipt.raw.byteLength > left) receipts[i] = {...receipt, raw:undefined};
    else left -= receipt.raw.byteLength;
  }
}

export async function shippedObjectKey(host, generator, recipeBytes) {
  return sha256(new TextEncoder().encode(JSON.stringify([
    'tower-first-edit-v1', host, generator, 'wasm32-unknown-unknown', 3, await sha256(recipeBytes),
  ])));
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

export async function downloadSparedObjects({assets, key, units, compiler, paths}) {
  const bytes = await boundedAsset(receiptIndex, assets[receiptIndex], units.length * (2 * maxReadSize + 512));
  const index = JSON.parse(new TextDecoder().decode(bytes));
  if (index.key !== key || index.rows?.length !== units.length) throw new Error('Incompatible shipped object index');
  let total = 0;
  const spared = [];
  for (const [i, row] of index.rows.entries()) {
    if (row.name !== units[i].object || !digest.test(row.hash) ||
        !Number.isSafeInteger(row.size) || row.size < 1 || (total += row.size) > maxObjectBytes ||
        row.lookupVersion !== 1 || !Number.isSafeInteger(row.readSize) || row.readSize < 1 || row.readSize > maxReadSize ||
        typeof row.reads !== 'string' || row.reads.length !== 4 * Math.ceil(row.readSize / 3)) {
      throw new Error('Invalid shipped object receipt at unit ' + i);
    }
    const reads = Uint8Array.from(atob(row.reads), c => c.charCodeAt(0));
    if (reads.length !== row.readSize || reads.at(-1) !== 0) throw new Error('Incomplete shipped read receipt at unit ' + i);
    if (compiler.sparesObject({reads, readSize:row.readSize, lookupVersion:1}, paths, true)) spared.push(row);
  }
  const inputs = new Map();
  for (const row of spared) {
    const path = 'compiler/first-edit/' + row.hash + '.o';
    if (assets[path] !== row.hash) throw new Error('Missing shipped object ' + row.name);
    const object = await boundedAsset(path, row.hash, row.size);
    if (object.length !== row.size) throw new Error('Incomplete shipped object ' + row.name);
    inputs.set(row.name, object);
  }
  return inputs;
}
