### Flat u32 inter-stage values in the WebGPU indirect sample

Host 11 started from public 10784206 and the published fafc398a Linux
distribution. Translating its existing Vulkan vertex SPIR-V with the
pinned naga-wasi-cli 0.1.0 produced unsigned WGSL
`extractBits((_e14 - 1u), 0u, 16u)`. At index zero that yields 65535.
The WebGPU lowering now expresses the i16-to-u32 conversion by extracting
from signed i32 bits before reinterpreting the extended word as unsigned.
The coordinator still borrows the checked program for one synchronous
emission. The public Vulkan encoding is the byte-for-byte control.

Host 11 implemented the change at 2c3536c1 on the assigned 10784206,
then reconciled it onto public 5843b9ea as
`b08806c036c589a0149e916a054c787e9903df61`. The ordinary LLVM 19.1.7
Release build used `bash playground/scripts/build-native.sh
-DTOWER_COMPILER_JOBS=1 -DCMAKE_SKIP_RPATH=ON`, one Ninja lane and the
7430bdb3 checked-in bootstrap. Relative to the first integration on
21319a74, the public Mac update changed its workflow, notes and journal.
The rebuilt executable and complete resource inventory matched. The
driver SHA-256 is `d9842ff0b64840448bb64b05ca09dd73d5e978bbb70751f611e4fa95607fe682`.
The 10784206 control used the fafc398a Pages package from d34103e2,
archive `3ec9444eb483a32792052a9a4f28c8636b45c6aa76c424ca1c2cc966a762e57b`;
all member checks passed. The shared worker checkout had nineteen earlier
local commits. Its initial rebase conflicted and was aborted. Two
ordinary local main checkouts retained the assigned and integrated trees.

