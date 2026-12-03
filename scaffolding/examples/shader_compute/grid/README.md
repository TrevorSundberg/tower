# Checked 2D word transform

The compute ABI is one exported Tower `fn(u32): u32`. The stage loads and stores one word of the same storage buffer. Both SPIR-V and WGSL compile [mix_word](../transforms.tower). The default local size is (1,1,1). Its original global-X indexing requires one dispatch row and one layer.

The second profile accepts (8,8,1). For a dispatch of (X,Y,1) workgroups the row pitch in **words** is `X * 8`. The offset within the binding is `global_id.y * row_pitch + global_id.x`. The allowed grid contains whole tiles. A shader never reads guard bytes to determine the pitch.

**Dispatch contract.** The caller owns the relationship between the installed shader, dispatch dimensions and selected buffer range. Pass the pipeline's actual local size and the intended binding byte count to `word_dispatch_error` before recording. It checks the two supported shapes, positive group counts up to 65,535 per axis, one layer, u32 index capacity, word alignment of the span size and one complete word per invocation. The provider also requires a valid, device-aligned binding offset and an allocation covering that range. The generic `gpu_dispatch` call forwards group counts. The fixture checks its exact range before calling it. See [the contract](../../../library/graphics/word_grid.tower) and [the caller](main.tower).

## Reproduce the native check

