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

## Display the two configurations on Linux

[Download the two-triangle sample for Linux x86-64 (1.30 MB)](https://tower-lang.org/downloads/tower-vertex-color-19f80510-linux-x64.tar.gz)

Extract `tower-vertex-color` and run its `open` script. Press **C** in the
64×32 window to exchange the triangle colors, or resize the window for a
larger view. The package includes SDL 3.2.24, the executable and both checked
shaders. Use an X11 or Wayland desktop with glibc 2.34 or newer, libatomic,
GBM and a Vulkan 1.3 driver with dynamic rendering and presentation support.
[Package contents and dependencies](linux/README.md)

The archive SHA-256 is
`abf48bbb0f7b37f6490b92a5742206e5b49cb0d154dd2773ce8f493c2919ed72`.
Run `sha256sum -c SHA256SUMS` inside the extracted directory to verify the
payload. To reproduce the archive from the repository root, supply the original
c532e243 rendering receipt and a new destination. The recipe uses Bash, GNU tar,
gzip, findutils and coreutils.

```sh
scaffolding/examples/shader_vertex_color/linux/package.sh \
    /path/to/c532e243-evidence.tar.gz \
    playground/examples/downloads/tower-vulkan-window-5824adeb-linux-x64.tar.gz \
    ./vertex-color.tar.gz
```

For a missing-shader control on a Vulkan desktop, use a fresh extraction.
The launcher reports `fragment.spv` and `Cannot open control SPIR-V` and
exits 1 before the first frame.

```sh
mkdir 'sample control'
tar xzf vertex-color.tar.gz -C 'sample control'
(cd 'sample control' && mv tower-vertex-color/fragment.spv . && ./tower-vertex-color/open --frames 1)
```

### Build the window from editable Tower sources

Build the ordinary SDL3 Vulkan window with the checked bound-vertex modules.
The window starts at 64×32. Press **C** to exchange the two provoking colors.
Press it again to restore them. The existing resize, border, fullscreen,
VSync, adapter and frame-count controls apply. The package launcher with no
arguments still runs its generated-draw check.

```sh
scaffolding/examples/vulkan_generated_draw/build build/vertex-window --bound-vertex
build/vertex-window/run --bound-vertex --adapter 0
```

The window and offscreen draw share the Tower stream definitions, module
hash checks, input descriptions, upload barriers and binding code. The scene
borrows the existing device, graphics command buffer and acquired image. It
owns two buffers and an empty pipeline layout. The first frame uploads both
streams. A color change updates the same 24-byte color buffer. The viewport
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

On Wayland, launch the same package with SDL's Wayland backend.

```sh
SDL_VIDEODRIVER=wayland build/vertex-window/run --bound-vertex --adapter 0
```

On Sway 1.7 with Mesa llvmpipe, whole-output captures matched every expected
triangle and background pixel at 64×32, after pressing **C**, and after
resizing the same window to 192×96. The swapped colors survived the resize.
A compositor with a floating-window minimum above 64×32 will enlarge the
initial window. The test used a private 1× output with a 1×1 minimum.
The RTX 3090 on the tested headless Sway setup offered no queue that could
present to its Wayland surface. Hardware Wayland presentation remains open.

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
