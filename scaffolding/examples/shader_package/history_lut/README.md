# Checked history presentation

`present.tower` loads the current pixel from a read-only 2D RGBA16Float
view. Its imported scalar function in `logc.tower` maps each linear RGB
component to a texel-centered coordinate using the corresponding dimension
of the bound 3D view. The fragment samples at LOD zero with the bound sampler
and returns alpha one. The host chooses the attachment format and filter.
The same LogC function compiles separately to CPU Wasm. Its finite-input
qualification covers the three captured colors below.

| History RGB, depth | Nearest sRGB on RTX 4070 Ti | Linear sRGB on RTX 4070 Ti |
| --- | --- | --- |
| 0.34765625, 0.380126953125, 0.48046875, 0 | 135 135 156 | 141 147 162 |
| 0.25, 0.5, 0.75, 2.5 | 121 158 196 | 126 166 190 |
| 0.1502685546875, 0.2166748046875, 0.320556640625, 8156 | 92 112 133 | 85 106 132 |

All alpha bytes are 255. Each parity holds a distinct 3×1 RGBA16Float
image with these pixels in a different order. Both backends copy the source
images back after their last fragment read. The Vulkan fixture uploads the
LUT once, completes its transfer, keeps both history views live through all
draws and waits for each batch fence before mapping or releasing storage.
The WebGPU fixture uses one caller device and queue, one LUT upload and two
history views. It awaits queue completion and maps the target after each draw.
The PR 81 fixture separately exercises a producer that writes these bindings,
caller-owned lifetimes, parity advancement and resize.

## Build and check

Use the repository's Linux x64 bootstrap and LLVM 19 environment, Vulkan SDK
with SPIRV-Tools and SPIRV-Cross, jq, Node and the hardware-capable Chromium
from the grading fixture. The input archives are the assignment receipts
for PR 79 and PR 81. Set `PR79` and `PR81` to their extracted paths.
The PR 81 packet supplies the exact Draw LUT and compact presentation WGSL.
The two constant-coordinate SPIR-V controls come from PR 79. Set `SDK`,
`CC`, `CHROMIUM` and the physical Vulkan ICD for the local installation.

```bash
set -euo pipefail
f="$PWD/scaffolding/examples/shader_package/history_lut"
out="$PWD/build/history_lut"
mkdir -p "$out/site"
(cd "$PR79" && sha256sum --quiet -c SHA256SUMS)
(cd "$PR81" && sha256sum --quiet -c SHA256SUMS)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc"
bash "$f/build.sh" "$out/site"
bash "$f/check_products.sh" "$out/site"
make -C "$out/site" -f "$f/Makefile" CC="$CC" SDK="$SDK" SYSROOT="${TOWER_SYSROOT:-/}"
cd "$out/site"
cp "$PR79"/products/{grade,edited}.spv{,.manifest} .
cp "$PR81/site/lut.bin" .
cp "$PR81/proof/shipping-present.wgsl" control.wgsl
cp "$f/webgpu.mjs" .
node "$f/inputs.mjs"
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation bash "$f/native.sh" > native.log 2>&1
if grep -E 'VUID-|Validation Error' native.log; then exit 1; fi
python3 -m http.server 19482 --bind 127.0.0.1 > http.log 2>&1 &
server=$!
trap 'kill "$server"; wait "$server" || true' EXIT
node "$f/../grading/browser_check.mjs" http://127.0.0.1:19482/ "$out/webgpu.json"
node "$f/compare.mjs" "$out/webgpu.json"
```

The packet also includes the tested Chrome DevTools Protocol launcher.
SPIRV-Cross checks the actual descriptor types and slots of the stock and
relocated entries. The edit removes the texel-center remap from the
imported helper. Restoration must reproduce both original artifacts and
receipts. Vulkan submits the restored binary and both retained controls on
the same logical device. WebGPU submits the original Draw program with a
zeroed frame uniform and its remap-omission control alongside the generated
modules. Both backends capture RGBA32Float and sRGB independently. Production
shader bodies contain no diagnostic stores. See the project journal for
ideal filtering differences, sanitizer coverage and cost.

## Bounded frame input

`frame_present.tower` adds the RGB bias in `FrameInputs` to the history
channels before calling `coordinate`. The struct starts with two four-float
producer inputs. Its three scalar bias fields occupy bytes 32, 36 and 40.
Group 0 binding 30 exposes exactly 128 bytes. This bias belongs to the Tower
diagnostic fixture. Draw's production frame has its own layout and semantics.

