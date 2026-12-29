# Temporal halo reconstruction

Linux x86-64 producer [d5629fb3](https://github.com/TrevorSundberg/tower/commit/d5629fb3800d71da66b0a88e09631f829b85e321)
was built with the checked-in development bootstrap and LLVM 19.1.7.
The archive contains its executable and entire installed resource tree. Run
from the repository root with LLVM 19 available to the loader and `SDK` set
to the Vulkan SDK root.

```bash
set -euo pipefail
out=$(mktemp -d)
kit=$out/sdk
mkdir "$kit"
archive=distributions/tower-halo-exp-d5629fb3-linux-x64.tar.gz
echo "f662a6c85c4bc5aeaaf57af70646c3855041c5cfc200a2236abae6c90d7f5b67  $archive" | sha256sum -c
tar -xzf "$archive" -C "$kit"
(cd "$kit" && sha256sum --strict --quiet -c SHA256SUMS)
export TOWERC=$kit/towerc TOWER_SHADER_RESOURCES=$kit/share/tower
f=scaffolding/examples/shader_compute/temporal_halo
bash "$f/reconstruction/check_scalar.sh" "$out/scalar"
```

Declare `extern fn expf(x: f32): f32;`. The post-barrier case copies the
selected shared texel into a local and replaces red with `expf(picked.r)`.
The checked scalar emits WGSL SHA-256 `cc999c31a2cad076081dbd79ded4b9ba9c16e8322e2b31800117e9f56bd479bd`
and Vulkan 1.1 SPIR-V `d04a73116040eb3246a4bdad54414e2d1666fb9036316611966e0bf5cedb028b`.
Rebuild the producer at its source revision with
`bash playground/scripts/build_linux_x64.sh NEW_DIRECTORY`.

## Reconstruct the public neighborhood

The selector compiles an 8×8 group with a 10×10 shared array of `f32_4`.
The group clamps each border coordinate while loading the working colors.
One unconditional barrier precedes the destination bounds checks and the nine
row-major reads. Each loop index runs from zero to two and maps to the signed
offset by subtracting one. The shader subtracts half of normalized jitter times
the corresponding image extent, then weights each tap by
`exp(-2.2727273 * (dx*dx + dy*dy))`. The filtered color adds the sharpen
strength times (normalized color minus the unweighted mean), then clamps each
channel to its neighborhood extrema. The center initializes the depth winner.
Only a strictly greater depth replaces it. This fixture starts with a working
color image and the per-pixel jitter and sharpen values. Draw owns conversion
of its island resources and the remaining TAA passes.

| Group 1 binding | WebGPU | Vulkan | Lifetime |
| --- | --- | --- | --- |
| 100 | Sampled 2D RGBA32Float | Combined nearest image/sampler | Working RGB and depth in A, read-only |
| 164 | Sampled 2D RGBA32Float | Combined nearest image/sampler | Jitter XY, sharpen strength, diagnostic selector, read-only |
| 1 | Writable 2D RGBA32Float | Storage image in GENERAL layout | Separate layer, retained through copy and completion |

On each API, modes 0 through 9 expose the following RGB values in order.
They are sharpened/clamped color, normalized color, unweighted sums,
sums of squares, minima, maxima, top/middle/bottom rows of weights, and
unnormalized weighted color. Alpha carries the winning depth in mode zero
and the total weight elsewhere. The edit reverses the sign of horizontal
jitter only. Two untouched guard layers enclose the complete source,
destination and parameter planes in a 13×11×5 texture. The Tower CPU
oracle walks clamped image coordinates directly, builds nine scalar weights
with libm and evaluates each channel independently. It covers finite inputs.
Its maximum permitted absolute difference is 0.000002. All guard and
input bits, depth, and the dyadic unweighted sums, squares and extrema in
this fixture must match exactly.

From the repo root, use `TOWERC`, `TOWER_SHADER_RESOURCES` and `SDK` as above.
The device test also needs the Linux LLVM 19 host toolchain, Vulkan loader,
NVIDIA ICD and validation layer, and hardware-capable Chromium and Playwright
as used by the halo fixture. Set `TOWER_LLVM_ROOT`, `TOWER_SYSROOT`,
`VK_DRIVER_FILES`, `VK_LAYER_PATH` and `CHROMIUM` for the executor.

```bash
export VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation
f=scaffolding/examples/shader_compute/temporal_halo/reconstruction
args=(--foundation "$TOWER_SHADER_RESOURCES/foundation.tower"
      --providers "$TOWER_SHADER_RESOURCES/library/graphics/providers/catalog.tower"
      --jobs 1 --emit shader --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1)
"$TOWERC" "$f/select.tower" "${args[@]}" --target wasm32-unknown-unknown --webidl -o "$out/full.wgsl"
"$TOWERC" "$f/select.tower" "${args[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$out/full.spv"
"$SDK/bin/spirv-val" --target-env vulkan1.1 "$out/full.spv"
"$SDK/bin/spirv-dis" "$out/full.spv" -o "$out/full.spvasm"
bash "$f/check_device.sh" "$out/devices"
```

The expected stock module digests are
`ef3bbfc6dd9029e5ebd25580274e3b10e6a7ac445dfdef4e7e23efe13f9504d6` (WGSL)
and `8838edf4eaf33460d5fba5beaa7212cdd4097e6a050cf0a77c164c6c91943b3f`
(SPIR-V). On host 12, every one of the eleven Vulkan submissions signaled
its fence. Chromium 159.0.8154.6 completed and mapped eleven WebGPU submissions.
Both selected the RTX 4070 Ti, device 10de:2782, NVIDIA 595.99.02. Each
comparison examined 11,440 bytes, including 2,288 exact input/guard words.
The largest sharpened-channel error was 0.00000023841858 on each API.
The 143 depth values were exact on both. The check scripts write each module,
disassembly, manifest, input, reference, readback and channel comparison.

## Producer with constant workgroup bounds checks

The [reconstruction SDK](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-halo-reconstruction-0bdcc832-linux-x64.tar.gz)
was built from main `0bdcc83223d4df2364148fdb3885f98cd788f38a`.
The original scalar kit above remains reproducible. Use this successor for
constant tile-index refusal and the full qualification.

```bash
out=$(mktemp -d)
kit=$out/sdk
mkdir "$kit"
archive=distributions/tower-halo-reconstruction-0bdcc832-linux-x64.tar.gz
echo "0a09f0af58ea82f7d282d297c2a114b95a3f4a440f2b5c1f9aeb181f46493fa6  $archive" | sha256sum -c
tar -xf "$archive" -C "$kit"
(cd "$kit" && sha256sum --strict --quiet -c SHA256SUMS)
export TOWERC=$kit/towerc TOWER_SHADER_RESOURCES=$kit/share/tower
f=scaffolding/examples/shader_compute/temporal_halo/reconstruction
bash "$f/check_scalar.sh" "$out/scalar"
bash "$f/check_tile.sh" "$out/tile"
bash "$f/check_device.sh" "$out/device"
```

[Checked modules, disassembly, measurements and readbacks](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/temporal_halo_reconstruction_06b8778a.tar.gz)
have archive SHA-256 `d21532a5f073c5e8981a83ab3f5bd4a224190ca096756965e0ee72e786ea1f9a`.
The first out-of-bounds index (100) is rejected on reads and writes while
retaining the previous module and manifest. Index 99 and a reassigned
in-range index compile. Dynamic indices follow the caller's shader bounds.
This packet qualifies the public 13×11 case. Draw's 25 captured lanes await replay.

## Unused locals in the 0bdcc832 shader compiler

The published compiler accepts `expf` after the workgroup barrier. An
unused local can still prevent emission. To reproduce, add these two
declarations immediately before `struct Halo` in `neighborhood.tower`.

```tower
struct ProbeChannel { low: f32; high: f32; }
struct ProbeResult { channel: ProbeChannel; }
```

With those types alone, the two shader commands above produce the stock
modules. Insert one of the following declarations immediately before
`var state: f32_4;` and rerun the same commands.

| Uninitialized local | Vulkan and WebGPU result |
| --- | --- |
| `var nested: ProbeResult;` | Both report `unsupported Foundation statement` at the entry. |
| `var channel: ProbeChannel;` | Same diagnostic. |
| `var unused: f32;` | Same diagnostic. |
| `var unused: f32_4;` | Both emit the shader. |

Removing the unused declaration restores compilation. Draw also reports
that composing this filter with its border-addressing and raw RGB helpers
emits both targets. Rendering tracks the local-declaration issue under
`d6d6f0cf`. [Qualification journal](../../../../../docs/temporal-opcode-research-journal.md#unused-locals-in-the-temporal-reconstruction-entry)
