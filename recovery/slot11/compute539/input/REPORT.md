# Checked per-draw color on WebGPU, host 11

**Hardware acceptance passed.** The standalone ZIP rendered both draw words
with one checked fragment, one pipeline, one four-byte uniform buffer and
one bind group. Every compositor RGB byte at each requested size matches
the newly linked Tower CPU function, the supplied 8b288e80 native Vulkan
window/root captures and the 20bbfa00 static browser images.

| Canvas | Pixels checked per color | x < y, blue | x == y, ivory | x > y, switched |
| --- | ---: | ---: | ---: | ---: |
| 511×293 | 149723 | 42778 | 293 | 106652 |
| 720×450 | 324000 | 101025 | 450 | 222525 |

Tower implementation ee475c759dcd2d177eff1f9b5c4d6c21201b2768, final
review tip 48c5485b63c36812f9cdad4bc99e5a3289a6d7c5. The base is public
a580e70af42e67d5309c4121737fa9e21652a9dd. Local merges imported the
original 50df1d1d browser bundle and a7d3db5d compiler bundle, which
shared fe36feb7. The starting 62323bbe commit is also reachable. A plain
pull --rebase flattened the merges with the same final tree. Restoring
the original local tip and verifying a merge-preserving pull kept all three
ancestries. The final bounded bundle was imported on a separate local main.
The new changes cover the Tower backend/driver, fragment example and its
browser checker. The manager owns remote integration. All work stayed in Tower.

The fragment SPIR-V reads one unsigned member at Offset 0 in a Uniform
Block, DescriptorSet 0 Binding 0. The pinned Naga WASI tarball was verified
and run offline on the normal compiler output. Both stages were loaded
unchanged. Disassembly, converter inputs/output and exact strings passed
to createShaderModule are retained. The page uses a DataView with explicit
little-endian byte order. Each of the nine primary-page submissions had
the sequence writeBuffer(0, four bytes), setPipeline(same object),
setBindGroup(0, same object), draw(3), submit(one command buffer). Writes
for subsequent draws followed submission of the previous draw.

| Per-draw word | Little-endian payload | RGB above diagonal |
| --- | --- | --- |
| 2643169 | e1 54 28 00 | 225, 84, 40 |
| 5941784 | 18 aa 5a 00 | 24, 170, 90 |

Chromium 156.0.8078.108, X11, DPR 1, rgba8unorm, Quadro RTX 6000,
10de:1e78, NVIDIA 615.71.10, discrete Vulkan adapter, fallback false.
Default GPU settings on secure loopback returned a null WebGPU adapter
with zero frames and exit 1. The browser's separate default GL compositor
identity was llvmpipe/Mesa. The hardware run used VK_DRIVER_FILES pointing
to the NVIDIA ICD, --enable-unsafe-webgpu, --enable-webgpu-developer-features,
--ignore-gpu-blocklist, --enable-features=Vulkan, --disable-vulkan-surface,
and --use-angle=vulkan. All launch arguments, including the shared container
--no-sandbox setting, are in the JSONL logs. The minimum enabling flag set
was untested.

Trusted native Return entered fullscreen and Escape restored the window
and 511×293 orange image. Both colors matched the independent coordinate
checker at 1440×844. Browser validation rejected binding 1 and reported a
fragment-visible uniform at binding 0, minBindingSize 4. An observable
shutdown callback recorded queue completion, unconfigure, uniform destroy,
then device destroy. The capture is compositor RGB. Alpha readback, physical
scanout, device loss, browser/driver instrumentation and other adapters
remain unverified.

| Artifact | SHA-256 |
| --- | --- |
| Browser ZIP | 5b70a8471d94734e0a133a426b0ff7de3b6c9f8e5908629d52686a36b8ebe57f |
| WebGPU SPIR-V fragment, 908 bytes | cdccd4df66aabd9443d726a0a2a0f9680be27d7eca2cfe442ed336eac0e4f873 |
| Consumed fragment WGSL, 815 bytes | 8dac8b3e8261dc211acb5fbc78c02a5b3377b0cf3440222d970d439b20b958fa |
| Consumed vertex WGSL, 650 bytes | a50fe12d14bbf49920b269ce52d524353aeb3533715191654ed5e1670cedb902 |
| Rebuilt Vulkan push fragment, 876 bytes | 419e5fbe9b1d0b6c1a9ba05efd5fadc231d6667d0e762133beaa3707dd8bad70 |
| Clean Linux x64 driver | ddc034b7abd5aea548ee7fe970857c6269e5f38e1a00bae33ddf17511972467d |

The native push bytes match the actual module in the 8b288e80 RTX 3090
hardware trace. That earlier native driver was NVIDIA 565.57.01. Its 300
draws/submissions/presents and two successful idle waits belong to that
receipt. The new driver ran both output profiles at jobs 1/4 and preserved
the Vulkan controls and unsupported diagnostics. The CPU oracle was rebuilt,
linked and run on host 11 for all four images. The older 2×2 contract,
verified fixture hashes, selected Quadro and guard evidence are in oracles/legacy.

The build used the checked-in Linux bootstrap, LLVM 19 Release, no private
compiler override. A first three-job Clang optimization crashed. A serial
retry and a fresh serial 51-action build produced the same executable.
Nine LLVM resource comments embed the absolute build directory. The
remaining bytes matched. Both stock ASan/LSan and TSan completed four
positive/negative cases with no finding. TSan had 31 recognized personality
startup failures, all retained. Only address/thread profiles are supported.
The new compiler performed 16 additional four-worker compiles with overlapping
publishers. Each profile retained the expected binary and source dependency.

The paired 60-selection browser experiment first checked both rendered
images in each process. On the same dual Xeon E5-2699 v4, CPUs 18–21,
one browser at a time and the same Quadro, median wall time was 1113.7 ms
for the static page and 1096.7 ms for the uniform. This includes RAF and
per-submit queue completion. No GPU-only timing was collected. For the
compiler the initial larger four-job comparison was 1.69 s before and
1.83 s after. Six alternating pairs gave medians 1.81/1.80 s. Raw
user/system/wall/RSS, context switches, serial heap and the other size/width
samples are in perf/. The project journal at the review tip contains the
other medians and coverage limits.

REPLAY.md covers standalone use, local source restoration, building,
conversion, native controls, browser captures and the original host scripts.
driver/ includes the clean compiler and resources for the verified Linux
x64 / LLVM 19 environment. source.bundle reconstructs the full project
from the public base. implementation-source.tar.gz contains the touched
implementation and example sources at ee475c75.
