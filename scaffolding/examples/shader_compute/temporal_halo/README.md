# Checked workgroup image neighborhood

Import an exported Tower function through a selector such as `select.tower`. For the 2D image profile the positional parameters are global XYZ, local XYZ, workgroup XYZ, and the local invocation index (ten `u32` scalars), followed by `SampledFloat2D*`, `WriteRgba32Float2D*`, and a pointer to the source-declared tile record. The result is `void`. The two binding attributes select the descriptor coordinates. The fixture binds two disjoint, equally sized 2D views at group 0, bindings 0 and 1. The source supports level-zero integer-coordinate loads, and the rgba32float destination supports extent queries and stores. The host retains both views until completion.

The tile record contains one fixed array of `f32_4`. Its size comes from the checked field declaration, up to 16 KiB. The foreign declaration `tower_workgroup_barrier_v1` takes that same nominal tile pointer. Each invocation has its own scalar and texel locals. All invocations in one group share the tile. The shader author owns index bounds and synchronization of conflicting accesses. The selector and device targets use the existing checked Foundation program and resource binding protocol.

The entry in `neighborhood.tower` dispatches 8×8×1 lanes. Lane i fills texel i, and lanes 0–35 fill i+64. Every lane passes the barrier before checking the destination extent. A negative red component selects a second bounded fetch at x=0 on the same row. The 3×3 selection starts at the center, visits all nine positions row-major and replaces on strictly greater depth (alpha). The result carries the selected texel's original color.

The compiler accepts nested structured conditionals with unconditional barriers outside them. A conditional exit prevents any subsequent barrier. Loops, breaks and nonlocal jumps are outside this profile. Bounds on image coordinates and on subscripts are explicit in the shader. Both device views must have the same nonzero extent for this entry.

## Reproduce the post-barrier exponential and tile-helper limits

Tower `ee1242c05fb80ff490982b477533e5b3b8433b70` emits a shader for scalar arithmetic on the selected `f32_4`. From the repository root, copy this directory's `neighborhood.tower` and `select.tower` to a scratch directory called `$case_dir`. Replace the final `plane_store` in the copy with:

```tower
var picked: f32_4 = tile.texels[best];
picked.r = picked.r * 0.5;
plane_store(destination, x, y, &picked);
```

Run each command separately. Set `SDK` to the root containing `bin/spirv-as` and `bin/spirv-val`.

```bash
tc="$PWD/bootstrap/linux-x64/towerc"
src="$PWD/scaffolding"
args=(--foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower"
      --jobs 1 --emit shader --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1)
"$tc" "$case_dir/select.tower" "${args[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$case_dir/neighborhood.spv"
"$tc" "$case_dir/select.tower" "${args[@]}" --target wasm32-unknown-unknown --webidl -o "$case_dir/neighborhood.wgsl"
"$SDK/bin/spirv-val" --target-env vulkan1.1 "$case_dir/neighborhood.spv"
```

The scalar control produces SPIR-V `b49dc442aeb279afda1b5945f7546a33d0450c5625494f970a4d1a68407224e0` and WGSL `060962c11f7b4a88710bdc4d745350bc7418702d1db72bf02acd76e809ed18cc`. Two independent edits isolate the remaining work.

| Edit | Vulkan and WebGPU compiler result |
| --- | --- |
| Declare `extern fn expf(x: f32): f32;` and replace `picked.r * 0.5` with `expf(picked.r)`. | Both exit 1 with `expected a direct defined image helper with a supported result`. The Linux host LLVM output contains a float call to `expf`. |
| Add `fn read_tile(tile: Halo*, at: u32, result: f32_4*): void { *result = tile.texels[at]; }`. Use `var picked: f32_4;` and `read_tile(tile, best, &picked);` before the store. | Both exit 1 with `unsupported image helper parameter`. This case uses a single tile read and no exponential. |

Both refused edits preserved the scalar control's module and manifest when compiled to the same output path. Rendering assignment `06b8778a-4d2e-42b8-9772-d621515659df` tracks both the scalar exponential and the complete jittered 3×3 reconstruction. Qualification of the latter requires checking the nine row-major weights, normalized RGB, moments, extrema and sharpened/clamped result against the CPU fixture on each device API.

## Working-color expressions in the 0fc04d68 kit

