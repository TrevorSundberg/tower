// Session-only compiler generations. Reload and Reset always recover the shipped
// compiler; source edits remain in the normal project store/ZIP.
let selection = {revision:0};
let linkReceipts;
export const compilerLinkReceipts = () => linkReceipts;
const listeners = new Set();
export const compilerSelection = () => selection;
export function selectCompiler(modules = {}, receipts) {
  selection = {...modules, ...(receipts?.generator && {llvmSha256:receipts.generator}), revision:selection.revision + 1};
  linkReceipts = receipts && {...receipts, revision:selection.revision};
  for (const notify of listeners) notify(selection);
}
export function onCompilerSelection(notify) { listeners.add(notify); return () => listeners.delete(notify); }

export function compilerObjectTransfers(retained) {
  if (!retained) return [];
  const buffers = retained.objects.map(object => object.buffer);
  for (const receipt of retained.receipts ?? []) {
    if (receipt?.reads) buffers.push(receipt.reads.buffer);
    if (receipt?.raw) buffers.push(receipt.raw.buffer);
  }
  return buffers;
}
