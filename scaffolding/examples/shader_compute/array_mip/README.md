# Checked 2D-array compute

`select.tower` imports the attributed function in `reduce.tower` and returns
its bound symbol. The entry parameters are the global invocation X, Y and Z,
a `SampledFloat2DArray*` and a `WriteRgba32Float2DArray*`. Use the 8×8×1
workgroup profile. Bind a one-level 2D-array view of mip L at set/group 0,
binding 740, and the next level of the same image at binding 21. Both views
cover the same array layers. The package requires two texture descriptors.

The sampled view takes integer coordinates and mip zero relative to its
base level. The storage view supplies the destination width and height.
Only in-bounds XY and layers 0 through 3 reach the store. At (x,y,z) the
source reads start at (2x,2y,z) and visit top left, top right, bottom left,
bottom right. Each addition and the final multiplication act on four f32
channels. The library uses explicit local pointers for the foreign texel
operations. Addition and scaling permit their output to alias an input.

`build.sh` selects Vulkan SPIR-V or browser WGSL with the normal package
driver. Both packages retain the checked entry name, device entry `main`,
workgroup size and declared resource slots in the manifest. The SPIR-V
uses four level-zero `OpImageFetch` operations, three dependent `OpFAdd`
operations, `OpVectorTimesScalar` and an `OpImageWrite`. The arithmetic
results carry `NoContraction`. The WGSL performs the three additions in
successive statements and multiplies by a bit-exact f32 quarter. WGSL
permits reassociation. The red cancellation check qualifies the tested
browser and driver. [WGSL floating-point evaluation](https://www.w3.org/TR/WGSL/#reassociation-fusion)

## Reproduce

Use the repository's Linux x64 build environment with LLVM 19, a Vulkan
SDK with SPIRV-Tools, SPIRV-Cross, Khronos validation, jq, and the
hardware-capable Chromium setup documented for the grading fixture.
Set `SDK` to the SDK root and select the intended physical ICD. From the
checkout root run the following in Bash.

```bash
set -euo pipefail
S="$PWD/scaffolding"
f="$S/examples/shader_compute/array_mip"
out="$PWD/build/array_mip"
mkdir -p "$out/site"
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc"
bash "$f/build.sh" "$out/site"
bash "$f/check.sh" "$out/site"
for name in oracle vulkan edit_test; do
    link=()
    if [[ $name == vulkan ]]; then link=(--link "$SDK/lib/libvulkan.so.1"); fi
    "$TOWERC" "$f/$name.tower" --target x86_64-pc-linux-gnu --jobs 1 \
        --foundation "$S/foundation.tower" --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" \
        --sysroot "${TOWER_SYSROOT:-/}" "${link[@]}" --depfile "$out/site/$name.d" -o "$out/site/$name"
done
cp "$f/webgpu.mjs" "$out/site/"
touch "$out/site/index.html"
(cd "$out/site" && VK_LAYER_PATH="$SDK/share/vulkan/explicit_layer.d" bash "$f/native.sh")
python3 -m http.server 19762 --directory "$out/site" --bind 127.0.0.1 > "$out/http.log" 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
node "$S/examples/shader_package/grading/browser_check.mjs" http://127.0.0.1:19762/ "$out/webgpu.json"
```

The Vulkan fixture retains the views, descriptor sets, pools, buffers,
pipeline and device through fence completion. It synchronizes upload,
successive dispatches, copy and host access, then maps the full chain.
WebGPU uses the same device and queue through all passes, awaits completion
and maps each padded readback. The comparison strips only row padding.
Both exercise five layers at every level, including the original upload.
The shader itself runs unchanged in all three cases.

| Bounded input | Checked shape | SHA-256 of the entire expected readback |
| --- | --- | --- |
| Stock | 128×128, seven reductions, five layers | `9fd33fffd40f57928fa1a5594c72aab03cdabd61ca2075e32c70e7c470c29e64` |
| Layer 2 increased by 8 | Same | `bbbe4be047161f71e5b4d311e77acf4b404f28862e6ad1ef32f2ab6e2cff1826` |
| Odd | 19×15 to 9×7, five layers | `33f49ad8f4c36a6b66f5a8eba1def01b351099e4ecd3b448cef60103f2b787e1` |

The first red footprint contains [33554432, 1, -33554432, 1].
The first stored red word is `0x3e800000` in all three cases. A pairwise
sum gives zero. The guard layer stays at -12345. The offline checks also
rename and relocate the selected kernel, validate the resulting resource
slots, refuse swapped resource types and colliding bindings, and verify
the last good payload and manifest after each rejection and restoration.

The bounded seed and shader sources are in Tower. Draw shipped the original
program at `06ea8951355614a640dbd156e695d18447255e31`; its independent
v2 oracle at `02855a9ac45ec7558f803bf0efc0958fe8fce374` has a first
64×64×4 output SHA-256 of
`e8d9903390b6473ec7b83de2a458b8dc648f614185007bcc45f852ef91366d44`.
The original v1 seed yields
`84d908ea60d2baf07e14481e2a7470ac9d07fc2ea41b66d32d7ea1db86c1c9b8`.
Full Draw fixture equivalence remains open. Prior Intel D3D12 and NVIDIA
driver-module receipts belong to Draw. [Pinned water-mip journal](https://github.com/TrevorSundberg/tower/blob/1b6c4f4d77/docs/temporal-opcode-research-journal.md#water-mip-reduction-order)