To reproduce the accepted component read, replace the first `plane_load_zero` in [neighborhood.tower](neighborhood.tower) with these three lines. Keep the selector, tile declaration and workgroup size unchanged.

```tower
var src: f32_4;
plane_load_zero(source, sx, sy, &src);
texel_scale(&src, src.r, &tile.texels[lane]);
```

The kit emits both direct WGSL and Vulkan SPIR-V for this case. The following edits independently reproduce the limits on both targets.

| Edit | Compiler result |
| --- | --- |
| Replace the scale factor with `src.r * 0.25`, `src.r + src.g` or `src.r / 2.0` | Each exits 1 with `smooth f32 vertex supports only binding copies`. The requested stage is compute. |
| Insert `src.r = src.g;` immediately before `texel_scale` | Exits 1 with `unsupported Foundation statement`. |
| Replace `ly * HaloEdge` in the calculation of `top` with `math.row(ly)`, where `import helpers as math;` binds `export fn row(y: u32): u32 { return y * 10; }` | Exits 1 with `unsupported Foundation expression`. Inlining `ly * 10` compiles. |

These checks compare compiler acceptance. The stock fixture supplies the recorded device results below. The working-color transform also needs to carry effective depth in alpha when it writes the tile.

### Reproduce the imported halo address call

[halo_address.tower](halo_address.tower) takes a workgroup origin in pixels, a tile slot and the two nonzero image extents. Its five-argument `source_pixel` calls the same private axis helper twice. To exercise the call in the first load, run the following from this directory with `TOWERC`, `TOWER_SHADER_RESOURCES` and `SDK` set as in the compiler instructions below. The copy retains the second load and both negative-red branches.

```bash
case_dir=$(mktemp -d)
cp select.tower halo_address.tower "$case_dir/"
awk '/^import tower;$/ { print; print "import halo_address as address;"; next }
     /    var sx = gx / {
         print "    var pixel = address.source_pixel(gx * GroupEdge, gy * GroupEdge, lane, width, height);"
         print "    var sx = pixel % width;"
         print "    var sy = pixel / width;"
         replacing = 1
     }
     /    plane_load_zero[(]source, sx, sy,/ { replacing = 0 }
     !replacing { print }' neighborhood.tower > "$case_dir/neighborhood.tower"
src=$TOWER_SHADER_RESOURCES
args=(--foundation "$src/foundation.tower" --providers "$src/library/graphics/providers/catalog.tower"
      --jobs 1 --emit shader --shader-stage compute --symbol selected --shader-asset neighborhood --workgroup-size 8x8x1)
"$TOWERC" "$case_dir/neighborhood.tower" --foundation "$src/foundation.tower" --jobs 1 \
    --target wasm32-unknown-unknown --library --emit llvm-optimized -o "$case_dir/stage.ll"
# Run each target independently to see its exit status.
"$TOWERC" "$case_dir/select.tower" "${args[@]}" --target wasm32-unknown-unknown --webidl -o "$case_dir/neighborhood.wgsl"
"$TOWERC" "$case_dir/select.tower" "${args[@]}" --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$case_dir/neighborhood.spv"
```

At compiler `0fc04d68` the stage produces Wasm-targeted LLVM IR. Both GPU requests exit 1 with `unsupported Foundation expression`. To check host values, enumerate extents 1x1, 8x8, 9x1, 1x9 and 19x13 in that order. Walk workgroups with X advancing fastest, then slots 0 through 99. Each returned index must select the clamped image pixel at the workgroup origin plus the tile offset minus one texel on both axes. SHA-256 of the resulting 1,200 little-endian u32 indices is `17e738165378fecc515da1138684b7753faf0ef8543ac269413bda09dbec117f`.

