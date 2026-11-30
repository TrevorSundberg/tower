# Ordinary clear SDK application, slot 12

Assignment `4cd0dfc3-61ba-4026-8c32-22562d243c87` produced commit
`5367d7ef4c419f5059cbb4345f7737b383d9c6c5` on reviewed
`a268464ad5bbd37ead47d98bfe7126f2ab397b29`.
`clear.bundle` contains that one commit and requires the guide.
`inputs/guide.bundle` requires `2ad020075a83d6b7cbb899c89317adf9b8bc12b0`.
The retained slot 12 checkout matched that hash before the guide fetch.
Both bundles passed verification. HEAD, TREE, PARENT, source.patch,
CHANGED_FILES, BUNDLES.sha256 and BINARIES.sha256 identify the handoff.

## Artifacts for slot 11

Place bin/clear.exe and bin/tower_graphics.dll in the same directory.
The PE SHA-256 is `d3feb2fff26fe5deaa98f7c6a5cb61244493a66392ccd455d01cba694891dab5`.
The DLL is `8fc64f24fd5491d129494dc6645be46680b87067e2288ac45f3614f242096ed7`.
The application takes no arguments. Use the established slot 11 Wine
environment with its physical NVIDIA ICD, implicit host validation and
synchronization validation. From that directory run:

```bash
set -euo pipefail
TOWER_CLEAR_EXTERNAL_LAYER=1 VK_LOADER_DEBUG=layer wine64 ./clear.exe > clear.log 2> clear.loader
grep -F 'Insert instance layer "VK_LAYER_KHRONOS_validation"' clear.loader
grep -F 'Inserted device layer "VK_LAYER_KHRONOS_validation"' clear.loader
sed 's/\r$//' clear.log > clear.normalized
grep -Fx 'fence signaled' clear.normalized
grep -Fx 'validation_warnings_errors=0' clear.normalized
tail -1 clear.normalized | grep -Fx 'a5a5a5a5112233ff112233ffa5a5a5a5112233ff112233ffa5a5a5a5a5a5a5a5'
```

The host check should identify the physical device, driver and queue
printed by this application. The Linux hardware capture is from the
RTX 3090. This PE's slot 12 execution used software. The Quadro counted
receipt and the concurrent strict-counted job have separate scope.

## Cross-link and independence

Only the existing Linux guide built the ordinary clear source. The prior
Win64 script hardcoded the counted application and its CRT control. The
new optional target reuses that script's SDK release, ordinary Tower
runtime and complete MinGW link. It builds no shaders. Its seven DLL
imports are hints 1, 10, 11, 13–16. The PE imports its own format query,
fence wait and map from vulkan-1.dll. The default counted build regenerated
both preceding PEs byte-for-byte. The compiler, public DLL, import
library, library source and rendering/row-copy logic were untouched.

build/win.log and build/{before,after}.log contain the exact ordinary
compiler arguments. build/clear.pe, graphics.pe, win64.d, linux.d and
the *.all-inputs.sha256 files cover the actual links. inputs/sdk-closure.sha256
is relative to the SDK export. The detached application source files in
the Linux recipe were copied from that export. Each of seven Win64 link
libraries and the target runtime independently triggered exactly one Ninja
PE rebuild. The next call was clean, the bytes identical, the object
timestamp stable. The first check linked as test.exe, which altered the
exported PE module name. The same-basename comparison passed.

## Execution and recording

| Run or control | Observed |
| --- | --- |
| Native explicit and opt-in with implicit host layer | RTX 3090, NVIDIA 565.57.01, Vulkan 1.3.289, physical index 0, family 0 queue 0, signaled fence, zero callbacks, exit 0 |
| Native format faults, each validation mode | Width 1 after success gave the extent/sample refusal. Clobbered width 123, height 456 and sample mask 1 with result −11 gave the signed query failure. No features, families, logical device or queue were acquired. Messenger and instance retired, exit 1 |
| Native queue selection | The actual family reported flags 15. Restricting its reported flags to graphics alone (1) still completed the capture. Replacing all families' flags with compute-only (2) refused before device creation |
| Native layer controls | Missing explicit layer returned −6, exit 1. Malformed environment exited 2 before Vulkan. Forced layer produced two callbacks and exit 1 after fence completion. Disabling the implicit manifest removed instance insertion with zero callbacks and the expected bytes |
| Wine 8, llvmpipe | Mesa 22.3.6, LLVM 15.0.6, Vulkan 1.3.230, CPU software. External mode completed the same guarded readback, exit 0, with independently logged instance and device insertion. Disabling the layer also exited 0 with no insertion. Explicit default returned −6, exit 1. Invalid setting exited 2 |
| Existing Tower selector recorder | Rebuilt binary and full 29-case output, including both openers, matched the retained reference |

