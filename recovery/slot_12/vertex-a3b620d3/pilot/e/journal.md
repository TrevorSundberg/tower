### Checked u32 Foundation expressions on a Vulkan compute queue

Rendering worker 11, assignment `42ae6970-2620-44fd-9992-d51e26155a4d`,
2026-11-28. Public Tower main was `a580e70af42e67d5309c4121737fa9e21652a9dd`.
The isolated local main starts at public rendering shader-module commit
`d779b775ddf6434b976e6214670507446a707f13`. Its compiler, host sources
and bootstrap match main. Before this work the Win64 executable, SDK and
window ZIP passed the previous assignment's manifest checks. The sealed ZIP
SHA-256 was `6397e2a9756d0e48f2b803acb257e90d7674a3791a3ce9c1aab1ef177b6b6014`.

The original proposal was to consume the same Foundation nodes as the
C/Roku emitters and produce SPIR-V for a single selected export.
Inspecting the canonical Foundation for a multiply/add/xor return showed
four ordered local declarations, including the initial parameter read.
Walking only a return expression would have lost their definitions.
The implemented emitter records each initialized declaration's entity
and assigned SPIR-V ID. Repeated parameter reads reuse its original ID.
The compiler owns the source module, world, checked program and all of those
handles through final text emission. The rendering code reads them on the
coordinator after the existing frontend joins. It creates no compiler
components, registers no passes and publishes only target text.

The first link trials exposed the nominal difference between the source
emitter vector ABI and the driver's byte buffer, the host lifecycle finalizer
dependency, and incompatible opaque interpreter declarations within one
compilation unit. The final build links the existing compiler units,
the entity lifecycle finalizer, and a separate Tower compile-services unit.
Explicit world compilation and the invocation evaluator allow staged
evaluation through the normal frontend. The installed bootstrap and its target
list require no changes. The compiler manager owns any subsequent driver
option, target identity, resource packaging and binary emission integration.

SPIRV-Tools v2023.1 assembled, validated and disassembled the three modules
for Vulkan 1.1. Their SPIR-V header version is 1.3. Each dispatch on the
Quadro RTX 6000, NVIDIA 615.71.10, returned all eight expected words and
zero validation warnings/errors. At input 7 the edited source returned
80 instead of 170. Its literal 19 and subtraction are visible in disassembly.
Division, a missing or private export, float signature, wrong arity and
control flow produced diagnostics and an empty output at widths one and four.
The existing RGBA8 guarded readback and counted-draw pixel controls passed
on the same device. See [the compute contract and replay](../scaffolding/examples/shader_compute/README.md).

**Host measurements.** Two Xeon E5-2699 v4 sockets, 88 logical CPUs visible,
cgroup quota 10.56 CPUs. x86-64 Linux glibc, LLVM 19, GNU time. The
published bootstrap hash starts `7430bdb3`. The standalone build used four
independent unit compiles with one Tower worker each and took 42.96 s wall,
83.93 s user and 5.11 s system. The largest child process reached 821,268 KiB.
Each request measurement below starts a fresh process with warm files,
after a sample zero, followed by three alternating samples per configuration.
The comparison command uses the pinned driver with `--no-optimize --library
--emit foundation`. It writes the entire checked program. The pilot writes
assembly for one selected entry. The larger source additionally imports
`compiler.units.entities`. Both providers kept identical outputs across
worker counts for each input. The two products perform different output work.

| Input / product | Workers | Wall seconds (median) | User + system seconds (median) | Peak RSS KiB (max) |
| --- | ---: | ---: | ---: | ---: |
| Small / Foundation | 1 | 0.37 | 0.36 | 79,356 |
| Small / shader | 1 | 0.43 | 0.42 | 22,480 |
| Small / Foundation | 4 | 0.55 | 0.59 | 82,556 |
| Small / shader | 4 | 0.48 | 0.51 | 26,168 |
| Larger / Foundation | 1 | 1.96 | 1.95 | 268,524 |
| Larger / shader | 1 | 1.79 | 1.79 | 209,560 |
| Larger / Foundation | 4 | 1.95 | 2.64 | 270,884 |
| Larger / shader | 4 | 1.67 | 2.29 | 212,660 |

The larger four-worker pilot used about 2.3 CPU seconds per 1.67 s wall.
Its voluntary context switches increased from 1 to about 3,300. These runs
do not isolate scheduling cost or show universal scaling. Separate glibc
memusage serial samples recorded 318,964,234 cumulative / 20,063,998 peak
heap bytes for small and 1,224,110,151 / 209,628,196 for larger. Reported
freed bytes equaled the cumulative totals in both. The graph and parser
work for the imported unit account for much more process memory than the
588-byte selected shader. Twelve additional four-worker larger requests
matched byte-for-byte. Four repeats of each GPU case matched all readbacks.

For the pre-existing counted path, the pinned baseline and new fixture
built from the same frozen inputs with 1.08/0.95 s wall and 128,632/130,024
KiB peak. The three warm end-to-end device runs after pixel verification
took 0.41/0.30/0.31 s before and 0.28/0.43/0.47 s after. Peak RSS ranges
were 116,608–117,324 and 116,576–117,332 KiB. All device output matched.
This includes process startup, validation and driver work. No GPU-kernel
time or reliable performance change was established.

**Instrumented checks.** The pilot used the repository's Tower
`instrument_llvm` against linked LLVM IR, with its host guest allocator
(`tower_reallocate` to libc realloc), compiler buffers and Linux pthread
transport. The link maps and instrumented functions are in the packet.
The four-worker compiler pilot matched the reference under ASan with leak
detection and under TSan. Fourteen pre-main personality denials preceded
the successful TSan run (one initial launch and thirteen retries).
ASan also produced the edited output and the expected division rejection.
The Vulkan host completed readback under ASan. Its leak-enabled process
exited 1 reporting 3,584 bytes across eight allocations. The independently
replayed allocation return addresses all fall within the dynamically
unloaded Khronos validation-layer mapping. The address-only rerun exited
zero. A GPU TSan start failed its container personality call. A subsequent
initialized run faulted, and a replay mapped the faulting program counter
into the TSan runtime itself. GPU-host race coverage remains open.
Tower's LLVM instrumentation tool offers address and thread profiles.
There is no supported standalone UBSan lowering here.

The raw packet contains the source bundle, measured commands, per-process
outputs and checksums, canonical Foundation and SPIR-V for each case,
CPU binaries' output bytes, and independent driver readback. Driver CLI
integration, other vendors, and shader floating-point lowering remain open.

**Independent recovery.** The local implementation is
`55dbda860591188a7f01e01791ec2b95e3aa4cb6`. A second checkout recovered
it from the bounded bundle over the public rendering commit. A clean build
there reproduced the three SPIR-V binaries, native output files, full GPU
transcripts, entry diagnostics and pixel controls. The Vulkan dispatch and
CPU oracle executables also matched exactly. The unstripped compiler pilot
differed in private generic symbol names containing the absolute source
directory. Stripping the two executables produced identical SHA-256
`d805755ae833f5fbd382fe7547580b79093281061245f4da8b997394d5327685`.
Supplying the secondary entry's CPU bytes for the primary shader produced a
comparison failure after the fence. An incorrect shader digest failed before
submission. A whole-history connectivity check on the local shared-object
clone encountered absent historical blobs from the blob-filtered source.
A separate repository fetched the exact public prerequisite with depth one,
applied the bundle, and passed Git's connectivity check at the review ref.
