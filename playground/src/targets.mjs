// Supported executable profiles, not a list of everything LLVM can emit.
// Detection selects a profile; it never changes a profile's semantics/layout.
export const targets = {
  wasm: { label: 'WebAssembly', os: 'web', architecture: 'wasm32', syntax: 'wasm', triple: 'wasm32-unknown-unknown', pointerBytes: 4, extension: 'wasm', inputs: [] },
  windows: { label: 'Windows x64', os: 'windows', architecture: 'x64', syntax: 'x86', triple: 'x86_64-pc-windows-msvc', pointerBytes: 8, extension: 'exe', inputs: ['kernel32.lib'] },
  linux: { label: 'Linux x64', os: 'linux', architecture: 'x64', syntax: 'x86', triple: 'x86_64-unknown-linux-gnu', pointerBytes: 8, extension: 'elf', inputs: [] },
  'linux-arm': { label: 'Linux ARM64', os: 'linux', architecture: 'arm64', syntax: 'arm', triple: 'aarch64-unknown-linux-gnu', pointerBytes: 8, extension: 'elf', inputs: [] },
  mac: { label: 'macOS x64', os: 'mac', architecture: 'x64', syntax: 'x86', triple: 'x86_64-apple-macos11', pointerBytes: 8, extension: 'macho', inputs: ['libSystem.tbd'] },
  'mac-arm': { label: 'macOS ARM64', os: 'mac', architecture: 'arm64', syntax: 'arm', triple: 'arm64-apple-macos11', pointerBytes: 8, extension: 'macho', inputs: ['libSystem.tbd'] },
};

export const nativeTargetKeys = Object.keys(targets).filter(key => key !== 'wasm');
export const interpreterTargets = {
  interpreter: {label:'Graph interpreter', description:'Execute the shared foundation graph'},
  fast: {label:'Fast interpreter', description:'Execute a compact register cache'},
};
export const sourceTargets = {
  c:{label:'C source', description:'Portable C source (64-bit little endian profile)', syntax:'c', extension:'c', pointerBytes:8, mime:'text/x-c'},
  roku:{label:'Roku BrightScript', description:'BrightScript source (32-bit profile; device testing pending)', syntax:'brightscript', extension:'brs', pointerBytes:4, mime:'text/plain'},
};
export const targetChoices = {...interpreterTargets, ...targets, ...sourceTargets};
// Keep native choices from the individual-profile picker. Every browser session
// starts with both interpreters and Wasm enabled for differential execution.
export const targetSelectionKey = 'tower-build-targets-v3';
export const emptySelection = () => Object.fromEntries(Object.keys(targetChoices).map(key => [key, false]));

export function savedTargetSelection(storage) {
  try {
    const current = JSON.parse(storage.getItem(targetSelectionKey));
    if (current && typeof current === 'object' && !Array.isArray(current) &&
        Object.keys(targets).some(key => typeof current[key] === 'boolean'))
      return Object.fromEntries(Object.keys(targetChoices).map(key => [key, key === 'wasm' || key in interpreterTargets || current[key] === true]));
  } catch { /* Storage may be unavailable or corrupt. Use detection. */ }
  return null;
}

export function linkInputsForTarget(inputs, key) {
  return Object.fromEntries(Object.entries(inputs).filter(([name]) =>
    !Object.keys(targets).some(target => name.startsWith(target + '--')) || name.startsWith(key + '--')));
}

export async function targetInputs(target, fetchBytes) {
  if (!target || !Object.values(targets).includes(target)) throw new Error('Unknown compilation target');
  const names = target === targets.wasm ? [] : [target.triple + '-runtime.o', ...target.inputs];
  return Object.fromEntries(await Promise.all(names.map(async name => [name, await fetchBytes('./targets/' + name)])));
}

// Extra native files installed with the CLI. Browser downloads still fetch
// only the freestanding profile above.
export function processAssets(target) {
  if (!Object.values(targets).includes(target)) throw new Error('Unknown compilation target');
  if (target === targets.wasm) return [];
  const names = [target.triple + '-process.o'];
  if (target.os === 'windows') names.push('bytes.lib');
  if (target.os === 'linux') names.push(target.triple + '-host-runtime.o');
  return names;
}

export async function processInputs(target, fetchBytes, readSystem) {
  const names = processAssets(target);
  if (!names.length) throw new Error('--process requires a native target');
  const inputs = target.os === 'linux' ? {} : await targetInputs(target, fetchBytes);
  for (const name of names) inputs[name] = await fetchBytes('./targets/' + name);
  if (target.os === 'linux') {
    // Follow driver_linux_libraries.tower. Use the local target SDK for glibc
    // and the startup object, without running an external compiler or linker.
    const arch = target.architecture === 'arm64' ? 'aarch64' : 'x86_64';
    const dirs = [`/usr/lib/${arch}-linux-gnu`, `/lib/${arch}-linux-gnu`, `/usr/${arch}-linux-gnu/lib`,
      '/usr/lib64', '/lib64', '/usr/lib', '/lib'];
    for (const name of ['Scrt1.o', 'libc.so.6']) inputs[name] = await readSystem(dirs.map(dir => dir + '/' + name));
  }
  return inputs;
}
