import {sha256} from './fetch-bytes.mjs';

// Conservative identity for a packaged browser image. Paths, absent siblings,
// editable language resources, target width and comment policy affect checking.
export function scriptImageKey({entry, files, builtins, library, pointerBytes, comments}, reads) {
  const sources = [...files].map(({path,text}) => [path, !reads || reads.has(path) ? text : null]);
  sources.sort(([a],[b]) => a < b ? -1 : a > b ? 1 : 0);
  const resources = Object.keys(builtins).sort().map(key => [key,builtins[key]]);
  return sha256(new TextEncoder().encode(JSON.stringify([entry,library,pointerBytes,comments,sources,resources])));
}
