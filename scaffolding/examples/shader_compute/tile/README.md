# Workgroup-local word exchange

An exported `fn(word: u32, lane: u32, tile: WorkgroupTile*): u32` can use one
64-word array per 8×8×1 workgroup. Import `library.graphics.workgroup_tile`.
The word comes from the existing row-major global invocation address at group
0, binding 0. The return value goes to that address. The local invocation
index is `local_y * 8 + local_x`. Every lane in a workgroup borrows the same
tile until the dispatch ends. The shader author supplies in-range indices,
initializes each word before reading it and orders conflicting accesses.

The checked signature of the foreign operation `tower_workgroup_barrier_v1`
identifies its nominal tile type. The emitter follows the checked record
field, pointer copies, element addresses and direct calls. Each barrier
synchronizes the workgroup and orders workgroup-memory accesses. The admitted
body consists of straight-line statements, including lexical blocks, local
initializers, tile loads/stores, direct barriers and a final scalar return.
A tile entry with a conditional or loop is rejected, including a conditional
whose predicate happens to be uniform. Each accepted barrier occurs on the
only path to the return. Scalar and single-invocation indexed entries retain
their existing signatures.

[exchange.tower](exchange.tower) exchanges the upper and lower four rows of
each tile using lane XOR 32. The [CPU reference](reference.tower) swaps rows
of the original 24×16 grid. Six disjoint workgroups run in a 3×2 dispatch.
The input generator seeds each position with its global word index multiplied
by the odd number 2654435761 modulo 2³². Both backends compare 384 distinct
words, 256 prefix bytes and 12 suffix bytes after completion. The logical
asset name `mix_word` lets the existing grid guest and package harness run
the selected `exchange` export.

## Reproduce on Linux x64

Build the development compiler with `bash playground/scripts/build-native.sh`.
Use LLVM 19, SPIRV-Tools, hardware Vulkan with synchronization validation and
the grid example's Playwright/Chromium dependencies. Set `TC` to the built
compiler, `CC` to the host link driver if needed, and `CHROMIUM` to the
browser executable if using a separate Chromium install. From the repository
root run the following in Bash.

```bash
set -euo pipefail
root=$PWD
S=$root/scaffolding
ex=$S/examples/shader_compute
out=$(mktemp -d)
cd "$out"
flags=(--shader-stage compute --workgroup-size 8x8x1 --jobs 1)
"$TC" "$ex/tile/exchange.tower" "${flags[@]}" --entry exchange --target vulkan1.1 -o exchange.spv
spirv-val --target-env vulkan1.1 exchange.spv
spirv-dis exchange.spv -o exchange.s
grep -E 'LocalSize 8 8 1|BuiltIn LocalInvocationIndex|OpTypeArray|OpVariable .* Workgroup|OpControlBarrier' exchange.s
grep -F 'OpControlBarrier %uint_2 %uint_2 %uint_264' exchange.s
make -j2 -f "$ex/webgpu/Makefile" CC="${CC:-clang}" TOWERC="$TC" guest="$ex/tile/main.tower" compute
"$TC" "$ex/tile/cpu.tower" --library --target x86_64-pc-linux-gnu --jobs 1 --foundation "$S/foundation.tower" -o cpu.o
"${CC:-clang}" -Wl,--gc-sections cpu.o runtime.o -o cpu
./cpu >expected.bin
./compute exchange.spv "$(sha256sum exchange.spv | cut -d' ' -f1)"
cmp expected.bin readback.bin

cmake -G Ninja -S "$S/examples/shader_package" -B web -DTOWERC="$TC" \
  -DSTAGE_SOURCE="$ex/tile/exchange.tower" -DSTAGE_ENTRY=exchange \
  -DSHADER_ASSET=mix_word -DWORKGROUP_SIZE=8x8x1 -DCMAKE_INSTALL_PREFIX="$out/install"
cmake --build web
cmake --install web
pkg=$out/install/wasm32-unknown-unknown/webgpu_browser
grep -E 'var<workgroup>|local_invocation_index|workgroupBarrier' "$pkg/mix_word.wgsl"
"$TC" "$ex/tile/webidl_entry.tower" --target wasm32-unknown-unknown --jobs 1 --webidl \
  --providers "$S/library/graphics/providers/catalog.tower" --foundation "$S/foundation.tower" -o tile.wasm
node "$ex/grid/browser_package.mjs" "$pkg" tile.wasm expected.bin webgpu.bin
cmp expected.bin webgpu.bin
sha256sum expected.bin exchange.spv "$pkg/mix_word.wgsl"
```

The Vulkan barrier has execution and memory scope Workgroup (2) and memory
semantics AcquireRelease | WorkgroupMemory (264). WGSL declares
`var<workgroup> tile_main: array<u32, 64>` and emits `workgroupBarrier()`
between the store and neighbor load. Host 11 observed the following SHA-256
digests with SPIRV-Tools v2025.4.

| Artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| CPU, Vulkan and WebGPU packet | 1804 | `e071a58043997d6d6eb295cd11e0fe243f7b0bfdea50245d07a6841f274f1b17` |
| SPIR-V | 948 | `4d1882577abe1a7381b95b82062ddb26fccd8810809f8e2eba1350b27a0b15ee` |
| WGSL | 485 | `b7f428924979280b1a7d430ade2b21b7fd3a4239e7253ec331b7ba89d987675c` |

## Controls

The second shader saves a pointer to its own slot, reads the first exchange,
synchronizes before reusing the array, then performs another exchange. XOR 1
followed by XOR 33 gives the same final permutation. The negative fixtures
exercise control flow and nominal identity on both target paths.

```bash
"$TC" "$ex/tile/twice.tower" "${flags[@]}" --entry twice --target vulkan1.1 -o twice.spv
spirv-dis twice.spv -o twice.s
test "$(grep -c OpControlBarrier twice.s)" = 3
./compute twice.spv "$(sha256sum twice.spv | cut -d' ' -f1)"
cmp expected.bin readback.bin

for format in spv wgsl; do
  target=(--target vulkan1.1)
  if [[ $format == wgsl ]]; then
    target=(--target wasm32-unknown-unknown --emit shader --webidl --api webgpu_browser
      --providers "$S/library/graphics/providers/catalog.tower" --shader-asset mix_word)
  fi
  for fixture in divergent nominal; do
    entry=divergent
    error='workgroup tile requires straight-line control flow'
    if [[ $fixture == nominal ]]; then entry=exchange; error='expected exported fn(u32): u32'; fi
    if "$TC" "$ex/tile/$fixture.tower" "${flags[@]}" "${target[@]}" --entry "$entry" -o "refused.$format" >refusal.log 2>&1; then exit 1; fi
    grep -F "$error" refusal.log
  done
done
```