Use the development driver containing this change, SPIRV-Tools, LLVM Clang, the Vulkan SDK and the [headless runner prerequisites](../webgpu/README.md#verify-on-linux-x64). With `TC` set to the driver's absolute path, run from the repo root in Bash.

```bash
set -eu
root=$PWD
S=$root/scaffolding
ex=$S/examples/shader_compute
out=$(mktemp -d)
cd "$out"
"$TC" "$ex/transforms.tower" --jobs 1 --target vulkan1.1 --shader-stage compute \
  --entry mix_word --workgroup-size 8x8x1 -o tiled.spv
spirv-val --target-env vulkan1.1 tiled.spv
spirv-dis tiled.spv | grep -e LocalSize -e NumWorkgroups
make -j2 -f "$ex/webgpu/Makefile" TOWERC="$TC" guest="$ex/grid/main.tower" compute
"$TC" "$ex/grid/cpu.tower" --bedrock "$S/bedrock.tower" --foundation "$S/foundation.tower" \
  --target x86_64-pc-linux-gnu --library --jobs 1 -o cpu.o
"${CC:-clang}" -Wl,--gc-sections cpu.o runtime.o -o grid_cpu
./grid_cpu expected > expected.bin
./compute tiled.spv "$(sha256sum tiled.spv | cut -d' ' -f1)"
cmp readback.bin expected.bin
"$TC" --test "$S/library/graphics/word_grid.tower" --jobs 1 --test-details
node --test "$root/playground/tests/shader-grid.test.mjs"
```

Expected output is 1,804 bytes with SHA-256 `9a044b55e8aa19e2d2f3eabc1100dcbff61734f00f12696b9636084bc9e9d9d5`. Dispatch (3,2,1) covers 24 columns and 16 rows. The binding starts at byte 256 and spans 1,536 bytes. The CPU oracle applies the same function to each input in array order. Every output has the opposite low bit from its input. A missed invocation therefore leaves an observable mismatch. The reader also compares 256 leading 0xa5 and 12 trailing 0x5a bytes.

## Browser stage and package identity

Use the matching Playground host and an LLVM reactor exporting `tw_llvm_wgsl_grid`. The equivalent project file layout is `grid/main.tower`, `grid/dispatch.tower`, `grid/packet.tower`, `transforms.tower` and `webgpu/mix_word.shader.json`. Copy [the stage manifest](mix_word.shader.json) to that last path. Use the libraries from this revision, including `library/graphics/word_grid.tower`. Select the graphics runtime and `grid/main.tower` as the application entry.

The version 2 manifest carries `workgroupSize: [x,y,z]` on the checked compute stage. The normalized dimensions participate in the existing ordered stage key along with the compiler digest, complete source namespace, module path and target. An older host rejects the versioned envelope. A newer host reports a missing compiler capability when asked to compile an explicit size with an older reactor. Existing array manifests continue to select the scalar ABI. The released stock catalog, installation packager and cross-target reactor qualification are separate from this fixture.

## Replay the installed grid package

The ordinary package command takes the application triple, provider catalog,
Tower export and local dimensions. The package project passes these options
to `--emit shader` and pins the generated manifest in its loader. From the
repository root, with a Linux development compiler in `TC`, run in Bash.

```bash
set -eu
root=$PWD
S=$root/scaffolding
ex=$S/examples/shader_compute
project=$S/examples/shader_package
sdk=${SHADER_TOOLS:-/usr}
out=$(mktemp -d)
prefix=$out/install
web=$prefix/wasm32-unknown-unknown/webgpu_browser
vk=$prefix/x86_64-pc-linux-gnu/vulkan
args=(-DTOWERC="$TC" -DSTAGE_SOURCE="$ex/transforms.tower" -DSTAGE_ENTRY=mix_word
      -DSHADER_ASSET=mix_word -DCMAKE_INSTALL_PREFIX="$prefix")
for shape in 1x1x1 8x8x1 1x1x1 8x8x1; do
  for api in webgpu_browser vulkan; do
    target=wasm32-unknown-unknown
    if [[ $api == vulkan ]]; then target=x86_64-pc-linux-gnu; fi
    cmake -S "$project" -B "$out/$api" -G Ninja "${args[@]}" -DWORKGROUP_SIZE="$shape" \
      -DAPP_TARGET="$target" -DPROVIDER="$api" -DSHADER_TOOLS="$sdk"
    cmake --build "$out/$api" --verbose
    cmake --build "$out/$api"   # Ninja reports no work
    cmake --install "$out/$api"
  done
  sha256sum "$web"/mix_word.wgsl{,.manifest} "$vk"/mix_word.spv{,.manifest}
done
"$sdk/bin/spirv-val" --target-env vulkan1.1 "$vk/mix_word.spv"
"$sdk/bin/spirv-dis" "$vk/mix_word.spv" | grep -e LocalSize -e NumWorkgroups
```

For an extracted SDK, also pass `-DAPP_SYSROOT` and `-DVULKAN_LOADER` as
in the shader package recipe. Each change of shape rebuilds the same logical
filename and manifest. Restoring a shape reproduces its bytes. Capture the
manifest digest from the trusted build for the Vulkan regression runner.
The browser loader embeds its build's pin and checks the application's
`workgroupSize`, group counts and binding size before opening the adapter.

```bash
pin=$(sha256sum "$out/vulkan/x86_64-pc-linux-gnu/vulkan/mix_word.spv.manifest" | cut -d' ' -f1)
mkdir "$out/native"
cd "$out/native"
make -j2 -f "$ex/webgpu/Makefile" TOWERC="$TC" guest="$ex/grid/main.tower" \
  host="$ex/grid/vulkan_package.tower" compute
"$TC" "$ex/grid/cpu.tower" --library --target x86_64-pc-linux-gnu --jobs 1 \
  --foundation "$S/foundation.tower" -o cpu.o
"${CC:-clang}" -Wl,--gc-sections cpu.o runtime.o -o grid_cpu
./grid_cpu expected > expected.bin
./compute "$vk/mix_word.spv" "$vk/mix_word.spv.manifest" "$pin"
cmp expected.bin readback.bin

"$TC" "$ex/grid/webidl_entry.tower" --jobs 1 --target wasm32-unknown-unknown --webidl \
  --providers "$S/library/graphics/providers/catalog.tower" --foundation "$S/foundation.tower" -o grid.wasm
node "$ex/grid/browser_package.mjs" "$web" grid.wasm expected.bin webgpu.bin
cmp expected.bin webgpu.bin
```

The browser replay requires the Playground's installed Playwright dependencies
and Chromium. Set `CHROMIUM` to select a local executable. It runs the Tower
guest through the existing WebIDL provider, records the submitted WGSL,
binding and dispatch, waits for queue completion, and saves all mapped bytes.
It also exercises a four-byte-short binding, a requested scalar local size
and a changed manifest. The expected packet digest is
`9a044b55e8aa19e2d2f3eabc1100dcbff61734f00f12696b9636084bc9e9d9d5`.

## Run the same word function on the CPU

The native example passes the imported `transforms.tower::mix_word` to the CPU dispatcher as a `function(u32, u32)`. The shader manifest selects that same source declaration. The CPU entry borrows only the payload at byte 256 and replaces each word with the result of the operation. [CPU caller](cpu_dispatch.tower) · [Device manifest](mix_word.shader.json) · [CPU library](../../../library/graphics/cpu_word_grid.tower)

```tower
var binding: CpuWordStorage = {&packet.words[0], sizeof(decltype(packet.words))};
return cpu_dispatch_words(local, groups, binding, shader.mix_word);
```

For a coordinate-aware operation, call `cpu_visit_words(local, groups, binding, state, visit)`. Tower infers the state type. The callback takes a `CpuWordInvocation*`, the current word and the typed state, and returns the replacement word. Group, local and global IDs are zero-based. On each axis, global ID equals group ID × local size + local ID. The extent is the total number of invocations along each axis. Z IDs are zero and the Z extent is one. Scalar dispatch uses one row. The tiled profile uses whole 8×8 tiles. Both index the binding in words with `global_id.y * extent.x + global_id.x`.

The owner supplies an aligned, live allocation covering the declared byte count and keeps it exclusively available through return. Within a callback, `cpu_bound_word(id.storage, index)` returns a borrowed word pointer or null outside the binding. The invocation pointer lives for that callback. The dispatcher checks the complete shape and span before its first callback or store, returns a diagnostic on rejection, and returns null on success. Device equivalence covers independent, barrier-free per-word operations using defined Tower u32 arithmetic. Callers must avoid inter-invocation dependencies. There is one CPU thread and no simulated shared workgroup memory, barriers or atomics.

On Linux x64 with the bootstrap's LLVM 19 and GNU target prerequisites, run the check from the repository root.

```bash
bash scaffolding/examples/shader_compute/grid/check_cpu.sh
```

The check uses the checked-in bootstrap and the `x86_64-pc-linux-gnu` target. It prints its output directory. Set `TOWER_SYSROOT` and `CC` for an extracted GNU sysroot and Clang 19. Running either `stock-cpu scalar` or `stock-cpu tiled` writes the full packet to stdout. Both outputs matched the direct oracle at `9a044b55e8aa19e2d2f3eabc1100dcbff61734f00f12696b9636084bc9e9d9d5`. Changing the imported multiplier to 19 in a disposable copy produced `4b38cfca3c7dd2f4950547e1fe296fbdabe84853b155a55fb8f91b92849b1649` for both shapes from identical input. The coordinate test checks each destination exactly once and compares every byte across each rejected submission. [Acceptance fixture](cpu_dispatch_test.tower)

The [CPU workgroup tile caller](../tile/README.md#run-the-imported-exchange-on-a-linux-x86-64-cpu)
executes an 8×8 shader with shared tile storage and one converged barrier.