A checked RGBA fragment can put a pointer to a uniform record immediately
before its color output and attach `[uniform_binding(group, binding)]`.
This subset reads scalar f32 fields and literal elements of aligned f32
or u32 arrays packed into four-lane slots. The record size must be a multiple of 16 bytes. Both writers
use the checked record, member identities and descriptor attributes.

The following commands use the extracted PR 100 and PR 81 evidence directories
as `PR100` and `PR81`. Use the toolchain environment described above. Run
from the repository root with Node 24, LLVM 19 and Vulkan validation available.

```bash
set -euo pipefail
root=$PWD
src=$root/scaffolding
f=$src/examples/shader_package/history_lut
out=$root/build/frame_history
mkdir -p "$out/site"
(cd "$PR100" && sha256sum --quiet -c SHA256SUMS)
(cd "$PR81" && sha256sum --quiet -c SHA256SUMS)
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC="$out/compiler/towerc" CONTROL_TOWERC="$PR100/compiler/towerc"
cd "$out/site"
cp "$PR100/site"/{vertex,present,edit,restored,grade,edited}.spv{,.manifest} .
cp "$PR100/site"/{vertex.wgsl,vertex.wgsl.manifest,lut.bin,even.bin,odd.bin,reference.wasm,index.html} .
cp "$PR81/site/scaffolding/tests/webgpu/borrowed_history_present.wgsl" probe.wgsl
cp "$f/webgpu.mjs" .
ln -s "$root/scaffolding" scaffolding
ln -s "$root/playground" playground
bash "$f/frame_products.sh" "$PWD"
for pair in "$f/frame_reference.tower:frame_reference.wasm" "$src/tests/webgpu/borrowed_history.tower:history.wasm"; do
    "$TOWERC" "${pair%:*}" --foundation "$src/foundation.tower" --jobs 1 --target wasm32-unknown-unknown -o "${pair#*:}"
done
node "$f/frame_buffers.mjs"
make -f "$f/Makefile" TOWERC="$TOWERC" SDK="$SDK" CC="$CC" SYSROOT="${TOWER_SYSROOT:-/}"
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation bash "$f/native.sh" --frame > native.log 2>&1
if grep -E 'VUID-|Validation Error' native.log; then exit 1; fi
python3 -m http.server 19132 --bind 127.0.0.1
```

On the served origin, capture each result as JSON in a fresh hardware WebGPU
document. The evidence packet includes the exact Chromium/CDP commands.

```js
await (await import('/webgpu.mjs')).capture(true)
await (await import('/scaffolding/tests/webgpu/check_borrowed_history.mjs'))
    .checkBorrowedHistory('/history.wasm','/lut.bin','/frame.wgsl')
```

Save those results as `webgpu.json` and `borrowed.json`, respectively. In
the site directory run `node "$f/compare_frames.mjs" webgpu.json borrowed.json`.
It checks 48 CPU sample rows, both attachment formats, both parities, the
slot-19 red/blue swap, and all 32 borrowed diagnostic and application frames.
The Vulkan constant-add controls build with the previous three-resource
compiler. WebGPU uses the independent vector calculation from PR 81.
The borrowed application copies vertex and fragment bytes to guest memory,
requests one resident render pipeline per generation, and retains it until
the final submit completes. The production shader has no probe binding.

## Camera frame word

The camera fixture uses the same four descriptor bindings as the diagnostic
bias fixture. Its separate `CameraFrame` matches the byte layout of Draw's
shipping frame. The final field starts at byte 112. The read
`frame.info[3]` selects an unsigned 32-bit value at byte 124.
[Record and CPU reader](camera_frame.tower) · [Checked fragment](camera_present.tower)

| Field | Tower type | Byte offset |
| --- | --- | ---: |
| `vp` | `f32[16]` | 0 |
| `eye_time` | `f32[4]` | 64 |
| `right_aspect` | `f32[4]` | 80 |
| `up_fov` | `f32[4]` | 96 |
| `info` | `u32[4]` | 112 |

The following imports and declaration are from `camera_present.tower`. Its
body loads the history and reads `var flags = frame.info[3];`. The predicate
`(flags & 268697600) != 0` selects the clamped raw RGB when either bit of
`0x10040000` is set. Otherwise the fragment runs LogC and samples the HDR
volume. Both arms return alpha one.

