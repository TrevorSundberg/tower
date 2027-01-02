# Native Vulkan generated draw

## Build and run from the checkout

On x86-64 Linux, install the Tower native build prerequisites (CMake, Ninja,
Clang and LLVM 19 development files), GNU binutils, a C toolchain with glibc
development files and libatomic, and SPIRV-Tools on `PATH`. Install SDL 3.2+
(`libSDL3.so.0`) with support for your desktop and the Vulkan loader
(`libvulkan.so.1`). Running the window needs a Vulkan 1.3 driver with dynamic
rendering, a graphics queue with compute support, and a display surface that
supports presentation and transfer-source readback. [Native compiler build](../../../bootstrap/README.md)

Run these commands from the repository root on that desktop.

```sh
bash playground/scripts/build-native.sh
scaffolding/examples/vulkan_generated_draw/build build/generated-draw
build/generated-draw/run
```

The build uses `build/native/tower` and its adjacent
`share/tower/runtime-host-linux-x64.ll`. It compiles the compute, vertex and
fragment shaders for `vulkan1.1`, validates each module, and links the window
and CPU checks. For a separately built native compiler, set `TOWERC` to its
executable and keep its resources beside it. For libraries installed outside
the system search paths, add their directories to `LIBRARY_PATH` for the build
and `LD_LIBRARY_PATH` for the run.

