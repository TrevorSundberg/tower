# Bound vertex colors on a WebGPU canvas

This is a hardware execution check for the reviewed Tower shaders at
`6626191de7581b4c3d597277fca314b1741093d3`. The X11 runner checks every
texel of both 64×32 images three ways: a mapped texture copy, a Chromium
surface screenshot and a separate capture of the visible desktop. The
buttons display the saved original and swapped images.

The two 24-byte streams have stride four and vertex step mode. Location 0
fetches `sint16x2` into `vec2<i32>`. Location 1 fetches `uint32` into a
scalar `u32`. The CPU fixture supplies the reviewed positions and all six
little-endian color words. With the original colors, 160 pixels of the
left triangle are `c5 0b 39 ff`, 192 pixels of the right triangle are
`11 9b f5 ff` and the other 1,696 are `11 22 33 ff`. Exchanging words
0 and 3 exchanges the two triangle colors. The CPU oracle evaluates pixel
centers and uses literal RGBA values independently of the uploaded words.

The existing presenter acquires one canvas texture. One command buffer
copies the two initial streams, draws six vertices and copies the first
image to staging. Two four-byte GPU copies update the provoking words. The
second pass binds the same pipeline and both vertex buffers, draws six and
copies to offset 8192 of the same staging buffer. Row pitch is 256 bytes.
The browser manages resource transitions. After the single submission, the
check awaits queue completion, maps the 16,384 bytes, copies them and unmaps.
The presenter keeps a GPU texture copy of each pass so the original is
visible at first presentation. Selecting Swapped copies its saved texture
to the next canvas texture. Presentation adds no draw or CPU pixel upload.

## View the two frames