**Stage and source checks.** The existing indirect
[rebuild and recorder](../scaffolding/examples/shader_indirect/README.md#rebuild-and-check)
used SPIRV-Tools 2023.1 and the pinned Naga WASI 0.1.0 package. At jobs
1 and 4 the resulting modules and WGSL matched the sample files.

| WebGPU stage | SPIR-V bytes | SPIR-V SHA-256 | WGSL consumed by Chromium, SHA-256 |
| --- | ---: | --- | --- |
| Vertex | 988 | `f2bf0935214c8874421e6aa64d38e70af94449caf2c54e2002d2c6c53dd0d17b` | `1a32bee98ef8958b4a1fb0626e67063a512769b38483605cf3f6f903b915d935` |
| Fragment | 472 | `cd6708d5765719ac37ee7e2b838c243b1fc0ac23f5c6f453481e686059b6e447` | `0be5d9c729285b53554d9ec0ac960e803fca1bf0780ae34aa04fe3dd50c18c7c` |

The Vulkan vertex retained 5c50568f and its fragment retained cd6708d5.
Six legacy shaders (count, triangle, uniform or push color, one scalar,
two coordinates and nested control flow) matched the public compiler
for both targets at both widths. Six additional pairs of simultaneous
jobs-4 driver processes reproduced the WebGPU flat modules. The signed
pointer control in fragment_signatures.tower returned 1 at line 12,
column 1, preserving the previous module and depfile. Copying the input
pointer through a local in a renamed entry reproduced the fragment bytes.
Replacing it with the address of a local u32 failed. Through an importer
the diagnostic still named the provider file and declaration at 3:1.

**Browser execution.** Chromium 156.0.8078.108, Playwright 1.65.1 and
Node 24.22.3 ran on a private X11 desktop. The explicit Vulkan probe
selected discrete NVIDIA Quadro RTX 6000, device 10de:1e78, driver
615.71.10. The default Chromium probe returned no WebGPU adapter and
exited 1. WebGPU pipeline creation rejected the compiled position-only
vertex paired with the flat fragment, reporting the missing vertex output
at location 0. The successful pipeline used both generated WGSL modules
with flat u32 at location 0. The recorder followed these same module
identities through pipeline creation and binding. The flat run allocated
only a 284-byte command buffer and 12-byte seed buffer as persistent GPU
buffers. Its sole bind group exposed the four-byte count to compute.
Each frame submitted once, awaited queue completion and copied mapped
bytes before unmapping and retiring staging.

| Extent | First vertex | Enabled triangle RGBA | Covered pixels | Disabled pixels |
| --- | ---: | --- | ---: | ---: |
| 720 × 450 | 0 / 4 | f59136ff / c1f6c6ff | 162,000 each | 324,000 clear each |
| 511 × 293 | 0 / 4 | f59136ff / c1f6c6ff | 74,861 each | 149,723 clear each |

All eight generated packets, both guards, 1,894,892 mapped pixels and the
same number of unscaled compositor pixels matched the native Tower oracle.
The fixture executable was identical at both compiler job counts. Its CPU
images matched the pre-change fixture for clear, legacy and both flat colors
at both extents. With only the vertex WGSL replaced by the offline Vulkan
translation, the disabled frame passed and the first enabled frame failed
at row zero. Pixel (0,0) contained f59169ff. This distinguishes unsigned
extraction of 65535 from sign extension to 4294967295 on the device.
The legacy uniform page passed again. Canvas and desktop PNGs, shader
strings, raw texture/command maps and per-frame API events are in the
host 11 review packet for assignment 2e4d5142.

The original readback sources matched public 3dd5f11f at eafff14f and
18284e64. On this same Quadro the validated Vulkan 2×2 run passed the
CPU pitch 7, span 19 and short-source 263 refusals, marker and guard
checks, and both hardware rows (112233ff twice per row). There were zero
validation warnings/errors. The [cross-project v1 contract](draw_tower_rgba8_v1.md)
records Tower a580e70a, Draw 7be8d020 and its C replay at 36f61b4b.
The native Vulkan flat-draw window has separate earlier hardware evidence.

**Measurements.** Linux x86-64 host 11 used an Intel Xeon E5-2699 v4,
88 visible CPUs and a 10.56-CPU cgroup quota. The CLI processes used
affinity 4–7, five alternating scored pairs after a warm-up pair, warm
filesystem caches and checked output bytes. Values below give median wall
and CPU seconds and maximum process RSS in KiB. The fixture compilation
used the same updated source for both drivers.

| Input | Jobs | Public fafc398a | Integrated driver |
| --- | ---: | --- | --- |
| Vulkan flat vertex | 1 | 0.34 / 0.34 / 71,852 | 0.36 / 0.35 / 71,112 |
| WebGPU nested fragment | 1 | 0.36 / 0.36 / 71,796 | 0.35 / 0.35 / 72,168 |
| CPU fixture object | 1 | 0.39 / 0.39 / 90,884 | 0.39 / 0.39 / 91,032 |
| Vulkan flat vertex | 4 | 0.43 / 0.46 / 77,364 | 0.48 / 0.50 / 76,800 |
| WebGPU nested fragment | 4 | 0.42 / 0.45 / 76,672 | 0.46 / 0.49 / 78,452 |
| CPU fixture object | 4 | 0.50 / 0.52 / 96,468 | 0.47 / 0.49 / 96,028 |

Four jobs cost more wall time on these inputs. A second eight-pair
comparison isolating the assigned-base implementation from subsequent
compiler changes gave mean wall time 0.448 s for both drivers on the
jobs-4 Vulkan flat vertex. The flat emitter adds two instruction IDs at
a conversion and uses the existing emission buffers. No allocator-level
peak was collected. Each live frame had one 1,382,912 or 600,576-byte
staging buffer, depending on extent.

After pixel checks, six scored complete round trips per extent and draw
mode alternated enabled and disabled frames at firstVertex 0 on the same
live device. Flat indirect/direct medians were 12.0/12.9 ms at 511 × 293
and 19.8/19.5 ms at 720 × 450. Each interval includes encoding, submission,
completion, staging copy/map and disposal. The final flat recorder took
7.61 s wall, 5.89 s CPU and 253,412 KiB peak RSS. The first integrated
720 × 450 uniform run gave 42.3 ms indirect. Repeating on a fresh browser
gave 19.1 ms for both the public and updated uniform page. Browser
scheduling and readback are included. GPU timestamps and physical monitor
scanout were unmeasured.

**Instrumentation and limits.** Both the assigned and integrated compiler
inputs received address/leak and thread sanitizer runs through normal
towerc. Each compiled both stages at jobs 1 and 4 and compared module
bytes. Link maps identify runtime-allocate.o and tower_work_host.o with
pthread create/join. Instrumented IR in compute_expression, word_shader
and driver_spirv_output contains sanitizer checks. On the integrated tree
all four ASan processes completed immediately. TSan had 37 startup
failures at the restricted personality syscall before four completed
tests. Source-level Tower UBSan, browser internals, device loss, additional
adapters and cross-platform presentation were outside these runs.

An initial parallel build under PRoot stopped in a generated object rule
without a tool diagnostic. The one-job retry completed, followed by a
clean one-job integrated build. An extracted SDK missing libc.so.6 failed
the first CPU fixture link. The repeat used a complete glibc sysroot.
The two generated WGSL stage attributes retain Naga's trailing space to
preserve exact translator output. Review and public delivery belong to
the rendering manager.

The final pull brought in public 3c2033db, which changes only the Mac
README and journal. The review implementation is now
`c8ae5536d1b8a0260386e5f6841291fe32875fcf`. Its two-file delta from
b08806c0 is exactly those public documentation changes. On the review
checkout the ordinary build reproduced the executable and every resource
digest. A separate sample rebuild reproduced the CPU executable, every
shader module, WGSL file and input packet consumed in the hardware run.