With the [successor kit from Tower `c3327e2c`](working/README.md#use-the-published-development-pin), the same recipe exits 0 on both targets. The generated stage hashes to `3e79afe16ebe69b805c4dc29723225618e8b5ca57e3b54b4833e42d54baf833b`. Validate and compare the products in the recipe directory:

```bash
(cd "$case_dir" && "$SDK/bin/spirv-val" --target-env vulkan1.1 neighborhood.spv &&
    naga neighborhood.wgsl && sha256sum --strict -c <<'HASH'
ccf1416ce3e071c0865f4e1eefcb48f83065676f0547c44f7daca0b4de9e6cc0  neighborhood.wgsl
82afc873b038ce52485c0bf3997350b1e048be3427764198d064e69e51793b0e  neighborhood.spv
bcb544d70cf0cada73b33fe1e83ed1efe76a834fce204c969ea1ba44a233ce9c  neighborhood.wgsl.manifest
9c20de9b77ca25d627f45e4477eda6a8ae9a9b53f1e1d766b1c99b60e2382266  neighborhood.spv.manifest
HASH
)
```

The successor's host Wasm produced the same 1,200-index stream. These checks cover compilation of the exact first-load edit and host execution of its helper. Draw owns replay of the private stage and its 18,900 captured tap addresses.

### Four captured working-color texels

[draw_working_color.bin](draw_working_color.bin) contains four 36-byte records from Draw's ordinary WebGPU temporal pass on an RTX 4060 Ti. They correspond, in order, to shared tile slots 0, 63, 64 and 99. Each record contains nine little-endian binary32 words in this order.

| Words (zero-based) | Meaning |
| --- | --- |
| 0-2 | Raw linear scene R, G, B |
| 3, 4 | Effective depth and raw scene depth, respectively |
| 5-7 | Captured working color Y, Co, Cg |
| 8 | Captured depth stored in the tile |

Compare word 8 to word 3 bit for bit. Word 4 is zero in the last three records, where word 3 is nonzero. Draw's host Wasm reproduced 11 of the 12 color words exactly. For slot 99, the captured Cg is `0xbf00de89` and the reported host Cg is `0xbf00de88`. Keep the captured word when checking this fixture and record that specific one-ULP difference when comparing the host. From this directory, `sha256sum draw_working_color.bin` gives `5adfc53ba88c3cca243146aa0e0c84eaf22d3278825055108611f82fcb4c2c38`.

## Compile the checked example from this checkout

The [Linux x86-64 compiler kit](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-halo-0fc04d68-linux-x64.tar.gz) contains the compiler and resource tree built from `0fc04d686e68c67f10a2ffbcefd1b059f754808b`. From the repository root, set `SDK` to a Vulkan SDK containing SPIRV-Tools. These commands check the stock shader, comparison edit, resized workgroup storage, barrier diagnostics and preservation of the last successful output.

```bash
set -euo pipefail
kit=$(mktemp -d)
out=$(mktemp -d)
sha256sum --check <<'HASH'
a53801c28a5b2a266ce8d2e99233a4904319dedb8a4fb9fc2db5b2a95393fd4e  distributions/tower-halo-0fc04d68-linux-x64.tar.gz
HASH
tar -xzf distributions/tower-halo-0fc04d68-linux-x64.tar.gz -C "$kit"
(cd "$kit" && sha256sum --quiet --check SHA256SUMS)
TOWERC="$kit/towerc" TOWER_SHADER_RESOURCES="$kit/share/tower" \
    bash scaffolding/examples/shader_compute/temporal_halo/check.sh "$out"
```

## Rebuild the pinned compiler and reproduce device checks

The [source bundle](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-halo-0fc04d68-source.bundle) supplies the exact Git objects for the kit. Its three prerequisite commits are in Tower main. In a full clone of main, the following commands open the compiler and its matching device harness.

```bash
set -euo pipefail
sha256sum --check <<'HASH'
e0e73f0aee5167a71778edb99b13361ea486329c65fa4be2d87f1616baf8f715  distributions/tower-halo-0fc04d68-source.bundle
HASH
git bundle verify distributions/tower-halo-0fc04d68-source.bundle
git fetch ./distributions/tower-halo-0fc04d68-source.bundle refs/kinmen/verified-halo/compiler
test "$(git rev-parse FETCH_HEAD)" = 0fc04d686e68c67f10a2ffbcefd1b059f754808b
release_tree=$PWD
source_tree=$(mktemp -d)
git worktree add --detach "$source_tree" FETCH_HEAD
cd "$source_tree"
```

From the repository root on Linux x86-64, use the repository LLVM 19 build environment, a Vulkan SDK containing SPIRV-Tools, and the hardware-capable Chromium/Playwright setup used by the grading example. Set `SDK` to the SDK root and select the intended Vulkan ICD. The following commands build from the checked-in bootstrap and run the complete bounded comparison.

```bash
set -euo pipefail
out=$(mktemp -d)
S=$PWD/scaffolding
f=$S/examples/shader_compute/temporal_halo
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc"
bash "$f/check.sh" "$out/site"
for name in oracle draw_packet vulkan; do
    opts=()
    if [[ $name == vulkan ]]; then opts+=(--link "$SDK/lib/libvulkan.so.1"); fi
    "$TOWERC" "$f/$name.tower" --target x86_64-pc-linux-gnu --jobs 1 \
        --foundation "$S/foundation.tower" --cc "${TOWER_LLVM_ROOT:-/usr/lib/llvm-19}/bin/clang" \
        --sysroot "${TOWER_SYSROOT:-/}" "${opts[@]}" -o "$out/site/$name"
done
(cd "$out/site" && bash "$f/packets.sh" && VK_LAYER_PATH="$SDK/share/vulkan/explicit_layer.d" bash "$f/native.sh")
cp "$release_tree/scaffolding/examples/shader_compute/temporal_halo/webgpu.mjs" "$out/site/"
touch "$out/site/index.html"
python3 -m http.server 19862 --bind 127.0.0.1 --directory "$out/site" > "$out/http.log" 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
node "$S/examples/shader_package/grading/browser_check.mjs" http://127.0.0.1:19862/ "$out/webgpu.json"
```

The 13×11 fixture dispatches four groups. Before the edit, (2,2) keeps its tied center and (1,2) selects (1,1), the first of two tied noncenter maxima. At (7,7), the winning color comes from texel (0,8) through the optical branch at halo slot 99. The CPU computes the result directly over source coordinates, independently of the device tile layout. Both transports compare all four layers, including the complete source and two guard layers. WebGPU removes only row-pitch padding. Editing all nine comparisons to accept equal depth changes the expected packet.

| 13×11 artifact | Bytes | SHA-256 |
| --- | ---: | --- |
| Upload | 9,152 | `2efb37dd01a3ec2277dab2711b3a20844f25473939fa0d7f18f533dbf3f8b01b` |
| CPU, Vulkan and WebGPU, strict greater | 9,152 | `b7e6a1fcf4bb6202fc6515322ebe87f8a70344c01888369168422683960376b0` |
| CPU, Vulkan and WebGPU, greater or equal | 9,152 | `d594a422a197ca2c892643955fa48e6bba0f4dc3274c8929f67837f76a668927` |
| Stock SPIR-V | 7,420 | `81f6c8e6cf4a21edee3a27e1b3309fb71cd9c0d3ffe184ca86020d123e51b038` |
| Stock WGSL | 6,387 | `3bad69156b8facf5dffd822425e69d65ffce148a255f05aeb2c858b5985010f8` |

The other 15 dispatches use the reviewed reference bytes in the neighboring `temporal_neighborhood` directory. The fixture reads image samples from the tile centers, tags blue with the source index and obtains every expected winning index from the recorded motion stream. Each adapter checks all 990 indices and both guard layers. This comparison covers the neighborhood selection in the five recorded extents. Draw owns full temporal rendering and its Intel baseline.

The offline controls validate both modules, change the tile extent to 107 while retaining the same workgroup, and pass an invocation-private `f32_4` through the same load and arithmetic protocol. The resized WGSL also runs on the browser device. Both compilers refuse a lane-dependent barrier, an exit that bypasses it and a loop containing a break. After each refusal the preceding module and manifest compare byte-for-byte, and restoring the source reproduces the original pair.

## Check the ordinary compiler

Run from the repository root with LLVM 19 and SPIRV-Tools. The same driver
and resource tree can also run the [paired-storage package check](../storage_pair/README.md#check-the-ordinary-compiler).

```bash
set -eu
out=$(mktemp -d)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc" SDK=${VULKAN_SDK:-/usr}
export TOWER_SHADER_RESOURCES="$out/compiler/share/tower"
bash scaffolding/examples/shader_compute/temporal_halo/check.sh "$out/halo"
```

The [working-color development pin and four-texel replay](working/README.md) extend the checked profile with source-ordered scalar math, component stores and statically bound helpers, including the imported border-address calculation.