Open the sample and select **Swapped** to exchange the triangle colors.
In the Playground, select **WebGPU bound vertex colors** and edit `swap_colors`
to make the same change. [Open the hosted sample](https://tower-lang.org/shader_vertex_color/)

The sample keeps each 64×32 frame at one device pixel per texel at
visual viewport scale 1. On an RTX 3090 under X11, both visible frames matched
the CPU reference in Chromium at device scales 1, 1.375, 2 and 2.625,
including after resize. The mobile checks used Pixel 7 emulation.

On hosted build `55e9a685`, five fresh sessions opened the sample through
the Playground link. The Original and Swapped images matched the Tower
reference in GPU readback, browser screenshots and independent X11 desktop
captures at 1×, 2.625× and 1.375×. Both frames also matched after changing
the same resized page from 2.625× to 1.375×. The earlier hosted build
`2b20c284` differed at 243 displayed pixels per frame at 2.625×.

On native Wayland with an RTX 3060 Laptop GPU, Chromium 156 and Sway's
GLES2 renderer, both frames matched the CPU reference in the browser and
compositor screenshots. The same window moved from a 1× output to a
1.5× output, resized there, and returned to 1×. Each screenshot preserved
all 2,048 RGBA pixels. Sway used NVIDIA GBM on two headless outputs.
[Wayland measurements](../../../../docs/temporal-opcode-research-journal.md#two-triangle-webgpu-presentation-on-gpu-backed-wayland)

On native Wayland with Sway's Pixman renderer and Chromium 159 software
composition, the public sample appeared as a white 64×32 rectangle.
The RTX 3090 returned both expected GPU images at 1×, after moving to a
1.5× output, after resizing and after returning to 1×. Both the browser
screenshot and Sway's output showed white at all four stages. A separate
1× check also recovered both correct images from the canvas bitmap.

Download the [tested browser sample](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/docs/evidence/shader_vertex_color/webgpu.zip)
and run these commands in the download directory.

```sh
unzip webgpu.zip -d vertex-colors
python3 -m http.server 8000 --bind 127.0.0.1 --directory vertex-colors
```

Open `http://127.0.0.1:8000/` in a WebGPU-capable browser. Select **Original**
or **Swapped** to show the two frames. The archive contains the HTML, browser
modules, two vertex streams and two translated shaders from the hardware run.
Its SHA-256 is `f83174e3c7b72d6e74107eb12f451efedfdf740b7cab77119e548350513c8701`.

## Replay on Linux x64

Use an extracted and verified evidence packet from assignment
`b24818ca-f086-4e8d-9804-85d38b15e87b` as `PACKET`. Its archive SHA-256 is
`0ddbc3b8ad6d3839a435c71b012d702c9a11a48e154643a5881f2a86784e885d`.
Set `NAGA_TGZ` to the offline naga-wasi-cli 0.1.0 tarball. Use Node 20+,
LLVM/Clang 19, SPIRV-Tools, a headed Chromium with WebGPU developer
features, the project's Playwright and Python Pillow with XCB capture.
Run on a 1× X11 display. Set `DISPLAY`, `XAUTHORITY` and `CHROMIUM` to
the display, its authorization file and the browser executable.

From the checkout containing this browser check and the registered bundle's
prerequisite `4eb4d966c32b80de1a5a7984ade7bc0355f28b04`:

```sh
set -eu
repo=$PWD
packet=$(realpath "$PACKET")
naga=$(realpath "$NAGA_TGZ")
out=$repo/build/vertex-webgpu
mkdir -p "$out/site" "$out/reference"
(cd "$packet" && sha256sum --strict --quiet -c SHA256SUMS)
echo "56690aa25adfe4622579870a0fedb8b76e8b31cfb9e684d98425ec75f1c56712  $packet/source.bundle" | sha256sum -c -
git bundle verify "$packet/source.bundle"
git fetch "$packet/source.bundle" refs/heads/rendering/bound-vertex-color
test "$(git rev-parse FETCH_HEAD)" = 6626191de7581b4c3d597277fca314b1741093d3
shaders=scaffolding/examples
git show "FETCH_HEAD:$shaders/shader_vertex_color/vertex.tower" > "$out/vertex.tower"
git show "FETCH_HEAD:$shaders/shader_indirect/shaders/flat_fragment.tower" > "$out/fragment.tower"
sample=$repo/$shaders/shader_vertex_color/webgpu
tc=$packet/build/native/tower
echo "dc2335809c49ed3be5ed802c8966bdf8b7dc1145db824003c2b411492ad3a60a  $tc" | sha256sum -c -
echo "ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c  $naga" | sha256sum -c -
tar xzf "$naga" -C "$out"
export PATH="$(llvm-config-19 --bindir):$PATH"
cd "$out/reference"
"$tc" ../vertex.tower --jobs 1 --target webgpu-spirv --shader-stage vertex --entry vertex -o vertex.spv
"$tc" ../fragment.tower --jobs 1 --target webgpu-spirv --shader-stage fragment --entry pixel -o fragment.spv
for stage in vertex fragment; do
  spirv-val --target-env vulkan1.1 "$stage.spv"
  node ../package/bin/naga.mjs "$stage.spv" "$stage.wgsl"
done
cmp vertex.spv "$packet/build/receipt/vertex-webgpu-spirv-1.spv"
cmp fragment.spv "$packet/build/receipt/after/flat_fragment-webgpu-spirv-1.spv"
cmp vertex.wgsl "$packet/build/receipt/vertex.wgsl"
echo "0be5d9c729285b53554d9ec0ac960e803fca1bf0780ae34aa04fe3dd50c18c7c  fragment.wgsl" | sha256sum -c -
"$tc" "$sample/fixture.tower" --library --jobs 1 --emit llvm-optimized -o fixture.ll
llc -relocation-model=pic -filetype=obj fixture.ll -o fixture.o
clang -Wl,--gc-sections,--dependency-file=fixture.d fixture.o "$packet/build/frozen/runtime.o" -latomic -o fixture
./fixture
cmp original.rgba "$packet/build/receipt/frame-0.rgba"
cmp swapped.rgba "$packet/build/receipt/frame-1.rgba"
cp "$packet/controls/capture.rgba" native-incomplete.rgba
cp positions.bin colors.bin vertex.wgsl fragment.wgsl "$sample/index.html" "$sample/page.mjs" "$out/site/"
cp "$repo/$shaders/shader_fragment/webgpu/presentation.mjs" "$out/site/"
python3 -m http.server 28179 --bind 127.0.0.1 --directory "$out/site"
```

With the server running, use a second shell in the checkout:

```sh
out=$PWD/build/vertex-webgpu
node scaffolding/examples/shader_fragment/webgpu_check.mjs http://127.0.0.1:28179/ \
  "$out/captures" "$out/reference" --bound-vertex
```

The runner records the shader text associated with the pipeline actually
bound at both draws, the formats, device identity, copy and draw order,
completion, screenshots and raw bytes. A pipeline using unsigned
`uint16x2` for the signed position input must be refused. The
`?incomplete-swap` control omits the update to word 3. Frame zero must
still pass and the second frame must reproduce the native control capture.

The current page keeps the canvas at its intrinsic 64×32 layout size and
applies a top-left scale of 1/DPR. A device-width viewport gives the
mobile page an initial visual scale of one. The X11 runner also checks
both buttons against the CPU images in a headed mobile context at DPR
2.625, then changes that same document to DPR 1.375 and repeats. It
crops the whole device surface using the measured canvas coordinates.
The downloadable archive above preserves the earlier hardware run.

## Unequal clip w on WebGPU

Select **WebGPU perspective triangle** from the Playground project dropdown.
**Execute** compiles `main.tower` and presents the triangle on the Graphics
canvas. Change `vertex_one_red` from `0.5` to `0.75` and execute it again.
The two stages in the file tree are the WGSL files used by the standalone
reference at `./shader_perspective/`. Its **Original** and **Edited** buttons
display those same two vertex values. The flat
sample keeps its direct URL `./shader_vertex_color/` and its two frame controls.

The perspective check runs the published Tower vertex entry `perspective` and
fragment entry `pixel` through the same canvas presenter. Location 0 fetches
`sint16x2` as `vec2<i32>` with the signed pairs (4,−3), (12,−9), (4,2).
Location 1 fetches `float32` as a scalar with values (0,½,¼). Both strides
are four bytes. The second pass copies the fourth upload word (¾) over
vertex 1 at byte offset four. Each pass draws three vertices.

The clip positions are (−3,y,0,w). The pinned Naga translation negates
clip y on vertex output. WebGPU maps positive NDC y toward the top of its
viewport, so the measured top-left pixel coordinates coincide with those
in the positive-height native Vulkan viewport. The projected corners are
(8,4), (24,4), (8,24). The varying at location 0 uses default perspective
interpolation. The runner records the actual target format, retains its
original bytes and swizzles R/B for comparison only when it sees BGRA8.
[Native fixture and exact rational controls](../README.md#perspective-interpolation-with-unequal-clip-w)

On host 2, Chrome for Testing 159.0.8154.6 selected the discrete RTX 3060,
Vulkan, driver 615.71.09, and an `rgba8unorm` canvas. Chromium used
hardware GaneshVulkan composition on Xvfb. The four centers (13,6), (17,7),
(10,11), (13,13) gave original reds 29,60,34,58 and edited reds 39,81,38,68.
All eight matched the perspective prediction. None of the 320 covered reds
matched affine. The browser surface, X11 desktop and native readback agreed
with the mapped bytes at all 4,096 pixels.
[Measurements and remaining red differences](../../../../docs/temporal-opcode-research-journal.md#perspective-interpolation-on-a-webgpu-canvas)

### Reproduce the perspective check

The Linux x86-64 development compiler that produced the two WebGPU
modules is available with its 72-file installation manifest. Extract the
archive and keep `share/tower` beside `towerc`. Use LLVM 19 and the
SPIRV-Tools listed above. The archive SHA-256 is
`138bdc4ebdb74e1240ca2a1c8fa1a6c1cb0882bb0a1f278f37426f0bd6adb895`.
[Download the checked compiler](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/e21eb196-linux-x64.tar.gz)

Use the X11 browser dependencies above, the verified f61b8701 evidence
directory as `E`, and the pinned tarball as `NAGA_TGZ`. From the repo root
in Bash, prepare a local site and the Tower pixel checker.

```sh
set -eu
repo=$PWD
E=$(realpath "$E")
naga=$(realpath "$NAGA_TGZ")
out=$repo/build/perspective-webgpu
sample=$repo/scaffolding/examples/shader_vertex_color
mkdir -p "$out/site"
(cd "$E" && sha256sum --strict --quiet -c MANIFEST.sha256)
echo "ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c  $naga" | sha256sum -c -
tar xzf "$naga" -C "$out"
export TOWER_NATIVE_BUILD=$out/native
bash playground/scripts/build-native.sh
npm ci --prefix playground
tc=$repo/build/native/tower
cd "$out"
for jobs in 1 4; do
  for stage in vertex fragment; do
    entry=perspective; native=perspective_vertex
    if [ "$stage" = fragment ]; then entry=pixel; native=smooth_fragment; fi
    "$tc" "$sample/smooth_$stage.tower" --jobs "$jobs" --target webgpu-spirv \
      --shader-stage "$stage" --entry "$entry" -o "$stage-$jobs.spv"
    cmp "$stage-$jobs.spv" "$E/jobs-$jobs/$native.spv"
  done
done
for stage in vertex fragment; do
  node package/bin/naga.mjs "$stage-1.spv" "site/$stage.wgsl"
done
for source in "$sample/webgpu/fixture.tower" "$E/replay.tower"; do
  name=$(basename "$source" .tower)
  "$tc" "$source" --jobs 1 --library --foundation "$repo/scaffolding/foundation.tower" -o "$name.o"
  "$tc" --jobs 1 --link-executable "$name.o" "$TOWER_NATIVE_BUILD/guest-host-library.o" -o "$name"
done
./fixture
cp perspective_positions.bin site/positions.bin
cp perspective_values.bin site/colors.bin
cp "$sample/webgpu/page.mjs" "$sample/../shader_fragment/webgpu/presentation.mjs" site/
cp "$sample/webgpu/perspective/index.html" site/
for file in vertex.wgsl fragment.wgsl positions.bin colors.bin; do
  cmp "site/$file" "$sample/webgpu/perspective/$file"
done
python3 -m http.server 28179 --bind 127.0.0.1 --directory site
```

From a second Bash shell in the repository root with the X11 display and
Chromium environment set, run the check and compare the two backends.

```sh
out=$PWD/build/perspective-webgpu
node scaffolding/examples/shader_fragment/webgpu_check.mjs http://127.0.0.1:28179/ \
  "$out/captures" "$out/site" --perspective "$out/replay"
cmp "$out/captures/full/readback.rgba" "$E/device/perspective.rgba"
```

The browser check uses the integer Tower replay on the mapped image and
requires both visible crops to equal their frame. The final `cmp`
separately tests the byte identity observed on this adapter and driver.

### Check the packaged Playground

Use a prepared Playground distribution as `DIST`, served at `BASE` (ending
in a slash). `P` is the extracted producer packet `53ba9431` with SHA-256
`c96f7f3c75d71e286a15bf84bfac2ba1c66bec4cf27064854f5c05ca337d57b8`.
From the repository root, run the collector and compare its output with the
qualified inputs before launching headed Chromium on X11.

```sh
set -eu
(cd "$P" && sha256sum --strict --quiet -c MANIFEST.sha256)
tools=$(bash playground/scripts/build-bootstrap.sh --tools package_playground_assets)
cp playground/index.html "$DIST/index.html"
"$tools/package_playground_assets" "$DIST" "$PWD/scaffolding/examples"
for file in index.html page.mjs presentation.mjs vertex.wgsl fragment.wgsl positions.bin colors.bin; do
  cmp "$DIST/shader_perspective/$file" "$P/site/perspective/$file"
  cmp "$DIST/shader_vertex_color/$file" "$P/site/flat/$file"
done
check=scaffolding/examples/shader_fragment/webgpu_check.mjs
node "$check" "${BASE}shader_perspective/" "$PWD/build/perspective-captures" "$P/site/perspective" --perspective "$P/replay"
node "$check" "${BASE}shader_vertex_color/" "$PWD/build/flat-captures" "$P/site/flat" --bound-vertex
```

The editor regression in `playground/tests/browser/graphics-projects.spec.mjs`
opens the project dropdown, edits and undoes the Tower value, then breaks
and repairs the fragment shader. Its test-only reference reads the qualified
WGSL and both vertex streams from this checkout and verifies their SHA-256
digests. It draws into a private texture on the device configured on the
editor canvas. Each visible 64×32 crop must match all 8,192 reference bytes
and the four rational red probes. The test blocks the standalone routes
and switches to ForEach with a submitted draw pending.

Both standalone checks above record the two mapped uploads immediately before
unmapping and the WGSL attached to the bound render pipeline. Each mobile
screenshot uses the full viewport at its reported DPR. The runner crops the
measured canvas rectangle and compares it with the CPU-checked desktop frame.

### Checked fragment offsets on the perspective canvas

The `brighten` and `neutral` entries add a checked binary32 literal to the
interpolated red. To replay the hardware check on Linux x64, use the X11 and
LLVM 19 setup above. Run these commands from the repository root in Bash.
Set `NAGA_TGZ` to the naga-wasi-cli 0.1.0 tarball. The Linux x64
development package built from `c560df41` emits both entries for
`webgpu-spirv` and `vulkan1.1`. Its archive SHA-256 is
`0b63a33b5d5e388f92776920475d4567341cdd99c1e5f08684c8c5bf6a74e43e`.
Extract it to a fresh directory, run `(cd linux-x64 && sha256sum -c SHA256SUMS)`
there, and set `TOWERC` to the absolute path of its `linux-x64/towerc`.
[Download the Linux compiler and its resources](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/c560df41-linux-x64.tar.gz)

```bash
set -euo pipefail
repo=$PWD
out=$repo/build/webgpu-offsets
sample=$repo/scaffolding/examples/shader_vertex_color
naga=$(realpath "$NAGA_TGZ")
mkdir -p "$out/site"
if [[ -z ${TOWERC:-} ]]; then
  bash playground/scripts/build_linux_x64.sh "$out/driver"
  TOWERC=$out/driver/tower
fi
npm ci --prefix playground
tc=$TOWERC
export PATH="$(llvm-config-19 --bindir):$PATH"
echo "ecbdc446ba96dea8a26b8d89abb2969e3aa6f671f47386734f492e28a1ad1a5c  $naga" | sha256sum -c -
tar xzf "$naga" -C "$out"
cd "$out"
"$tc" "$sample/webgpu/offset_replay.tower" --library --jobs 1 \
  --foundation "$repo/scaffolding/foundation.tower" --emit llvm-optimized -o replay.ll
api=tower_allocate,tower_deallocate,tower_reallocate,tower_trap,tower_print,tower_strict_float_binary,tower_strict_float_from_integer,tower_strict_float_to_integer
opt -passes=internalize,globaldce -internalize-public-api-list="$api" "$(dirname "$tc")/share/tower/runtime-host-linux-x64.ll" -o runtime.bc
for unit in replay.ll runtime.bc; do
  llc -relocation-model=pic -function-sections -data-sections -filetype=obj "$unit" -o "${unit%.*}.o"
done
clang -Wl,--gc-sections,--dependency-file=replay.d replay.o runtime.o -latomic -o offset_replay
for entry in brighten neutral; do
  mkdir -p "$out/site/$entry"
  cd "$out/site/$entry"
  "$tc" "$sample/smooth_vertex.tower" --target webgpu-spirv --shader-stage vertex --entry perspective --jobs 1 -o vertex.spv
  "$tc" "$sample/literal_offsets.tower" --target webgpu-spirv --shader-stage fragment --entry "$entry" --jobs 1 -o fragment.spv
  for stage in vertex fragment; do
    spirv-val --target-env vulkan1.1 "$stage.spv"
    node "$out/package/bin/naga.mjs" "$stage.spv" "$stage.wgsl"
  done
  node "$out/package/bin/naga.mjs" fragment.wgsl
  cp "$sample/webgpu/perspective/"{positions.bin,colors.bin,index.html} "$sample/webgpu/page.mjs" "$sample/../shader_fragment/webgpu/presentation.mjs" .
  sed 's/width="64" height="32"/width="128" height="64"/' index.html > resized.html
done
python3 -m http.server 28182 --bind 127.0.0.1 --directory "$out/site"
```

With the server running, use a second Bash shell from the repo root with
`DISPLAY`, `XAUTHORITY` and `CHROMIUM` set for a headed 1× X11 session.

```bash
set -eu
out=$PWD/build/webgpu-offsets
for entry in brighten neutral; do
  node scaffolding/examples/shader_fragment/webgpu_check.mjs \
    "http://127.0.0.1:28182/$entry/" "$out/captures/$entry" "$out/site/$entry" \
    --perspective "$out/offset_replay" --offset "$entry"
done
```

Each document submits the original and edited unequal-w draws, waits for
queue completion and maps both image copies. The check compares every canvas
and desktop pixel to the corresponding readback. The Tower replay checks
the covered red against the exact perspective ratio plus the offset within
5/8 of one code, and checks clear pixels and covered GBA exactly. The runner
resizes the same browser window, then loads the double-size canvas so the
sample allocates fresh render and readback resources for 128×64.
[Host 12 results](../../../../docs/temporal-opcode-research-journal.md#webgpu-companion-to-the-checked-vulkan-fragment-offset)
