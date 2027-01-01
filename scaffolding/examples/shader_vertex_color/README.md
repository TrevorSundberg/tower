# Bound vertex color on Vulkan

One triangle-list draw reads six signed XY pairs and six independent unsigned
color words. The second draw exchanges only the first and fourth color words.
Both use the same pipeline, buffers, positions and shader modules.
The fixture verifies two complete 64×32 offscreen RGBA8 images.

## Checked interface

| Tower entry | Device interface |
| --- | --- |
| `vertex(x: i16, y: i16, color: u32, position: ClipPosition*): u32` | Location 0 is a signed two-component integer input. Location 1 is a scalar unsigned integer input. Writes BuiltIn Position and returns a Flat u32 at Location 0. |
| `pixel(flat: u32*): u32` | Reads the flat word at Location 0. Computes `*flat * 2365747 + 5942056` with u32 wrapping and emits its low three bytes as RGB with opaque alpha. |

The ordinary driver recognizes these checked parameter types in order. The
output record must contain `x, y, z, w` of type `i16`. The backend lowers
resolved bindings and the checked vertex body, including the four position
stores and the return. The sample sets Z to zero and W to four.
Both selected Tower functions become SPIR-V entry `main` in separate modules.
[Vertex source](vertex.tower) · [Existing fragment source](../shader_indirect/shaders/flat_fragment.tower)

## Native contract v1

Linux x86-64 little-endian, Vulkan 1.1 shader target, SPIR-V 1.3 with
capability Shader. The host uses core Vulkan 1.3 dynamic rendering, one graphics
queue, one sample and an optimal `VK_FORMAT_R8G8B8A8_UNORM` color attachment
with transfer-source usage. The pipeline layout has zero descriptor sets and
zero push-constant ranges. Two vertex-rate bindings both start at byte zero.

| Binding / location | Vulkan format | Stride | Contents in draw order |
| --- | --- | ---: | --- |
| 0 / 0 | `VK_FORMAT_R16G16_SINT` | 4 | (−3,−3), (−1,−3), (−3,2), (3,3), (0,3), (3,−1) |
| 1 / 1 | `VK_FORMAT_R32_UINT` | 4 | 3735928559, 19473, 854991, 1161423475, 33717, 7265 |

