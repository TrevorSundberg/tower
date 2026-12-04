# Nearest-seed propagation

The [Tower entry](propagate.tower) runs on the CPU with unsigned global
X and Y, a 128-byte frame and a read/write word buffer. It reads size as
an `f32` at byte 0 and enable as a `u32` at byte 8460. The frame's last
two words hold the step and source-bank selector (0 or 1). The two banks
begin at bytes 1562048 and 5756352. Neighbor cells carry the linear index
of their seed. The kernel visits rows before columns, skips empty seeds
and compares squared distances to the decoded seed coordinates. An
enabled pixel with no candidate writes `0xffffffff` into the other bank.

The [host tests](propagate_test.tower) check horizontal and diagonal ties,
the step, empty cells, both bank directions, disabled and excess lanes,
and guards. A 17×17 grid includes a destination at (10,12) in the second
workgroup on both axes. This exercises the required global coordinates
on the host. Rendering job `81c26f94-9388-48b7-add2-0dd586854b44` owns emission and physical dispatch
of the 8×8×1 entry on Vulkan and WebGPU.

## Captured island pixel

The third host test reconstructs pixel (8,8) from Draw's native pass 3
(zero-based). The 256×256 grid uses step 16 and reads bank 1. Bank 0
starts with seed 34888 at the target. These are the four populated source
cells used by the test. Each seed is decoded with row width 256.

| Source cell | Seed | Decoded seed coordinates | Squared distance to (8,8) |
| --- | ---: | --- | ---: |
| (8,8) | 18536 | (104,72) | 13312 |
| (24,8) | 18520 | (88,72) | 10496 |
| (8,24) | 14440 | (104,56) | 11520 |
| (24,24) | 22584 | (56,88) | 8704 |

Workgroup (1,1), local (0,0) must write **22584** at global (8,8).
For the device check on each backend, initialize the other source cells
to `EmptySeed` and read back the destination bank after completion.
With either global coordinate replaced by its local value, the target
must retain **34888**. The host test also checks where the two calls
at (0,8) and (8,0) actually write.

## Reproduce the current compiler boundary

Use the [Linux kit at Tower 526bc4e4](https://raw.githubusercontent.com/TrevorSundberg/tower/526bc4e49f3497c2621632eb2bc1614516fd4c48/distributions/tower-surface-depth-61e37c6f-linux-x64.tar.gz)
(SHA-256 `65291c56daf16bd4ba1369a3cc0adc895dbdefda3328aafb4a0563def4bb810a`).
From the Tower root, set `kit` to the extracted directory and `out` to an
empty output directory. The kit contains the compiler, resources and
SPIRV-Tools. These commands verify the host entry and build the
single-lane frame/storage control.

```bash
set -eu
(cd "$kit" && sha256sum --strict --quiet -c SHA256SUMS)
p=scaffolding/examples/shader_compute/seed_propagation
lib="$kit/share/tower"
"$kit/towerc" --test "$p/propagate_test.tower" --foundation "$lib/foundation.tower" --jobs 1 --test-details
common=(--foundation "$lib/foundation.tower" --providers "$lib/library/graphics/providers/catalog.tower"
        --emit shader --shader-stage compute --shader-asset words --indexed-storage 0:24 --jobs 1)
entry=("$p/control.tower" --entry store_step --workgroup-size 1x1x1)
"$kit/towerc" "${entry[@]}" "${common[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$kit/sdk" -o "$out/words.spv"
"$kit/sdk/bin/spirv-val" --target-env vulkan1.1 "$out/words.spv"
"$kit/towerc" "${entry[@]}" "${common[@]}" --target wasm32-unknown-unknown --webidl -o "$out/words.wgsl"
```

The control stores frame word 30 at buffer word 390512. Its Vulkan
SHA-256 is `bc3209957f4eda5b6ad5c891cd925eb9a925f2de0e8688776818d225ad6de800`;
its WGSL SHA-256 is `1583c575b22229452e922d91057fa9023ec026bc916eff0ede8b6ce6dc2fd4d9`.
Changing just `--workgroup-size` to `8x8x1` makes both commands exit 1
with “indexed word storage requires a one-dimensional compute workgroup.”
Selecting `propagate.tower --entry propagate` at that size produces the
same diagnostic. Each rejection preserves the last module and manifest.
