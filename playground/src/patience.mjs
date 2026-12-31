// How long the page waits for an answer that may never come. On a slow or busy computer a late
// answer is no fault, so the tests set towerPatience and wait longer.
export const patience = milliseconds => milliseconds * (globalThis.towerPatience ?? 1);