Each device buffer holds 24 bytes. The submitted command buffer uploads
the positions once. Transfer-write to vertex-attribute-read barriers make
the words visible to the fetch. Between passes a vertex-input to transfer
barrier permits rewriting the color buffer. Each pass clears to `11 22 33 ff`,
draws six vertices in one instance, stores the image, transitions it to
transfer source and copies all pixels to a distinct 8192-byte staging range.
A transfer-to-host barrier precedes fence completion. Mapping follows a
successful wait and invalidates the whole mapping when memory is noncoherent.
The fixture copies the bytes to the capture and checks the mapped pixels
before unmapping. The buffers, image, command pool and pipeline stay live
through completion. [Vulkan format definitions](https://docs.vulkan.org/refpages/latest/refpages/source/VkFormat.html)

The CPU checks pixel centers against two screen-space right triangles with
corners at (8,4) and (56,28) and legs (16,20) and (−24,−16). No center lies on
a diagonal. The expected colors below use the first vertex of each primitive.
The four other vertices carry distinct words so a different provoking vertex
is observable. [CPU fixture and Vulkan runner](framebuffer.tower)

| Region | Pixels per frame | First RGBA | After swap |
| --- | ---: | --- | --- |
| Left triangle | 160 | c5 0b 39 ff | 11 9b f5 ff |
| Right triangle | 192 | 11 9b f5 ff | c5 0b 39 ff |
| Clear | 1696 | 11 22 33 ff | 11 22 33 ff |

## Reproduce

Use LLVM/Clang 19, SPIRV-Tools, GNU ld with dependency-file support, libatomic,
the Vulkan loader and Khronos validation with synchronization validation.
Select an ICD whose device at index 0 supports the contract. The runner prints
the selected device UUID, driver, fence, memory visibility and callback count.
Set `VULKAN_LOADER` to an absolute shared-library path if needed. The script
accepts `TOWERC` to select an already-built driver with its adjacent resources.

```sh
TOWER_BUILD_JOBS=3 bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1
scaffolding/examples/shader_vertex_color/check build/vertex-color
sha256sum build/vertex-color/{vertex.spv,fragment.spv,capture.rgba}
```

The check uses `--target vulkan1.1 --shader-stage vertex --entry vertex` and
`--target vulkan1.1 --shader-stage fragment --entry pixel`. It validates and
disassembles both modules, rejects a signed color parameter while preserving
the previous module and depfile, and checks both shader sizes and SHA-256s
before creating the pipeline. The frozen fixture pins these shader revisions.
Capture rows are tight, 256 bytes each, with the first frame followed by the
second. Device 0 on host 2 (NVIDIA GeForce RTX 3060, driver 615.71.09)
matched both images with zero validation warnings or errors.

| Output | SHA-256 |
| --- | --- |
| Vertex, 856 bytes | `5bcb21a74b862fe326274d4e22037deb10767225887ad22cae506354981adef7` |
| Fragment, 472 bytes | `cd6708d5765719ac37ee7e2b838c243b1fc0ac23f5c6f453481e686059b6e447` |
| Two-frame capture, 16384 bytes | `be7e22ebe5c98f679e6ad235ae1f6dd225c9e473488b2cc0df87c9f720b92b08` |

The same emitter accepts `--target webgpu-spirv`. At compiler jobs 1 and 4
it produced the same new vertex bytes. Offline Naga WASI CLI 0.1.0 emitted
WGSL inputs `@location(0) vec2<i32>` and `@location(1) u32`. A future WebGPU
device run needs `sint16x2` and `uint32` streams and its own completed capture.
The existing zero-buffer VertexIndex shader and its CLI run are documented in
the [flat draw sample](../vulkan_generated_draw/README.md#flat-vertex-to-fragment-draw).

The clear reference is the [Tower/Draw v1 contract](../../../docs/draw_tower_rgba8_v1.md)
at Tower a580e70a and Draw 7be8d020. Tower's checksummed CPU oracle and row
copy first appear in its child 3dd5f11f. The runner exercises the guard,
short pitch, short span, short source and row-marker controls before GPU use.

## One interpolated f32 on Vulkan

The vertex entry `vertex(x: i16, y: i16, value: f32, position: ClipPosition*): f32`
reads XY from location 0 and one `VK_FORMAT_R32_SFLOAT` from location 1
(stride 4). It writes the same checked clip record and returns the value at
location 0, component 0. The fragment entry `pixel(value: f32*): f32` loads
that scalar and returns red. The color attachment receives (red, 0, 0, 1).
Both SPIR-V variables point to `OpTypeFloat 32` in their respective Output
and Input storage classes. Vulkan applies default perspective interpolation.
The f32 subset admits binding copies and reads of the fragment input,
including through a copy of its pointer. A straight-line fragment can also
multiply that input by a checked binary32 constant, for example `*value * 0.75`.
Each module uses its existing stage selector and validates independently.
The fixture pins the producer and consumer together before pipeline creation.
[Vertex](smooth_vertex.tower) · [Fragment](smooth_fragment.tower)

From the repository root, with the Linux build and Vulkan environment above:

```sh
./playground/scripts/build_linux_x64.sh build/smooth-compiler
TOWERC="$PWD/build/smooth-compiler/tower" \
  scaffolding/examples/shader_vertex_color/check build/smooth-check --smooth
sha256sum build/smooth-check/{smooth_vertex.spv,smooth_fragment.spv,smooth.rgba,capture.rgba}
```

To use the tested Linux x86-64 compiler, extract the development package
and point `TOWERC` at its `tower` executable. Keep `share/tower` beside
the executable and use the LLVM 19 and Vulkan tools listed above. The
archive SHA-256 is `0e8073097e1736c36c250d783c8c88f4ac6d5b0528638ba905d6d2320821fdf5`.
[Download the compiler](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/f623ce4d-linux-x64.tar.gz)

The check uses the same Vulkan device for the flat regression and the smooth
pair. The smooth draw uses the first three XY vertices, one sample per pixel,
clip z=0 and w=4. Two draws share the modules and pipeline. The second upload
changes only vertex 1 from 0.5 to 0.75 in the three-f32 stream (0, 0.5, 0.25).
The two tight 8,192-byte frames in `smooth.rgba` follow draw order. The
commands, layout transitions, buffer barriers, fence and mapping lifetime
follow the flat run above.

The Tower CPU oracle evaluates integer barycentric weights for the triangle
with screen-space corners (8,4), (24,4) and (8,24). At pixel (x,y), the
second and third weights are (2x−15)/32 and (2y−7)/40. Equal clip w makes
those the weights of the f32 inputs. Each listed center is inside the
triangle. Before UNORM rounding, all eight red references are at least
0.25 of a byte step from a half-integer. The check compares all four RGBA
channels and also checks the clear pixel at (52,24). [CPU oracle](smooth_oracle.tower)

| Pixel | Expected and observed red | After changing vertex 1 |
| --- | ---: | ---: |
| (10,6) | 28 | 38 |
| (13,8) | 58 | 80 |
| (11,12) | 55 | 69 |
| (16,7) | 79 | 113 |

The RTX 3090 (NVIDIA 565.57.01) signaled both submission fences and reported
zero synchronization-validation warnings or errors. The smooth shader
SHA-256s are `071cc380331934b29d4eb0b6b2ea0fa6227b2a44a2e9070a2506d1114ad9465f`
(vertex, 844 bytes) and `42b2c8e137924f509b020c2133fcd9133a2542c00d205c6ad6179aee269f4094`
(fragment, 348 bytes). The smooth capture is
`0fa28da95ad42526c4102b6dc6b0674de7b62fdf8eb2cc6fd3e96382f05138bb`.
The flat capture matched the digest above. The malformed entries exercise
a u32 vertex attribute with f32 return, a u32 fragment pointer with f32
return and unsupported f32 arithmetic. Each rejection preserves the
accepted module and depfile. [Rejection fixtures](smooth_controls.tower)

Across both captures, 304 of the 320 covered pixels had the exact red
code predicted by ideal interpolation and nearest-integer rounding.
The other 16 were one red code lower. Their ideal values fell within
3/64 of a half-code. All 3,776 clear pixels matched.

The measured numeric profile covers finite dyadic inputs, constant w, a
single-sample linear RGBA8 UNORM target and the listed sample centers.
The following check varies clip w on the RTX 3060. Edge and rounding ties,
exceptional floats, shader float arithmetic and other graphics APIs remain
outside these checks.

## Perspective interpolation with unequal clip w

With the verified Linux compiler and Vulkan environment above, run the flat,
constant-w and unequal-w cases on the same physical device:

```sh
TOWERC="$PWD/build/smooth-compiler/tower" \
  scaffolding/examples/shader_vertex_color/check build/perspective-check --perspective
```

The checked vertex entry `perspective` takes the first signed lane as clip w
and the second as clip y. It writes (−3, y, 0, w) and returns the f32 from
the R32_SFLOAT binding. The three (w,y) pairs are (4,−3), (12,−9), (4,2).
Perspective division and the 64×32 viewport still put the vertices at
(8,4), (24,4), (8,24). The smooth fragment module, f32 values (0,½,¼),
and edit of vertex 1 to ¾ are the same as in the constant-w control.
[Checked vertex entries](smooth_vertex.tower) · [Readback oracle](smooth_oracle.tower)

At pixel center (x+½,y+½), let B = 5(2x−15), C = 4(2y−7) and
A = 160−B−C. The screen-space weights are (A,B,C)/160. Dividing
the three weights by the respective clip w and normalizing gives
(3A,B,3C)/(3A+B+3C). With v equal to 2 or 3 in the two frames, the
ideal perspective red code is 255(vB+3C)/[4(3A+B+3C)]. The affine
prediction is 255(vB+C)/640. All 16 predictions at the four selected
centers are at least 0.20 code from a rounding boundary.

| Pixel | Original perspective / affine / observed | Edited perspective / affine / observed |
| --- | --- | --- |
| (13,6) | 29 / 52 / 29 | 39 / 74 / 39 |
| (17,7) | 60 / 87 / 60 | 81 / 125 / 81 |
| (10,11) | 34 / 44 / 34 | 38 / 54 / 38 |
| (13,13) | 58 / 74 / 58 | 68 / 96 / 68 |

On the RTX 3060 with driver 615.71.09, all 3,776 clear pixels and all
green, blue and alpha bytes agreed. Across the 160 covered samples per
frame, 154 original and 156 edited reds matched the nearest perspective
code. The remaining six and four were one code lower. None of the 320
matched rounded affine red. These counts describe this capture. The two
8192-byte frames in `perspective.rgba` have combined SHA-256
`976b5fecd78ba058b23f521fdda8d7753d147911da14e811bad1775a5b452454`.
The vertex module is 880 bytes, SHA-256
`fc6e7255aec78c1d23dd93e13ae3cacd6e9cb5eac28a314650df3fee690f8ad7`.
The three queue submissions signaled their fences with zero synchronization
validation warnings or errors. [Qualification journal](../../../docs/temporal-opcode-research-journal.md#unequal-clip-w-in-the-bound-vulkan-scalar-fixture)

## Halve the interpolated red in the fragment

The Linux x86-64 development driver from `bb8ff1d4` requires LLVM 19 and
SPIRV-Tools. The archive includes the matching runtime resources. Extract it,
run `sha256sum -c SHA256SUMS` there, and set `TOWERC` to the extracted
`tower` when running the sample check.
[Download the checked Linux compiler](../../../distributions/bb8ff1d4-linux-x64.tar.gz?raw=1)

The example keeps the unequal-w vertex shader, vertex streams and second
draw’s vertex edit from the preceding check. The additional pipeline binds this fragment.
[Scaled Tower source](scaled_fragment.tower)

```tower
export fn attenuate(value: f32*): f32 {
    var input = value;
    return *input * 0.5;
}
```

The `vulkan1.1` and `webgpu-spirv` fragment profiles accept one smooth scalar
f32 at location 0. Its pointer and loaded value may pass through local copies.
The right operand accepts a checked normal binary32 constant or positive
zero. The left operand must resolve to the original input load.
The result becomes `(red, 0, 0, 1)` at location 0. Adding two inputs, a dynamic
factor, a second multiply of the product, and compute-stage f32
entries produce diagnostics.

This shader uses device interpolation followed by one `OpFMul`. The supported
domain is nonnegative finite input in [0, 1] with an interpolated value and
product that are positive normal f32 or zero. Halving a normal value
in this domain is exact when the result remains normal. Subnormal handling,
signed-zero preservation and exceptional values have no shader guarantee here.
The emitter refuses subnormal, negative-zero, infinity and NaN constant
payloads because the profiles request no floating-point preservation modes.
A Tower unary minus is a separate operation. This lowering accepts a checked
constant operand. `OpFMul` uses the device profile’s rounding behavior.
CPU and staged arithmetic follow Tower's [strict binary32 contract](../../../docs/floating-point.md).

```bash
bash playground/scripts/build-native.sh -DTOWER_COMPILER_JOBS=1
s=scaffolding/examples/shader_vertex_color
out=build/scaled-check
TOWERC="$PWD/build/native/tower" "$s/check" "$out" --scaled
for jobs in 1 4; do
  for target in vulkan1.1 webgpu-spirv; do
    for kind in smooth scaled; do
      entry=pixel
      if [[ $kind == scaled ]]; then entry=attenuate; fi
      file="$out/$target-$kind-$jobs.spv"
      build/native/tower "$s/${kind}_fragment.tower" --jobs "$jobs" \
        --target "$target" --shader-stage fragment --entry "$entry" -o "$file"
      spirv-val --target-env vulkan1.1 "$file"
      cmp "$file" "$out/${kind}_fragment.spv"
    done
  done
done
```

The CPU oracle doubles the denominator in the unequal-w formula **before**
rounding. Every covered red must be within 5/8 code of that rational result.
This requires nearest rounding away from a 1/8-code interval around a tie.
Covered GBA and all clear RGBA bytes must match exactly. At (0,0) and
(52,24) both frames read `11 22 33 ff`. The four historical covered centers
gave the following rounded predictions and device results on the RTX 3060.

| Pixel | Original scaled red, predicted / observed | Edited scaled red, predicted / observed |
| --- | --- | --- |
| (13,6) | 15 / 15 | 19 / 19 |
| (17,7) | 30 / 30 | 41 / 41 |
| (10,11) | 17 / 17 | 19 / 19 |
| (13,13) | 29 / 29 | 34 / 34 |

The 384-byte fragment SHA-256 is
`18f4417fad3cdbed996c24446a2ccfaa09f8b6bc1744e937b2a72a5653f8d286`.
The two 8192-byte frames in `scaled.rgba` have combined SHA-256
`5cc5f2b694f5f273e04d72ba9403a4c0b6ae0c6dcb6a2505c2e3c151dd6c723c`.
Chromium WebGPU on a Quadro RTX 6000 produced the same two frames with the
offline-translated fragment. The canvas and X11 desktop captures matched the
queue readback before and after the vertex edit. All 320 covered red values
were within 5/8 code of the rational prediction. [WebGPU qualification](../../../docs/temporal-opcode-research-journal.md#half-scale-perspective-fragment-on-a-visible-webgpu-canvas)

To check other constant factors, set `TOWERC` to the extracted driver or
the current source build and run

```sh
scaffolding/examples/shader_vertex_color/check build/factor-check --factors
```

The quarter and three-quarter fragments use the same input and result layout.
The fifth capture, `three_quarter.rgba`, contains the original and edited
frames. The CPU check multiplies the rational numerator by three and the
denominator by four before applying the same 5/8-code red tolerance.
On a Quadro RTX 6000, each three-quarter frame had 156 covered red values
at the nearest code and four one code lower. All clear pixels and covered
green, blue and alpha bytes matched. Both new factors passed offline
WebGPU-profile validation. [Tower fragment entries](literal_factors.tower)

### Offset the interpolated red in Vulkan

For a Vulkan 1.1 fragment returning `*value + 0.125`, the driver emits one
`OpFAdd` of the smooth input and the checked binary32 constant. The offset
has the same operand and numeric restrictions as the scale above. The
qualification uses finite vertex values from 0 to 0.75, so adding 1/8
keeps every result within the RGBA8 target range. The WebGPU SPIR-V
profile accepts the same checked offset. The two profiles emit identical
fragment modules for these entries. [WebGPU replay](webgpu/README.md#checked-fragment-offsets-on-the-perspective-canvas)

The Linux x86-64 development compiler at `cbc2c6a0` supports this operation.
Extract the package and verify its files with `sha256sum -c SHA256SUMS`.
[Download the offset-capable compiler](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/cbc2c6a0-linux-x64.tar.gz)

Set `TOWERC` to the extracted executable, or build the driver as shown below.
The offscreen check requires LLVM, SPIRV-Tools and a Vulkan device with the
Khronos validation layer.

```sh
bash playground/scripts/build_linux_x64.sh build/offset-driver
TOWERC="$PWD/build/offset-driver/tower" scaffolding/examples/shader_vertex_color/check build/offset-check --offsets
```

The check validates and disassembles each emitted module. In `offset.rgba`,
the CPU reference adds 255/8 to the exact perspective red code before
rounding and checks every covered sample using the 5/8-code tolerance.
Both frames in `zero_offset.rgba` must also match the corresponding
pass-through frames byte for byte. [Tower offset entries](literal_offsets.tower)

<a id="display-the-two-configurations-on-linux"></a>

## Run the Linux vertex-color sample

[Download the Linux x86-64 vertex-color sample (1.30 MB)](https://raw.githubusercontent.com/TrevorSundberg/tower/60a9ff6c5ad0f3977b0a59f6e3e266acf30c579a/distributions/tower-vertex-color-b4f16158-linux-x64.tar.gz)

From the download directory, verify and extract the archive, then launch a scene.
The default draws two triangles. Press **C** to exchange their colors.
The perspective modes draw one red triangle. **C** changes its middle vertex
value from 0.5 to 0.75. Resize the window to inspect the edited frame.

```sh
echo 'a4224b17192a11e506b2e4c0f48c7162b0006dcde655414e017857937a8384ec  tower-vertex-color-b4f16158-linux-x64.tar.gz' | sha256sum -c -
tar xzf tower-vertex-color-b4f16158-linux-x64.tar.gz
(cd tower-vertex-color && sha256sum -c SHA256SUMS)
./tower-vertex-color/open
./tower-vertex-color/open --three-quarter
./tower-vertex-color/open --perspective
```

The launcher accepts an absolute path from any working directory and supplies
`--bound-vertex`. Use `--three-quarter` to scale the interpolated red by 3/4,
or `--perspective` for the unscaled control. Close each window before starting
the next. [Package contents and dependencies](linux/README.md)

To reproduce the release, use the qualified Linux build of b4f16158 with the
published bb8ff1d4 compiler (build command below). Pass its output directory
or the extracted release directory to the packager. It checks the seven build
files against [the release hashes](linux/window.sha256) and takes SDL and its
notices from the pinned desktop archive. [Recover that archive](../../../docs/archived-inputs.md#recover-a-single-file)
first and supply a new output filename.

```sh
scaffolding/examples/shader_vertex_color/linux/package.sh \
    build/vertex-window-factor \
    distributions/tower-vulkan-window-5824adeb-linux-x64.tar.gz \
    ./vertex-color.tar.gz
```

To check the installed game on X11, point the observer at the extracted
`open`. The observer links its Tower pixel oracle with the build's `runtime.o`
and launches the game from the capture directory. Each run needs a new capture
directory. Omit the last argument to check the two-triangle scene, or use
`--perspective` for the unscaled control.

```sh
PACKAGED_OPEN="/path/to/tower-vertex-color/open" \
    scaffolding/examples/shader_vertex_color/check_window \
    build/vertex-window-factor build/packaged-three-quarter --three-quarter
```

For a missing-shader control, extract a second copy, move
`tower-vertex-color/three_quarter_fragment.spv` into its parent directory, and
run `./tower-vertex-color/open --three-quarter --frames 1` there. The game
reports the missing filename and `Cannot open control SPIR-V`, then exits 1.

### Build the window from editable Tower sources

Build the ordinary SDL3 Vulkan window with the checked bound-vertex modules.
The window starts at 64×32. Press **C** to exchange the two provoking colors.
Press it again to restore them. The existing resize, border, fullscreen,
VSync, adapter and frame-count controls apply. The development build’s `run` script
runs its generated-draw check when called without arguments.

```sh
scaffolding/examples/vulkan_generated_draw/build build/vertex-window --bound-vertex
build/vertex-window/run --bound-vertex --adapter 0
```

With the f623ce4d Linux compiler, the following build includes both the
flat and unequal-w shader pairs. Select the unequal-w triangle with
`--bound-vertex --perspective`. **C** changes the middle vertex from 0.5
to 0.75. Press **C** again to restore 0.5. Resize the window to change the
viewport while keeping the edited stream.

```sh
scaffolding/examples/vulkan_generated_draw/build build/vertex-window-w --perspective
build/vertex-window-w/run --bound-vertex --perspective --adapter 0
scaffolding/examples/shader_vertex_color/check_window build/vertex-window-w build/display-w --perspective
scaffolding/examples/shader_vertex_color/check_window build/vertex-window-w build/display-flat
```

With the checked `bb8ff1d4` Linux driver, build the same window with the
additional three-quarter fragment. The new selector uses the same unequal-w
vertices and **C** edit. The pipeline checks the 384-byte module before use.

```sh
scaffolding/examples/vulkan_generated_draw/build build/vertex-window-factor --three-quarter
build/vertex-window-factor/run --bound-vertex --three-quarter --adapter 0
scaffolding/examples/shader_vertex_color/check_window build/vertex-window-factor build/display-factor --three-quarter
```

For this selector the desktop oracle multiplies the exact perspective ratio
by 3/4 before UNORM rounding at each capture's resolution. It requires exact
clear RGB, zero covered green and blue, red error at most 5/8 of a code,
and the nearest red at all four probe centers in each frame.

The perspective check uses the X11 desktop setup below. It verifies RGB at
all 22,528 pixel centers across two 64×32 captures and an edited 192×96
capture. Clear pixels and the green and blue channels must match exactly.
Inside the triangle it accepts red within one code of nearest perspective
rounding and requires exact red at the four centers in the table above.
At 3× scale the corresponding centers are at (3x+1, 3y+1). On the RTX
5060 Ti both 64×32 captures matched the retained RTX 3060 readbacks after
dropping alpha. All four resized reds matched the edited column. [Hardware
trace and rounding counts](../../../docs/temporal-opcode-research-journal.md#unequal-w-presentation-on-the-linux-vulkan-desktop)

The window and offscreen draw share the Tower stream definitions, module
hash checks, input descriptions, upload barriers and binding code. The scene
borrows the existing device, graphics command buffer and acquired image. It
owns two buffers and an empty pipeline layout. The first frame uploads both
streams. Pressing **C** updates the flat scene's 24-byte color buffer or the
perspective scene's 12-byte scalar buffer in place. The viewport
and scissor follow the drawable. The window's submission fence signals before
presentation, and swapchain retirement precedes scene destruction.

For the desktop pixel check, use an unobscured 1× X11 test desktop with a
window manager that handles Alt+F4, the Khronos validation layer, xdotool,
xwininfo, xwd and Netpbm. Use a new output directory. The observer saves
whole-desktop XWDs and the two cropped client images. It compiles the
existing WebGPU **CPU fixture** locally and compares every displayed RGB
pixel in the original and swapped frames. The hardware check used an
opaque BGRA8 UNORM swapchain in the sRGB nonlinear color space. Rows run
left to right from the top, with clip y=−1 at the top. The offscreen check
above covers alpha.

```sh
scaffolding/examples/shader_vertex_color/check_window build/vertex-window build/vertex-display
```

On the RTX 5060 Ti (NVIDIA 570.169) both 64×32 comparisons passed with
synchronization validation enabled. The 160 left and 192 right pixels
exchanged colors, and the 1,696 background pixels stayed fixed. The P6 PPM
digests printed by the observer were
`b7e5fdb8d37302ed782b40cdc52df7840d20916a6cb9fa5cbae44850ceee6370`
and `028d09ec1da55fd4b858a01def79be5a868b92fa15e88209dd25d8dfabc70aa9`.

To select native Wayland explicitly, run this from the extracted package:

```sh
SDL_VIDEO_DRIVER=wayland ./open
```

On Sway 1.7 with Mesa llvmpipe, whole-output captures matched every expected
triangle and background pixel at 64×32, after pressing **C**, and after
resizing the same window to 192×96. The swapped colors survived the resize.
A compositor with a floating-window minimum above 64×32 will enlarge the
initial window. The test used a private 1× output with a 1×1 minimum.
The tested RTX 3090 setup failed to provide a usable Wayland surface.

On an RTX 3060 Laptop GPU with driver 615.71.09, the earlier 19f80510 package used
queue family 0 for graphics and presentation. Sway 1.10.1 used its GLES2
renderer and NVIDIA GBM on a headless output at 1× scale. The original
64×32 image, the color swap after **C**, and the swapped 192×96 image
matched all 22,528 reference RGB pixels in each of two runs. A traced
presentation returned `VK_SUBOPTIMAL_KHR`. The game recreated the swapchain
and presented all 30 traced frames at the resized extent successfully.
[Device and capture evidence](../../../docs/temporal-opcode-research-journal.md#native-sdl-two-triangle-presentation-on-nvidia-wayland)

## Win32 console capture

The Win64 builder accepts a separate bound-vertex package. Use the MinGW,
SDL 3.4.20, Vulkan import library and LLVM 19 setup from the
[Win64 build](../vulkan_generated_draw/README.md#windows-x64). Set TOWERC
to the shader-capable Linux driver. The reviewed package used the
6626191d driver and the checked-in bootstrap for the two PE files.

```sh
scaffolding/examples/build_vulkan_window_win64.sh build/vertex-win64 --bound-vertex
```

On a Win32 Vulkan desktop, run `tower_vulkan_window.exe --bound-vertex --undecorated --adapter 0`
from that directory. C swaps the colors. For the selected software ICD on a
native x64 Windows console, use PowerShell 7.4 and the separately pinned ZIP.

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -BoundVertexOnly -Report windows-vertex
```

The **Native Windows live window transitions** workflow accepts
`bound_vertex_only=true` for this case. The observer copies the visible
client from the desktop DC. The three raw files contain top-down B,G,R,X
bytes, with X reserved. The game requests 64×32. The observer checks every
RGB triplet at the client size Windows grants, sends C to the foreground
game, then checks the swapped frame. It enlarges the same client by 128
pixels horizontally and 64 vertically and checks the resulting image.
The report compares both observed extents with the actual swapchains.
The report includes client rectangles, mapped loader/ICD hashes, presenter
and observer exits and a detailed Vulkan API dump. API dump is a trace layer.

On a push that triggers the Windows transitions workflow, download
`windows-swiftshader-window-transitions` and open `bound-vertex/` for this
scene's three captures and Vulkan trace. A focused manual run places them
at the root of the artifact.

The native Windows Server 2022 run on SwiftShader granted a 136×39 client
and a 264×103 resized client. All 37,800 desktop RGB pixels matched,
including both triangles after C and after resize. Frame 18 of 20 returned
`VK_ERROR_OUT_OF_DATE_KHR` at presentation. The following frame acquired
and presented an image from the new swapchain.
[Windows console run and captures](https://github.com/TrevorSundberg/tower/actions/runs/46336135325)

On the native arm64 macOS runner, MoltenVK used the Apple Paravirtual device
and queue family 0. The same window displayed both 64×32 frames and the
192×96 resized frame. All 22,528 client RGB pixels matched in the captured
desktop profile. The trace recorded one C press, 52 draws and 52 presents.
[Apple silicon run and captures](https://github.com/TrevorSundberg/tower/actions/runs/46335214967)

### Win64 unequal-w capture

With the Win64 SDK inputs above and the published f623ce4d shader compiler
on the Linux host, build the game, observer and two Vulkan 1.1 modules.

```sh
scaffolding/examples/build_vulkan_window_win64.sh build/perspective-win64 --perspective
```

From the resulting directory on Windows, launch
`tower_vulkan_window.exe --bound-vertex --perspective --undecorated --adapter 0`.
C changes the middle scalar from 0.5 to 0.75. The sealed console test
uses the existing app-local SwiftShader stage and detailed Vulkan layer.
Run it on a visible x64 Windows console with PowerShell 7.4, or select
the single `perspective_only` input on **Native Windows live window transitions**.

```powershell
./scaffolding/examples/vulkan_generated_draw/check_transitions.ps1 -PerspectiveOnly -Report windows-perspective
```

The observer measures the client Windows grants at startup, presses C and
then enlarges the client by 128×64 pixels. It traces one HWND and checks
every desktop RGB triplet at the measured width and height. On a 64×32
client the original reds at (13,6), (17,7), (10,11) and (13,13) are
29,60,34,58. After C they are 39,81,38,68. For other extents the checker
maps the four probe centers into the drawable and calculates their
perspective and affine reference values there.
The report retains original.bgrx, edited.bgrx, resized.bgrx,
the actual PE digests, process exits and Vulkan calls. The post-exit check
compares the full dumped shader words and follows both module handles to
the bound graphics pipeline. The ZIP and the Wine results are identified
in the [qualification journal](../../../docs/temporal-opcode-research-journal.md#win64-perspective-vertex-colors-on-host-11).

On Windows Server 2022, the SwiftShader console run captured 136×39 before
and after the edit, then 264×103 after resize. All 37,800 desktop RGB
pixels matched the perspective reference. The game recreated its swapchain
after an out-of-date presentation and continued on the same window.
[Native Windows run and captures](https://github.com/TrevorSundberg/tower/actions/runs/46469070948)

### Three-quarter fragment on Windows

Extract the Win64 package and run the following command from its directory.
Press **C** to edit the middle vertex, then resize the window. The fragment
multiplies the perspective-interpolated red value by 0.75.
[Download the Win64 sample](../../../docs/evidence/three-quarter-window-win64.zip?raw=1)

```powershell
.\tower_vulkan_window.exe --bound-vertex --three-quarter --undecorated --adapter 0
```

The Windows CI runner used SwiftShader on the native Win32 desktop. Its
original and edited captures were 136×39 and the resized capture was 264×103.
All 37,800 pixels passed the perspective reference.
[Native Windows run](https://github.com/TrevorSundberg/tower/actions/runs/46521456802)