```tower
import tower;
import library.graphics.storage_image;
import library.graphics.sampled_image;
import library.graphics.fragment_color;
import logc;
import camera_frame;
import library.graphics.uniform_block;

[uniform_binding(0, 30)]
[storage_image_binding(1, 4)]
[image_binding(0, 298)]
[sampler_binding(0, 806)]
export fn present(x: u32, y: u32, history: ReadOnlyRgba16Float2D*,
    volume: FilterableFloat3D*, state: FilteringSampler*, frame: CameraFrame*,
    color: FragmentColor*): void
```

From the repository root, set `PR119` to the extracted predecessor packet
(SHA-256 `694e97cd80a264c011944f8d717f5108e56adb9e43fc0a3089cadd51e7cac747`).
Set the toolchain variables as in the bounded-frame check. The probes compile
from the successor's adjacent resources. The published predecessor SDK can
reproduce the original threshold and its masked-predicate rejection.

```bash
set -euo pipefail
f=$PWD/scaffolding/examples/shader_package/history_lut
out=$PWD/build/raw_history
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC=$out/compiler/towerc
bash "$f/camera_probes.sh" "$out/matrix"
bash "$f/camera_site.sh" "$PR119" "$out/matrix" "$out/site"
cd "$out/site"
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation bash "$f/camera_native.sh" > native.log 2>&1
if grep -E 'VUID-|Validation Error' native.log; then exit 1; fi
python3 -m http.server 19132 --bind 127.0.0.1
```

Open the loopback origin in hardware WebGPU Chromium. Save the return value of
`await (await import('/webgpu.mjs')).capture('camera')` as JSON. From the site
directory run `node "$f/compare_camera.mjs" /path/to/camera.json`. The packet
includes the headless Chromium/CDP invocation for host 10.

Each pipeline receives twelve updates to the same 512-byte buffer, with the
128-byte camera bound at 256. The first two edits clear the decoy at 124 and
the neighbor at 376 while the selected word stays zero. Later writes change
only byte range [380,384). The cases include each raw bit alone, both bits,
an unrelated high bit, HUD/low FPS and a return to zero. The equality control
reverses the branch. Removing the high raw bit from the mask makes
`0x10000000` select grading. Restoring the original source at the same path
must reproduce both modules and manifests.

Native Vulkan uses the retained threshold module to capture independent raw
and grade frames on the selected device. Browser WebGPU runs Draw's
hash-checked compact shader, bypassing its final HUD call so only presentation
is compared. The verifier compares complete attachment bytes across programs,
both APIs, parities and filters. It also compares each channel with the
Tower CPU clamp, LogC and nearest/trilinear LUT reference. Raw color and
alpha match exactly. For graded RGB the CPU bounds are 1/2048 linear float
and one sRGB code. Nearest float matches exactly.

## Editable FPS glyph fragment

[hud_present.tower](hud_present.tower) is a three-pixel camera consumer. It
uses the production descriptor layout, raw bypass, LogC and volume lookup.
Bit 16 hides the overlay. With that bit clear, the first pixel displays
the left cell of the tens digit and the next two display the center and
right cells of the units digit. Each comes from the bottom row. Draw's
full panel geometry and its private entry remain a separate qualification.

The fragment writer inlines checked scalar word helpers. A runtime quotient
or remainder needs a divisor with a proven lower bound above zero. A literal,
a branching helper returning positive places, or a dominating comparison of
the same SSA value can establish this. A global u32 table needs a complete
ordered sequence of literal stores and an index proven in range. Remainder
by the digit count or a dominating upper-bound check can establish the index.
The writer follows Tower's checked, width-masked loop for a variable shift.
Color components updated on open branches rejoin individually. Loops support
word locals and loop branches. Arbitrary pointer helpers, effectful table
setup and general mixed helper exits are outside this profile.

From a Tower checkout, use Debian x86-64 LLVM 19 and set `SDK` to a
SPIRV-Tools and SPIRV-Cross prefix containing the executables in `bin/`.
Use a fresh output directory.

