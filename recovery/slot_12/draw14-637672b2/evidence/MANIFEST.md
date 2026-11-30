# Slot 12 counted SDK strict refusal

Assignment `637672b2-00fe-4364-92f8-479d0b493ad9` qualified the
argument-taking SDK fixture on Linux. The positive result is physical
selection followed by the strict Draw refusal under independently observed
Khronos instance validation. Win64 device execution is assigned to slot 11.

| Revision or input | Identifier |
| --- | --- |
| Candidate, one commit on the retained format change | `2ad020075a83d6b7cbb899c89317adf9b8bc12b0` |
| Candidate tree | `78599a418a05b2cbb0866a24e4ef3c0eb5b03af1` |
| Bounded strict.bundle | `301af216a187835f52fda3a06a8327fc79c04c26685942c990be647e64effcdd` |
| Required parent | `c04f0ec8370d3cce3549214551cc90b7f78ab74e` |
| Parent format.bundle | `ecd8c0b24f44030b28298569343a3ac066171ffdf4c6fa31eaa07e82d952b1a6` |
| Parent's parent | `d5b5de138311d0f222e3c8b21c5d2a23cc76e523` |
| Retained format archive (e9dc5d29) | `bdec7036615f3d296e8ebed8b1a357fe12329893551855230a7a8e084afdc368` |
| Oracle fixture source, parent | `3dd5f11fabb4b08cce2a12f2ef8109a277b35380`, `a580e70af42e67d5309c4121737fa9e21652a9dd` |
| 112 bytes including both count records and guarded RGBA8 images | `a49420a8cae9cf5185a8d8dc1d18556dce6b332ec223f9e22aa00eabef7436e6` |

## Observed on the worker

Physical index 0 was NVIDIA GeForce RTX 3090, discrete hardware, NVIDIA
565.57.01, Vulkan 1.3.289, UUID cd3d9791fe794e0b3ec29fc16b74d31c.
Strict never acquired a queue. Successful counted work used family 0,
queue 0. The separate CPU device was llvmpipe (LLVM 15.0.6, 256 bits),
Mesa 22.3.6, Vulkan 1.3.230, UUID 6d65736132322e332e36000000000000.

| SDK invocation or control | Parent | Candidate |
| --- | --- | --- |
| draw14, explicit layer present | Below-1.4 refusal, exit 1, callbacks 0 | Identical |
| draw14, explicit layer unavailable | Instance creation −6, exit 1, one loader error callback | Identical |
| draw14 --external-layer, implicit layer present | “draw14 takes no shader paths”, exit 2 | Below-1.4 refusal, exit 1, callbacks 0 |
| Same args with the implicit layer disabled | Parser exit 2 | Same strict stdout and exit 1, independently confirmed absence of validation |
| Same args, explicit manifest force-enabled by loader | Parser exit 2 | Below-1.4 refusal, exit 1. Loader stderr contains two forced-enable warnings. Chained debug callback received two before instance creation returned |
| Software properties with apiVersion set to 1.4.0 at the query return | Existing selection recorder covers the decision | Actual SDK entry reports missing original feature inventory, exit 1. Explicit and implicit callbacks 0, forced 2 |
| counted-core13 and three pinned shader paths | Exit 0 | Exit 0 |
| Same args followed by --external-layer, implicit layer | Exit 0 | Exit 0 |
| Same args followed by --external-layer, forced layer | Two loader warnings and two callbacks, exit 1 after fence | Identical |
| Switch occupying a shader slot, including duplication as a trailing option | Reached Vulkan then “Cannot open control SPIR-V”, exit 1 | Counted usage diagnostic, exit 2 before Vulkan |
| Raw counted fixture with either profile and the SDK option | Exit 2 | Identical |

`ARGV.tsv` details all 29 paired commands. Per-invocation argv, raw exit,
stdout and loader stderr are under `results/`. The 19 candidate argument
errors have debugger traces. Both validation modes and the raw and
packaged SDK counted controls signaled the fence and matched the exact
112 bytes. The two counts were 0 and 1. Both first commands were
(3,1,0,0,0). The four pixels per image were 112233ff and 4080bfff
respectively. Forcing the layer preserved these bytes even when the
callback count made the process fail.

The implicit run used a private XDG manifest copied from the packaged
Khronos JSON with its disable environment added. `build/implicit.json`
is the actual installed content. The explicit search path was an empty
directory, forced layer settings were unset, and the validation library was
on LD_LIBRARY_PATH. VK_LAYER_ENABLES requested synchronization validation.
The loader reported the implicit manifest path, layer type and insertion
in the instance chain. Successful counted runs also showed device-layer
insertion. Disabling that manifest removed instance insertion from the
external control. The application reports layer_status=unverified on the
external route in every case.

`commands/strict.gdb` inspects the actual create chain and exact callback
storage. It checks the selected list entry, both properties calls,
returned messenger, destruction arguments and order, and counts at instance
creation and release. Breakpoints prohibit format, feature, family, device,
queue, shader and submit work through exit. The explicit, implicit and
forced traces on NVIDIA, llvmpipe and injected llvmpipe total nine runs.
Only the injected trials change the software driver's returned core API
version. The independently rebuilt selection recorder and its full
transcript match the predecessor. Its strict cases stop at CLPI.

