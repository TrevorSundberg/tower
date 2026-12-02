# Read-only RGBA16F history

The fragment at [history.tower](history.tower) takes unsigned pixel coordinates,
a read-only 2D image and the existing four-channel linear fragment output.
`[image_binding(1, 4)]` selects the image view. A texel load reads the
view's base level with integer coordinates. The caller supplies in-bounds
coordinates, a single-sampled rgba16float view and a linear color attachment.
Automatic browser layout requires `readonly_and_readwrite_storage_textures`.
Vulkan uses a nonwritable storage image descriptor and a view in GENERAL
layout. Keep the image, its memory, view and descriptor set alive through
completion. The native fixture orders both uploads before their respective
fragment reads and waits on a fence before mapping either result.

From the Tower root on Linux x64, with the documented LLVM 19 build environment,
GNU Make 4.3+, a Vulkan SDK containing SPIRV-Tools and a Vulkan 1.3 device
supporting dynamic rendering, run

```sh
out="$PWD/build/history-check"
mkdir -p "$out"
bash playground/scripts/build_linux_x64.sh "$out/compiler"
make -C "$out" -f "$PWD/scaffolding/examples/shader_package/history/Makefile" \
  TOWERC="$out/compiler/towerc" CC=clang SDK="${SDK:-/usr}" SYSROOT="${SYSROOT:-/}" \
  LOADER="${LOADER:-/usr/lib/x86_64-linux-gnu/libvulkan.so.1}" check browser
```

The Makefile builds both fragments with `--emit shader --shader-stage fragment`
and an imported function selected by `--symbol`. The WebGPU target is
`--target wasm32-unknown-unknown --webidl`. The Vulkan target is
`--target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK"`.
The two native checks embed validated SPIR-V words in their executable.
The second fragment selects group 2 binding 11, transposes the two coordinates
and sets alpha to 0.25 after the load. Its edited pixel moves to (0,1).

The browser build requires the PR 24 source object
`63f78a24569d0ee2e096f7afbba24ad24342fae4` in the local repository.
It extracts that revision's device harness and bridge. Both Wasm files
carry their stage bytes in guest memory. To replay, serve the private
directory with `python3 -m http.server 19472 --bind 127.0.0.1 --directory "$out/site"`,
open its root in a WebGPU browser and run in the developer console

```js
const {checkStorageRead} = await import('/scaffolding/tests/webgpu/check_storage_read.mjs');
await checkStorageRead('/control.wasm');
await checkStorageRead('/storage.wasm');
await checkStorageRead('/storage.wasm', true);
```

Each positive check compares eight pixels. The negative check returns Dawn's
incompatible-view diagnostic. The expected tight rows are

| Input | Row 0 | Row 1 |
| --- | --- | --- |
| Original | `004020ff bfff00ff` | `2000bfff ff2040ff` |
| One texel edited | `004020ff 40bfffff` | `2000bfff ff2040ff` |
