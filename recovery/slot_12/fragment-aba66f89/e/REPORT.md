# Host 12 conditional Vulkan fragment

Assignment aba66f89-e7f5-4690-93fd-78e730b85c43. The acceptance check is
whether a shader author can use the ordinary Tower conditional on two pixel
coordinates and get the exact native CPU RGB at every captured pixel,
including equality and the resized surface, using the modules actually
bound by the existing Linux window. All three variants passed.

Implementation 67a701c9b5cefdb4f7fdd9a65aebdcbb17dbc5e1 applies to
54587a7a682aebcce307638fce2c674fb9183064. COMMITS gives the journaled
bundle tip and tree. The shared checkout had an unrelated unstaged edit and
its opening pull refused. All changes and commits used an isolated local
main reconstructed from the assigned bundles. Nothing was pushed.

## Lowering and checks

The fragment wrapper reuses the existing top-left FragCoord xy conversions,
u32 wrapping and normalized RGB/opaque alpha output. The checked Foundation
graph stores each comparison in a bool declaration. The synchronous emitter
looks up checked declaration identities, emits ordered u32 comparisons in
evaluation order, then emits OpSelectionMerge, OpBranchConditional, two
blocks and a u32 OpPhi. Only the selected arm executes. Each arm starts with
the visible outer bindings and retains its own declared locals. See the
shader_fragment README for the precise subset and runnable commands.

In commands/window.sh GFXReconstruct records the selected device and the
window's Vulkan objects. Each run created two pipelines over the resize,
created exactly the expected vertex and fragment modules, bound the graphics
pipeline for every three-vertex draw, submitted and successfully presented
360 frames. Both wait-idle calls succeeded. Pipelines and modules were
destroyed. No synchronization-validation warnings or errors were reported.
The active adapter was physical NVIDIA GeForce RTX 3090, UUID
cd3d9791fe794e0b3ec29fc16b74d31c, driver 565.57.01, Vulkan 1.3.289,
graphics/present family 0, B8G8R8A8_UNORM, FIFO.

| Program | Tower source SHA-256 | Bound fragment SHA-256 |
| --- | --- | --- |
| Tail, x < y | c6eec8fab98e7b45cc6f6aa15535001295be61ad02ff8a95a6e40a74e7a14dcc | 4e56635a7e9e1eb2f823b9779a52acbbff4e19a430a1f4cebc5853fa9f432a0a |
| Tail, x >= y | cd48f4ffa9a985c915b12b096bc7c2b4b53f5cf033e941dcc73aed67ff08882a | f4d1a8d96c7bf146ce611d15c4b7e2e124164ba927055fa040528023074cb9e6 |
| Explicit else, wrapping x - y < 0x80000000 | a6c421ca830d63d558102000f637b7fb4e110e693d1ac0b8c47858e27a111bda | e96f801b5bff0106b115e0c319bb6ae78eee0c97d473b603ed0dbc7034941177 |

The extracted vertex in all runs was
3fd5358ae13c61e808ed6364680f541c9bd772683e9a4f004ffd0c481509cec7.
The window executable was e7f323f4a9237a186a443d0a42a2c3dd8f90f137e5d2e972b197e4a0efef5e73.
The original typed high-bit literal is decimal 2147483648. At (1,0), unsigned
1 < 2147483648 is true and the signed interpretation would be false. At (0,1)
the runtime subtraction produces 4294967295. The explicit arms use the same
local name with different values. This variant matched the original diagonal
at every pixel despite its different instructions.

| Program | 720×450 RGB SHA-256 | 511×293 RGB SHA-256 |
| --- | --- | --- |
| Original and unsigned | 5ea54e601d4c288434a85a49f7d69d838e929b319617d62221c287c401431f44 | 66e0d00aa283e11300f0c33598325a9a0f4dee5253f734475065b37bebadc3b5 |
| Edited | 0399a214994f2c47c6daaded597b8b1ca1675ceea61717156c542622ba2f4f72 | 38ac61aed46de3289bf729680a3a76890081c4dfa05694c1fdc29090dc5b3e43 |

For each row, the native Tower RGB, desktop root crop and window client RGB
were byte-identical, at both full lengths. Original (1,0), (0,1), (1,1)
were A06120, 2120B0, A06020 in RGB order. Edited values were 1F20B0,
A05F20, 2020B0. Bounds, corner records, exact shader bytes, disassembly,
PNG/XWD, RGB and complete traces are in gpu/. The checks observe presented
RGB on X11 and do not measure physical scanout or alpha.

At jobs 1 and 4, spirv-val accepted all three candidates and the retained
one-argument fragment, two-argument fragment, compute and vertex controls.
Byte comparisons held for every control and across worker counts. The two
other ordered relations, <= and >, matched assemblies formed by replacing
just the predicate in the hardware-checked original. Their coverage is
compiler and validator only. The predecessor rejected the new source.