The native owner traces matched the physical handle to the application's
single RGBA8 format query (2D, optimal, usage 17, flags zero). They matched
the acquired queue to one submitted batch, its command buffer and fence.
GDB observed successful wait before the map, then release of the fence,
pool, staging buffer and memory, image view, image and image memory before
device destruction. The separate instance trace followed device, messenger
and instance release. owners.*.bin are 32-byte live destination dumps.
CPU pitch 7, span 19 and short source preserved all guards. The signed
format controls stopped before a clear or readback.

inputs/guarded.bin is 32 bytes, SHA-256
`19e6f721a40fd19ec72a3985f0a91989fb4c3faa85f7b207088a80922303d374`.
Two rows of two 112233ff texels occupy offsets 4–11 and 16–23. All
other bytes are a5. The retained oracle and row files matched Git
`3dd5f11fabb4b08cce2a12f2ef8109a277b35380`, direct child of the specified
Tower base `a580e70af42e67d5309c4121737fa9e21652a9dd`. The project guide
identifies Draw's C reference `36f61b4b312e41846742985bab4884f99f2c62ed`.

## Timing and instrumentation

profile/*.tsv retain individual samples. One fresh application process at
a time on the same EPYC 7282, 16 cores, 32 logical CPUs, cgroup quota 15.36.
The same default explicit request first passed the oracle on both revisions.
Seven warm alternating pairs followed one warm-up. Medians before/after
were 0.30/0.30 s wall, 0.02/0.02 s user, 0.28/0.27 s system,
91,552/91,520 KiB peak RSS. Two Tower grants used 152 bytes total and 144
peak, with zero left live. Three warm compiler pairs at one and four
jobs matched each revision's reference ELF. Median build wall seconds
were 1.05/1.05 at one and 1.16/1.18 at four. These are process and build
timings. The packet makes no GPU throughput claim.

Native ASan covered the changed entry, default and opt-in hardware paths
with hardware leak detection disabled, plus the invalid opt-in and isolated
recorder with leak detection enabled. TSan completed the configuration error,
isolated recorder and four pthreads each running eight recorder passes.
san/ contains instrumented entry functions, maps, exit and startup traces.
Full-driver checks failed on both revisions. With leak detection enabled
both reported 3,511 bytes in eight allocations with validation-layer
frames. Full-driver TSan reached main on both and received SIGSEGV inside
the TSan runtime on a driver thread. Earlier pre-main personality failures
are separate. build/driver-san.exit is 1. Tower source-level UBSan, Win64
sanitization, native Windows and physical Win64 execution remain open.

## Reproduction

Use the packaged compiler and LLVM/MinGW/sysroot paths in commands/env.sh.
The pinned Khronos loader definition and regenerated loader import library
are under inputs/. The retained Wine packages and MinGW packages have
separate checksum lists. From this packet on slot 12:

```bash
sha256sum --quiet -c SHA256SUMS
bash commands/replay.sh /tmp/draw14-637672b2/src /tmp/clear-reproduction
# Supply the five Debian packages identified in inputs/wine-debs.sha256.
bash commands/wine-replay.sh /tmp/clear-reproduction /path/to/wine-debs
```

The replay imports only the retained base into a fresh bare repository,
verifies and fetches each bounded bundle and builds from Git archives.
Both executables, the native recorder, SO, DLL and import library matched.
build/clean-replay.log, build/wine-replay.log and clean-replay/ contain
the evidence from a fresh SDK export and Wine prefix. The replay's four
Wine outputs and statuses matched the original runs. The x64-only Wine
prefix's initialization emitted a missing syswow64/rundll32 diagnostic
and returned zero. All four subsequent x64 application runs reached their
checked outcomes. The initial Wine setup failures and first loader-log
spelling mismatch are retained in build/.

For the measurements, Ninja checks and instrumentation after native replay,
export WORK=/tmp/clear-reproduction and ROOT=$WORK/src (as two separate
assignments), then run commands/profile.sh, commands/deps.sh, commands/san.sh
and commands/driver-san.sh with Bash. The last command returns nonzero if a
full-driver check fails. For the counted build comparison, build without
the --clear argument in a new directory and compare the two PE hashes in
build/counted-regression.sha256.

The shared checkout's initial pull/rebase stopped at its unstaged
readback_v1.md edit. This worker used the specified retained local main
and rebased against the verified guide after committing. The worker
handoff is local. Rendering owns publication and slot 11 device review.
