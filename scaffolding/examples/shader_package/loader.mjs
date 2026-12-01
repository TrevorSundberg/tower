async function load(file) {
  const response = await fetch(file);
  if (!response.ok) throw Error(file + ' HTTP ' + response.status);
  return new Uint8Array(await response.arrayBuffer());
}

// Verify both fetched ranges in the installed Tower guest before opening a device.
export async function loadComputeShader(asset, dispatch) {
  const [wasm, manifest, code] = await Promise.all(['browser.wasm', asset + '.wgsl.manifest', asset + '.wgsl'].map(load));
  const {instance} = await WebAssembly.instantiate(wasm);
  const guest = instance.exports;
  const copy = bytes => {
    const ptr = guest.package_allocate(bytes.length);
    if (!ptr) throw Error('Cannot allocate ' + bytes.length + ' bytes');
    new Uint8Array(guest.memory.buffer, ptr, bytes.length).set(bytes);
    return ptr;
  };
  const receipt = copy(manifest);
  try {
    const data = copy(code);
    try {
      if (!guest.package_accept(receipt, manifest.length, data, code.length))
        throw Error('Incompatible ' + asset + ' compute asset for wasm32 WebIDL/WebGPU');
      if (dispatch && !guest.package_dispatch_fits(...dispatch.workgroupSize, ...dispatch.groups, BigInt(dispatch.bytes)))
        throw Error('Incompatible workgroup or binding for ' + asset);
    } finally { guest.package_free(data); }
  } finally { guest.package_free(receipt); }
  return new TextDecoder('utf-8', {fatal:true}).decode(code);
}