```bash
set -euo pipefail
f=$PWD/scaffolding/examples/shader_package/history_lut
out=$PWD/build/presentation_hud
bash playground/scripts/build_linux_x64.sh "$out/compiler"
export TOWERC=$out/compiler/towerc
bash "$f/camera_probes.sh" "$out/matrix"
bash "$f/hud_products.sh" "$out/products"
mkdir -p "$out/prior" "$out/site"
tar xzf distributions/tower-raw-history-f41032e8-evidence.tar.gz -C "$out/prior"
(cd "$out/prior" && sha256sum -c --quiet SHA256SUMS)
cd "$out/site"
cp "$out/prior/site"/{index.html,even.bin,odd.bin,lut.bin,vertex.wgsl,vertex.spv} .
cp "$out/prior/site"/vertex.{spv,wgsl}.manifest .
cp "$out/matrix"/camera.{spv,wgsl}{,.manifest} .
cp "$out/matrix"/{nested,slot_lane}.wgsl{,.manifest} .
cp "$out/products"/{hud,edited,restored,wrapped}.{spv,wgsl}{,.manifest} .
cp "$f/webgpu.mjs" .
for name in hud_cases hud_reference; do
    "$TOWERC" "$f/$name.tower" --jobs 1 --foundation "$f/../../../foundation.tower" \
        --target wasm32-unknown-unknown -o "$name.wasm"
done
make -f "$f/Makefile" TOWERC="$TOWERC" CC="$CC" SDK="$SDK" \
    SYSROOT="${TOWER_SYSROOT:-/}" LOADER="${LOADER:-$SDK/lib/libvulkan.so.1}"
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation bash "$f/hud_native.sh" >native.log 2>&1
if grep -E 'VUID-|Validation Error' native.log; then exit 1; fi
python3 -m http.server 19132 --bind 127.0.0.1
```

In a fresh hardware WebGPU browser document on the loopback origin, save
the JSON result of `await (await import('/webgpu.mjs')).capture('hud')`.
Run `node "$f/compare_hud.mjs" capture.json` in the site directory. Both
hardware APIs must complete 440 readbacks, with the same bytes on each API.
The independent [Tower oracle](hud_reference.tower) uses decimal bottom-row
pixels, the CPU raw/grade functions and the captured histories and LUT.
For digit 9 the edit from 31695 to 31694 removes only the rightmost
cell. Steps 1, 6, 8, 9 and 10 must change at x=2. Restoration and adding
32 to every shift count must reproduce the original pixels.

### Calls that write the fragment output

With a Linux SDK extracted and `TOWERC` set to its absolute compiler path,
run the editable output-helper comparisons in a fresh directory. Set `SDK` to
the prefix containing `bin/spirv-as`, `spirv-val`, `spirv-dis` and `spirv-cross`.

```bash
bash scaffolding/examples/shader_package/history_lut/output_helper_products.sh "$PWD/output-helper-results"
```

The alpha-store and raw-clamp helpers reproduce the original HUD shader bytes.
The imported `route_channels` helper writes through an alias, takes the
previous red value as a scalar argument, and returns early for two columns.
Its caller finishes alpha. The inline control, edit, restoration, nested
call and four refusals are in the same script. To replay the hardware
attachments from the published evidence archive, run from its root

```bash
set -o pipefail
sha256sum -c --quiet SHA256SUMS
(cd site && node compare_hud.mjs ../proof/webgpu.json output-helpers) | cmp - proof/pixels.json
```

## Native combined presentation

The Linux x86-64 development SDK builds the pre-HUD native fragment from
ordinary Tower source. Its compiler inputs are at Tower
`739a4b9345059cd1f52303e38c676e134e5f932d`. Draw's native application
baseline is `d19afe96`. Draw reported the immutable stock fragment SHA-256
`feaeb75cab974b0501cbecc791a8d356c467a2d1a42676ddf38161506a0e7a64`
from its Vulkan disassembly and descriptor writes at `fa5de465`. The
separate-sampler HUD entry remains available in the earlier SDKs.

| Entry parameter | Vulkan resource | Fragment access |
| --- | --- | --- |
| `bloom: SampledFloat2D*` | Set 1 binding 6, combined sampler2D, RGBA16F in GENERAL | Normalized UV, explicit LOD 0, base extent by axis |
| `volume: CombinedVolumeArray*` | Set 0 binding 6, ten combined sampler3D descriptors | Constant element 6, normalized LogC texel-center coordinates, explicit LOD 0 |
| `history: ReadOnlyRgba16Float2D*` | Set 1 binding 4, readonly storage image in GENERAL | RGBA16F texel at truncated fragment XY |
| `commands: Commands*` | Set 1 binding 5, readonly storage buffer | Indexed command at 0, u32 count at 20, vec4 controls at 32, vec4 tint at 48 |
| `temporal: Temporal*` | Set 0 binding 14, readonly storage buffer, 176 bytes | vec4 screen at 96 supplies width and height |
| `frame: NativeFrame*` | Fragment push range [0,128) | uvec4 info at 112, flags at 124 |

