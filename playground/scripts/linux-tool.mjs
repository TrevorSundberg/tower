import {execFileSync} from 'node:child_process';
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