The window prints its selected device and driver. To select a specific device,
use `build/generated-draw/run --adapter INDEX`. It presents six frames at
720×450, resizes to 511×293, and presents six more. The checker reads back all
12 guarded draw packets and compares each pixel against the Tower CPU fixture.
Success exits zero with `checked_frame=11`, `packet_count=3` and
`matching_pixels=149723` on the last frame. The capture is
`build/generated-draw/frames.bin`. On an RTX 3060 with NVIDIA 615.71.09, the
checkout build matched all 2,842,338 pixels. [Checkout qualification](../../../docs/temporal-opcode-research-journal.md#public-checkout-build-of-the-vulkan-generated-draw-window)

The ordinary run uses a dedicated submission fence through resize. To run
the shared-fence control on the same adapter, use
`build/generated-draw/run --generated-draw-shared-fence --adapter INDEX`.
Each run writes `frames.bin` in the package directory.

## Flat vertex-to-fragment draw

On the same Linux build and device prerequisites, use the opt-in package.

```sh
scaffolding/examples/vulkan_generated_draw/build build/flat --flat-draw
VK_INSTANCE_LAYERS=VK_LAYER_KHRONOS_validation build/flat/run --flat-draw --adapter 0
```

The build invokes the ordinary driver and disassembles its validated outputs.
To repeat the shader steps directly from the checkout, run the following.

```sh
s=scaffolding/examples/shader_indirect/shaders
build/native/tower "$s/flat_vertex.tower" --target vulkan1.1 --shader-stage vertex --entry vertex -o build/flat/flat_vertex.spv
build/native/tower "$s/flat_fragment.tower" --target vulkan1.1 --shader-stage fragment --entry pixel -o build/flat/flat_fragment.spv
for mod in build/flat/flat_{vertex,fragment}.spv; do
    spirv-val --target-env vulkan1.1 "$mod" && spirv-dis "$mod" || exit 1
done
```

On both extents, the enabled indirect draw uses indices 0, 1, 2. The
enabled direct draw uses 4, 5, 6. Their low index bits produce the same
triangle. Each vertex returns its signed 16-bit index minus one converted
to u32. Flat interpolation selects the first vertex of each triangle.
The fragment computes `word * 2365747 + 5942056` with u32 wraparound.
The host supplies draw arguments and clear color. The graphics layout
has zero descriptor sets and push ranges.

The CPU fixture computes coverage at pixel centers and derives RGB from
the expected provoking index. The checker accounts for attachment channel
order and sRGB encoding. It verifies the full frame including uncovered
pixels, the draw packet and guard bytes after each fence and presentation.
On the RTX 3060 Laptop GPU, both extents gave triangle RGBA
`f5 91 36 ff` (indirect) and `c1 f6 c6 ff` (direct).
The captured format was BGRA8 UNORM. Across twelve frames, 2,842,338
pixels matched. Keep `frames.bin` from each run separately.
[Source signatures and SPIR-V locations](../shader_fragment/README.md#one-flat-unsigned-word-on-vulkan)

## Windows x64

Extract the whole Win64 package and run this from Command Prompt.

```bat
run.cmd
```

The launcher runs the Win64 SDL window, then checks its `frames.bin` with the
Win64 Tower CPU-reference checker. Use `run.cmd --adapter 0` for explicit
device selection. Exit zero requires all twelve packets and images to pass.
The host needs a Win64 Vulkan loader and a Vulkan 1.3 graphics/compute queue
that supports presentation, dynamic rendering and swapchain transfer source.

To cross-build on x86-64 Linux, build the native Tower driver as above. Supply
SPIRV-Tools and the Linux host C linker for the CPU fixture. Linux SDL and a
Linux display are only needed to run the Linux window. Host 12 used Debian 12,
LLVM/LLD 19.1.7, SPIRV-Tools 2023.1, MinGW-w64 10.0.0 and GCC 12-posix.
Extract the official SDL 3.4.20 VC development ZIP. Point `SDL3_ROOT` at the
directory containing `lib/x64/SDL3.lib`. The ZIP SHA-256 is
`1ec3009655ee37b1f73e52b3b120acc5afd8abaf9532f3303b1bf1dfe91b5969`.
[SDL release](https://github.com/libsdl-org/SDL/releases/tag/release-3.4.20)

From the repository root, with LLVM 19 tools on PATH, run the following.
The loader export file comes from the public Khronos v1.3.239 tag.

```sh
export PATH="$(llvm-config-19 --bindir):$PATH"
export MINGW_SYSROOT=/usr/x86_64-w64-mingw32
export MINGW_GCC_LIB="$(dirname "$(x86_64-w64-mingw32-gcc-posix -print-libgcc-file-name)")"
export SDL3_ROOT=/absolute/path/to/SDL3-3.4.20
mkdir -p build
curl -fLsS https://raw.githubusercontent.com/KhronosGroup/Vulkan-Loader/v1.3.239/loader/vulkan-1.def -o build/vulkan-1.def
echo '166014c0b24e6d6b728a05fed1ea4b6a123ed2ac5d98f63f3a176da4e93ed75d  build/vulkan-1.def' | sha256sum -c -
export VULKAN_IMPORT_LIB="$PWD/build/vulkan-1.lib"
llvm-dlltool -m i386:x86-64 -d build/vulkan-1.def -l "$VULKAN_IMPORT_LIB"
scaffolding/examples/build_vulkan_window_win64.sh build/generated-win64 --generated-draw
```

Choose a fresh output directory. Ship `run.cmd`, the two EXEs, SDL3.dll and
SDL3-LICENSE.txt, the three SPIR-V modules, the five packet/input BIN files
and the four RGBA reference images. The Linux cross-build creates these
references by running the same Tower fixture used by the Linux check.
On Wine 8, from the package directory, the tested launch was
`wine64 cmd /d /c run.cmd`. The RTX 3090 presented six frames at each extent.
The GPU capture and Linux X11 capture matched byte for byte.
[Win64 qualification](../../../docs/temporal-opcode-research-journal.md#win64-gpu-generated-indirect-draw-from-public-tower-source-host-12)

### Native Windows check

The [Windows job](../../../.github/workflows/windows_window.yml) takes the
[sealed 06213fec ZIP](../../../docs/evidence/generated-draw-win64.zip)
from the checkout. Its SHA-256 is
`1066318e84bd22f7ed93372cd7e6b132bfee524fddb8555088fa92e8b2a87734`.
The executable, SDL DLL, shaders and reference data were packaged from
Tower `9a370c5a546fd163319a29d7677a70f8e557eb00`. On a native x64 Windows
desktop, run from the checkout root with PowerShell 7 and a fresh report path.

```powershell
./scaffolding/examples/vulkan_generated_draw/check_native.ps1 -Adapter 0 -Report windows-report
```

Use `-DeviceUuid` with the expected 32 hex digits when qualifying a known
adapter. The job runs the two executables from the verified ZIP, with 120 s for
the window and 60 s for the checker. It makes one device selection. The
`windows-generated-draw-report` artifact contains each process's stdout,
stderr and exit, a start error or timeout marker when applicable, and any
capture. A window failure takes precedence over a checker failure. On timeout
the wrapper returns 124 and records the terminated child's exit separately.

Read `app.stdout` for the SDL driver, Vulkan device and driver, queues,
surface usage, present modes and actual swapchain extents. The expected
`checker.stdout` covers frames 0 through 11 in order. Each group of six has
packet counts 0, 3, 3, 0, 0, 3. The first group matches 324,000 pixels per
frame at 720×450 and the second matches 149,723 at 511×293. The checker also
compares the guard bytes and requires EOF. `runtime.csv` identifies the loaded
SDL and Vulkan DLLs by path, version and digest when observed.

Hardware acceptance additionally checks the GPU type, the AMD, Intel or
NVIDIA proprietary driver ID and matching PCI IDs on a WDDM display in
`display.txt`. Other drivers retain their own pixel and process results for
review. A physical WDDM qualification also needs the machine's hardware
inventory to identify the tested device. The hosted guest can return useful
loader or display diagnostics when it has no suitable ICD or presentation
surface. [Prior Wine results and local route checks](../../../docs/temporal-opcode-research-journal.md#native-windows-route-for-the-sealed-06213fec-generated-draw-host-4)

The [first hosted Windows run](https://github.com/TrevorSundberg/tower/actions/runs/46274149345)
used Windows Server 2022 with a Microsoft Hyper-V Video display at 1024 × 768,
WDDM 1.3. The image lacked the system Vulkan loader. The window executable
exited with `0xC0000135` before printing a Vulkan device or presenting a
frame. The checker exited 1 with no capture. Native vendor-GPU presentation
still requires a Windows desktop with its Vulkan driver installed.

#### Native Windows software Vulkan

Changes to the workflow, the Windows checks or the sealed fixture run both
the vendor/WDDM and SwiftShader checks on independent x64 `windows-2022`
runners. A manual run defaults to vendor/WDDM. Select **swiftshader** in
*Native Windows generated draw* to run the software check on its own.

```sh
gh workflow run windows_window.yml --ref main -f renderer=swiftshader -f adapter=0
```

On a Windows desktop, use PowerShell 7.4 or later and a fresh report path.

```powershell
./scaffolding/examples/vulkan_generated_draw/check_native.ps1 -Renderer swiftshader -Adapter 0 -Report windows-swiftshader-report
```

The software gate downloads Google's Chrome for Testing 158.0.8127.88
Win64 headless-shell ZIP and checks SHA-256
`e935ea2d4633495b5e9ab7bc66bcd982806329c0ee9ecbafc1ac9596a3b34cdb`
before extracting the following files beside the sealed application. The
PowerShell process starts the Tower executable directly. Only its child
environment selects the absolute loader and ICD manifest paths through
`SDL_VULKAN_LIBRARY` and `VK_DRIVER_FILES`. [Pinned Win64 distribution](https://storage.googleapis.com/chrome-for-testing-public/158.0.8127.88/win64/chrome-headless-shell-win64.zip)

| Archive member | SHA-256 |
| --- | --- |
| vulkan-1.dll | `e6ae3d4b5071068b7cb2762cfeff8038a086fed24eb9d9a85c3e9d36de05c9fe` |
| vk_swiftshader.dll | `ba648aa2337f64d61a5c11a5fa180cba09b2118d74371457df774da7b7bffdb5` |
| vk_swiftshader_icd.json | `32d83ff113fef532a9f97e0d2831f8656628ab1c99e9060f0332b1532839afd9` |
| LICENSE.headless_shell | `22b1dcd67a8831f2181162f046233337ccf0ad7f1f017d4928d883d4a4e1d5ae` |

Google's version manifest identifies revision 1727472. Chromium pins
Khronos Vulkan-Loader `3172c4859f613576c1811b9e7a25d61230ecaeaa`
and Google SwiftShader `cddb5c91b23ff70a1f607ea31610aa0d7f4b5ad5`.
The archive carries the SwiftShader Apache-2.0 license and the loader's
Apache-2.0 and permissive component notices. SwiftShader queries the Win32
client rectangle and uses GDI to present to the HWND. [Google version manifest](https://googlechromelabs.github.io/chrome-for-testing/158.0.8127.88.json)
· [Chromium dependency pins](https://chromium.googlesource.com/chromium/src/+/refs/tags/158.0.8127.88/DEPS)
· [SwiftShader Win32 surface](https://github.com/google/swiftshader/blob/cddb5c91b23ff70a1f607ea31610aa0d7f4b5ad5/src/WSI/Win32SurfaceKHR.cpp)

Read the `windows-swiftshader-generated-draw-report` artifact. A pass
requires the app-local loaded module paths and hashes, the SwiftShader CPU
device (`1ae0:c0de`, driver ID 10), its UUID, a present-capable Win32
queue, and the twelve fenced presents and checked captures across both
extents. A second checker invocation must reject a copy with its last byte
flipped at frame 11, pixel (510,292). The original capture and digest stay
in the report. A failed launch or present retains its own exit and streams.
On Windows Server 2022, SwiftShader presented six 720×450 frames and six
511×293 frames in FIFO mode. All 12 guarded command packets and all
2,842,338 pixels matched the CPU fixtures. The checker rejected the altered
last pixel at (510, 292). The vendor run on the Hyper-V desktop still exited
with `0xC0000135` before presentation. [SwiftShader job and capture](https://github.com/TrevorSundberg/tower/actions/runs/46278750338/job/141395907179)

## Rendering contract and observed results

The checked sources and CPU fixture are identical to rendering review
`35bc1162` (106781c1). The window and shared Vulkan helpers come from
`b2c2fb43`, on Tower base `56aef337` for this integration. Rendering owns the
example and the window integration. The older draw-tower-rgba8/v1
control names Tower base `a580e70a`, Tower fixture `3dd5f11f` and Draw C oracle
`36f61b4b312e41846742985bab4884f99f2c62ed`. Its checksummed Tower rows and
oracle passed the guarded 2×2 CPU test, including short pitch and span rejection.

* The window owns SDL, the instance, surface, device, queues, primary command
  buffer and swapchain. The example borrows them. It requests color attachment
  and transfer source usage, an identity surface transform and unclipped pixels.
* The packet has 256 bytes of 0xa5, four little-endian u32 draw arguments and
  12 bytes of 0x5a. A GPU copy seeds only byte offset 256 from the immutable
  two-word input. Set 0, binding 0 exposes those four bytes to the single
  compute invocation. The fragment module reads the packed color from a
  four-byte push range at offset 0. The draw reads the same buffer at 256.
* In one primary command buffer, transfer writes become visible to storage,
  indirect and transfer reads. Compute writes become visible to the indirect
  and transfer stages. Rendering stores the acquired image, transitions it
  to transfer source, copies it to staging and transitions it to present.
  A transfer-to-host barrier precedes submit. The owner waits for the submit
  fence, presents, then the example maps staging and invalidates noncoherent
  memory if necessary. The owner drains the device before swapchain release.
* Each capture contains a four-u32 header (frame, Vulkan format, width,
  height), the complete 284-byte packet and tightly packed image rows. The
  positive-height Vulkan viewport maps clip y=-1 to the top row. The fragment
  module uses OriginUpperLeft. The checker compares linear RGBA8 CPU channels
  in attachment order and applies the sRGB transfer function to RGB for sRGB
  attachment formats. The observed BGRA8 UNORM attachment in the sRGB nonlinear
  color space required B/R swizzling and no gamma conversion.

| Extent | Indirect counts | Direct counts | Pixels compared per frame | Mismatches |
| --- | --- | --- | ---: | ---: |
| 720×450 | 0, 3, 3, 0 | 0, 3 | 324000 | 0 |
| 511×293 | 0, 3, 3, 0 | 0, 3 | 149723 | 0 |

On host 2, the NVIDIA GeForce RTX 3060 (discrete, UUID
`4c27900576da6475d3ee6f88f8a0699a`, driver 615.71.09) presented all 12
frames on X11. Supported usage was 159, requested usage 17 and storage
alignment 16 bytes. The trace shows queue 5, primary command buffer 7,
draw buffer 8, staging buffer 12, compute pipeline 21 and graphics pipeline
31 across both swapchains. The two fences were 30 and 39, one per chain.
The extracted SPIR-V matched all three compiled modules byte-for-byte.
The Tower CPU rows also matched the eight accepted Dawn/Vulkan readbacks from
the sibling RTX 3060 Laptop GPU. Each packet retained instanceCount 1, both
zero start fields and both guards.

## Optional archive replay

Set `P` to the extracted evidence directory and run from this source checkout.
The packet contains the rendering compiler, SPIRV-Tools, the kit inputs and
the independent browser captures. The build uses LLVM 19, a C linker, the
Linux CRT and the Vulkan loader.

```sh
export KIT="$P/kit" VULKAN_LOADER="$P/linux/lib/libvulkan.so.1"
export LD_LIBRARY_PATH="$P/linux/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
scaffolding/examples/vulkan_generated_draw/build build/archive-draw
build/archive-draw/run
```

With an absolute path to the retained browser captures, either build can also
compare the eight padded WebGPU maps with the CPU oracle. Run this after
the checkout example.

```sh
(cd build/generated-draw && ./check "$P/inputs/webgpu")
```

The archived build uses the Linux shader kit’s original `towerc` launcher. Its driver
is from rendering revision `a7d3db5d` (8b288e80), SHA-256
`9de6c3853aba129927d9cb594e610bf7562d624f2f40fbc6994ba6273e3da2f3`.
The kit documents these native stage and entry selections. Each module passed
`spirv-val --target-env vulkan1.1` and reproduced at jobs 1 and 4.

```sh
s=scaffolding/examples/shader_indirect/shaders
"$KIT/towerc" "$s/count.tower" --target vulkan1.1 --shader-stage compute --entry vertex_count -o count.spv
"$KIT/towerc" "$s/triangle.tower" --target vulkan1.1 --shader-stage vertex --entry vertex -o triangle.spv
"$KIT/towerc" "$s/draw_color.tower" --target vulkan1.1 --shader-stage fragment --entry pixel -o draw_color.spv
```

The evidence packet includes the live traces, extracted modules, raw readback,
validation logs, sanitizer results and exact source closure. A validation run
with synchronization checking completed with zero diagnostics. LeakSanitizer
reported 11,168 bytes in six allocations with two swapchains, including in a
resized default-window control. TSan faulted before confirming a frame in both
modes. An address-only run completed and matched the captures. Physical scanout,
sRGB-format hardware pixels, device loss and other adapters remain unqualified.

## Same-window acquisition regression

`scaffolding/library/graphics/vulkan/sdl3_presentation_test.tower` plays the driver
itself, so it runs on every computer and without a display.

```sh
sh .githooks/check vulkan/sdl3_presentation
```

On a 720×450 FIFO drawable the ordinary frame times out at acquisition.
Requesting transfer source on the same drawable must produce totals of two
capability queries, two creates and one acquisition. The new chain must
request usage 17, identity transform and unclipped images. A second capture
and a return to color-only drawing both reuse it. The test also refuses
unsupported flags and rotation, retains the previous handle on refusal, and
checks retirement after failed driver calls.
