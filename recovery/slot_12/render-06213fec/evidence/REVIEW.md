# Host 12 · Win64 generated indirect draw

**Passed on Wine 8.0 and the physical GeForce RTX 3090.** Extract
generated-draw-win64.zip and run `run.cmd` in Command Prompt. The tested
Linux invocation in the extracted directory was `wine64 cmd /d /c run.cmd`.
Explicit device selection was `run.cmd --adapter 0`. The launcher also works
when called from another working directory. Success exits 0 after
`checked_frame=11`, `packet_count=3`, `matching_pixels=149723`.

Assignment 06213fec-d3f2-4d7b-b0db-5762be57b9fd started from public Tower
223edb93fa5ad9feb1126d6fd1195997c3b5a0b5. commits.txt lists the local
implementation and journal commits. source.bundle carries both over the
public base. source.patch is the same cumulative change. The shared worker
checkout had seven unpublished commits and an unstaged edit, so its initial
pull refused. Both build and replay used new public main checkouts. No push,
deployment or private release input was used. The manager owns publication.

## Verify

```sh
sha256sum --quiet -c SHA256SUMS
git -C /path/to/checkout bundle verify "$PWD/source.bundle"
```

In a fresh checkout at the specified base, fetch source.bundle main and
fast-forward to FETCH_HEAD. See scaffolding/examples/vulkan_generated_draw/README.md
for the public dependencies, hashes and environment variables. Standard
build commands from the checkout root follow.

```sh
bash playground/scripts/build-native.sh
scaffolding/examples/build_vulkan_window_win64.sh build/generated-win64 --generated-draw
(cd build/generated-win64 && wine64 cmd /d /c run.cmd)
```

The compiler build here used LLVM 19.1.7/Clang/LLD, CMake 4.4.5 and Ninja
1.11.1. This unprivileged Debian 12 container unpacked Debian development
packages into a local sysroot. Clang's host config selected that sysroot, its
GCC toolchain and lld. PRoot bound its three Linux CRT objects at ordinary
system paths for the bootstrap. env.sh records the paths. debian-inputs.sha256
and external-inputs.sha256 identify the public dependencies, including the
SDL 3.4.20 VC ZIP, Linux SDL source, and Khronos v1.3.239 exports. The
Win64 link uses MinGW-w64 10 and GCC 12-posix. The public bootstrap alone
lacks the shader-stage switch. review-compiler.log, review-cross-build.log
and review-run.log are the second full public-checkout build and run.
package-files.sha256 verifies each of its 17 redistributable files.

## Observation

SDL selected Windows and VK_KHR_win32_surface. The hardware was RTX 3090
(adapter 0, UUID cd3d9791fe794e0b3ec29fc16b74d31c), NVIDIA 565.57.01,
Vulkan 1.3.289. Wine used a private 1280×800 X11 virtual desktop. Native
Linux X11 independently reproduced the same raw bytes on the same adapter.
The native Linux window ELF reproduced byte for byte across the packaging
change. The original checked-fragment package was not a stage input.

generated.gfxr and calls.jsonl contain the host-side Vulkan trace and its
GFXReconstruct 0.9.18 decode. The compute stage dispatched 1×1×1 into the
4-byte storage binding at offset 256 in buffer 26. Eight calls to
vkCmdDrawIndirect read that buffer at 256 with stride 16. Four direct draws
were controls. All twelve submits and presents succeeded and matched the
acquired image indices. The first six frames used 720×450 and the next six
511×293. The guarded 284-byte draw packet matched in full for every frame
with vertex counts 0,3,3,0,0,3 at both extents. The native Tower CPU fixture
generated the reference images during the build. B/R swizzling maps linear
RGBA to the BGRA8 UNORM attachment. Alpha was checked and no gamma
conversion was needed. All 2,842,338 pixels matched. frames.bin contains
the twelve headers, packets and attachment readbacks. frame11.png is a
lossless RGBA rendering of the last attachment. Capture SHA-256 is
6f961402d78eb145e792a8b36f4232cd782b9b7d4c750c056e4340e341dbfd3e.

modules/sh32 (count), sh33 (triangle) and sh34 (draw_color) are the three
live modules extracted from the trace. Each matches its ZIP entry exactly.
stage-info contains the Tower shader sources, SPIR-V disassemblies and
dependency records. identities.sha256 includes shader, PE, DLL, capture,
compiler and ZIP digests. SPIRV-Tools 2023.1 passed all three with
`spirv-val --target-env vulkan1.1`. final-launch.stderr confirms insertion
of Khronos validation 1.3.239 with synchronization checks requested.
The warning lines announce the environment-selected layer. No VUID,
validation error or synchronization hazard was reported.

Negative tests covered changed guards, count, pixel and shader bytes,
truncated/trailing capture, bad reference image, arguments and device index.
See negative.log and final-bad-*.log. CPU controls in cpu-fixture.log
exercised the 2×2 clear and short pitch/span/source. public-cpu-blobs.txt
identifies the recovered Tower fixture. The original compiler-manager files
were absent at a580e70a. The journal contains the analysis and timing table,
including the hardware, concurrency and memory measurements. The .time fields
are wall seconds, user seconds, system seconds and max RSS KiB. Timings
measure window process duration, not GPU elapsed time.

check-asan.log and its map cover the serial CPU checker on Linux, including
leak detection. TSan failed during startup in this container. dependencies-final.log
records independent link-input touches and clean rebuilds. The earlier errors
are retained in separate logs. Native Windows/WDDM, physical scanout, an
sRGB swapchain, additional devices, Win64 sanitizers and Tower source-level
UBSan remain unverified. The surface offered FIFO and immediate. Only FIFO
was requested in this generated-draw run.