## Native and Win64 artifacts

`EXECUTABLES.sha256` identifies all eight delivered binaries/libraries,
including the Linux argument fixture and four Win64 applications.
`bin/sdk` contains the five-import PEs, `bin/control` the two-import PEs.
Place the selected PE, `bin/tower_graphics.dll` and the three `inputs/*.spv`
files together to exercise the counted route. The two-import build
substitutes the documented local command imports in its own source export.
Both Tower and CRT startup used the same DLL. All four complete named
PE import lists and hints match their predecessors. The rebuilt ELF SO,
PE DLL and COFF import library are byte-identical to the pinned copies.
Export ordinals are in `build/sdk.exports`. The archived Win64 results
at the parent recorded explicit guest failure −6 and the old exit 2.
This worker cross-linked the candidate and controls on Linux.

## Measurement and instrumentation

AMD EPYC 7282, 16 cores / 32 logical CPUs and 15.36 CPU cgroup quota.
A fresh process used one instance at a time. Seven measured pairs followed
one warm-up pair with alternating revision order. Each sample checked the
full stdout and process exit. Values below are medians; memory is the
median of per-process peak KiB. No GPU throughput is inferred from instance
setup or refusal timing.

| Route | Wall s before/after | User + system s before/after | Peak KiB before/after |
| --- | --- | --- | --- |
| Strict explicit | .16/.16 | .02+.13 / .02+.14 | 75376/75388 |
| Strict external | .00/.16 | .00+.00 / .02+.14 | 2056/75448 |
| Counted explicit | .31/.31 | .03+.27 / .02+.28 | 94844/94616 |
| Counted implicit | .31/.31 | .03+.28 / .03+.28 | 94620/94676 |
| Shader slot three occupied by the switch | .30/.00 | .02+.28 / .00+.00 | 92560/2060 |

Zero time readings are below the 0.01 s reporting resolution.
`profile/alloc.tsv` accounts for allocations through Tower's allocator
only. Strict selection used one 8-byte grant. Successful counted runs used
five grants, 3,376 bytes cumulative, 1,752 bytes peak. Every tracked run
returned to zero. `profile/compile.tsv` contains three warm object builds
after an initial pair at each of one and four jobs, with byte-checked
relinks. The candidate median was 1.00 s with one job and 1.10 s with four.

ASan instrumented the SDK main and recorder. Parser-only and recorder
runs had leak detection enabled. Hardware ASan controls used address
checking with leak detection disabled. TSan completed the SDK duplicate
switch rejection, the isolated recorder, and four pthreads running eight
29-case recorder passes each. The two isolated-recorder and one threaded
pre-main startup failures have separate GDB logs. Link maps, instrumented
main bodies, process exits and streams are in san/. Full-driver leak/race,
source-level UBSan, Win64 sanitization and a real Vulkan 1.4 device run
remain outside the qualification. The predecessor records full-driver
instrumentation limits on the same slot.

## Reproduce

Unpack this archive and the separately retained prerequisites on slot 12.
Use the pinned tool locations in `commands/env.sh`. SHA256SUMS covers all
packet files except itself. The replay accepts a local repo containing
the format parent, the original compressed format archive, a repo with
the original fixture commits and a fresh output path. The worker used:

```bash
sha256sum --quiet -c SHA256SUMS
bash commands/replay.sh /tmp/format-e9dc/src \
  /tmp/format-e9dc/e9dc5d29-c8a2-4e2e-9a00-12ec37d6a46d.tar.gz \
  /tmp/format-e9dc/clean/src /tmp/draw14-clean
```

The replay verifies both bounded bundles, builds from the published Linux
bootstrap, uses retained checksummed dependencies, and verifies the same
argv/status matrix, both profile refusals, recorder and executable hashes.
Its build and invocation records are in `clean-replay/`. To rerun the
additional measurements and instrumented recording after a fresh replay:

```bash
export WORK=/tmp/draw14-clean
bash commands/measure.sh
bash commands/allocations.sh
bash commands/compile.sh
bash commands/sanitized.sh
```

The first recorder oracle check selected an older transcript prefix. The
corrected full comparison passed. GNU time came from the retained path.
Disabling the implicit manifest alone still allowed the explicit request
to locate it. The −6 control removes the manifest from both search paths.
The fixed input staging includes the two library files listed alongside
the three shaders. The earlier failures are preserved in logs/.
The shared main had an unstaged edit in readback_v1.md and the repository
reader disabled pushing. Work proceeded on an independent local main at
the requested parent. Rendering owns publication and slot 11 device review.

Fresh slot 12 replay exited 0 at the candidate commit. All eight hashes
in EXECUTABLES.sha256 and the complete paired argv/status summary matched.
The final check also compared direct stdout, exit and binary output files
and checked the fresh checkout was clean. The locally staged source used
the retained repository's Git author configuration after the initial
commit attempt reported a missing identity.