The LUT array counts descriptors. Its SPIR-V type carries no byte stride.
The push and temporal matrices are column-major with matrix stride 16.
The fragment uses the integer pixel plus 0.5 for normalized bloom coordinates.
The host supplies a linear min/mag/mip sampler with normalized coordinates,
clamp-to-edge on U/V/W, bias 0, LOD [0,1000], anisotropy and comparison
disabled. The [checked layouts](native_blocks.tower) and [entry](native_present.tower)
show each field and call.

Pass the exported Tower function name to `--entry`. The example selects
`present` and its manifest records the Vulkan entry as `deviceEntry=main`.
When adapting a CPU reference, keep its host image views in the CPU entry.
Give the GPU entry the three image-binding attributes from
[`native_present.tower`](native_present.tower) and use the attributed storage
and push-block types from [`native_blocks.tower`](native_blocks.tower).
The GPU entry samples bloom with `sample_plane_zero` and the LUT with
`sample_combined_volume_zero(volume, 6, ...)`.

On Linux x86-64 with libLLVM.so.19.1, Bash, jq, spirv-as, spirv-val,
spirv-dis and SPIRV-Cross, run from the Tower repository root. Set `SDK`
to the absolute Vulkan tools prefix and optionally `SPIRV_CROSS` to the
SPIRV-Cross executable.

```bash
set -eu
archive=distributions/tower-native-combined-739a4b93-linux-x64.tar.gz
echo "a1b1dee18293709a42a5bbd773c0e8dff346699758ef91f07a48042d94dd5ddb  $archive" | sha256sum -c -
kit=$(mktemp -d)
tar xzf "$archive" -C "$kit"
bash "$kit/check.sh" "$kit/products"
export TOWERC="$kit/compiler/towerc"
res="$kit/compiler/share/tower"
"$TOWERC" "$kit/example/native_present.tower" --foundation "$res/foundation.tower" \
  --providers "$res/library/graphics/providers/catalog.tower" --jobs 1 \
  --emit shader --shader-stage fragment --entry present --shader-asset camera \
  --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$kit/native.spv"
cmp "$kit/native.spv" "$kit/reference/present.spv"
```

### Query the dimensions of a native LUT

Import `library.graphics.combined_image` and use the same
`CombinedVolumeArray*` parameter and literal descriptor index for the
query and the sample. The axes 0, 1 and 2 select width, height and depth
of the bound 3D view at LOD zero. Each call returns an `f32`.
The native Vulkan target checks both literals against the counted binding
and axis range. For example, the grading entry uses these coordinates.

```tower
var red = grade_channel(r, color.r, commands.tint[0], gain, strength, combined_volume_extent(volume, 6, 0));
var green = grade_channel(g, color.g, commands.tint[1], gain, strength, combined_volume_extent(volume, 6, 1));
var blue = grade_channel(b, color.b, commands.tint[2], gain, strength, combined_volume_extent(volume, 6, 2));
sample_combined_volume_zero(volume, 6, red, green, blue, color);
```

The [Linux x86-64 development kit](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-native-extent-8cf6fd82-linux-x64.tar.gz)
contains the compiler, its resources, example sources, and five reference
modules and manifests. Its source pin is
`8cf6fd82aee3b3bb00004075465eaa406e61cd1d`. Install libLLVM.so.19.1,
Bash, jq, SPIRV-Tools, SPIRV-Cross and LLVM FileCheck. Set `SDK` to the
Vulkan tools prefix and `SPIRV_CROSS` or `FILECHECK` if required.
From the checkout, run

```bash
archive=distributions/tower-native-extent-8cf6fd82-linux-x64.tar.gz
echo "c154fd0eee021ec0d1a81e61168f11c27252ef35231504cb8f07e2060c0e803e  $archive" | sha256sum -c -
kit=$(mktemp -d)
tar xzf "$archive" -C "$kit"
bash "$kit/check.sh" "$kit/products"
export TOWERC="$kit/compiler/towerc"
res="$kit/compiler/share/tower"
"$TOWERC" "$kit/example/native_present.tower" --foundation "$res/foundation.tower" \
  --providers "$res/library/graphics/providers/catalog.tower" --jobs 1 \
  --emit shader --shader-stage fragment --entry present --shader-asset camera \
  --target x86_64-pc-linux-gnu --api vulkan --shader-tools "$SDK" -o "$kit/native.spv"
cmp "$kit/native.spv" "$kit/reference/present.spv"
```