The executable Tower CLI suite rejected five invalid signatures and the
false-arm call, nested selection and non-returning true arm. Separate runs
diagnosed assignment, equality as a predicate, a missing final return and a
partial else. Both source destination collisions and failures injected into
each external SPIR-V tool returned exit 1. The selected source, seeded
module and depfile compared unchanged after the isolated negative cases.
The emitter adds no file publication path.

The checked manifest, tool identities and previous guarded 2×2 readback are
in inputs/ and checks/inputs.log. The earlier guarded RGBA8 transcript has
its own device and scope. Its Tower sources correspond to 3dd5f11f and match
the retained hashes. It is not one of the three fresh diagonal captures.
Only Linux, this hardware adapter and this window path were exercised.

## End-to-end compiler timing

Same AMD EPYC 7282 (16 physical/32 logical CPUs, cgroup quota 15.36), cores
4–7, jobs 1/4, same input, explicit resources, Vulkan 1.1 tools and checked
588-byte output. Small is the retained XY source. Larger adds an import of
compiler.units.entities. Fresh processes, one page-cache warmup then three
samples. The normal driver and predecessor ran on the same shared host. A
stock build also ran on cores 12–15. CPU clocks and other tenants were not
controlled. Times include frontend, assembly and validation.

| Input/jobs | Median wall before/after (s) | Median user before/after (s) | Maximum RSS before/after (KiB) |
| --- | --- | --- | --- |
| Small/1 | .29/.29 | .23/.23 | 72412/72676 |
| Small/4 | .34/.33 | .29/.29 | 77500/77596 |
| Larger/1 | 1.60/1.59 | 1.29/1.30 | 259180/259088 |
| Larger/4 | 1.51/1.52 | 1.63/1.62 | 264548/264608 |

The raw TSV includes wall/user/system, RSS and voluntary/involuntary
switches for each process. Per-process libc memusage serial heap peaks
were 20329082/20329014 bytes small and 209864389/209864321 bytes larger.
The new diagonal took median .31 s at one job and .35 s at four, with all
samples reproducing its bound module. These small samples quantify compile
cost on this host. No GPU performance claim was measured.

## Build, diagnostics and instrumentation

The checked-in Linux x64 bootstrap and LLVM/Clang 19.1.7 built the driver.
The initial isolated backend command rejected an else-if spelling. The first
normal build then exposed the frontend's materialized bool declaration and
rejected the selected body. The retained Foundation output identifies the
cause. Correcting the bool binding lookup produced the accepted modules.
The initial rejection file included a missing-return function, which blocked
entry selection for its sibling functions. The final suite isolates that
source. attempt1/ retains intermediate logs. During inspection, placing
--library after --emit foundation selected object output. Using --library
before the output option produced the retained Foundation text.

A copied bool predicate produced exactly the original module. Referring to a
true-arm local from the following return reported "Unknown local 'shade'".
A loop in the same position reported an unsupported Foundation statement.
The subsequent file comparisons passed at each worker count.

The clean bundle replay at a second checkout path performed all 51 normal
build actions without a private bootstrap override. It reproduced the three
device-bound modules at jobs 1 and 4. The first comparison of distribution
bytes detected different binaries and runtime IR. The driver contains source
paths and the LLVM runtime files record the build path on the ModuleID line.
All packaged resources compared equal after normalizing that line. The
relocated normal compiler also generated the original shader and recorded its
own resource paths in its depfile. The supplied driver and replay build hashes
are preserved separately.

A second replay exposed the original source and build paths inside PRoot while
using the bundled source checkout and a separate empty build cache. All 51
actions completed. The executable SHA-256 was
2108cb35ff6d585759070348128d5e3f80a9e53456f84b642bce2dad2178d8c1 on
both builds, and every packaged resource compared byte-identical directly.
The different-path executable was
ab8d23f6def9d9cd441d0b1037ec7bb413a95739db492f8da8bef503a9f0a0ed.

Both stock builds completed 78 actions (298.942 s address, 180.292 s thread).
Their link maps resolve runtime-allocate.o and tower_work_host.o; the worker
transport calls pthread_create. The scoped address/leak and thread modes each
completed six cases, tail/else/false-arm effect at jobs 1 and 4, with no
finding. Positive SPIR-V matched the extracted device modules; the rejection
returned 1 with its source and both seeded files intact. The TSan runtime
also failed 78 launches at personality(ADDR_NO_RANDOMIZE) before running the
test. Every stderr and exit is retained separately. An initial IR log filter
missed TSan's unaligned memory-access hooks in fragment_selection. The
corrected inspection confirms memory-access instrumentation in both
fragment_selection and fragment_predicate. Stock source-level UBSan,
instrumentation inside the GPU driver, other operating systems and other
graphics backends remain unverified.
