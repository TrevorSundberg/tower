import {execFileSync} from 'node:child_process';
import {readFileSync, lstatSync} from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

// Windows Node uses native esbuild and runs the published Linux tools in WSL.
const windows = process.platform === 'win32';
export const toolPath = value => windows && !value.startsWith('/')
  ? execFileSync('wsl.exe', ['--exec', 'wslpath', '-a', value], {encoding:'utf8'}).trim() : value;
export const tool = (command, args, options) => windows
  ? execFileSync('wsl.exe', ['--exec', command, ...args], options) : execFileSync(command, args, options);

export function bootstrapCompiler() {
  return toolPath(process.env.TOWER_BOOTSTRAP_COMPILER
    || fileURLToPath(new URL('../../bootstrap/linux-x64/towerc', import.meta.url)));
}

export function builtinModulePaths(sources) {
  const entry = path.resolve(sources, 'tools/builtin_modules.tower');
  if (!lstatSync(entry, {throwIfNoEntry:false})) {
    return readFileSync(path.join(sources, 'builtin_modules.txt'), 'utf8').trimEnd().split(/\r?\n/);
  }
  return tool(bootstrapCompiler(), [toolPath(entry), '--jobs', '1', '--interpret'], {encoding:'utf8'})
    .trimEnd().split(/\r?\n/);
}