For a custom shader pass the project's attributed GPU export name to
`--entry`. In an application use the static
`[gpu_fragment(native_present.present)]` entry shown below. With the
native device environment below, replay the on-device controls from
the checkout with

```bash
f=$PWD/scaffolding/examples/shader_package/history_lut
bash "$f/native_extent_device.sh" "$kit/device"
```

The product check emits native objects, validates Vulkan SPIR-V and follows
the descriptor access through the size query and extraction for each axis.
The device check embeds each shader in the readback executable, compares
the stock six frames with their saved bytes, and uses two-level views
with extents 64×12×5 at index 6 and 9×47×18 at index 2. It checks the
graded ramps, exact dimension RGB across the frame, and three intentional
pixel mismatches. [Device results](../../../../docs/temporal-opcode-research-journal.md#bound-volume-base-level-dimensions-on-host-11)

<a id="import-the-fragment-in-a-linux-application"></a>

### Import the vertex and fragment in a Linux application

The readback imports the fullscreen triangle from the same module used by
`native_products.sh`. Both stage declarations belong to the executable.

```tower
import {vertex} from ..shader_fragment.triangle;
import native_present as native_present;
import library.graphics.stage_artifact;

[gpu_vertex(vertex)]
var triangle_stage: GpuStageArtifact;
[gpu_fragment(native_present.present)]
var fragment: GpuStageArtifact;
```

One application compiler invocation resolves both declarations and embeds
their SPIR-V. The device owner checks the header version, stage, Vulkan
format, layout, location and word size before creating each module.
The vertex has position-only output. The fragment uses the caller-owned
native combined layout. The image uploads, bindings and pipeline stay
live through the submission fence.

Build a compiler from the current checkout with the documented Linux
bootstrap and LLVM 19. Set `CC` to Clang 19, `VULKAN_LOADER` and
`MATH_LIBRARY` to the Linux shared libraries and `VK_DRIVER_FILES` to the
hardware ICD. Set `TOWER_SYSROOT` and `TOWER_LLVM_ROOT` when using a
separate sysroot and LLVM installation. From the shell above run

```bash
f="$PWD/scaffolding/examples/shader_package/history_lut"
bash playground/scripts/build_linux_x64.sh "$kit/application-compiler"
export TOWERC="$kit/application-compiler/towerc"
mkdir "$kit/build" "$kit/installed"
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation \
  bash "$f/native_device.sh" "$kit/build"
install "$kit/build/native_readback" "$kit/installed/"
(cd "$kit/installed" && ./native_readback)
```

The default run saves five 101×101 RGBA32F frames to `native.rgba32f`.
`NATIVE_LUT_CONTROL=alternate` selects the sixth case's inputs and pixel
expectation for an application rebuilt with LUT element 2. Both modules
are fixed at build time.

On RTX 4060 Ti with NVIDIA 620.73.04, replay the stock and edited vertex
with the current fragment. The optional third argument supplies a saved
alternate-LUT capture. The replay reuses it when both submitted stages
match. For the older `5a2f0874` capture it verifies the saved evidence
and runs the corrected alternate on the adapter. Omitting the argument
also runs the alternate on the adapter.

```bash
bash "$f/native_import_check/check.sh" "$kit/import-check" "$kit/reference" \
  "$prior/qualification/alternate"
```

Each install starts with only the executable. The Tower observer captures
both spans passed to Vulkan and forwards the original arguments. The replay
compares both spans with direct emissions. The vertex matches the SDK
reference. The stock and alternate fragment hashes include the corrected
operation order for the third cubic bloom weight (`w2`) and the bound volume extent queries. The five stock
frames and the alternate frame must reproduce
the sealed six-frame payload. The vertex edit moves the left clip edge to
zero. On all five frames the first 50 columns must contain the attachment
clear color, and the remaining 51 columns must match the stock bytes.
Restoring the vertex must reproduce the executable and leave Make clean.
The replay also checks invalidation through linker inputs and rejection
of a colliding binding and an incompatible stage declaration. Device
identity, hashes and measurements are in the [project journal](../../../../docs/temporal-opcode-research-journal.md#source-imported-history-lut-vertex-on-host-11).
