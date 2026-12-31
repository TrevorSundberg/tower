import {execFileSync} from 'node:child_process';
import {mkdirSync} from 'node:fs';
import path from 'node:path';

// The program from scaffolding/tools/package_playground_assets.tower. The complete check hands
// over a finished one. Otherwise the checked-in compiler for this computer builds it.
export function assetPackager(repository) {
  if (process.env.TOWER_PLAYGROUND_ASSET_PACKAGER) return process.env.TOWER_PLAYGROUND_ASSET_PACKAGER;
  const system = {win32:'windows', darwin:'macos'}[process.platform] ?? process.platform;
  const suffix = system === 'windows' ? '.exe' : '';
  const at = name => path.join(repository, name), compiler = `bootstrap/${system}-${process.arch}/`;
  const program = at('build/package_playground_assets' + suffix);
  mkdirSync(at('build'), {recursive:true});
  try {
    execFileSync(at(compiler + 'tower' + suffix), [at('scaffolding/tools/package_playground_assets.tower'), '-o', program,
      '--foundation', at('scaffolding/foundation.tower'), '--providers', at('scaffolding/host/tool_targets.tower'),
      ...(suffix ? ['--link', at(compiler + 'lib/kernel32.lib')] : [])], {stdio:'inherit'});
  } catch (error) {
    // Windows ends a program with this status if it does not find one of its DLLs.
    if (error.status !== 0xC0000135) throw error;
    throw new Error('The checked-in compiler needs the folder with LLVM-C.dll in PATH. playground/scripts/install_windows_llvm.ps1 downloads it');
  }
  return program;
}
