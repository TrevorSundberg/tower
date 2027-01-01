import {sha256, usedParts} from './fetch-bytes.mjs';

// Identity for a packaged browser image. Besides the files that its compile has read, the names of
// all others, target width and comment policy affect checking.
export function scriptImageKey({entry, files, builtins, library, pointerBytes, comments}, reads) {
  const sources = [...files].map(({path,text}) => [path, reads.has(path) ? text : null]);
  sources.sort(([a],[b]) => a < b ? -1 : a > b ? 1 : 0);
  const names = Object.keys(builtins).sort(), used = names.filter(name => reads.has(`.tower/${name}.tower`));
  usedParts('builtin-sources.json', used);
  const resources = names.map(name => [name, used.includes(name) ? builtins[name] : null]);
  return sha256(new TextEncoder().encode(JSON.stringify([entry,library,pointerBytes,comments,sources,resources])));
}
